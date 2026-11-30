# 落地操作手册：一个项目从前期探索到版本发布的每一步

> 本手册按真实的工程研发节奏拆解四方比例防御流程：先通过多轮只读取证与讨论收敛方案，定稿后再建仓落盘基线、压缩上下文并进入编码与独立评审。示例项目为虚构的 `memo-vault`：一个 Linux 命令行工具，把某桌面笔记软件的本地 SQLite 库做成加密快照，支持 `snapshot` / `list` / `restore` / `stats`，密钥存系统钥匙串。
>
> 约定：业务仓库敲定为 `~/memo-vault`；所有过程文档均冠以 `memo-vault-` 前缀存放在被 `.git/info/exclude` 忽略的 `~/memo-vault/.workflow/` 下，目录、存量工程移植与交接约定见 [`workflow-directory.md`](../shared/workflow-directory.md)。

---

## 第一部分：机器一次性准备

确认本仓库位于 `~/agent-workflow`，并按 [`integration.md`](./integration.md) 将纯技能目录复制到你使用的宿主工具（无需修改全局常驻说明文件，日常闲聊和其他项目保持零额外上下文）：

```bash
mkdir -p ~/.gemini/config/skills
cp -r ~/agent-workflow/builder/skills/* ~/.gemini/config/skills/
cp -r ~/agent-workflow/arbiter/skills/* ~/.gemini/config/skills/
```

你需要三类会话（模型选型见 [`model-selection.md`](./model-selection.md)）：

| 会话 | 工具与模型（示例） | 生命周期与交接文档 |
| --- | --- | --- |
| `memo-vault · 编写` | Antigravity，编写模型（如 Gemini 4 Neon） | 长期复用；维护 `memo-vault-blueprint.md` 与 `memo-vault-builder-handoff.md` |
| `memo-vault · 裁决` | Claude Code 或独立窗口，异构推理模型 | 长期复用；维护 `memo-vault-risk-contract.md` 与 `memo-vault-arbiter-handoff.md` |
| 评审 | Codex CLI 或另一独立窗口（如 GPT 6.2 Sol） | **每轮新开**，零配置，不维护跨轮交接台账 |

---

## 第二部分：立项（多轮探索取证 → 固化蓝图 → 定稿风险契约）

### 步骤 1｜阶段 A0：多轮只读取证与方案推敲（不急于建仓写码）

- **在哪里**：新建编写会话（此时甚至不必先建好项目目录）。
- **怎么开场**：像日常讨论技术方案一样，给出参考实现、已有环境与初步想法，明确“先做资料搜集与只读核验，确定策略再下手”：
  ```text
  我想给本机 XX 笔记软件做一个本地 SQLite 加密快照工具，密钥走系统钥匙串。我机器上还跑着 YY 同步工具，请先只读核验笔记软件的数据库锁机制与本机钥匙串接口，不要急着写代码，先分析可行路线并给出最简正交方案。
  ```
- **多轮碰撞与做减法**：
  - 编写 Agent 只读探测本机环境与协议细节，每轮对分歧点给出推荐选项、理由与代价；
  - 你在对话中拍板关键取舍，并主动砍掉容易导致臃肿的功能（例如否决“后台文件监听自动快照守护进程”，敲定“纯显式 CLI 命令 + 静态配置文件，独立目录存放于 `~/memo-vault`”）。
  - *中途上下文不足时*：若探讨很深、方案还没全定完上下文就快满了，直接发一句 `上下文接近上限，请先把已核验事实、已敲定共识与剩余待讨论点总结落盘，我压缩上下文后继续讨论`，即可 `/compact` 无损续接。

### 步骤 2｜阶段 A1：方案拍板后固化 `memo-vault-blueprint.md` 并压缩上下文

- **在哪里**：`memo-vault · 编写`
- **发送**：
  ```text
  现在的方案靠谱多了。请按 builder-defense 流程 A1 初始化 ~/memo-vault 仓库的 .workflow/ 与本地忽略的工作区 AGENTS.md 守则，把我们讨论确认的设计决策、明确不做清单与本机实测底层事实完整沉淀到 ~/memo-vault/.workflow/memo-vault-blueprint.md，并输出压缩上下文后的恢复指令与裁决会话开局指令。
  ```
