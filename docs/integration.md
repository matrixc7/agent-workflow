# 接入说明：在不同 Agent 工具（Harness）中按角色配置与移植 agent-workflow

> 本仓库采用**纯 `SKILL.md` 技能目录复制安装 + 工作区级按需守则**设计，不依赖特定客户端插件或后台安装脚本。本文面向零基础读者完整说明目录作用域、各工具复制安装命令、裸工具冷启动兜底、存量工程移植与旧文档迁入、全部只读脚本参考及特殊环境用法。

## 1. 核心架构：五块目录与精准作用域

仓库固定克隆在 `~/agent-workflow`。各顶层目录的职责与加载作用域如下：

| 仓库顶层目录 | 使用者 | 安装与生效范围 | 核心内容 |
| --- | --- | --- | --- |
| [`builder/`](../builder/skills/builder-workflow/SKILL.md) | **编写 Agent** | `cp -r` 复制进编写工具的 `skills/` 目录（按需读取） | 核心闭环技能 `builder-workflow`（含比例防御纪律、阶段 R 送审打包、两主一辅提示词骨架与分技术栈沙盒门禁）及可选发布插件 `github-release-prep` |
| [`arbiter/`](../arbiter/skills/arbiter-workflow/SKILL.md) | **裁决 Agent** | `cp -r` 复制进裁决工具的 `skills/` 目录（或按路径直读） | 裁决专属技能 `arbiter-workflow`（含 `arbiter-discipline.md` 纪律判例、`risk-contract-template.md` 唯一活契约模板与 `decision-template.md`） |
| [`reviewer/`](../reviewer/reviewer-discipline.md) | **评审 Agent** | **零安装配置**（每个 `rc<N>` 候选轮次新建会话由单行交接指令按路径强制直读） | `reviewer-discipline.md`（100% 面向评审 Agent 的评审执行纪律权威版） |
| [`shared/`](../shared/AGENTS.md) | **三方共用底座** | `AGENTS.md` 仅按需放置到目标业务仓库；其余协议、双模交接层与 4 个只读脚本固定从 `~/agent-workflow/shared/` 按路径调用 | `AGENTS.md`、`realism-and-disposition.md`、`simplify-and-anti-rot.md`（双轨精简与 `C1..C3` 净空协议）、`kettu-dispatch.md`、`handoff-templates.md`、`workflow-directory.md` 及 `scripts/` 下 4 个只读脚本 |
| [`docs/`](./walkthrough.md) | **人类维护者** | 人工离线查阅，运行期任何 Agent 都不加载 | `kettu.md`、`maintainer-one-pager.md`、`walkthrough.md`、本文、`beyond-code.md` |

---

## 2. 按宿主工具（Harness）配置、裸工具兜底与存量工程移植

### 2.1 机器级配置：复制安装按需技能（`skills/`）与裸工具兜底

#### 在 Antigravity 中安装技能

```bash
mkdir -p ~/.gemini/config/skills
# 复制编写端核心闭环技能与可选 GitHub 发布插件：
cp -r ~/agent-workflow/builder/skills/* ~/.gemini/config/skills/
# 若你也打算在 Antigravity 内新开窗口担任裁决 Agent，一并复制裁决技能：
cp -r ~/agent-workflow/arbiter/skills/* ~/.gemini/config/skills/
```

- *可选方式*：也可在 `~/.gemini/config/skills.json` 中声明 `entries` 指向 `~/agent-workflow/builder/skills` 与 `~/agent-workflow/arbiter/skills`。

#### 在 Claude Code 中安装技能

```bash
mkdir -p ~/.claude/skills
# 当 Claude Code 担任裁决 Agent 时（仅复制 1 个裁决技能）：
cp -r ~/agent-workflow/arbiter/skills/arbiter-workflow ~/.claude/skills/

# 若改用 Claude Code 担任编写 Agent，则复制编写端技能：
# cp -r ~/agent-workflow/builder/skills/* ~/.claude/skills/
```

#### 在 Codex CLI / OpenCode 中安装技能

