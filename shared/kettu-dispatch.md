# Kettu 星型会话自动派发与看板协同协议（仅 Kettu 环境按需加载）

> 本文件位于 `~/agent-workflow/shared/kettu-dispatch.md`，**仅在当前会话挂载了 `kettu` MCP 服务时由编写主会话读取**（无 `kettu` MCP 的通用 CLI 环境改读同目录 `handoff-templates.md`）。编写主会话作为用户唯一交互窗口，通过 Kettu MCP 自动调度评审与裁决子会话，并用单份右侧 Artifact 看板呈现拍板内容。

---

## 1. 星型拓扑与 Kettu 引擎硬约束

1. **单主控星型调度（深度上限 = 1）**：
   - Kettu 限制会话派发最大深度为 `1`（子会话不可再调用 `start_session` 派发孙会话）。
   - 仅由编写主会话调用 Kettu MCP 的 `start_session`、`send_message`、`get_session` 与 `archive_session`。评审与裁决子会话完成落盘质检后直接返回摘要结束回合，由 Kettu 自动回调唤醒编写主会话（**严禁轮询等待**）。
   - *建议维护者将编写主会话设为自动执行权限档位（如 `auto` / Full access）*，以便后台裁决子会话继承权限写入 `.workflow/` 与运行只读质检脚本时不卡在无人值守的审批卡片上。
2. **调用规范**：Kettu MCP 参数须传原生对象（Object）；`list_sessions`、`archive_session`、`mark_session_read`、`read_comments`、`terminal_run` 通过 `call_kettu_tool(tool="<name>", arguments={...})` 调用；跨会话发消息调用 **Kettu MCP 的 `send_message`**（参数 `{"id": "<session_id>", "text": "..."}`）。
3. **异构模型与权限模式选型（首次派发前调用 `list_agents`）**：
   - 优先采用 Kettu `project` 记忆中记录的维护者模型偏好；未指定时按异构原则自动选取：
     - **评审子会话（每轮 `rc<N>` 新开，用完即归档，标题固定为 `review: <version>-<rc> (<project>)`）**：优先选与编写不同模型家族且支持硬件级只读的运行时（如 `codex` + `gpt-6.2-sol`），**显式传入 `mode: "read-only"`**。
     - **裁决子会话（每项目 1 个常驻复用，标题固定为 `arbiter: <project>`）**：必须选与评审不同的模型，优先第三模型家族高推理档（如 `claude-opus-5-5`）；**省略 `mode` 参数**以继承对 `.workflow/` 的写权限。
4. **维护者拍板红线**：`评审子会话 → 主会话回收归档 → 转交裁决子会话` 自动连续流转；但每当裁决产出 `草案` 风险契约或 `待确认` 裁决单时，编写主会话**必须刷新右侧 Kettu Artifact 看板并停下等待维护者确认**，严禁越权代确认或提前改业务代码。

---

## 2. 程序化派发载荷模板（填入展开后的真实绝对路径发送）

### 2.1 拉起或复用常驻裁决子会话（`arbiter: <project>`）

若 `<project>-builder-handoff.md` 尚无 `arbiter_session_id`（或跨重启后），先调 `list_sessions(query="arbiter: <project>")` 查找；无则 `start_session` 新建，有则 `send_message` 复用。每次读取裁决回复后调用 `mark_session_read` 清除未读角标。

- **场景 A1：新项目（或新建大型子系统）依蓝图起草首份风险契约**（`start_session`，`title: "arbiter: <project>"`，省略 `mode`）：
  ```text
  你是 <project> 的裁决 Agent（Kettu 常驻裁决子会话，不派发子会话，不输出跨窗口手工粘贴代码块）。请依次读取并遵循：
  1. <abs-workflow-home>/arbiter/skills/arbiter-workflow/SKILL.md
  2. <abs-workflow-home>/arbiter/skills/arbiter-workflow/references/arbiter-discipline.md
  3. <abs-workflow-home>/shared/realism-and-disposition.md
  业务仓库 <abs-repo-path>（源码绝对只读）；已定稿蓝图位于 <abs-blueprint-path>。
  请将蓝图中的“明确不做清单”纳入范围外，按 arbiter-workflow 流程 A 起草 <abs-risk-contract-path>（状态标“草案”，裁决方式写“独立裁决会话”），运行 lint-handoff.sh 确认 fail=0 后，直接在回复中列出待确认要点与推荐表结束回合。
  ```
