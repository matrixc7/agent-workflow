# 接入说明：在不同 Agent 工具（Harness）中按角色配置与移植 agent-workflow

> 本仓库采用**纯 `SKILL.md` 技能目录复制安装 + 工作区级按需守则**设计，不依赖任何客户端插件外壳或后台安装脚本：宿主机全局配置保持轻量，日常闲聊与其他无关项目零额外上下文开销；同一客户端内并行打开编写、评审、裁决窗口也互不冲突。本文面向零基础读者完整说明加载机制、各工具复制安装命令、存量工程移植方法、全部内置只读脚本参考及特殊环境用法。

## 1. 核心架构：五块目录与精准作用域

仓库固定克隆在 `~/agent-workflow`。各顶层目录的职责与加载作用域如下：

| 仓库顶层目录 | 使用者 | 安装与生效范围 | 核心内容 |
| --- | --- | --- | --- |
| [`builder/`](../builder/bootstrap.md) | **编写 Agent** | `cp -r` 复制进编写工具的 `skills/` 目录（按需读取） | `builder-defense`、`review-handoff`、`github-release-prep` 三个编写专属技能与兜底恢复卡 |
| [`arbiter/`](../arbiter/bootstrap.md) | **裁决 Agent** | `cp -r` 复制进裁决工具的 `skills/` 目录（或按路径直读） | `arbiter-workflow` 裁决专属技能（含 `arbiter-role.md` 判例集与契约模板）与模型校准卡 |
| [`reviewer/`](../reviewer/bootstrap.md) | **评审 Agent** | **零安装配置**（每轮新建会话由单行交接指令按路径强制直读） | `reviewer-discipline.md`（评审执行纪律权威版）与会话说明 |
| [`shared/`](../shared/AGENTS.md) | **三方共用底座** | `AGENTS.md` 仅按需放置到目标业务仓库；其余字典与 3 个只读脚本固定从 `~/agent-workflow/shared/` 按路径调用 | `AGENTS.md`（工作区角色自适应守则）、`realism-and-disposition.md`、`workflow-directory.md`（含 `<project>-*` 命名与双端交接规程）及 `scripts/` 下 3 个只读裁判脚本 |
| [`docs/`](./walkthrough.md) | **人类维护者** | 人工查阅，运行期任何 Agent 都不加载 | `maintainer-one-pager.md`、`walkthrough.md`、本文、`model-selection.md`、`beyond-code.md` |

两条核心设计收益：

- **日常对话与其他项目零膨胀**：`shared/AGENTS.md` **不写进** `~/.gemini/config/GEMINI.md`、`~/.claude/CLAUDE.md` 或 `~/.codex/AGENTS.md` 等全局常驻文件，而是只在启用本工作流的具体业务仓库内放置。只有在打开该业务工作区时，常驻守则才会生效。
- **同一客户端内多角色零冲突**：`shared/AGENTS.md` 第 1 节内置了会话角色自适应识别规则——即便你在同一个客户端里开窗口 A 做编写、开窗口 B 做审查、开窗口 C 做裁决，审查与裁决窗口也会自动豁免编写侧代码修改条款，且编写与裁决分别维护独立的 `<project>-builder-handoff.md` 与 `<project>-arbiter-handoff.md`，互不覆盖。

---

## 2. 按宿主工具（Harness）配置与存量工程移植指南

### 2.1 机器级配置：复制安装按需技能（`skills/`）

所有主流工具都遵循统一的 `<skill-name>/SKILL.md` 一层目录约定，平时只在后台注册三行英文简介，命中任务时才读取正文。直接使用 `cp -r` 复制即可彻底避免跨盘或特殊沙盒下符号链接失效的问题：

#### 在 Antigravity 中安装技能

```bash
mkdir -p ~/.gemini/config/skills
# 复制编写端三个技能
cp -r ~/agent-workflow/builder/skills/* ~/.gemini/config/skills/
# 若你也打算在 Antigravity 内新开窗口担任裁决 Agent，一并复制裁决技能：
cp -r ~/agent-workflow/arbiter/skills/* ~/.gemini/config/skills/
```

- *可选方式*：在 Antigravity 中也可通过 `~/.gemini/config/skills.json` 声明 `entries` 指向 `~/agent-workflow/builder/skills` 与 `~/agent-workflow/arbiter/skills`。

#### 在 Claude Code 中安装技能

```bash
mkdir -p ~/.claude/skills
# 当 Claude Code 担任裁决 Agent 时（仅复制 1 个裁决技能）：
cp -r ~/agent-workflow/arbiter/skills/arbiter-workflow ~/.claude/skills/

# 若改用 Claude Code 担任编写 Agent，则复制编写端 3 个技能：
# cp -r ~/agent-workflow/builder/skills/* ~/.claude/skills/
```

#### 在 Codex CLI / OpenCode 中安装技能

