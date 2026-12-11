# `.workflow/` 过程目录规范、文档标准骨架与初始化清单

> 过程文档统一冠以 `<project>-` 前缀存放于业务仓库内的 `.workflow/` 目录，并连同未跟踪的工作区守则副本通过 `.git/info/exclude` 本地忽略，不进入 Git 提交历史。

## 1. 极简目录结构（顶层 3 份交接真源 + 1 份极简进度总览）

所有过程文档均以项目短名 `<project>-` 开头，版本号 `<version>` 统一带小写 `v` 前缀（如 `v0.1.0`；`S3` 未升版治理期亦可用分支名如 `main`），每个候选放行轮次以 `rc<N>`（`N` 从 `1` 连续编号，上限 `rc3`）标识：

```text
<abs-repo-path>/
├── AGENTS.md                                      工作区守则副本（复制自 ~/agent-workflow/shared/AGENTS.md，由 .git/info/exclude 忽略）
└── .workflow/                                     过程文档目录（由 .git/info/exclude 忽略）
    ├── <project>-blueprint.md                     静态架构基线与实测取证记录（新项目与大架构重构必建；存量常规迭代按需可选）
    ├── <project>-risk-contract.md                 风险契约与全局台账（裁决维护的唯一活文档：含进度指针、机制观察账、已接受风险与非阻断待办）
    ├── <project>-builder-handoff.md               编写端动态工作树与 /compact 检查点台账（编写维护；裁决只读）
    ├── <project>-progress.md                      面向维护者一屏速览的极简进度总览（编写维护，≤ 40 行，零哈希与会话 ID 噪音；评审与裁决不读）
    ├── rc/                                        二值放行候选三件套（常规 rc1..rc3 与 S3 分阶净空 c1-rc1..c3-rc3）
    │   ├── <project>-v0.1.0-rc1-prompt.md         评审提示词（编写组装；模板见 builder-workflow）
    │   ├── <project>-v0.1.0-rc1-report.md         评审报告（评审唯一允许写入的文件）
    │   └── <project>-v0.1.0-rc1-decision.md       裁决单（裁决写入；模板见 arbiter-workflow）
    └── archive/                                   历史归档目录（仅用于人工迁入旧散落档案等只读备份，日常运行无需自动生成归档文件）
```

两条候选轮次边界约束：

- **`rc<N>` 仅作工作流内部冻结候选标识，不触发 Git 打标签**：迭代与送审期间严禁执行 `git tag v0.1.0-rc1` 等任何 Git 写操作；仅在获得 `PASS` 并完成机械升版后，由维护者在终端亲执打正式版本 Tag（如 `v0.1.0`）。
- **所有评审轮次均为施工冻结后的二值放行验收（详见 [`simplify-and-anti-rot.md`](./simplify-and-anti-rot.md)）**：
  - 常规功能版本与 `S1 / S2` 日常轻量精简统一命名为 `<project>-<version>-rc<1..3>-{prompt,report,decision}.md`；
  - `S3` 重度项目的三阶串行深度净空（`C1 → C2 → C3`）由编写按阶施工后直接送审，每阶放行命名为 `<project>-<version>-c<1|2|3>-rc<1..3>-{prompt,report,decision}.md`（不设无放行结论的前置盘点评审轮次；每阶必须拿到裁决 `PASS` 冻结新基线后才准启动下一阶）。

---

## 2. 编写端顶层文档标准骨架与 `/compact` 存档规程

> `<project>-risk-contract.md` 骨架见 `~/agent-workflow/arbiter/skills/arbiter-workflow/references/risk-contract-template.md`，裁决单骨架见同目录 `decision-template.md`（以上两份仅由裁决会话按需读取，启用独立裁决时编写会话无需读取）；评审提示词骨架见 `~/agent-workflow/builder/skills/builder-workflow/references/prompt-templates.md`。跨角色交接按宿主环境自适应：Kettu 环境读 [`kettu-dispatch.md`](./kettu-dispatch.md)，通用 CLI 环境读 [`handoff-templates.md`](./handoff-templates.md)。

### 2.1 `<project>-blueprint.md`（立项架构与实测取证基线 · 定稿后保持稳定）

