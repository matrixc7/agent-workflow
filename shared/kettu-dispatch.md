# Kettu 星型会话自动派发与本地看板协同协议（仅 Kettu 环境按需加载）

> 本文件位于 `~/agent-workflow/shared/kettu-dispatch.md`，**仅在当前会话挂载了 `kettu` MCP 服务时由编写主会话读取**（无 `kettu` MCP 的通用 CLI 环境改读同目录 `handoff-templates.md`）。编写主会话作为用户唯一交互窗口，通过 Kettu MCP 自动调度隶属当前对话的专属评审与裁决子会话，并通过 `render-board.sh` 生成零上下文占用的本地静态看板 `.workflow/<project>-board.html`（不依赖 Kettu 原生 Artifact 产物或工作流功能）。

---

## 1. 星型拓扑、开局配置确认与会话归属硬约束

1. **单主控星型调度（深度上限 = 1，所有子会话均不自动归档）**：
   - Kettu 限制会话派发最大深度为 `1`（子会话不可再调用 `start_session` 派发孙会话）。
   - 仅由编写主会话调用 Kettu MCP 的 `start_session`、`send_message`、`get_session` 与 `mark_session_read`。评审与裁决子会话完成落盘质检后直接返回摘要结束回合，由 Kettu 自动回调唤醒编写主会话（**严禁轮询等待**）。
   - **所有子会话统一保留不自动归档（8 子会话硬上限兜底）**：日常**严禁对任何子会话（含评审、裁决及其他按需子会话）自动调用 `archive_session`**；每次读取完子会话回调后仅调用 `mark_session_read` 清除未读角标，将全部子会话原样保留在左侧栏供维护者随时查阅并自行管理。**仅当**同一主对话下累计未归档子会话达到 Kettu 引擎硬上限（`8` 个）导致 `start_session` 被拒时，主会话才停下提示维护者手动/确认归档旧会话或新开主对话。
2. **调用规范（禁调 Kettu 原生 Artifact）**：
   - Kettu MCP 参数须传原生对象（Object）；`mark_session_read`（及维护者明确授权时的 `archive_session`）通过 `call_kettu_tool(tool="<name>", arguments={...})` 调用；跨会话发消息调用 **Kettu MCP 的 `send_message`**（参数 `{"id": "<session_id>", "text": "..."}`）。
   - **不调用 Kettu 原生 Artifact**：不调用 `create_artifact` / `update_artifact` / `read_comments`，统一使用本地 `render-board.sh` 生成静态 HTML 看板。
3. **开局显式指定运行配置（3 必填 + 1 选填，严禁静默盲选）**：
   - 当前主对话首次派发任何子会话前，必须确保维护者已为本对话显式指定**编写、评审、裁决**三方的运行配置（不设独立裁决的小型脚本可标 `裁决方：无`，仅指定编写与评审两方），统一格式为 **`宿主工具 (agent) / 模型 (model) / 思考强度 (effort) [ / 工具权限 (mode)]`**：
     - **前三项必填，第四项“工具权限”选填**：当目标宿主未启用 Kettu 权限注入（如 `pi`），或希望沿用宿主默认/继承主会话权限时，直接省略第四项；调用 `start_session` 时，对省略权限项或 `list_agents()` 无可用 `modes` 的宿主**完全省略 `mode` 字段**（若某模型在 `list_agents()` 中不支持 `effort` 参数则后台自动省略 `effort`）。
     - 支持宿主与模型简写（如 `agy / neon / xhigh / full access`、`codex / 6-astra / high / agent`、`pi / glm5.3 / max`）：主会话调用无参 `get_session()` 读取自身 `id`（记为 `main_session_id`）与当前状态，并调用 `list_agents()` 仅在后台将简写映射校验为精确合法 ID（**不在前台刷屏打印整份模型清单**）。
     - 若维护者在本对话消息中已给齐必填项（或同 `main_session_id` 已在 `<project>-builder-handoff.md` 记录），直接沿用；若未提供或漏填必填项，**严禁按默认规则替用户暗选**，立即停下发送以下 4 行极简提示（首次接入项目时可与 `S1 / S2 / S3` 基线状态初诊推荐放在同一条回复中一并请维护者拍板）：
       ```text
       进入子会话派发前，请指定本对话的三方运行配置（宿主工具 / 模型 / 思考强度 [ / 工具权限，如 pi 等无权限档位或继承时省略]）：
       - 编写方（当前主会话）：当前为 <agent> / <model> / <effort> [ / <mode>]（如需更改请在窗口顶部切换）
       - 评审方：请提供 宿主工具 / 模型 / 思考强度 [ / 工具权限]
       - 裁决方：请提供 宿主工具 / 模型 / 思考强度 [ / 工具权限]（不设独立裁决的小型脚本请填“无”）
       ```
     - **标题命名规范**：评审子会话每轮候选或定靶盘点（`<rc>` 含 `rc1..rc3`、`simplify`、`simplify-l1..l3`、`c1-rc1..c3-rc3`）新开，标题固定为 `review: <version>-<rc> (<project>)`；裁决子会话在当前主对话内专属复用，标题固定为 `arbiter: <project>`。