- **担任评审 Agent 时**：**保持零安装配置**，不复制任何本仓库技能或规则，每个 `rc<N>` 候选轮次新建干净会话（工作区设为主目录 `~` 等可同时访问受审仓库与 `~/agent-workflow` 的上层目录），直接粘贴单行交接指令即可。
- **担任编写或裁决 Agent 时**：按角色将 `builder/skills/*` 或 `arbiter/skills/arbiter-workflow` 用 `cp -r` 复制至 `~/.codex/skills/`（或对应工具的 `skills/` 目录）。

#### 在不支持本地技能目录的裸工具中冷启动（兜底方式）

若某款工具不支持本地 `skills/` 目录，也未读取工作区 `AGENTS.md`，无需任何预配置，在新建会话首句直接发送以下冷启动指令（将路径替换为真实绝对路径）：

- **编写会话裸工具冷启动**：
  ```text
  你是 <project> 的编写 Agent，请依次读取并遵守：
  1. 工作区守则：/home/<user>/agent-workflow/shared/AGENTS.md
  2. 编写工作流与纪律：/home/<user>/agent-workflow/builder/skills/builder-workflow/SKILL.md 及同目录 references/builder-discipline.md
  3. 架构蓝图与编写台账（如已存在）：<abs-repo-path>/.workflow/<project>-blueprint.md、<abs-repo-path>/.workflow/<project>-builder-handoff.md
  4. 项目风险契约（如已定稿）：<abs-repo-path>/.workflow/<project>-risk-contract.md
  请先用三句话复述当前项目状态与紧接下一步。
  ```
- **裁决会话裸工具冷启动**：
  ```text
  你是 <project> 的裁决 Agent（业务仓库 <abs-repo-path> 源码绝对只读），请依次读取并遵守：
  1. 裁决工作流与纪律：/home/<user>/agent-workflow/arbiter/skills/arbiter-workflow/SKILL.md 及同目录 references/arbiter-discipline.md
  2. 分级矩阵：/home/<user>/agent-workflow/shared/realism-and-disposition.md
  3. 项目风险契约（如已存在）：<abs-repo-path>/.workflow/<project>-risk-contract.md
  请先用三句话复述当前候选轮次进度、机制观察账与紧接下一个决策点。
  ```

---

### 2.2 项目级配置：新项目初始化、已有 `AGENTS.md` 并存与旧文档迁入

日常推进时，你只需在阶段 A1 让编写 Agent 按 [`workflow-directory.md`](../shared/workflow-directory.md) 第 3 节五步清单自动完成初始化。以下为三种场景的手动等价操作参考：

#### 场景一：新项目或根目录尚无 `AGENTS.md` 的工程

```bash
cd ~/memo-vault
mkdir -p .workflow/{rc,archive}
cp ~/agent-workflow/shared/AGENTS.md ./AGENTS.md
printf '\n/.workflow/\n/AGENTS.md\n' >> "$(git rev-parse --path-format=absolute --git-path info/exclude)"
git check-ignore -v .workflow/ AGENTS.md
```

- 若编写工具为 **Claude Code**（默认读取工作区根目录 `CLAUDE.md`）：将 `./AGENTS.md` 改为 `./CLAUDE.md`，并在 `info/exclude` 中写入 `/CLAUDE.md`。

#### 场景二：向原本已有 `<abs-repo-path>/AGENTS.md` 的存量工程移植（绝不覆盖原文件）

按项目归属与宿主工具从三种无损并存方式中任选其一：

1. **你自己的存量项目（允许维护原 `AGENTS.md`）**：创建 `.workflow/{rc,archive}` 并将 `/.workflow/` 写入 `.git/info/exclude`，再把 `~/agent-workflow/shared/AGENTS.md` 作为一个独立章节追加到原 `<abs-repo-path>/AGENTS.md` 末尾随仓库维护。
2. **外部开源仓库或不想改动已跟踪的 `AGENTS.md`（使用 Antigravity 时）**：保持原 `AGENTS.md` 一字不动，复制到 `.agents/rules/agent-workflow.md` 并写入本地忽略（Antigravity 会自动合并加载两份规则）：
   ```bash
   cd ~/existing-repo
   mkdir -p .workflow/{rc,archive} .agents/rules
   cp ~/agent-workflow/shared/AGENTS.md .agents/rules/agent-workflow.md
   printf '\n/.workflow/\n/.agents/rules/agent-workflow.md\n' >> "$(git rev-parse --path-format=absolute --git-path info/exclude)"
   ```
