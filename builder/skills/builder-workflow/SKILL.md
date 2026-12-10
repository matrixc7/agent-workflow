---
name: builder-workflow
description: >-
  Runs the core Builder lifecycle in the four-party proportional-defense
  workflow across any language, auto-adapting between Kettu star-session
  dispatch (with live Artifact dashboard) and generic CLI handoffs: guides
  forensic exploration, greenfield blueprints, and brownfield baseline risk
  contract onboarding (Flow A), implements minimum-ladder rc<N> fixes within
  strict test budgets (Flow B), runs batched de-bloating (Flow C), and packages
  frozen rc<N> review prompts (Stage R).
---

# 编写工作流（Builder Workflow · 宿主环境自适应）

本技能专为**编写 Agent** 设计，覆盖“多轮只读取证与立项/存量立契约 → 按风险契约实现 → 按确认裁决单最小修复 → 冻结工作区打包 `rc<N>` 送审 → 分批瘦身”的核心闭环。GitHub 发布预打包独立放在可选伴生技能 `github-release-prep` 中。

## 核心边界与宿主传输自适应

1. **先取证立契约，拍板后再写业务代码**：无论是新项目还是存量项目首次接入，绝不在风险契约定稿前抢跑修改业务代码。
2. **宿主传输层自动切换（互斥按需读取）**：
   - **检测到 `kettu` MCP 服务时（Kettu 单窗口星型模式）**：按需读取 `~/agent-workflow/shared/kettu-dispatch.md`。本会话兼任调度中心：首次派发子会话前先确认维护者已显式指定三方四元组（宿主工具 / 模型 / 思考强度 / 工具权限，未提供时仅发 4 行极简提示，绝不静默盲选），随后通过 `start_session` 与 Kettu `send_message` 在后台自动串联隶属当前对话的专属评审与 `arbiter: <project>` 子会话（保留子会话不自动归档，严禁跨主对话串用旧裁决会话），并用单份右侧 Kettu Artifact 看板呈现待拍板内容（每当裁决返回 `草案` 或 `待确认` 时必须停下等待维护者拍板）。
   - **无 `kettu` MCP 服务时（通用 CLI / IDE 模式）**：按需读取 `~/agent-workflow/shared/handoff-templates.md`，在维护者确认后于回复末尾输出填好真实绝对路径的下一棒交接代码块。
3. **裁决优先、最低阶梯与单测试预算**：启用裁决时绝不自行分诊，只按已确认裁决单第 3 节修复；罕见异常默认第 2 级“失败即关闭”；每个已修根因最多 1 条按行为命名的回归测试（`X`/`D` 类不写测试）；给出 `PASS` 后除纯机械升版外立即冻结。
4. **主会话上下文节流（保住第一作者写码记忆，剥离过程噪音）**：业务代码始终由编写主会话亲自实现与修补以保持连续记忆；大范围跨目录源码检索、存量仓承诺盘点与陌生协议摸底优先下沉给宿主内置的同回合只读子代理（如 `research` / `Explore` subagent，若宿主支持），仅向主会话回传带 `[file:line]` 锚点的精炼事实；`/tmp` 沙盒编译与测试循环默认将冗长输出写入沙盒临时日志，仅在对话中回显失败诊断与末尾计数摘要；Kettu 右侧看板演进优先采用 `update_artifact` 的 `edits` 局部增量替换。

---

## 流程 A：开局取证与风险契约引入（按项目现状三选一）

### 阶段 A0：只读取证探索与方案做减法（新项目与新特性通用）

1. 对参考实现、既有代码、本机工具链与上下游协议执行只读检查或 `/tmp` 最小探针核验（大范围源码或文档检索优先委派宿主内置同回合只读 subagent 回传锚点摘要），摸清事实再给方案。
2. 优先选用成熟系统原语与正交解耦设计，主动建议砍掉易膨胀特性，每轮对分歧点附推荐、理由与不选代价。

### 路径 A1-新项目（或新建大型子系统）：固化蓝图 → 起草首份风险契约

1. 按 `~/agent-workflow/shared/workflow-directory.md` 第 3 节初始化 `<abs-repo-path>/.workflow/{rc,archive}`、工作区 `AGENTS.md` 与 `.git/info/exclude`。
2. 按 `workflow-directory.md` 第 2.1 节落盘 `<project>-blueprint.md`（标 `状态：已定稿（<date>）`，含实测底层事实与“明确不做清单”）。
3. 交由裁决起草 `<project>-risk-contract.md`（Kettu 环境先核对三方四元组已由维护者指定，再按 `kettu-dispatch.md` 场景 A1 新建本对话专属 `arbiter: <project>` 并在回调后创建右侧看板；CLI 环境按 `handoff-templates.md` 输出双代码块；小型脚本不设裁决时由本会话直接按 `risk-contract-template.md` 起草并跑 `lint-handoff.sh`）。

### 路径 A1-存量项目首次接入：先测干净基线定全局契约，再改第一行代码

当向尚无 `.workflow/` 的已有存量代码仓首次引入本工作流时：