- **场景 A2：存量项目首次接入（逆向盘点既有承诺与实测棘轮基线起草首份全局风险契约）**（`start_session`）：
  ```text
  你是存量项目 <project> 的裁决 Agent（Kettu 常驻裁决子会话，不派发子会话，不输出手工粘贴代码块）。请依次读取 <abs-workflow-home>/arbiter/skills/arbiter-workflow/SKILL.md、同目录 references/arbiter-discipline.md 及 <abs-workflow-home>/shared/realism-and-disposition.md。
  业务仓库 <abs-repo-path>（源码绝对只读，当前干净基线 <prev-tag 或 HEAD>）。当前干净基线实测度量如下：<粘贴 defense-metrics.sh 输出与默认测试耗时>；本版 <version> 计划范围与明确不做边界（及已知历史不修项）如下：<简明要点或蓝图路径>。
  请按 arbiter-workflow 流程 A（存量接入模式）只读盘点本仓 README/docs/构建清单与关键安全边界，以存量实测指标作为第 5 节棘轮预算起点，起草全局风险契约 <abs-risk-contract-path>（状态标“草案”，裁决方式写“独立裁决会话”），运行 lint-handoff.sh 确认 fail=0 后返回待确认要点与推荐表结束回合。
  ```
- **场景 B：维护者确认契约或裁决单后落账**（Kettu `send_message`）：
  ```text
  维护者已确认：<确认意见或微调点>。请将 <abs-risk-contract-path 或 abs-decision-path> 更新为已定稿/已确认（<date>），同步更新风险契约进度指针与对应台账，运行 lint-handoff.sh 确认 fail=0 后回复落账摘要结束回合。
  ```
- **场景 C：`rc<N>` 报告返回后请求零漂移核验与分诊**（Kettu `send_message`，首版省略 `<prev-tag>`）：
  ```text
  <project> <version>-<rc> 评审报告已就绪于 <abs-report-path>（提示词 <abs-prompt-path>，风险契约 <abs-risk-contract-path>）。请先运行 capture-fingerprint.sh <abs-repo-path> 与 defense-metrics.sh <abs-repo-path> <prev-tag> 复核零漂移，按 arbiter-workflow 流程 B 分诊并写入裁决单 <abs-decision-path>（状态标“待确认”，经 lint-handoff.sh 校验 fail=0），在回复中给出结论复核与待拍板推荐表结束回合。
  ```
- **场景 D：大版本契约增量修订、第 4 级机制报批或发版后五分钟复盘**（Kettu `send_message`）：按对应流程传入事实参数，请裁决更新契约草案或返回对比推荐表。

### 2.2 拉起一次性只读评审子会话（每轮 `rc<N>` 新开，回调后立即归档）

调用 `start_session`（`title: "review: <version>-<rc> (<project>)"`，`mode: "read-only"`）：

```text
你是独立只读评审 Agent（Kettu 一次性只读子会话，不派发子会话，不输出跨窗口手工粘贴代码块）。请严格按照 <abs-prompt-path> 对 <abs-repo-path> 执行 <version>-<rc> 冻结候选评审，并遵循 <abs-workflow-home>/reviewer/reviewer-discipline.md。
若因只读保护无法直接写入 <abs-report-path>，请将完整报告写入 /tmp/<project>-<version>-<rc>-report.md 并在回复首行写明该路径（主会话会自动拷回）。清场并重核紧凑冻结指纹后直接返回 PASS/HOLD 结论摘要结束回合。
```

**评审回调自动收口三步**：① `get_session` 读取回复，若报告在 `/tmp/` 则自动 `cp` 回 `<abs-report-path>` 并删临时副本；② 立即调用 `archive_session` 归档该一次性评审窗口；③ **不自行分诊**，立即按 2.1 场景 C 发给 `arbiter: <project>`（未设裁决时由主会话按 `builder-discipline.md` 第 1 节展示分诊表）。

---

## 3. 单项目单活 Artifact 看板与 Kettu 项目记忆

- **单份演进式右侧看板（优先 `edits` 局部增量更新）**：每项目仅创建 **1 个** Kettu HTML Artifact（标题固定为 `board: <project>`）。首次调用 `create_artifact` 建立完整页面骨架后，后续在契约草案、定稿、每轮 `rc<N>` 裁决单待确认、放行与版本复盘时，优先调用 `update_artifact` 的 `edits`（配合 `base_version` 传入 `{old_text, new_text}` 局部替换状态与表格，避免每次重传整页 HTML 撑大主会话上下文）；支持 `read_comments` 读取维护者划词批注并用 `reply_comment` / `resolve_comment` 闭环。磁盘 `.workflow/` 仍是唯一机器质检真源。
- **节制使用 Kettu 项目记忆**：仅用 `remember(layer="project")` 保存维护者指定的模型搭配与关键实测环境怪癖，不记轮次流水账。