```markdown
# <project> 架构设计与实测取证基线

- 状态：讨论收敛中 / 已定稿（<date>）
- 仓库：`<abs-repo-path>`

## 1. 项目定位、已拍板核心决策与明确不做清单
- 技术栈与核心边界：<简述正交职责>
- 明确不做清单（供风险契约直接吸纳进范围外）：<逐条列出讨论中否决的臃肿特性或侵入式方案>

## 2. 已实测核验的底层环境与协议事实
- <精确文件锚点、哈希、接口行为怪癖、计算公式；声明后续会话无需重复探测>

## 3. 目录模块规划与配置/接口契约
- <模块职责边界、配置文件字段或 CLI 参数规范>

## 4. 安全、权限与运维边界
- <文件权限、原子持久化原语、宿主机沙盒隔离与维护者亲执边界>

## 5. 分阶段实施与验证步骤（“讨论收敛中”状态时改为“待继续确认的分歧点”）
- <按顺序列出最小可验证实施步骤>
```

### 2.2 `<project>-builder-handoff.md`（编写端动态交接台账 · 控制在 80–150 行内）

```markdown
# <project> 编写端动态交接台账

- 更新时间：<date>
- 基线状态与轨道：`<S1 全新立项 / S2 健康存量（常规迭代） / S3 重度治理（C1→C2→C3，当前 C1）>`
- 当前阶段：`<version> 实现中 / <version>-<rc> 待审 / <version>-<rc> 修复中 / <version> 待发布>`

## 1. 工作树与度量状态
- `HEAD`：`<short-sha>`；未提交/未跟踪变更清单：`<列表或干净工作树>`
- 最近一次沙盒测试门禁与 `defense-metrics.sh` 摘要：`<关键计数与比值>`

## 2. 固定基线与会话指针
- 架构蓝图：`<abs-blueprint-path 或存量常规接入无蓝图>`；风险契约：`<abs-risk-contract-path>`
- Kettu 协同指针与本对话三方配置（仅 Kettu 环境填写）：所属编写主会话 ID `<main_session_id>`（仅同 ID 恢复时复用下方裁决子会话；新开主对话须重新指定配置并新建专属子会话）；本对话裁决子会话 ID `<arbiter_session_id>`（标题 `arbiter: <project>`）；本对话已确认配置（编写 / 评审 / 裁决各自的 `agent / model / effort [ / mode]`）
- 不可削弱的 `M`/`R` 核心不变量（禁收录 `X` 类）：<精炼要点>

## 3. 本阶段增量实测事实与避坑记录
- <排错新发现的底层事实、已证实走不通的死胡同与已删除冗余测试记录>

## 4. 已完成事项与紧接下一步行动
- 已完成：<简要记录>
- 紧接下一步：<精确到文件、命令或待执行的送审/封包动作>
```

### 2.3 `<project>-progress.md`（纯面向人类阅读的极简进度总览 · 控制在 40 行内）

专供维护者在编辑器或 Kettu 中一屏掌握项目全局进展，**严禁混入 64 位 SHA256 哈希串、Kettu 会话 UUID 或冗长条款复述**（评审与裁决会话不读取本文件）：

```markdown
# <project> 进度总览

- **轨道与当前状态**：`<S1 全新立项 / S2 健康存量 / S3 重度治理（C1→C2→C3）>` · `<如 v0.2.0-rc1 待拍板 / C2 已 PASS 推进 C3 中>`
- **代码与测试演进**：生产 `<基线 → 当前>` 行（`<±差值>`） · 测试 `<基线 → 当前>` 行（比值 `<ratio>`，默认单测 `<耗时>`）
- **当前待拍板 / 下一步**：`<一句话写清当前待维护者确认的事项，或紧接要执行的动作>`

## 阶段与候选轮次记录

| 阶段 / 轮次 | 结论与状态 | 核心变更或验收重点（一句话） | 行数变化（生产/测试） | 关键文档 |
| --- | --- | --- | --- | --- |
| `<如 v0.1.0-rc1 或 C1 (c1-rc1)>` | `<PASS / HOLD / 待审>` | `<直白说明本轮改了什么或拦住了什么>` | `<如 -61 / -54>` | `[报告](./rc/<report>)` · `[裁决单](./rc/<decision>)` |
```

### 2.4 触发刷新与 `/compact` 恢复时机

