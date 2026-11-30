# `.workflow/` 过程文档目录、文件命名与存量移植约定

> 方案蓝图、风险契约、编写与裁决交接台账、待办、评审提示词、评审报告、裁决单都是项目的一部分，应和代码放在一起，但不进入提交历史。本约定把它们统一放在受审仓库内的 `.workflow/` 目录，统一冠以 `<project>-` 项目名前缀，并连同未跟踪的工作区守则副本一起通过 `.git/info/exclude` 本地忽略。

## 1. 目录结构与统一 `<project>-` 前缀命名规范

所有过程文档文件名均以当前项目名 `<project>-` 开头，以便在编辑器多标签页、`@[...]` 文件检索、`/tmp` 只读兜底路径与跨项目备份中一眼区分归属：

```text
<repo>/
├── AGENTS.md                                      工作区守则副本（复制自 ~/agent-workflow/shared/AGENTS.md，由 .git/info/exclude 忽略）
└── .workflow/                                     过程文档目录（由 .git/info/exclude 忽略）
    ├── <project>-blueprint.md                     架构设计与实测取证基线（编写 Agent 整理，维护者确认；状态：讨论收敛中 / 已定稿）
    ├── <project>-risk-contract.md                 风险契约（裁决 Agent 维护，维护者确认；编写与评审只读）
    ├── <project>-builder-handoff.md               编写端动态交接与 /compact 检查点台账（编写 Agent 维护；裁决只读）
    ├── <project>-arbiter-handoff.md               裁决端动态交接与 /compact 检查点台账（裁决 Agent 独立维护；编写不读）
    ├── <project>-backlog.md                       待办：非阻断项与瘦身计划（裁决 Agent 维护）
    ├── tasks/                                     版本任务书与发布交接，如 <project>-v1.3.3-brief.md、<project>-v1.3.3-release.md
    ├── rounds/                                    每轮评审三件套（N 从 1 开始连续编号）
    │   ├── <project>-v1.3.3-r1-prompt.md          评审提示词（编写 Agent 组装）
    │   ├── <project>-v1.3.3-r1-report.md          评审报告（评审 Agent 唯一允许写入的文件）
    │   └── <project>-v1.3.3-r1-decision.md        裁决单（裁决 Agent 写入，维护者确认后供编写 Agent 执行）
    └── archive/                                   历史归档文档，只读保存
```

## 2. 蓝图与双端交接文档的内容结构及 `/compact` 存档规程

编写会话与裁决会话都是跨多轮的长生命周期会话，随时可能因上下文窗口限制需要执行 `/compact` 或新开对话。为防止关键实测细节丢失或双端互相覆盖，按以下分工维护三份文档：

### 2.1 `<project>-blueprint.md`（立项架构与实测取证基线）

在前期多轮只读调研与方案推敲期间，若中途上下文不足，可先以 `状态：讨论收敛中` 暂存（若当时尚未敲定项目目录，可暂存至维护者指定的本地路径，建仓后再迁入 `.workflow/`）；待维护者正式拍板后标为 `状态：已定稿`，固定包含五节：

1. **项目定位、已拍板核心决策与明确不做清单**：写清技术栈、架构正交边界，以及多轮讨论中明确否决的臃肿功能或侵入式做法（后续裁决起草风险契约时直接将其吸纳进“范围外”）。
2. **已实测核验的底层环境与协议事实**：记录前期探针实测确认的文件锚点、哈希、接口行为怪癖、上下游兼容细节与计算公式，明确声明后续会话无需重复探测。
3. **目录模块规划与配置/接口契约**：模块职责边界、配置文件字段或 CLI 参数规范。
4. **安全、权限与运维契约**：文件权限、原子写入、宿主机隔离与交由用户亲执的操作边界。
5. **分阶段实施与验证步骤**（若处于 `讨论收敛中` 阶段，本节改为“待继续讨论确认的分歧点”）。

定稿后，`blueprint.md` 作为静态架构基线保持稳定（除非发生跨大版本架构变更），日常编码与修复的滚动状态交由下方的 `<project>-builder-handoff.md` 承载。

### 2.2 `<project>-builder-handoff.md`（编写端动态交接台账）

仅由**编写 Agent** 写入（裁决只读），保持精炼（一般控制在 80–150 行以内），固定包含四节：