4. **新开主对话严格隔离专属子会话**：
   - 每个新开的编写主对话拥有自己独立的裁决与评审子会话。**严禁调用 `list_sessions` 按标题跨对话搜索或接管旧对话留下的 `arbiter: <project>` 子会话**。
   - 主会话仅当 `<project>-builder-handoff.md` 中记录的 `main_session_id` 与无参 `get_session()` 返回的当前 `id` **完全一致**时（即同一主对话 `/compact` 或重启恢复），才复用其中的 `arbiter_session_id`；只要 `id` 不同，即视为新开主对话，必须重新确认本对话三方配置并通过 `start_session` 新建隶属当前主对话的专属 `arbiter: <project>` 子会话，同时将新的 `main_session_id`、`arbiter_session_id` 与已确认配置覆盖写入 `<project>-builder-handoff.md`。
5. **维护者拍板红线与本地看板刷新**：`评审子会话 → 主会话回收报告（所有子会话均保留不归档） → 转交本对话裁决子会话` 自动连续流转；但每当裁决产出 `草案` 风险契约或 `待确认` 裁决单时，编写主会话**必须运行 `render-board.sh <abs-repo-path>` 刷新 `.workflow/<project>-board.html`，在对话回复中直接输出精炼待拍板推荐表与看板/文档 `file://` 链接，并停下等待维护者确认**，严禁越权代确认或提前改业务代码。

---

## 2. 程序化派发载荷模板（填入展开后的真实绝对路径发送）

### 2.1 拉起或复用本对话专属裁决子会话（`arbiter: <project>`）

先调用无参 `get_session()` 核对 `main_session_id`：同主对话已存在 `arbiter_session_id` 时用 `send_message` 复用；新主对话首次需要裁决（无论在流程 A 立契约，还是已有定稿契约的项目在新对话首次进入场景 C/D）时，按已确认的裁决方配置调用 `start_session`（`title: "arbiter: <project>"`；未指定第四项权限或宿主不支持 Kettu `modes` 时省略 `mode` 参数）新建专属裁决子会话，每次读取裁决回复后调用 `mark_session_read`。

- **场景 A1：新项目（或新建大型子系统）依蓝图起草首份风险契约**（`start_session`，`title: "arbiter: <project>"`）：
  ```text
  你是 <project> 的裁决 Agent（Kettu 本对话专属裁决子会话，不派发子会话，不输出跨窗口手工粘贴代码块）。请依次读取并遵循：
  1. <abs-workflow-home>/arbiter/skills/arbiter-workflow/SKILL.md
  2. <abs-workflow-home>/arbiter/skills/arbiter-workflow/references/arbiter-discipline.md
  3. <abs-workflow-home>/shared/realism-and-disposition.md
  业务仓库 <abs-repo-path>（源码绝对只读）；已定稿蓝图位于 <abs-blueprint-path>。
  请将蓝图中的“明确不做清单”纳入范围外，按 arbiter-workflow 流程 A 起草 <abs-risk-contract-path>（状态标“草案”，裁决方式写“独立裁决会话”），运行 lint-handoff.sh 确认 fail=0 后，直接在回复中列出待确认要点与推荐表结束回合。
  ```
- **场景 A2：存量项目首次接入（逆向盘点既有承诺与实测棘轮基线起草首份全局风险契约）**（`start_session`，`title: "arbiter: <project>"`）：
  ```text
  你是存量项目 <project> 的裁决 Agent（Kettu 本对话专属裁决子会话，不派发子会话，不输出手工粘贴代码块）。请依次读取 <abs-workflow-home>/arbiter/skills/arbiter-workflow/SKILL.md、同目录 references/arbiter-discipline.md 及 <abs-workflow-home>/shared/realism-and-disposition.md。
  业务仓库 <abs-repo-path>（源码绝对只读，当前干净基线 <prev-tag 或 HEAD>）。当前干净基线实测度量如下：<粘贴 defense-metrics.sh 输出与默认测试耗时>；本版 <version> 计划范围与明确不做边界（及已知历史不修项）如下：<简明要点或蓝图路径>。
  请按 arbiter-workflow 流程 A（存量接入模式）只读盘点本仓 README/docs/构建清单与关键安全边界，以存量实测指标作为第 5 节棘轮预算起点，起草全局风险契约 <abs-risk-contract-path>（状态标“草案”，裁决方式写“独立裁决会话”），运行 lint-handoff.sh 确认 fail=0 后返回待确认要点与推荐表结束回合。
  ```