- **完成标志**：
  - `~/memo-vault/.workflow/` 与复制过去的 `~/memo-vault/AGENTS.md` 已建好，且 `git status` 完全干净（由 `.git/info/exclude` 本地忽略；若向已有自有 `AGENTS.md` 的存量项目移植，Agent 会按 [`workflow-directory.md`](../shared/workflow-directory.md) 第 3.1 节采用 `.agents/rules/agent-workflow.md` 或追加章节并存）；
  - `~/memo-vault/.workflow/memo-vault-blueprint.md` 定稿落盘（含核心决策与明确不做清单、已实测底层事实、模块与配置规范、分阶段验证步骤）；
  - 回复末尾自动给出两段代码块：**① 本编写会话 `/compact` 后的恢复指令**；**② 新建裁决会话的开局指令**。
- **你在编写窗口顺手清理探索上下文**：在编写会话执行 `/compact`（或新开窗口设工作区为 `~/memo-vault`），备好等待风险契约定稿。

### 步骤 3｜裁决会话起草 `memo-vault-risk-contract.md`

- **在哪里**：打开 `memo-vault · 裁决` 会话（工作区设为 `~/memo-vault`）。
- **操作**：直接粘贴步骤 2 末尾生成的第二段代码块。
- **完成标志**：`~/memo-vault/.workflow/memo-vault-risk-contract.md` 出现（状态为 `草案`），已将蓝图中的“明确不做清单”纳入范围外，并通过 `lint-handoff.sh` 校验。
- **你检查**：核对“必须守住的承诺”“明确不防与不做的场景”与待确认推荐表，补充只有你知道的个人事实（如笔记软件版本）。

### 步骤 4｜确认定稿风险契约

- **在哪里**：`memo-vault · 裁决`
- **发送**：`推荐全部同意，笔记软件版本是 3.2，请定稿契约。`
- **完成标志与接力棒**：
  - 契约状态变为 `已定稿（日期）`，同时生成首份 `memo-vault-arbiter-handoff.md`；
  - 回复末尾自动输出**发往编写会话的 `v0.1.0` 实现指令块**。

---

## 第三部分：一个版本的完整循环（以 v0.1.0 为例）

### 步骤 5｜编写会话实现首版

- **在哪里**：`memo-vault · 编写`
- **操作**：直接粘贴步骤 4 末尾生成的代码块（也可配合 `/boost` 执行构建）。
- **完成标志**：Agent 在 `/tmp` 沙盒跑通本地测试门禁，运行 `defense-metrics.sh` 将度量基线写入契约，并生成 `memo-vault-builder-handoff.md`。
- **你检查**：在终端试用两三个核心命令，符合预期即可。

### 步骤 6｜编写会话生成评审提示词

- **在哪里**：`memo-vault · 编写`
- **发送**：`开始用 review-handoff 生成 v0.1.0 首轮 full-audit 评审提示词。`（后续增量版本用 `incremental-review`）
- **完成标志与接力棒**：
  - `.workflow/rounds/memo-vault-v0.1.0-r1-prompt.md` 落盘，且 `capture-fingerprint.sh` 与 `lint-handoff.sh` 校验 `fail=0`；
  - `memo-vault-builder-handoff.md` 已同步刷新；
  - 回复末尾给出**发往新建评审会话的单行交接指令块**。
- **注意**：从现在起直到裁决确认前，不要再让编写会话改动仓库文件。

### 步骤 7｜评审会话执行独立只读评审

- **在哪里**：评审工具中**新建**干净会话，工作区设为主目录 `~`（以便同时读取 `~/memo-vault` 与 `~/agent-workflow`）。
- **操作**：原样粘贴步骤 6 末尾的单行交接指令。
- **完成标志与接力棒**：
  - `.workflow/rounds/memo-vault-v0.1.0-r1-report.md` 落盘（若沙盒只读写到了 `/tmp/memo-vault-v0.1.0-r1-report.md`，先执行回复里给出的 `cp` 命令拷回 `.workflow/rounds/`）；
  - 回复末尾自带**发往裁决会话的分诊指令块**。

### 步骤 8｜裁决会话验零漂移并写裁决单

- **在哪里**：`memo-vault · 裁决`（**不是**编写会话）
- **操作**：直接粘贴步骤 7 末尾生成的分诊指令块。
- **完成标志**：裁决会话先运行 `capture-fingerprint.sh` 确认评审期间仓库零漂移，随后生成 `.workflow/rounds/memo-vault-v0.1.0-r1-decision.md`（状态 `待确认`，并通过 `lint-handoff.sh` 源头防加码质检）。
- **你检查**（打开裁决单，只看第 1、2、6 节）：核对结论复核、现实性分级（`X` 类不修、`P2` 进待办）与改动行数上限。

