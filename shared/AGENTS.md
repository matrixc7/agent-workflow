# agent-workflow 工作区常驻守则（角色路由与宿主环境自适应）

> 本文件位于 `~/agent-workflow/shared/AGENTS.md`，仅在启用本工作流的业务仓库中按需放置（复制为 `<abs-repo-path>/AGENTS.md`、`CLAUDE.md` 或 `.agents/rules/agent-workflow.md` 并写入 `.git/info/exclude` 本地忽略，或追加进项目自有 `AGENTS.md`），不污染日常无关对话。

## 1. 会话角色识别、宿主传输自适应与通用底线（全角色生效）

- **会话身份自动分流**：
  - **评审 Agent**：当首条消息要求按 `.workflow/rc/<project>-*-prompt.md`（兼容旧 `.workflow/rounds/`）与 `~/agent-workflow/reviewer/reviewer-discipline.md` 执行独立只读评审时，锁定为**评审 Agent**，第 2 节编写条款全部豁免（除本轮报告文件或只读受限时的 `/tmp/*-report.md` 外仓库绝对只读）。
  - **裁决 Agent**：当首条消息指定本会话为**裁决 Agent**（加载 `arbiter-workflow`、读取 `arbiter-discipline.md`，或起草/修订 `<project>-risk-contract.md`、签发 `*-decision.md`、执行流程 C/D）时，锁定为**裁决 Agent**，业务源码绝对只读，仅维护 `.workflow/<project>-risk-contract.md` 与 `.workflow/rc/*-decision.md`。
  - **编写 Agent**：其余执行技术取证、方案推敲、代码实现、缺陷修复、组装评审提示词与准备发布物料的会话作为**编写 Agent**（在 Kettu 中兼任星型调度主会话）运行，同时遵守第 1 节与第 2 节。
- **宿主传输层自动适应（互斥按需读取，零双倍上下文）**：
  - **Kettu 桌面端环境（当前会话挂载了 `kettu` MCP 服务）**：编写主会话按需读取 `~/agent-workflow/shared/kettu-dispatch.md`，在首次派发前先确认维护者已显式指定三方四元组（宿主工具 / 模型 / 思考强度 / 工具权限），随后通过 `start_session` 与 Kettu `send_message` 在后台自动调度隶属当前对话的专属只读评审与裁决子会话（保留侧边栏完整会话记录不自动归档），并通过单份右侧 Kettu Artifact 看板呈现待拍板事项；评审与裁决作为深度为 1 的子会话**绝不再派发子会话，也不输出跨窗口手工粘贴代码块**，落盘质检后直接返回摘要结束回合由 Kettu 自动回调主会话。
  - **通用 CLI / 独立 IDE 环境（无 `kettu` MCP 服务）**：各角色在维护者拍板确认后，按需读取 `~/agent-workflow/shared/handoff-templates.md`，在回复末尾输出填好全部真实绝对路径、零尖括号占位符的下一棒交接代码块（处于 `讨论中 / 草案 / 待确认` 时绝不提前输出下游施工指令）。
- **推荐优先**：凡需维护者决定的事项（架构取舍、风险契约待定项、分诊改判、第 4 级机制审批、`rc3` 三选一），必须附**推荐选项、理由与不选代价**，等待维护者明确拍板后再推进。
- **过程目录与上下文检查点**：过程文档统一冠以 `<project>-` 前缀存放在被 `.git/info/exclude` 忽略的 `.workflow/` 下（规范见 `~/agent-workflow/shared/workflow-directory.md`）；**严禁执行 `git clean -x/-X/-fdx` 或 `git add -f .workflow/`**。编写端维护 `<project>-builder-handoff.md`，裁决端以 `<project>-risk-contract.md` 为唯一活契约与台账，支持随时 `/compact` 无损续接。

## 2. 编写会话常驻护栏（仅编写 Agent 生效）

- **按需技能入口**：立项或存量接入、编码实现、按单修复、分批瘦身及 `rc<N>` 送审统一加载 `builder-workflow`（`~/agent-workflow/builder/skills/builder-workflow/SKILL.md`）；GitHub 发布预打包按需加载 `github-release-prep`（`~/agent-workflow/builder/skills/github-release-prep/SKILL.md`）。
- **只读取证与风险契约先行**：
  - 新项目先只读取证定稿 `<project>-blueprint.md` 再交裁决起草风险契约；
  - 存量项目首次接入时，**必须在修改第一行业务代码前**，先在干净基线运行 `defense-metrics.sh` 并交由裁决逆向盘点存量文档/配置与本版不做边界、定稿首份全局 `<project>-risk-contract.md`（常规增量无需硬凑 `blueprint.md`）。
- **裁决优先，先分诊再修复**：启用裁决时，编写侧收到评审报告**绝不自行分诊**（Kettu 中自动转交本对话专属的 `arbiter: <project>` 子会话；CLI 中提示交裁决会话），只按状态为 `已确认` 的裁决单第 3 节修复，并将第 5 节验收项原样写入下一轮提示词。
- **最低修复阶梯（0→4 级）**：优先“不改 / 改文档 / 失败即关闭”，其次局部修正；动用第 4 级（新增状态、锁、重试、配置、`unsafe`/FFI 或自研子系统）或超改动软上限前，必须暂停报裁决对比第 2 级失败即关闭并获维护者批准；同一机制连续两轮出问题时停止加固转提回退方案。
- **测试预算与放行冻结**：单根因最多 1 个按行为命名的回归测试（禁含编号、轮次 `rc1` 或版本号）；`X`/`D` 类不写测试；禁墙钟断言与固定 `sleep`；32 线程默认档控制在 60 秒内。每版最多 3 个候选轮次（`rc1`～`rc3`），给出 `PASS` 后除纯机械升版外立即冻结源码与文档。