- **场景 B：维护者确认契约或裁决单后落账**（Kettu `send_message`）：
  ```text
  维护者已确认：<确认意见或微调点>。请将 <abs-risk-contract-path 或 abs-decision-path> 更新为已定稿/已确认（<date>），同步更新风险契约进度指针与对应台账，运行 lint-handoff.sh 确认 fail=0 后回复落账摘要结束回合。
  ```
- **场景 C：`rc<N>`（或 `simplify`）报告返回后请求零漂移核验与分诊**（同对话已建裁决时用 `send_message`；若已有定稿契约项目在新主对话中首次触发分诊，则用 `start_session` 并在首段补上场景 A1 的三条技能/纪律必读路径；首版省略 `<prev-tag>`）：
  ```text
  <project> <version>-<rc> 评审报告已就绪于 <abs-report-path>（提示词 <abs-prompt-path>，风险契约 <abs-risk-contract-path>）。请先运行 capture-fingerprint.sh <abs-repo-path> 与 defense-metrics.sh <abs-repo-path> <prev-tag> 复核零漂移，按 arbiter-workflow 流程 B（simplify 报告按流程 C 三层规划）分诊并写入裁决单 <abs-decision-path>（状态标“待确认”，经 lint-handoff.sh 校验 fail=0），在回复中给出结论复核与待拍板推荐表结束回合。
  ```
- **场景 D：大版本契约增量修订、第 4 级机制报批、流程 C 三层瘦身规划或发版后五分钟复盘**（同对话用 `send_message`，新对话首次调用时先 `start_session` 加载裁决技能与既有风险契约）：按对应流程传入事实参数，请裁决更新契约草案或返回对比推荐表。

### 2.2 拉起独立评审子会话（每轮 `rc<N>` 或 `simplify` 新开，保留在左侧栏不自动归档）

按本对话已确认的评审方配置（`agent`、`model`、`effort`，以及选填的 `mode`；未指定权限或宿主无 `modes` 时省略 `mode`）调用 `start_session`（`title: "review: <version>-<rc> (<project>)"`）：

```text
你是独立工程评审 Agent（Kettu 评审子会话，不派发子会话，不输出跨窗口手工粘贴代码块；所有构建、测试与检查均在 /tmp 沙盒内执行）。请严格按照 <abs-prompt-path> 对 <abs-repo-path> 执行 <version>-<rc> 冻结候选评审，并遵循 <abs-workflow-home>/reviewer/reviewer-discipline.md。
受审仓库除本轮报告文件 <abs-report-path> 外绝对只读（若当前运行模式禁止写仓库目录，请将完整报告写入 /tmp/<project>-<version>-<rc>-report.md 并在回复首行写明该路径，主会话会自动拷回）。清场并重核紧凑冻结指纹零漂移后直接返回结论摘要结束回合。
```

**评审回调自动收口三步**：① `get_session` 读取回复，若报告在 `/tmp/` 则自动 `cp` 回 `<abs-report-path>` 并删临时副本；② 调用 `mark_session_read` 清除未读角标（**不调用 `archive_session`**，所有子会话统一保留在左侧栏）；③ **不自行分诊**，立即按 2.1 场景 C 转交本对话专属的 `arbiter: <project>`（未设裁决时由主会话按 `builder-discipline.md` 第 1 节展示分诊表）。

---

## 3. 零上下文本地 HTML 进度看板与 Kettu 项目记忆

- **零上下文静态进度看板（`.workflow/<project>-board.html`）**：在契约草案/定稿、每轮裁决单待确认/已确认、放行与版本复盘节点，编写主会话直接调用一行 `bash ~/agent-workflow/shared/scripts/render-board.sh <abs-repo-path>`，由脚本只读解析 `.workflow/` 自动生成离线单文件 `<abs-repo-path>/.workflow/<project>-board.html`（主会话零 HTML Token 开销），并在对话回复中附上 `[<project>-board.html](file://<abs-repo-path>/.workflow/<project>-board.html)` 可点击链接与精炼待拍板摘要。磁盘 `.workflow/` Markdown 文件仍是唯一机器质检真源。
- **节制使用 Kettu 项目记忆**：仅在维护者明确要求或发现关键非显式环境怪癖时调用 `remember(layer="project")`，不记轮次流水账，也不以历史记忆替代新开主对话的三方配置显式确认。
