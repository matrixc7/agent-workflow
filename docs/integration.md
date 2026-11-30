# 接入说明：在不同 Agent 工具（Harness）中按角色配置 agent-workflow

> 本仓库完全采用**纯 `SKILL.md` 技能目录 + 工作区级本地软链守则**设计，不依赖任何 `plugin.json` 插件外壳或后台安装脚本：宿主机全局配置保持轻量，日常闲聊与其他无关项目零额外上下文开销；同一客户端内并行打开编写、评审、裁决窗口也互不冲突。本文面向零基础读者完整说明加载机制、各工具配置命令、全部内置只读脚本参考及特殊环境用法。

## 1. 核心架构：五块目录与精准作用域

仓库固定克隆在 `~/agent-workflow`。各顶层目录的职责与加载作用域如下：

| 仓库顶层目录 | 使用者 | 加载方式与生效范围 | 核心内容 |
| --- | --- | --- | --- |
| [`builder/`](../builder/bootstrap.md) | **编写 Agent** | 软链进编写工具的 `skills/` 目录（按需读取） | `builder-defense`、`review-handoff`、`github-release-prep` 三个编写专属技能与兜底恢复卡 |
| [`arbiter/`](../arbiter/bootstrap.md) | **裁决 Agent** | 软链进裁决工具的 `skills/` 目录（或按路径直读） | `arbiter-workflow` 裁决专属技能（含 `arbiter-role.md` 判例集与契约模板）与模型校准卡 |
| [`reviewer/`](../reviewer/bootstrap.md) | **评审 Agent** | **零挂载配置**（每轮新建会话由单行交接指令按路径强制直读） | `reviewer-discipline.md`（评审执行纪律权威版）与会话说明 |
| [`shared/`](../shared/AGENTS.md) | **三方共用底座** | `AGENTS.md` 仅软链至目标业务仓库根目录并写入 `.git/info/exclude`；其余字典与 3 个只读脚本按路径调用 | `AGENTS.md`（工作区角色自适应守则）、`realism-and-disposition.md`、`workflow-directory.md`（含 `<project>-*` 命名与双端交接规程）及 `scripts/` 下 3 个只读裁判脚本 |
| [`docs/`](./walkthrough.md) | **人类维护者** | 人工查阅，运行期任何 Agent 都不加载 | `maintainer-one-pager.md`、`walkthrough.md`、本文、`model-selection.md`、`beyond-code.md` |

两条核心设计收益：

- **日常对话与其他项目零膨胀**：`shared/AGENTS.md` **不写进** `~/.gemini/config/GEMINI.md`、`~/.claude/CLAUDE.md` 或 `~/.codex/AGENTS.md` 等全局常驻文件，而是只在启用本工作流的具体业务项目根目录建立软链（如 `<repo>/AGENTS.md`）并加入 `<repo>/.git/info/exclude`。只有在打开该业务工作区时，常驻守则才会生效。
- **同一客户端内多角色零冲突**：`shared/AGENTS.md` 第 1 节内置了会话角色自适应识别规则——即便你在同一个 Antigravity 客户端里开窗口 A 做编写、开窗口 B 做审查、开窗口 C 做裁决，审查与裁决窗口也会自动豁免编写侧代码修改条款，且编写与裁决分别维护独立的 `<project>-builder-handoff.md` 与 `<project>-arbiter-handoff.md`，互不覆盖。

---

## 2. 按宿主工具（Harness）配置指南

### 2.1 机器级一次性配置：挂载按需技能（`skills/`）

所有主流工具都遵循完全统一的 `<skill-name>/SKILL.md` 一层目录约定，平时只在后台注册三行英文简介，命中任务时才读取正文：

#### 在 Antigravity 中挂载技能

- **通用软链方式**：
  ```bash
  mkdir -p ~/.gemini/config/skills
  # 挂载编写端三个技能
  ln -sfn ~/agent-workflow/builder/skills/* ~/.gemini/config/skills/
  # 若你也打算在 Antigravity 内新开窗口担任裁决 Agent，一并挂载裁决技能：
  ln -sfn ~/agent-workflow/arbiter/skills/* ~/.gemini/config/skills/
  ```
- **可选方式（使用 `~/.gemini/config/skills.json` 路径注册表，免建软链）**：
  ```json
  {
    "entries": [
      { "path": "~/agent-workflow/builder/skills" },
      { "path": "~/agent-workflow/arbiter/skills" }
    ]
  }
  ```

