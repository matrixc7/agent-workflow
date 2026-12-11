---
name: builder-workflow
description: >-
  Runs the core Builder lifecycle in the four-party proportional-defense
  workflow across any language, auto-adapting between Kettu star-session
  dispatch (with zero-context local HTML board) and generic CLI handoffs: guides
  entry baseline triage (S1 greenfield / S2 healthy brownfield / S3 heavily
  rotted brownfield) and risk contract onboarding (Flow A), implements
  minimum-ladder rc<N> fixes within strict test budgets (Flow B), runs
  dual-track de-bloating and C1..C3 per-stage PASS anti-rot campaigns (Flow C),
  and packages frozen rc<N> review prompts (Stage R).
---

# 编写工作流（Builder Workflow · 宿主环境自适应）

面向**编写 Agent**：覆盖接入初诊与立契约、按契约实现、按确认裁决单最小修复、冻结打包 `rc<N>` 送审及双轨精简净空（GitHub 发布预打包见独立可选技能 `github-release-prep`）。

## 核心边界与宿主传输自适应

1. **先初诊立契约，拍板后再写业务代码**：首次接入先只读初诊确认 `S1 / S2 / S3` 基线状态，绝不在风险契约定稿前抢跑修改业务代码。
2. **宿主传输层自动切换（互斥按需读取）**：
   - **存在 `kettu` MCP 时**：读取并遵循 `~/agent-workflow/shared/kettu-dispatch.md`（首次派发前确认运行配置、自动调度专属子会话并刷新本地静态看板，裁决返回 `草案` 或 `待确认` 时停下等待拍板）。
   - **无 `kettu` MCP 时**：读取 `~/agent-workflow/shared/handoff-templates.md`，在维护者确认后于回复末尾输出填好真实绝对路径的下一棒交接代码块。
3. **裁决优先、最低阶梯与单测试预算**：启用裁决时绝不自行分诊，只按已确认裁决单第 3 节修复；罕见异常默认第 2 级“失败即关闭”；单根因最多 1 条按行为命名的回归测试（`X`/`D` 类不写测试）；给出 `PASS` 后除纯机械升版外立即冻结。
4. **主会话上下文节流**：业务代码始终由本主会话亲自编写以保持第一作者连续记忆；大范围只读源码检索优先委派宿主内置同回合只读 subagent 回传 `[file:line]` 事实摘要；`/tmp` 沙盒编译测试将冗长输出重定向至临时日志，仅回显失败诊断与计数摘要；看板由 `render-board.sh` 离线生成（零 HTML 上下文开销）。

---

## 流程 A：开局只读初诊、三态分流（`S1 / S2 / S3`）与风险契约引入

### 阶段 A0：只读基线初诊与方案做减法（首次接入必跑）

1. **只读初诊定态（首次接入项目时先行判断）**：空仓直接归为 `S1`；已有代码仓在动任何文件前，先运行 `bash ~/agent-workflow/shared/scripts/defense-metrics.sh <abs-repo-path>` 并快速抽检主干模块（大范围源码或文档检索优先委派宿主内置同回合只读 subagent 回传锚点摘要），基于实测证据向维护者推荐归入 **`S1 全新立项` / `S2 健康存量` / `S3 重度防御化或结构腐化存量`** 三态之一请其拍板（Kettu 环境同回合一并确认三方运行配置）。
2. **技术取证与方案做减法**：对参考实现、本机工具链与上下游协议执行只读检查或 `/tmp` 最小探针核验，优先选用成熟系统原语与正交解耦设计，主动建议砍掉易膨胀特性，每轮对分歧点附推荐、理由与不选代价。

### 路径 A1-S1（全新项目或新建大型子系统）：固化蓝图 → 起草首份风险契约

1. 按 `~/agent-workflow/shared/workflow-directory.md` 第 3 节初始化 `<abs-repo-path>/.workflow/{rc,archive}`、工作区 `AGENTS.md` 与 `.git/info/exclude`。
2. 按 `workflow-directory.md` 第 2.1 节落盘 `<project>-blueprint.md`（标 `状态：已定稿（<date>）`，含实测底层事实与“明确不做清单”）。
3. 交由裁决起草 `<project>-risk-contract.md`（头部标 `S1 全新立项`；Kettu 环境先核对三方配置已由维护者指定，再按 `kettu-dispatch.md` 场景 A1 新建本对话专属 `arbiter: <project>` 并在回调后运行 `render-board.sh` 刷新本地看板；CLI 环境按 `handoff-templates.md` 输出双代码块；小型脚本不设裁决时由本会话直接按 `risk-contract-template.md` 起草并跑 `lint-handoff.sh`），定稿后进入**阶段 A2**。