- **担任评审 Agent 时**：**保持零安装配置**，不复制任何本仓库技能或规则，每轮新建会话直接粘贴单行交接指令即可。
- **担任编写或裁决 Agent 时**：按角色将 `builder/skills/*` 或 `arbiter/skills/arbiter-workflow` 用 `cp -r` 复制至 `~/.codex/skills/`（或对应工具的 `skills/` 目录）。

#### 在不支持本地技能目录的裸工具或网页界面中使用

无需任何预配置，新建会话时复制 [`builder/bootstrap.md`](../builder/bootstrap.md) 或 [`arbiter/bootstrap.md`](../arbiter/bootstrap.md) 第 2 节的兜底开场指令并替换路径即可。

---

### 2.2 项目级配置：新项目初始化与已有 `AGENTS.md` 存量工程移植

每当你在某个具体业务仓库（如 `~/memo-vault`）启用本工作流时，由编写 Agent 按 [`workflow-directory.md`](../shared/workflow-directory.md) 第 3.1 节完成过程目录与工作区守则布置（也可在终端手动执行）：

#### 场景一：新项目或根目录尚无 `AGENTS.md` 的工程

```bash
cd ~/memo-vault
mkdir -p .workflow/{tasks,rounds,archive}
cp ~/agent-workflow/shared/AGENTS.md ./AGENTS.md
printf '\n/.workflow/\n/AGENTS.md\n' >> "$(git rev-parse --git-path info/exclude)"
git check-ignore -v .workflow/ AGENTS.md
```

- 若编写工具为 **Claude Code**（默认在工作区根目录读取 `CLAUDE.md`）：将上方的 `./AGENTS.md` 改为 `./CLAUDE.md`，并在 `info/exclude` 中写入 `/CLAUDE.md`。

#### 场景二：向原本已经有 `<repo>/AGENTS.md` 的存量工程移植（绝不覆盖原文件）

按项目归属与所使用的工具，从以下三种无损并存方式中任选其一：

1. **你自己的存量项目（允许维护原 `AGENTS.md`）**：
   - 创建 `.workflow/{tasks,rounds,archive}` 并将 `/.workflow/` 写入 `.git/info/exclude`；
   - 直接把 `~/agent-workflow/shared/AGENTS.md` 的内容作为一个独立章节追加到该项目原有的 `<repo>/AGENTS.md` 末尾并随仓库维护（两份规则职责正交，合在一处对所有宿主工具天然生效）。
2. **外部开源仓库或不想改动已跟踪的 `AGENTS.md`（使用 Antigravity 时）**：
   - 保持原 `<repo>/AGENTS.md` 一字不动；
   - 复制到 `.agents/rules/` 目录并写入本地忽略，Antigravity 会自动将原 `AGENTS.md` 与该文件合并加载：
     ```bash
     cd ~/existing-repo
     mkdir -p .workflow/{tasks,rounds,archive} .agents/rules
     cp ~/agent-workflow/shared/AGENTS.md .agents/rules/agent-workflow.md
     printf '\n/.workflow/\n/.agents/rules/agent-workflow.md\n' >> "$(git rev-parse --git-path info/exclude)"
     ```
3. **外部开源仓库且使用其他工具时**：
   - **Claude Code**：若原项目无 `CLAUDE.md`，直接复制为 `<repo>/CLAUDE.md` 并写入 `info/exclude`，天然避开文件名冲突；
   - **Codex CLI 等只认根 `AGENTS.md` 的工具**：不改动工作区规则文件，只需建好 `.workflow/` 并在新建编写会话首句要求先读取一次 `~/agent-workflow/shared/AGENTS.md`。

---

### 2.3 可选方式：通过 GitHub 与第三方技能管理器同步

若使用 `magpie`、`npx skills` 或 `gh skill` 等第三方工具从 `matrixc7/agent-workflow` 拉取技能，按目标角色分别选择 `builder/skills/` 与 `arbiter/skills/` 子路径；同时仍在本机保留 `~/agent-workflow` 克隆目录，供运行期调用 `shared/scripts/` 下的只读裁判脚本与 `reviewer/reviewer-discipline.md`。

---

## 3. 仓库全部只读脚本参考（共 4 个）

本仓库不含任何修改业务代码或宿主配置的黑盒脚本，仅包含 4 个**纯只读确定性度量与静态质检脚本**：