#### 在 Claude Code 中挂载技能

```bash
mkdir -p ~/.claude/skills
# 当 Claude Code 担任裁决 Agent 时（仅挂 1 个裁决技能）：
ln -sfn ~/agent-workflow/arbiter/skills/arbiter-workflow ~/.claude/skills/arbiter-workflow

# 若改用 Claude Code 担任编写 Agent，则挂载编写端 3 个技能：
# ln -sfn ~/agent-workflow/builder/skills/* ~/.claude/skills/
```

#### 在 Codex CLI / OpenCode 中挂载技能

- **担任评审 Agent 时**：**保持零配置**，不挂载任何本仓库技能或规则，每轮新建会话直接粘贴单行交接指令即可。
- **担任编写或裁决 Agent 时**：按角色将 `builder/skills/*` 或 `arbiter/skills/arbiter-workflow` 软链至 `~/.codex/skills/`（或对应工具的 `skills/` 目录）。

#### 在不支持本地技能目录的裸工具或网页界面中使用

无需任何预配置，新建会话时复制 [`builder/bootstrap.md`](../builder/bootstrap.md) 或 [`arbiter/bootstrap.md`](../arbiter/bootstrap.md) 第 2 节的兜底开场指令并替换路径即可。

---

### 2.2 项目级配置：工作区常驻守则软链与本地忽略

每当你与编写 Agent 多轮讨论敲定方案、准备在某个具体业务仓库（如 `~/memo-vault`）落盘 `<project>-blueprint.md` 时，编写 Agent 会按 [`workflow-directory.md`](../shared/workflow-directory.md) 第 3.1 节自动完成初始化（也可在终端手工执行）：

```bash
cd ~/memo-vault
mkdir -p .workflow/{tasks,rounds,archive}
ln -s ~/agent-workflow/shared/AGENTS.md ./AGENTS.md
printf '\n/.workflow/\n/AGENTS.md\n' >> "$(git rev-parse --git-path info/exclude)"
git check-ignore -v .workflow/ AGENTS.md
```

不同环境的适配细节：

- **使用 Claude Code 作为编写工具时**：Claude Code 在工作区根目录自动读取的文件名为 `CLAUDE.md`，将上方的 `./AGENTS.md` 改为（或额外增加）`./CLAUDE.md`，并把 `/CLAUDE.md` 写入 `info/exclude`。
- **存量项目已提交自有 `AGENTS.md` 时**：保留项目原文件不动；在 Antigravity 下改为软链至 `.agents/rules/agent-workflow.md` 并将 `/.agents/rules/agent-workflow.md` 写入 `info/exclude`，系统会自动合并加载两份规则。

---

### 2.3 可选方式：通过 GitHub 与第三方技能管理器同步

将本仓库推送至 GitHub 后，若使用 `magpie`、`npx skills` 或 `gh skill` 等第三方工具拉取技能，注意按目标角色分别选择 `builder/skills/` 与 `arbiter/skills/` 子路径；同时仍在本机保留 `~/agent-workflow` 克隆目录，以便各会话调用 `shared/scripts/` 下的只读裁判脚本与 `reviewer/reviewer-discipline.md`。

---

## 3. 仓库全部只读脚本参考（共 4 个）

本仓库不含任何修改业务代码或宿主配置的黑盒脚本，仅保留 4 个**纯只读确定性度量与静态质检脚本**：