1. **只读采集存量棘轮基线**：在当前**干净已发布基线**（如 `<prev-tag>` 或干净 `HEAD`）运行 `bash ~/agent-workflow/shared/scripts/defense-metrics.sh <abs-repo-path>`（及一次默认档测试测耗时），并与维护者确认本版 `<version>` 范围、明确不做边界与已知不打算修的历史边缘项（常规增量无需硬凑全仓 `blueprint.md`）。
2. **零侵入初始化过程目录**：按 `workflow-directory.md` 第 3 节建立 `.workflow/{rc,archive}` 并配置守则并存（如 `.agents/rules/agent-workflow.md` + `.git/info/exclude`，绝不覆盖原仓 `AGENTS.md`）。
3. **起草并定稿首份全局风险契约**：在动任何业务代码之前，将存量实测度量与本版不做边界交由裁决（Kettu 按 `kettu-dispatch.md` 场景 A2 自动拉起；CLI 按 `handoff-templates.md` 存量接入模板输出），由裁决逆向盘点存量 `README`/构建清单并以实测存量值作为棘轮预算起点起草全局 `<project>-risk-contract.md`；维护者拍板定稿后才进入阶段 A2（若接入目的是给已臃肿老项目减肥，定稿“止血版契约”后直接转入流程 C）。

### 路径 A1-后续版本（已有 `已定稿` 风险契约）：直接沿用或增量微调

- 未突破原有风险面的常规小版本直接跳过 A1 进入阶段 A2 编码；仅当跨大版本引入全新风险面（如离线工具新增网络服务）时，在改码前先请裁决对 `risk-contract.md` 做增量条款修订。

### 阶段 A2：按定稿契约实现并刷新编写台账

读取 [`builder-discipline.md`](./references/builder-discipline.md) 在预算内实现功能并在 `/tmp` 隔离沙盒跑通本地门禁（新项目首版跑 `defense-metrics.sh` 填入契约基线），按 `workflow-directory.md` 第 2.2 节生成/刷新 `<project>-builder-handoff.md`，随后进入**阶段 R** 送审 `<version>-rc1`。

---

## 阶段 R：冻结工作区与 `rc<N>` 独立评审（按需延迟加载）

每次送审（`rc1` 首审、`rc2`/`rc3` 复签或可选 `simplify` 瘦身盘点）时，依次读取内部参考：

1. 读取 [`review-handoff.md`](./references/review-handoff.md)、[`prompt-templates.md`](./references/prompt-templates.md)（`rc-review` / `rc-signoff` / `simplify`）及 [`sandbox-and-gates.md`](./references/sandbox-and-gates.md) 匹配技术栈小节，采集紧凑冻结指纹落盘 `<abs-prompt-path>`，运行 `lint-handoff.sh` 确保 `fail=0`。
2. **执行宿主自适应交接**：
   - **Kettu 环境**：按 `kettu-dispatch.md` 第 2.2 节以本对话已确认的评审方四元组调用 `start_session` 拉起评审子会话 → 回调后自动拷回 `/tmp` 报告、调用 `mark_session_read`（保留评审窗口在左侧栏不自动归档）、转交本对话专属的 `arbiter: <project>`（若新开主对话尚未建裁决子会话则此时 `start_session` 新建）→ 裁决回调后 `update_artifact`（优先用 `edits` 增量替换）刷新右侧看板请维护者确认；
   - **通用 CLI 环境**：按 `handoff-templates.md` 第 2 节在回复末尾输出单行评审启动指令块。

---

## 流程 B & C：按确认裁决单修复、第 4 级报批与分批瘦身

1. **流程 B（日常修复）**：核对裁决单已获维护者确认（Kettu 中先通知裁决落账），严格按 [`builder-discipline.md`](./references/builder-discipline.md) 与裁决单第 3 节修复；若需动用**第 4 级新增机制或超改动软上限**，立即暂停写码报裁决与“第 2 级失败即关闭”对比获批后再继续；修复完成后刷新 `<project>-builder-handoff.md` 并走**阶段 R** 送审 `rc<N+1>`；获得 `PASS` 后立即冻结，仅做机械升版并按需加载 `github-release-prep`。
2. **流程 C（分批瘦身）**：按风险契约第 8 节确认的三批计划从低风险到高风险逐批执行，每批完成后走**阶段 R** 验证零回归。

## 关联文件索引

| 路径 | 按需读取时机与职责 |
| --- | --- |
| [`builder-discipline.md`](./references/builder-discipline.md) | 阶段 A2 / 流程 B 写码与修补时读取：修复阶梯、改动软上限与测试预算 |
| [`review-handoff.md`](./references/review-handoff.md) | 阶段 R 送审打包时必读：紧凑指纹采集、质检与自适应派发规程 |
| [`prompt-templates.md`](./references/prompt-templates.md) | 阶段 R 送审打包时选读：`rc-review`、`rc-signoff`、`simplify` 骨架 |
| [`sandbox-and-gates.md`](./references/sandbox-and-gates.md) | 阶段 R 送审打包时按技术栈选读：`/tmp` 沙盒配方与分层门禁清单 |
| `~/agent-workflow/builder/skills/github-release-prep/SKILL.md` | 获得 `PASS` 后准备 GitHub 发版时按需读取：预打包与精简 Release Notes |
| `~/agent-workflow/shared/kettu-dispatch.md` | Kettu 环境专用：星型子会话派发与右侧单活 Artifact 看板协同 |
| `~/agent-workflow/shared/handoff-templates.md` | 通用 CLI 环境专用：跨角色手工交接与 `/compact` 恢复短句模板 |
| `~/agent-workflow/shared/realism-and-disposition.md` | 三方共用的 `M/R/X/D` 现实性分级、处置矩阵与 0–4 级修复阶梯 |
| `~/agent-workflow/shared/workflow-directory.md` | `.workflow/` 目录规范、五步初始化清单与顶层文档骨架 |