3. **外部开源仓库且使用其他工具时**：Claude Code 可直接复制为 `<abs-repo-path>/CLAUDE.md`（若无重名）并写入 `info/exclude`；只认根 `AGENTS.md` 的工具不改动工作区规则文件，改为按上方第 2.1 节裸工具冷启动首句读取一次 `~/agent-workflow/shared/AGENTS.md`。

#### 场景三：已有存量项目首次引入——基线三态初诊（`S2 / S3`）、立风险契约与后续演进（核心规程）

向从未有过 `.workflow/` 的已有存量代码仓首次接入本工作流时，**必须在修改新版本的第一行业务代码之前先初诊确认基线状态并建立全局 `<project>-risk-contract.md`**：

1. **只读采集干净基线并分流 `S2 / S3`**：在干净基线（如上一版 Tag `v1.2.0` 或干净 `HEAD`）先运行 `defense-metrics.sh <abs-repo-path>`、一次默认档测试测耗时并快速抽检主干模块，确认项目属于 **`S2 健康存量`**（主干清晰，定契约后直接开发新功能）还是 **`S3 重度防御化 / 结构腐化存量`**（比值畸高或巨型特判缠绕，须先净空底座再叠新功能）。契约第 5 节预算一律以该存量实测值为棘轮起点（绝不盲套新项目默认数值 `0.8`）。
2. **三项输入合成首份全局（或止血版）风险契约**：完成上方场景二的零侵入目录与忽略初始化后，交由裁决 Agent 同时结合**① 存量仓 `README.md`/构建清单/关键安全入口逆向盘点出的既有公开承诺**、**② 干净基线 `defense-metrics.sh` 实测棘轮起点**、**③ 本版敲定的明确不做边界、历史不修项（及 `S3` 待剥离的既有过度防御设计）**，起草 `<project>-risk-contract.md`（头部标明 `S2` 或 `S3`）并跑通 `lint-handoff.sh`。
3. **定稿后按轨道演进**：
   - **`S2 健康存量`**：定稿契约后开始新版本编码；后续常规小版本直接沿用现有 `已定稿` 契约进入 `rc1` 送审；新增风险面时在改码前做契约增量修订；偶发小冗余走轨道一单轮 `simplify`。
   - **`S3 重度治理存量`**（详见 [`simplify-and-anti-rot.md`](../shared/simplify-and-anti-rot.md)）：定稿止血版契约后暂停新功能，严格串行执行 **`C1`（L1 基线去重）→ `C2`（L2 剥离极端防御与测试）→ `C3`（L3 结构除腐并固化局部 `blueprint.md`）**；**每一阶均须完整跑完“`simplify-l<n>` 单层定靶 → 施工 → `c<n>-rc<1..3>` 独立评审与裁决 `PASS` 冻结基线”后才进入下一阶**，`C3` 获得 `PASS` 后正式转为 `S2` 并收紧棘轮上限。

#### 场景四：早期散落在仓库外部的过程文档（或旧 `rounds/` 目录）迁入规程

若存量项目的早期过程文档散落在仓库之外（如 `~/Downloads/<project>-*.md`），在**两个版本之间**交由编写 Agent 按四步迁入：