1. **当前阶段与工作树状态**：当前所处版本与轮次（如 `v0.1.0 实现中` / `v0.1.0-r1 修复中`）、`HEAD` 提交、已修改/未跟踪文件清单、最近一次本地测试门禁与 `defense-metrics.sh` 结果。
2. **固定基线指针**：列出 `<project>-blueprint.md` 与 `<project>-risk-contract.md` 的绝对路径，并只摘录保护 `M`/`R` 场景的核心安全不变量（不重复抄写长篇架构说明）。
3. **本阶段增量实测事实与避坑记录**：编码或排错过程中新发现的底层事实、已证实走不通的错误修法（防止 `/compact` 后重踩同一死胡同）。
4. **已完成事项与紧接下一步行动**：精确到下一步要修改的文件、验证命令或待送审动作。

### 2.3 `<project>-arbiter-handoff.md`（裁决端动态交接台账）

仅由**裁决 Agent** 写入（编写不读），使 `/compact` 后或新开的裁决会话无需盲扫整个 `rounds/` 目录即可秒级恢复全局脉络，固定包含四节：

1. **当前版本与最新轮次指针**：当前进行中的版本号、最新一轮提示词/报告/裁决单的绝对路径与当前状态（如 `r1 裁决单已确认，等待 r2 报告`），以及已用评审轮数（如 `1/3`）。
2. **跨轮次机制观察账（防连续加固失控）**：记录本版本内已被报出过问题的机制及次数；一旦同一机制连续两轮被报出新问题，立即触发“停止加固、改为提出回退方案”硬规则。
3. **维护者偏好与未完结讨论背景**：维护者在对话中提供的个人环境事实、反复表达的取舍倾向（待版本复盘时固化入契约），或尚未讨论完结的第 4 级新增机制审批 / 流程 C 瘦身上下文。
4. **紧接下一步决策点**：明确下一次收到消息时要执行的动作。

### 2.4 触发刷新与输出恢复指令的双重时机

- **里程碑自动刷新**：
  - 编写端在完成首版实现、完成每轮按单修复、完成发版准备时自动刷新 `<project>-builder-handoff.md`；
  - 裁决端在定稿风险契约、确认每份裁决单、完成流程 D 版本复盘时自动刷新 `<project>-arbiter-handoff.md`。
- **上下文不足随时存档（维护者主动要求时）**：
  - 任何时刻维护者提出“上下文不足 / 总结更新交接文档 / 准备 `/compact`”时，当前 Agent 立即将对话中的最新增量事实无损刷入本角色对应的交接文档，并在回复末尾输出一段**填好真实绝对路径、零占位符的恢复指令代码块**：
    - **编写会话恢复指令格式**：
      ```text
      请依次读取 <真实仓库绝对路径>/.workflow/<project>-builder-handoff.md、<project>-blueprint.md 与 <project>-risk-contract.md（如已定稿）恢复项目上下文；先用三句话复述当前工作树状态、核心避坑约束与紧接下一步，再继续推进：<具体下一步动作>。
      ```
    - **裁决会话恢复指令格式**：
      ```text
      你是 <project> 的裁决 Agent。请依次读取 <真实仓库绝对路径>/.workflow/<project>-arbiter-handoff.md、<project>-risk-contract.md 以及 ~/agent-workflow/arbiter/skills/arbiter-workflow/SKILL.md 恢复裁决上下文（仓库源码只读）；先用三句话告诉我当前轮次状态、机制观察账与下一个决策点。
      ```

---

## 3. 工作区初始化、存量项目移植与旧文档迁入规程（由 Agent 直接执行）

### 3.1 新项目落盘或存量项目移植时的五步初始化清单

当方案讨论成熟准备落盘 `<project>-blueprint.md`、或向已有工程移植本工作流时，由编写 Agent 按顺序执行并验证以下五步：

1. **确认 Git 仓库已就绪**：检查 `git -C <repo> rev-parse --is-inside-work-tree`；若是新建目录，先执行 `mkdir -p <repo> && git -C <repo> init -b main`。
2. **创建过程目录结构**：
   ```bash
   mkdir -p <repo>/.workflow/{tasks,rounds,archive}
   ```
