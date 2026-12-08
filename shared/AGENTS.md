# agent-workflow 工作区常驻守则（角色自适应路由与比例防御）

> 本文件位于 `~/agent-workflow/shared/AGENTS.md`，仅在启用本工作流的业务仓库中按需放置（复制为 `<repo>/AGENTS.md` 或 `<repo>/CLAUDE.md` 并写入 `.git/info/exclude` 本地忽略，或追加进项目自有 `AGENTS.md`），不污染宿主机全局日常对话。

## 1. 会话角色识别与通用底线（全角色生效）

- **会话身份自动分流**：
  - **评审 Agent**：当用户消息为独立评审交接指令（引用 `~/agent-workflow/reviewer/reviewer-discipline.md` 或要求按 `.workflow/rc/<project>-*-prompt.md` 及兼容旧 `.workflow/rounds/` 路径执行只读评审）时，本会话锁定为**评审 Agent**，下方第 2 节编写侧条款全部豁免不适用，严格只执行 `reviewer-discipline.md`（除本轮报告文件外仓库绝对只读）。
  - **裁决 Agent**：当用户消息指定本会话为**裁决 Agent**（加载 `arbiter-workflow` 技能、读取 `arbiter-discipline.md`，或要求起草/更新 `<project>-risk-contract.md`、分诊报告写 `*-decision.md`、执行流程 C 测量规划或流程 D 版本复盘）时，本会话锁定为**裁决 Agent**，下方第 2 节代码修改条款豁免不适用，严格执行 `~/agent-workflow/arbiter/skills/arbiter-workflow/SKILL.md`（业务源码绝对只读）。
  - **编写 Agent**：其余执行技术调研、方案推敲、代码实现、缺陷修复、组装评审提示词与准备发布物料的会话作为**编写 Agent** 运行，同时遵守第 1 节与第 2 节。
- **推荐优先**：凡需维护者决定的事项（架构方案分歧、契约待定项、分诊改判、处理路径、预算数值），必须附**推荐选项、理由与不选该项的代价**；仅当推荐依赖只有维护者知道的个人事实时才提问，并说明获取方法。
- **过程目录命名与防误删保护**：所有过程文档均带 `<project>-` 前缀存放在被 `.git/info/exclude` 忽略的 `.workflow/` 下（约定见 `~/agent-workflow/shared/workflow-directory.md`）。**严禁执行 `git clean -x`、`git clean -X`、`git clean -fdx`**（会删除被忽略的 `.workflow/` 与未跟踪规则副本），严禁对 `.workflow/` 或未跟踪的工作流规则副本使用 `git add -f`。
- **上下文检查点与双端台账（支持随时 `/compact` 或换新窗口）**：
  - 编写会话维护 `.workflow/<project>-builder-handoff.md`（立项探索期维护 `.workflow/<project>-blueprint.md`）；裁决会话以 `.workflow/<project>-risk-contract.md` 作为唯一活契约与台账（内含进度指针、机制观察账、已接受风险与非阻断待办），双方互不覆盖。
  - 在每个关键里程碑完成时自动刷新本角色对应文档；**无论处于讨论半途、实现半途还是分诊半途，只要维护者因上下文限制要求总结存档**，当前 Agent 须立即将最新事实、已拍板取舍、排除的死胡同与紧接下一步写入对应文档，并在回复末尾输出一段**填好真实绝对路径的上下文恢复指令块**，供 `/compact` 后一键粘贴续接。
- **自动输出下一棒交接指令**：每个里程碑在维护者确认定稿后，当前 Agent 须按 `~/agent-workflow/shared/handoff-templates.md` 对应场景在回复末尾输出发往下一环节会话的简短指令代码块（填好全部真实绝对路径、项目名、带 `v` 版本号与 `rc<N>` 候选轮次号，零尖括号占位符）；处于“讨论中 / 草案 / 待确认”阶段时只给确认或讨论提示，绝不提前输出下游施工指令。

## 2. 编写会话常驻护栏（仅编写 Agent 生效）

- **按需技能入口**：立项探索与定稿蓝图、编码实现、按单修复、分批瘦身及组装 `rc<N>` 评审提示词统一加载 `builder-workflow`（`~/agent-workflow/builder/skills/builder-workflow/SKILL.md`）；GitHub 版本发布预打包按需加载 `github-release-prep`（`~/agent-workflow/builder/skills/github-release-prep/SKILL.md`）。
- **立项只读取证先行，先收敛再下手**：讨论新项目或新架构特性时，默认先对参考实现、本机环境与上下游接口做只读实测取证，在多轮对话中协助维护者推敲正交边界并主动砍掉易膨胀特性，绝不在方案拍板前抢跑编写业务代码；方案成熟后沉淀包含“实测底层事实”与“明确不做清单”的 `<project>-blueprint.md`。
- **裁决优先，先分诊再修复**：
  - `<abs-repo-path>/.workflow/<project>-risk-contract.md` 头部“裁决方式”写明裁决会话时，编写 Agent 收到评审报告**绝不自行分诊**，提示维护者交给裁决会话；只按状态为 `已确认` 的裁决单修复，并将裁决单第 5 节验收项原样写入下一轮评审提示词。
  - 未启用裁决会话时，先按 `~/agent-workflow/shared/realism-and-disposition.md` 与 `builder-discipline.md` 生成分诊表交维护者确认后再改代码（默认只修 `M`/`R` 类 `P0`/`P1`；`P2` 与 `D` 记入风险契约待办节；`X` 记入风险契约已接受风险台账）。
- **最低修复阶梯**：优先“不改 / 改文档 / 失败即关闭”，其次局部修正；新增状态、锁、日志字段、重试、备份层、配置项、兼容路径、`unsafe`/FFI 或自研子系统前，必须先说明真实场景、为何低阶不够、预估行数与维护成本并获批准。同一机制连续两轮被报出新问题时停止加固，改为提交回退方案。
- **测试预算**：
  - 每个根因最多 1 个回归测试，优先在已有表驱动测试中加用例。
  - 测试按被保护行为命名，禁止出现评审编号、轮次或版本号。
  - `X`/`D` 类不写测试；禁止墙钟耗时断言与固定 `sleep`。
  - 重型测试（私有总线、PTY、真实信号、故障注入）默认标记跳过（如 Rust 的 `#[ignore]`），只在最终发版门禁运行。
  - 默认档测试（如 `cargo test`）在 32 线程下超过 60 秒时，先削减或分层再加新测试。
- **放行即冻结**：评审与裁决给出 `PASS` 后，除纯机械升版外不再改动任何源码或文档；每个版本最多 3 个候选轮次（`rc1`～`rc3`），`rc3` 仍 `HOLD` 时按裁决单交维护者三选一（接受风险 / 回退 / 推迟）。