| 脚本路径 | 调用方 | 用途与调用格式 | 退出码约定 |
| --- | --- | --- | --- |
| [`lint-repo.sh`](../lint-repo.sh) | 仓库维护者 | 本仓库自身修改后体检：检查全部 `.sh` 语法与 `+x` 权限、`SKILL.md` 元数据与 `cp -r` 复制便携性、`~/agent-workflow/...` 引用路径存在性、Markdown 相对断链、`U+FF01` 感叹号与隐私脱敏：<br>`bash ~/agent-workflow/lint-repo.sh` | `0` 通过；`1` 存在失败项 |
| [`shared/scripts/defense-metrics.sh`](../shared/scripts/defense-metrics.sh) | 编写 / 裁决 Agent | 全程 `GIT_OPTIONAL_LOCKS=0` 只读统计生产行数、测试行数、测试/生产比、按编号命名的违规测试数与 Rust `unsafe` 数（支持 Rust、Python、Go、JS/TS）：<br>`bash ~/agent-workflow/shared/scripts/defense-metrics.sh <abs-repo-path> [baseline-tag]` | `0` 成功 |
| [`shared/scripts/capture-fingerprint.sh`](../shared/scripts/capture-fingerprint.sh) | 编写 / 裁决 Agent | 全程只读采集 `HEAD`、`git diff`、逐文件 SHA-256、宿主机 `nproc`/`/tmp` 容量，并强制校验 `.workflow/` 与未跟踪的工作流规则副本均已被 Git 忽略：<br>`bash ~/agent-workflow/shared/scripts/capture-fingerprint.sh <abs-repo-path> [extra_file ...]` | `0` 成功；`2` 非 Git 仓库；`3` `.workflow/` 或未跟踪规则副本未忽略 |
| [`shared/scripts/lint-handoff.sh`](../shared/scripts/lint-handoff.sh) | 裁决 / 编写 Agent | 按文件名或子类型自动对 `<project>-risk-contract.md`（`contract`）、`<project>-<ver>-r<N>-decision.md`（`decision`）、`<project>-<ver>-r<N>-prompt.md`（五类评审原型）做防加码全称承诺词、极端矩阵关键词、体积上限、必备条款、未替换占位符与隐私脱敏质检：<br>`bash ~/agent-workflow/shared/scripts/lint-handoff.sh <abs-doc-path> [subtype]` | `0` 通过（含 `WARN` 时须逐条核实依据）；`1` 存在 `FAIL` 必须修改 |

---

## 4. 特殊环境用法

### 4.1 无图形界面远程服务器或无 `systemd` 容器环境

- 将本仓库克隆至服务器或容器内的 `~/agent-workflow`，按第 2.1 / 2.2 节用 `cp -r` 复制纯技能与工作区 `AGENTS.md`。
- 若容器内 `/tmp` 容量有限，评审沙盒按提示词模板在各编译阶段之间及时清理临时 `target/` 子目录。
- 若容器内无 `dbus-daemon` 或图形钥匙串服务，涉及桌面总线的重型测试标记默认跳过，或在评审报告中如实记为“环境缺失未验证”。

### 4.2 评审工具强制只读挂载

- 当沙盒将受审仓库挂为只读时，评审 Agent 会按提示词兜底规则将报告保存至 `/tmp/<project>-<version>-r<N>-report.md`，并在收工回复末尾先附一行 `cp /tmp/<project>-<version>-r<N>-report.md <repo>/.workflow/rounds/` 命令、再附转交裁决指令。

### 4.3 日常更新、多机同步与卸载

- **日常更新**：在 `~/agent-workflow` 下执行 `git pull` 后，重跑一次第 2.1 节的 `cp -r` 命令（及项目内未跟踪 `AGENTS.md` 副本的 `cp`）即可覆盖更新。
- **单项目过程目录多机同步**：在新机器的业务仓库上按第 2.2 节配好本地忽略规则与 `AGENTS.md` 后，将原机器的 `<repo>/.workflow/` 归档包解压过去即可凭 `<project>-builder-handoff.md` 与 `<project>-arbiter-handoff.md` 无缝接续。
- **卸载**：删除 `~/.gemini/config/skills/`（或 `~/.claude/skills/`、`~/.codex/skills/`）下对应的四个技能目录（`builder-defense`、`review-handoff`、`github-release-prep`、`arbiter-workflow`），并移除业务仓库内的本地规则副本与 `info/exclude` 对应行即可。

---

## 5. 常见问题排查

| 现象 | 原因与处理步骤 |
| --- | --- |
| 从早期插件模式切换后提示重名冲突 | 删除旧插件入口 `rm -rf ~/.gemini/config/plugins/agent-workflow` 及旧过渡目录 `~/.gemini/config/skills/independent-audit-dispatch`，再按第 2.1 节执行 `cp -r`；同时可删去全局 `~/.gemini/config/GEMINI.md` 中旧的第 5 节引用 |
| `capture-fingerprint.sh` 报错 `untracked workflow rule copy ... is not ignored` | 复制了 `<repo>/AGENTS.md` 或 `CLAUDE.md` 但漏写进 `.git/info/exclude`；按报错给出的路径追加一行 `/AGENTS.md` 即可 |
| 裁决单第 5 节被 `lint-handoff.sh` 报 `WARN` 含全称承诺词 | 将“全程无盲区 / 任意时刻”改写为具体的“原始触发场景复现 + 一条正常对照”，从源头消除下游提示词质检冲突 |