| 脚本路径 | 调用方 | 用途与调用格式 | 退出码约定 |
| --- | --- | --- | --- |
| [`lint-repo.sh`](../lint-repo.sh) | 维护者 | 本仓库自身提交前体检：检查全部 `.sh` 语法与 `+x` 权限、全部 `SKILL.md` 元数据、无残留 `plugin.json`、Markdown 相对断链、`U+FF01` 感叹号与个人路径/邮箱脱敏：<br>`bash ~/agent-workflow/lint-repo.sh` | `0` 通过；`1` 存在失败项 |
| [`shared/scripts/defense-metrics.sh`](../shared/scripts/defense-metrics.sh) | 编写 / 裁决 Agent | 全程 `GIT_OPTIONAL_LOCKS=0` 只读统计生产行数、测试行数、测试/生产比、按编号命名的违规测试数与 Rust `unsafe` 数（支持 Rust、Python、Go、JS/TS）：<br>`bash ~/agent-workflow/shared/scripts/defense-metrics.sh <abs-repo-path> [baseline-tag]` | `0` 成功 |
| [`shared/scripts/capture-fingerprint.sh`](../shared/scripts/capture-fingerprint.sh) | 编写 / 裁决 Agent | 全程只读采集 `HEAD`、`git diff`、逐文件 SHA-256、宿主机 `nproc`/`/tmp` 容量，并强制校验 `.workflow/` 与本地规则软链（`AGENTS.md`/`CLAUDE.md`）均已被 Git 忽略：<br>`bash ~/agent-workflow/shared/scripts/capture-fingerprint.sh <abs-repo-path> [extra_file ...]` | `0` 成功；`2` 非 Git 仓库；`3` `.workflow/` 或本地规则软链未忽略或已被跟踪 |
| [`shared/scripts/lint-handoff.sh`](../shared/scripts/lint-handoff.sh) | 裁决 / 编写 Agent | 按文件名或子类型自动对 `<project>-risk-contract.md`（`contract`）、`<project>-<ver>-r<N>-decision.md`（`decision`）、`<project>-<ver>-r<N>-prompt.md`（五类评审原型）做防加码全称承诺词、极端矩阵关键词、体积上限、必备条款、未替换占位符与隐私脱敏质检：<br>`bash ~/agent-workflow/shared/scripts/lint-handoff.sh <abs-doc-path> [subtype]` | `0` 通过（含 `WARN` 时须逐条核实依据）；`1` 存在 `FAIL` 必须修改 |

---

## 4. 特殊环境用法

### 4.1 无图形界面远程服务器或无 `systemd` 容器环境

- 将本仓库克隆至服务器或容器内的 `~/agent-workflow`，按第 2.1 / 2.2 节软链纯技能与工作区 `AGENTS.md`。
- 若容器内 `/tmp` 容量有限，评审沙盒按提示词模板在各编译阶段之间及时清理临时 `target/` 子目录。
- 若容器内无 `dbus-daemon` 或图形钥匙串服务，涉及桌面总线的重型测试标记默认跳过，或在评审报告中如实记为“环境缺失未验证”。

### 4.2 评审工具强制只读挂载

- 当沙盒将受审仓库挂为只读时，评审 Agent 会按提示词兜底规则将报告保存至 `/tmp/<project>-<version>-r<N>-report.md`，并在收工回复末尾先附一行 `cp /tmp/<project>-<version>-r<N>-report.md <repo>/.workflow/rounds/` 命令、再附转交裁决指令。

### 4.3 多台机器同步

- **工作流仓库同步**：在 `~/agent-workflow` 下执行 `git pull`，所有软链立即生效。
- **单项目过程目录同步**：在新机器的业务仓库上按第 2.2 节建好本地忽略规则与 `AGENTS.md` 软链后，将原机器的 `<repo>/.workflow/` 归档包解压过去即可凭 `<project>-builder-handoff.md` 与 `<project>-arbiter-handoff.md` 无缝接续。

---

## 5. 卸载与常见问题排查

### 5.1 卸载

- 移除工具技能：删除 `~/.gemini/config/skills/`（或 `~/.claude/skills/`、`~/.codex/skills/`）下指向 `~/agent-workflow` 的软链（或清空 `skills.json` 对应条目）。
- 移除单项目挂载：删除 `<repo>/AGENTS.md` 软链及 `.git/info/exclude` 中的对应行。

### 5.2 常见问题排查

| 现象 | 原因与处理步骤 |
| --- | --- |
| 从早期插件模式切换后提示路径失效或重名冲突 | 删除旧插件软链 `rm -f ~/.gemini/config/plugins/agent-workflow` 及旧占位目录 `~/.gemini/config/skills/independent-audit-dispatch`，再按第 2.1 节软链纯技能；同时可删去全局 `~/.gemini/config/GEMINI.md` 中旧的第 5 节引用 |
| `capture-fingerprint.sh` 报错 `local workflow rule symlink ... is not ignored` | 新建了 `<repo>/AGENTS.md` 或 `CLAUDE.md` 软链但漏写进 `.git/info/exclude`；按报错给出的路径追加一行 `/AGENTS.md` 即可 |
| 裁决单第 5 节被 `lint-handoff.sh` 报 `WARN` 含全称承诺词 | 将“全程无盲区 / 任意时刻”改写为具体的“原始触发场景复现 + 一条正常对照”，从源头消除下游提示词质检冲突 |