### 步骤 9｜确认裁决单

- **在哪里**：`memo-vault · 裁决`
- **发送**：`按推荐确认。`
- **完成标志与接力棒**：
  - 裁决单状态变为 `已确认（日期）`，已接受风险台账、`memo-vault-backlog.md` 与 `memo-vault-arbiter-handoff.md` 同步更新；
  - 回复末尾按裁决结论自动输出**发往编写会话的下一棒指令块**（`HOLD` 则输出按单修复 + 生成 `memo-vault-v0.1.0-r2-prompt.md` 指令；`PASS` 则直接输出步骤 13 发版准备指令）。

### 步骤 10–12｜按单修复、复签与裁决放行

- **步骤 10（`memo-vault · 编写`）**：粘贴步骤 9 生成的修复指令块，修复并刷新 `memo-vault-builder-handoff.md` 后拿到 `r2` 评审交接指令。
- **步骤 11（新建评审会话）**：粘贴 `r2` 交接指令跑复签，完成后拿到转交裁决指令。
- **步骤 12（`memo-vault · 裁决`）**：粘贴转交裁决指令，确认 `PASS` 后拿到步骤 13 发版准备指令块。

### 步骤 13–15｜准备发版、终端亲执与五分钟版本复盘

- **步骤 13（`memo-vault · 编写`）**：粘贴发版准备指令块，在 `/tmp/memo-vault-0.1.0-release/` 备齐静态二进制、一键封包脚本与精简 Release Notes，拿到**终端五步发布命令块**与**发版后裁决复盘指令块**。
- **步骤 14（终端）**：你亲自执行提交推送、等 CI 全绿、封包校验、打 Tag 发布，并归档备份 `.workflow/`。
- **步骤 15（`memo-vault · 裁决`）**：粘贴复盘指令块完成流程 D 五问复盘，确认后拿到下一版本 `v0.2.0` 的开工指令块。

---

## 第四部分：长对话中途上下文不足时，如何随时存档并 `/compact`

无论在**编写会话**还是**裁决会话**中，只要你看到上下文占用偏高（无论是在讨论方案、排错半途还是分析瘦身方案），随时发送一句：

```text
上下文不足，请将当前已核验事实、已拍板决策与紧接下一步更新到交接文档，并输出压缩后的恢复指令。
```

- 在**编写会话**中：Agent 会刷新 `memo-vault-builder-handoff.md`（若还在立项未写码阶段则刷新 `memo-vault-blueprint.md`），并输出包含该文件与契约绝对路径的恢复代码块。
- 在**裁决会话**中：Agent 会刷新 `memo-vault-arbiter-handoff.md`（记录最新轮次指针、问题机制观察账与未决讨论），并输出裁决恢复代码块。
- 你随后直接输入 `/compact`（或新开一个同工作区对话），把刚才生成的恢复代码块原样粘贴进去，即可零损耗继续工作。

---

## 第五部分：一个版本结束后的业务仓库文件树

```text
~/memo-vault/
├── src/ … README.md docs/                           业务代码与公开文档（进入 Git 提交）
├── AGENTS.md                                        工作区守则副本（复制自 ~/agent-workflow/shared/AGENTS.md，由 .git/info/exclude 忽略）
└── .workflow/                                       过程文档（全部带项目名前缀，由 .git/info/exclude 忽略）
    ├── memo-vault-blueprint.md                      架构设计与实测取证基线（编写整理，你确认）
    ├── memo-vault-risk-contract.md                  风险契约（裁决维护，你确认）
    ├── memo-vault-builder-handoff.md                编写端动态交接与 /compact 恢复台账
    ├── memo-vault-arbiter-handoff.md                裁决端动态交接与 /compact 恢复台账
    ├── memo-vault-backlog.md                        非阻断待办与瘦身计划（裁决维护）
    ├── tasks/                                       版本任务书与发布记录（可选）
    ├── rounds/
    │   ├── memo-vault-v0.1.0-r1-prompt.md           首轮评审提示词
    │   ├── memo-vault-v0.1.0-r1-report.md           首轮评审报告
    │   ├── memo-vault-v0.1.0-r1-decision.md         首轮裁决单
    │   ├── memo-vault-v0.1.0-r2-prompt.md           复签提示词
    │   ├── memo-vault-v0.1.0-r2-report.md           复签报告
    │   └── memo-vault-v0.1.0-r2-decision.md         复签裁决单（同意发布）
    └── archive/                                     历史归档（只读）
```