3. **放置工作区级常驻守则（复制 [`AGENTS.md`](./AGENTS.md)，按项目现状分流处理）**：
   - **新项目或尚无 `<repo>/AGENTS.md` 的项目**：
     - Antigravity / Codex CLI / OpenCode：`cp ~/agent-workflow/shared/AGENTS.md <repo>/AGENTS.md`
     - 若使用 Claude Code 作为编写工具：`cp ~/agent-workflow/shared/AGENTS.md <repo>/CLAUDE.md`
   - **已有自有 `<repo>/AGENTS.md` 的存量工程移植（绝不覆盖原文件）**：
     1. **自有项目（允许直接更新原 `AGENTS.md`）**：将 `~/agent-workflow/shared/AGENTS.md` 的内容作为一个独立章节追加至原 `<repo>/AGENTS.md` 末尾并随项目正常维护（对所有工具天然生效，无需为该文件写忽略规则）；
     2. **外部开源仓库或不想改动原 `AGENTS.md`（使用 Antigravity 时）**：保持原 `<repo>/AGENTS.md` 不动，执行 `mkdir -p <repo>/.agents/rules && cp ~/agent-workflow/shared/AGENTS.md <repo>/.agents/rules/agent-workflow.md`（Antigravity 会自动合并加载两份规则）；
     3. **外部仓库且使用其他工具时**：Claude Code 可直接复制为 `<repo>/CLAUDE.md`（若无重名）；Codex CLI 等只认根 `AGENTS.md` 的工具不改工作区文件，改为在新建编写会话首句按 `~/agent-workflow/builder/bootstrap.md` 先读取一次 `~/agent-workflow/shared/AGENTS.md`。
4. **写入 `.git/info/exclude` 本地忽略规则**：通过 `EXCLUDE="$(git -C <repo> rev-parse --git-path info/exclude)"` 定位文件，确保包含 `/.workflow/`，以及步骤 3 中新建的**未跟踪**规则副本路径（如 `/AGENTS.md`、`/CLAUDE.md` 或 `/.agents/rules/agent-workflow.md`）。
5. **硬性完成校验**：
   - 执行 `git -C <repo> check-ignore -v .workflow/`（及未跟踪规则副本路径），确认命中 `info/exclude`；
   - 执行 `git -C <repo> ls-files -- .workflow`，确认输出为空；
   - 执行 `git -C <repo> status --porcelain -uall`，确认输出中不含 `.workflow/` 与未跟踪规则副本。

### 3.2 旧项目外部过程文档迁入规程

对于过程文档早期散落在仓库之外（如 `~/Downloads/<project>-*.md`）的存量项目，在**两个版本之间**交由 Agent 按以下四步迁入：

1. **只读盘点与映射预览**：扫描旧目录，向维护者展示“原文件路径 ➔ `<repo>/.workflow/` 目标路径”映射表（保留 `<project>-` 前缀：契约、蓝图、待办与最新交接放 `.workflow/` 顶层；历轮 `*-prompt.md`/`*-report.md`/`*-decision.md` 放 `rounds/`；版本任务书放 `tasks/`；旧版台账与其余参考放 `archive/`），获确认前不写文件。
2. **复制并校验哈希**：确认后先完成第 3.1 节初始化，再复制文件并逐一核对 SHA-256 一致；默认保留外部原文件。
3. **仅更新活跃文档引用**：改写顶层活跃文档及 `tasks/*` 中的旧路径引用；`rounds/` 与 `archive/` 中的历史档案保持原貌。
4. **运行质检确认**：对 `<project>-risk-contract.md` 运行 [`lint-handoff.sh`](./scripts/lint-handoff.sh) 确认 `fail=0`。

---

## 4. 安全须知

- **为什么用 `.git/info/exclude` 而非 `.gitignore`**：`.git/info/exclude` 只在本机生效，不修改任何已跟踪文件、不改变仓库冻结指纹，也不会暴露个人工作流配置。
- **禁止 `git clean -x` / `git clean -X` / `git clean -fdx`**：`-x` 参数会无视忽略规则删除所有被忽略的未跟踪文件（包括整个 `.workflow/`）。清理构建产物时只删除具体目录（如 `target/`）或使用 `cargo clean`。
- **备份**：`.workflow/` 不在 Git 历史里，可在每个版本发布后备份一次：
  ```bash
  tar -czf ~/backups/<project>-workflow-$(date +%Y%m%d).tar.gz -C <abs-repo-path> .workflow
  ```