### 路径 A1-S2（健康存量项目首次接入）：先测干净基线定全局契约，再改第一行代码

1. **核对干净基线度量与本版不做边界**：基于当前**干净已发布基线**（`<prev-tag>` 或干净 `HEAD`）的 `defense-metrics.sh` 输出与一次默认档测试耗时，与维护者确认本版 `<version>` 范围、明确不做边界与已知历史不修项（常规增量无需硬凑全仓 `blueprint.md`）。
2. **零侵入初始化过程目录**：按 `workflow-directory.md` 第 3 节建立 `.workflow/{rc,archive}` 并配置守则并存（如 `.agents/rules/agent-workflow.md` + `.git/info/exclude`，绝不覆盖原仓 `AGENTS.md`）。
3. **起草并定稿首份全局风险契约**：在动任何业务代码之前，将存量实测度量与本版不做边界交由裁决（Kettu 按 `kettu-dispatch.md` 场景 A2 拉起；CLI 按 `handoff-templates.md` 输出），由裁决逆向盘点存量 `README`/构建清单并以实测值作为棘轮预算起点起草全局 `<project>-risk-contract.md`（头部标 `S2 健康存量`）；维护者拍板定稿后进入**阶段 A2**。

### 路径 A1-S3（重度防御化 / 结构腐化存量项目首次接入）：先锁止血契约，直入 `C1 → C2 → C3` 净空

1. 完成上方干净基线度量与零侵入 `.workflow/` 初始化后，交由裁决起草并请维护者定稿**“止血版 `<project>-risk-contract.md`”**（头部标 `S3 重度治理`，将既有防同 UID 篡改、特定位置持续故障自动回填等过度设计显式划入第 3 节“范围外”与第 7 节“已接受风险”）。
2. **严禁直接混入新业务功能**：止血契约定稿后跳过阶段 A2，立即读取 `~/agent-workflow/shared/simplify-and-anti-rot.md` 进入下方**流程 C 轨道二（`C1 → C2 → C3` 三阶串行深度净空）**；待全部阶次分别拿到裁决 `PASS`、底座洗净毕业转为 `S2` 后，再进入阶段 A2 开发新功能。

### 路径 A1-后续版本（已有 `已定稿` 风险契约）：直接沿用、增量修订或先保养

- 处于 `S2` 且未突破原有风险面的常规小版本直接跳过 A1 进入阶段 A2；跨大版本引入新风险面时在改码前先请裁决做契约增量修订；若上一版流程 D 复盘亮起漂移/结构腐化信号，则先走流程 C 清理。

### 阶段 A2：按定稿契约实现并刷新编写台账

读取 [`builder-discipline.md`](./references/builder-discipline.md) 在预算内实现功能并在 `/tmp` 隔离沙盒跑通本地门禁（新项目首版跑 `defense-metrics.sh` 填入契约基线），按 `workflow-directory.md` 第 2.2 节生成/刷新 `<project>-builder-handoff.md`，随后进入**阶段 R** 送审 `<version>-rc1`。

---

## 阶段 R：冻结工作区与 `rc<N>` 独立评审（按需延迟加载 · 同会话免重读）

本会话**首次**进入送审（或经历 `/compact` 上下文压缩后）按需读取以下内部参考；同一会话后续候选轮次（如 `rc2`、`rc3` 或下一阶 `c<n>-rc`）若已在上下文中则直接复用，**无需重复读取**：