1. **只读盘点与映射预览**：扫描旧目录，向你展示“原路径 ➔ `<abs-repo-path>/.workflow/` 目标路径”映射表（保留 `<project>-` 前缀：蓝图、风险契约与编写交接台账三份活跃文件放 `.workflow/` 顶层；历轮 `*-prompt.md` / `*-report.md` / `*-decision.md` 放 `.workflow/rc/`；旧待办、旧任务书、历史台账与其余参考归入 `.workflow/archive/`），获你确认前不写文件。
2. **复制并校验哈希**：确认后先完成 `.workflow/{rc,archive}` 与 `info/exclude` 初始化，再复制文件并逐一核对 SHA-256 一致，默认保留外部原文件不动。
3. **仅更新活跃文档引用**：仅改写 `.workflow/` 顶层活跃文档中的旧路径引用；`rc/` 与 `archive/` 中的历史档案保持原貌（`lint-handoff.sh` 原生向后兼容旧版 `.workflow/rounds/` 与 `-r<N>-` 文件名）。
4. **运行质检确认**：对 `<project>-risk-contract.md` 运行 `lint-handoff.sh contract` 确认 `fail=0`。

---

### 2.3 可选方式：通过第三方技能管理器同步

若使用第三方技能同步工具从 `matrixc7/agent-workflow` 拉取技能，按角色分别选择 `builder/skills/` 与 `arbiter/skills/` 子路径；同时仍在本机保留 `~/agent-workflow` 克隆目录，供运行期按路径调用 `shared/` 与 `reviewer/reviewer-discipline.md`。

---

## 3. 仓库全部只读脚本参考（共 5 个）

本仓库不含任何修改业务代码或宿主配置的黑盒脚本，仅包含 5 个**纯只读确定性度量、静态质检与离线看板生成脚本**：

| 脚本路径 | 调用方 | 用途与调用格式 | 退出码约定 |
| --- | --- | --- | --- |
| [`lint-repo.sh`](../lint-repo.sh) | 仓库维护者 | 本仓库自身修改后体检：检查全部 `.sh` 语法与 `+x` 权限、精确校验 3 个 `SKILL.md` 元数据与 `cp -r` 复制便携性、`~/agent-workflow/...` 路径真实存在性、Markdown 相对断链、`U+FF01` 感叹号与隐私脱敏：<br>`bash ~/agent-workflow/lint-repo.sh` | `0` 通过；`1` 存在失败项 |
| [`shared/scripts/defense-metrics.sh`](../shared/scripts/defense-metrics.sh) | 编写 / 裁决 Agent | 全程 `GIT_OPTIONAL_LOCKS=0` 只读统计生产行数、测试行数、测试/生产比、按编号或候选轮次命名的违规测试数与 Rust `unsafe` 数（支持 Rust、Python、Go、JS/TS，自动跳过 `.workflow`）：<br>`bash ~/agent-workflow/shared/scripts/defense-metrics.sh <abs-repo-path> [<prev-tag>]` | `0` 成功 |
| [`shared/scripts/capture-fingerprint.sh`](../shared/scripts/capture-fingerprint.sh) | 编写 / 裁决 Agent | 全程只读采集紧凑工作树冻结指纹（`HEAD`［兼容 `UNBORN` 空基线］、`git diff` 哈希、`git status` 哈希与未跟踪文件 SHA-256；未跟踪常规文件 `> 15` 个时自动折叠为单行清单聚合哈希，传 `--verbose` 可强制展开明细）、宿主机 `nproc`/`/tmp` 容量，并强制校验 `.workflow/` 与未跟踪规则副本均已被 Git 忽略：<br>`bash ~/agent-workflow/shared/scripts/capture-fingerprint.sh [--verbose] <abs-repo-path>` | `0` 成功；`2` 参数错误或非 Git 仓库；`3` `.workflow/` 或未跟踪规则副本未忽略 |
| [`shared/scripts/lint-handoff.sh`](../shared/scripts/lint-handoff.sh) | 裁决 / 编写 Agent | 按文件名自动对 `<project>-risk-contract.md`（`contract`）、`*-decision.md`（`decision`）、`*-prompt.md`（`rc-review` 首审［含 `c1..3-rc1`］ / `rc-signoff` 复签［含 `c1..3-rc2..3`］ / `simplify` 定靶盘点［含 `simplify-l1..3`］）做防加码全称承诺词、极端矩阵关键词、体积上限、必备条款、未替换占位符与隐私脱敏质检：<br>`bash ~/agent-workflow/shared/scripts/lint-handoff.sh <abs-doc-path> [subtype]` | `0` 通过（含 `WARN` 时须逐条核实依据）；`1` 存在 `FAIL` 必须修改 |
| [`shared/scripts/render-board.sh`](../shared/scripts/render-board.sh) | 编写 Agent / 维护者 | 全程只读解析 `.workflow/`（含基线状态轨道、`rc1..rc3`、`simplify[-l1..3]` 与 `c1..3-rc` 时间线）及实时 `defense-metrics.sh` 输出，零大模型 HTML 上下文开销地离线生成自适应深浅色的单文件静态进度看板 `<abs-repo-path>/.workflow/<project>-board.html`：<br>`bash ~/agent-workflow/shared/scripts/render-board.sh <abs-repo-path> [<project>]` | `0` 成功；`2` 参数缺失或尚未初始化 `.workflow/` |