- **里程碑自动刷新**：编写端在定稿契约、完成实现/修复、冻结送审、收到裁决及发版复盘节点同步刷新 `<project>-builder-handoff.md` 与极简 `<project>-progress.md`；裁决端在定稿契约、确认每份裁决单、完成流程 D 复盘时直接更新 `<project>-risk-contract.md`（头部进度指针与末尾三张台账）。
- **上下文不足随时存档**：维护者在任何时刻提出“上下文不足 / 总结存档 / 准备 `/compact`”时，编写端刷入 `<project>-builder-handoff.md`（立项未写码期刷入 `<project>-blueprint.md`），裁决端将未决脉络刷入 `<project>-risk-contract.md`；在 Kettu 环境中给出单句重连提示（同一主对话凭匹配的 `main_session_id` 直接接回专属裁决子会话，新开主对话则自动隔离新建专属子会话），在通用 CLI 环境中按 [`handoff-templates.md`](./handoff-templates.md) 第 4 节输出恢复代码块。

---

## 3. 新项目落盘与存量工程初始化五步清单（由编写 Agent 直接执行）

当方案讨论成熟进入阶段 A1 准备落盘 `<project>-blueprint.md`、或向已有工程接入本工作流时，按顺序执行并核验以下五步：

1. **确认 Git 仓库已就绪**：检查 `git -C <abs-repo-path> rev-parse --is-inside-work-tree`；若为新建目录，先执行 `mkdir -p <abs-repo-path> && git -C <abs-repo-path> init -b main`。
2. **创建过程目录结构**：
   ```bash
   mkdir -p <abs-repo-path>/.workflow/{rc,archive}
   ```
3. **放置工作区级常驻守则（复制 [`AGENTS.md`](./AGENTS.md)，按仓库现状分流处理）**：
   - **新项目或根目录尚无 `AGENTS.md` 的项目**：Antigravity / Codex CLI / OpenCode 执行 `cp ~/agent-workflow/shared/AGENTS.md <abs-repo-path>/AGENTS.md`；Claude Code 执行 `cp ~/agent-workflow/shared/AGENTS.md <abs-repo-path>/CLAUDE.md`。
   - **已有自有 `<abs-repo-path>/AGENTS.md` 的存量工程（绝不覆盖原文件）**：
     1. 自有项目（允许维护原 `AGENTS.md`）：将 `~/agent-workflow/shared/AGENTS.md` 作为独立章节追加至原文件末尾（无需为该文件写忽略规则）；
     2. 外部仓库且使用 Antigravity：执行 `mkdir -p <abs-repo-path>/.agents/rules && cp ~/agent-workflow/shared/AGENTS.md <abs-repo-path>/.agents/rules/agent-workflow.md`（自动合并加载）；
     3. 外部仓库且使用其他工具：Claude Code 可复制为 `<abs-repo-path>/CLAUDE.md`（若无重名）；只认根 `AGENTS.md` 的工具不改工作区文件，改为在会话首句读取一次 `~/agent-workflow/shared/AGENTS.md`。
4. **写入 `.git/info/exclude` 本地忽略规则**：通过 `EXCLUDE="$(git -C <abs-repo-path> rev-parse --path-format=absolute --git-path info/exclude)"` 定位绝对路径，确保写入 `/.workflow/` 以及步骤 3 中新建的**未跟踪**规则副本路径（如 `/AGENTS.md`、`/CLAUDE.md` 或 `/.agents/rules/agent-workflow.md`）。
5. **硬性完成校验**：
   - 执行 `git -C <abs-repo-path> check-ignore -v .workflow/`（及未跟踪规则副本路径），确认命中 `info/exclude`；
   - 执行 `git -C <abs-repo-path> ls-files -- .workflow`，确认输出为空；
   - 执行 `git -C <abs-repo-path> status --porcelain -uall`，确认输出中不含 `.workflow/` 与未跟踪规则副本。

---

## 4. 安全须知

- **仅写 `.git/info/exclude`，禁改 `.gitignore`**：保持已跟踪文件与仓库冻结指纹零改动。
- **严禁 `git clean -x` / `-X` / `-fdx`**：会删除被忽略的整个 `.workflow/` 与本地规则副本；清理构建产物只删具体目录（如 `target/`）或用语言自带清理命令。
- **备份**：`.workflow/` 不在 Git 历史里，可在每个正式版本发布后归档备份一次：
  ```bash
  tar -czf ~/backups/<project>-workflow-$(date +%Y%m%d).tar.gz -C <abs-repo-path> .workflow
  ```