1. 读取 [`review-handoff.md`](./references/review-handoff.md)、[`prompt-templates.md`](./references/prompt-templates.md)（常规与 `c<n>-rc` 放行用 `rc-review` / `rc-signoff`；`simplify` 与 `simplify-l<1..3>` 定靶盘点改读 `~/agent-workflow/shared/simplify-and-anti-rot.md`）及 [`sandbox-and-gates.md`](./references/sandbox-and-gates.md) 匹配技术栈小节，采集紧凑冻结指纹落盘 `<abs-prompt-path>`，运行 `lint-handoff.sh` 确保 `fail=0`。
2. **执行宿主自适应交接**：按 [`review-handoff.md`](./references/review-handoff.md) 第 3 节执行（Kettu 环境按 `kettu-dispatch.md` 自动派发、保留子会话、转交裁决并运行 `render-board.sh` 刷新本地看板；CLI 环境按 `handoff-templates.md` 输出单行评审启动指令块）。

---

## 流程 B & C：按确认裁决单修复、第 4 级报批与三层分批精简

1. **流程 B（日常修复与防腐化推进）**：核对裁决单已获维护者确认（Kettu 中先通知裁决落账），严格按 [`builder-discipline.md`](./references/builder-discipline.md) 与裁决单第 3 节修复（禁止堆叠特判补丁或双轨状态真源导致结构腐化）；若需动用**第 4 级新增机制或超改动软上限**，立即暂停写码报裁决与“第 2 级失败即关闭”对比获批后再继续；修复完成后刷新 `<project>-builder-handoff.md` 并走**阶段 R** 送审 `rc<N+1>`；获得 `PASS` 后立即冻结，仅做机械升版并按需加载 `github-release-prep`。
2. **流程 C（双轨精简与 `C1 → C2 → C3` 深度净空 · 按需读取 `~/agent-workflow/shared/simplify-and-anti-rot.md`）**：
   - **轨道一（`S1 / S2` 日常轻量保养）**：单次 `simplify` 定靶并获确认后，单批次顺手清理并并入常规 `rc1` 验证；
   - **轨道二（`S3` 重度治理战役）**：严格串行推进 **`C1`（L1 基线去重）→ `C2`（L2 剥离极端防御与配套测试）→ `C3`（L3 结构除腐，跨模块重整先固化 `<project>-blueprint.md`）**；**每一阶 `C<n>` 均须完整跑完“`simplify-l<n>` 单层定靶锁单 → 按单专注施工（禁混他层与新功能）→ 阶段 R `c<n>-rc1..rc3` 独立评审与裁决签发 `PASS` → 冻结新基线”闭环后，才准启动下一阶 `C<n+1>`**。

## 关联文件索引

| 路径 | 按需读取时机与职责 |
| --- | --- |
| [`builder-discipline.md`](./references/builder-discipline.md) | 阶段 A2 / 流程 B 写码与修补时读取：修复阶梯、改动软上限与测试预算 |
| [`review-handoff.md`](./references/review-handoff.md) | 阶段 R 送审打包时必读：紧凑指纹采集、质检与自适应派发规程 |
| [`prompt-templates.md`](./references/prompt-templates.md) | 阶段 R 送审打包时选读：`rc-review`、`rc-signoff` 放行骨架（`simplify` 见下方共享专篇） |
| [`sandbox-and-gates.md`](./references/sandbox-and-gates.md) | 阶段 R 送审打包时按技术栈选读：`/tmp` 沙盒配方与分层门禁清单 |
| `~/agent-workflow/shared/simplify-and-anti-rot.md` | `S3` 重度治理或触发流程 C 时必读：双轨分流、`C1→C2→C3` 单阶 `PASS` 闭环与 `simplify[-l1..3]` 骨架 |
| `~/agent-workflow/builder/skills/github-release-prep/SKILL.md` | 获得 `PASS` 后准备 GitHub 发版时按需读取：预打包与精简 Release Notes |
| `~/agent-workflow/shared/kettu-dispatch.md` | Kettu 环境专用：星型子会话派发与本地 `.workflow/<project>-board.html` 看板协同 |
| `~/agent-workflow/shared/scripts/render-board.sh` | 里程碑节点调用：离线生成零上下文静态 HTML 进度看板 `.workflow/<project>-board.html` |
| `~/agent-workflow/shared/handoff-templates.md` | 通用 CLI 环境专用：跨角色手工交接与 `/compact` 恢复短句模板 |
| `~/agent-workflow/shared/realism-and-disposition.md` | 三方共用的 `M/R/X/D` 现实性分级、处置矩阵与 0–4 级修复阶梯 |
| `~/agent-workflow/shared/workflow-directory.md` | `.workflow/` 目录规范、五步初始化清单与顶层文档骨架 |