---

## 4. 特殊环境用法与日常维护

### 4.1 无图形界面远程服务器或无 `systemd` 容器环境

- 将本仓库克隆至服务器或容器内的 `~/agent-workflow`，按第 2.1 / 2.2 节用 `cp -r` 复制纯技能与工作区 `AGENTS.md`。
- 若容器内 `/tmp` 容量有限，评审沙盒按 [`sandbox-and-gates.md`](../builder/skills/builder-workflow/references/sandbox-and-gates.md) 在各构建阶段之间及时清理临时缓存目录。
- 若容器内无 `dbus-daemon` 或图形钥匙串服务，涉及桌面总线的重型测试标记默认跳过，或在评审报告中如实记为“环境缺失未验证”。

### 4.2 评审工具强制只读挂载沙盒

- 当沙盒化评审工具将受审仓库挂为只读、无法写入 `.workflow/rc/` 时，评审 Agent 会按提示词兜底规则将报告保存至 `/tmp/<project>-<version>-rc<N>-report.md`，并在收工回复末尾先附一行 `cp /tmp/<project>-<version>-rc<N>-report.md <abs-repo-path>/.workflow/rc/` 拷回命令，再附转交裁决指令。

### 4.3 日常更新、多机同步与卸载

- **日常更新**：在 `~/agent-workflow` 下执行 `git pull` 后，重跑一次第 2.1 节的 `cp -r` 命令（及项目内未跟踪 `AGENTS.md` 副本的 `cp`）即可覆盖更新。
- **单项目过程目录多机同步**：在新机器的业务仓库按第 2.2 节配好本地忽略规则与 `AGENTS.md` 后，将原机器的 `<abs-repo-path>/.workflow/` 归档包解压过去，即可凭 `<project>-builder-handoff.md` 与 `<project>-risk-contract.md` 无缝接续。
- **卸载**：删除 `~/.gemini/config/skills/`（或 `~/.claude/skills/`、`~/.codex/skills/`）下的三个技能目录（`builder-workflow`、`github-release-prep`、`arbiter-workflow`），并移除业务仓库内的本地规则副本与 `info/exclude` 对应行即可。

---

## 5. 常见问题排查

| 现象 | 原因与处理步骤 |
| --- | --- |
| 从早期四技能或插件版本升级后看到旧技能残留 | 删除旧技能与旧插件目录：`rm -rf ~/.gemini/config/skills/{builder-defense,review-handoff,independent-audit-dispatch} ~/.gemini/config/plugins/agent-workflow`（Claude Code / Codex 对应替换技能目录前缀），再按第 2.1 节执行 `cp -r` |
| `capture-fingerprint.sh` 报错 `untracked workflow rule copy ... is not ignored` | 复制了 `<abs-repo-path>/AGENTS.md` 或 `CLAUDE.md` 但漏写进 `.git/info/exclude`；按报错给出的绝对路径追加一行 `/AGENTS.md` 即可 |
| 裁决单第 5 节被 `lint-handoff.sh` 报 `WARN` 含全称承诺词 | 将“全程无盲区 / 任意时刻”改写为具体的“原始触发场景复现 + 一条正常对照”，从源头消除下游提示词质检冲突 |
