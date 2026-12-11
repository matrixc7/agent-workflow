# 落地操作手册：一个项目从前期探索到版本发布的每一步

> 本手册按通用跨窗口流程拆解四方比例防御的每一步（若你在 **Kettu 桌面端**中使用，同一套技能会自动升级为“单主窗口对话 + 后台自动调度本对话专属评审与裁决 + 40 行内极简 Markdown 进度总览”，零手工复制粘贴，专篇说明与存量项目实操见 [`kettu.md`](./kettu.md)）。示例项目为虚构的 `memo-vault`：一个 Linux 本地 SQLite 加密快照 CLI，密钥存系统钥匙串。
>
> 约定：业务仓库为 `~/memo-vault`；所有过程文档均冠以 `memo-vault-` 前缀（版本号统一带 `v`，候选轮次为 `rc1`～`rc3`）存放在被 `.git/info/exclude` 忽略的 `~/memo-vault/.workflow/` 下。目录规范见 [`workflow-directory.md`](../shared/workflow-directory.md)，跨角色交接短句模板见 [`handoff-templates.md`](../shared/handoff-templates.md)。

---

## 第一部分：机器一次性准备

确认本仓库位于 `~/agent-workflow`，并按 [`integration.md`](./integration.md) 将纯技能目录复制到宿主工具（日常闲聊和其他项目保持零额外上下文）：

```bash
mkdir -p ~/.gemini/config/skills
cp -r ~/agent-workflow/builder/skills/* ~/.gemini/config/skills/
cp -r ~/agent-workflow/arbiter/skills/* ~/.gemini/config/skills/
```

你需要三类会话，开局前先为三方明确选定各自的**宿主工具、模型、思考强度（及选填的工具权限，如 `pi` 等无权限管理档位的宿主可省略）**，建议优先搭配不同模型家族，裁决与评审避免使用同一模型：

| 会话 | 工具与配置（示范） | 生命周期与维护的顶层文档 |
| --- | --- | --- |
| `builder: memo-vault` | Antigravity（如 `gemini-4-neon / xhigh / Full access`） | 长期复用；维护静态蓝图 `memo-vault-blueprint.md`、动态台账 `memo-vault-builder-handoff.md` 与极简进度总览 `memo-vault-progress.md` |
| `arbiter: memo-vault` | Pi 或独立窗口（如 `zai-glm-5-3 / max`） | 本对话周期内复用；仅维护单份活契约 `memo-vault-risk-contract.md`（内含进度、机制观察账、已接受风险与待办） |
| `review: v0.1.0-rc<N> (memo-vault)` | Codex 或另一独立窗口（如 `gpt-6-astra / high / agent`） | **每个 `rc<N>`（或 `S3` 分阶 `c<1..3>-rc<N>`）放行轮次新开**，零配置，只写当轮 `*-report.md` |

---

## 第二部分：立项（多轮探索取证 → 固化蓝图 → 定稿风险契约）

> *存量工程提示*：若向已有存量代码仓首次接入本工作流，在修改第一行业务代码前先跑 `defense-metrics.sh` 与主干抽检初诊分流——**`S2 健康存量`**直接逆向盘点定稿全局风险契约后进功能开发（无需虚造全仓蓝图）；**`S3 重度防御化 / 结构腐化存量`**先定稿止血版契约，按 [`simplify-and-anti-rot.md`](../shared/simplify-and-anti-rot.md) 串行跑通 `C1 → C2 → C3`（每阶均须经评审与裁决拿到 `PASS`）净空底座后再开发新功能（完整步骤见 [`integration.md`](./integration.md) 第 2.2 节场景三或 [`kettu.md`](./kettu.md) 第 3 节）。

### 步骤 1｜阶段 A0：多轮只读取证与方案推敲（不急于建仓写码）

- **在哪里**：新建编写会话（此时不必先建好项目目录）。
- **怎么开场**：给出参考实现、已有环境与初步想法，明确“先做只读核验，确定策略再下手”：
  ```text
  我想给本机 XX 笔记软件做一个本地 SQLite 加密快照工具，密钥走系统钥匙串。我机器上还跑着 YY 同步工具，请先只读核验笔记软件的数据库锁机制与本机钥匙串接口，不要急着写代码，先分析可行路线并给出最简正交方案。
  ```
- **多轮碰撞与做减法**：编写 Agent 只读探测本机环境与协议细节，每轮对分歧点附推荐、理由与代价；你在对话中拍板并砍掉臃肿设计（如否决后台自动监听守护进程，敲定纯显式 CLI 命令）。

### 步骤 2｜阶段 A1：方案拍板后固化 `memo-vault-blueprint.md` 并压缩上下文

- **在哪里**：`builder: memo-vault`
- **发送**：
  ```text
  现在的方案靠谱多了。请按 builder-workflow 阶段 A1 初始化 ~/memo-vault 仓库的 .workflow/ 与本地忽略的工作区 AGENTS.md 守则，把确认的设计决策、明确不做清单与本机实测底层事实沉淀到 ~/memo-vault/.workflow/memo-vault-blueprint.md，并输出恢复指令与裁决会话开局指令。
  ```
- **完成标志**：`~/memo-vault/.workflow/{rc,archive}`、`AGENTS.md` 与 `memo-vault-blueprint.md` 定稿就绪且 `git status` 干净；回复末尾自动给出两段代码块（① 本编写会话 `/compact` 恢复指令；② 新建裁决会话开局指令）。此时可在编写窗口执行 `/compact` 清理探索期上下文。

### 步骤 3｜裁决会话起草 `memo-vault-risk-contract.md`

- **在哪里**：打开 `arbiter: memo-vault` 会话（工作区设为 `~/memo-vault`），粘贴步骤 2 末尾的第二段代码块。
- **完成标志**：`memo-vault-risk-contract.md` 落盘（状态 `草案`），已吸纳蓝图的“明确不做清单”并通过 `lint-handoff.sh` 校验。你只需核对承诺、范围外清单并补充个人环境事实。

### 步骤 4｜确认定稿风险契约

- **在哪里**：`arbiter: memo-vault`
- **发送**：`推荐全部同意，笔记软件版本是 3.2，请定稿契约。`
- **完成标志与接力棒**：契约状态变为 `已定稿`，回复末尾自动输出**发往编写会话的 `v0.1.0` 实现指令块**。

---

## 第三部分：一个版本的完整候选循环（以 `v0.1.0` 的 `rc1` → `rc2` 为例）

### 步骤 5｜编写会话实现首版

- **在哪里**：`builder: memo-vault`，直接粘贴步骤 4 末尾的实现指令块。
- **完成标志**：在 `/tmp` 沙盒跑通本地测试门禁，运行 `defense-metrics.sh` 将度量基线写入风险契约，并生成 `memo-vault-builder-handoff.md`。你在终端试用核心命令符合预期即可。

### 步骤 6｜编写会话生成首轮候选 `rc1` 评审提示词

- **在哪里**：`builder: memo-vault`
- **发送**：`开始按 builder-workflow 阶段 R 生成 v0.1.0-rc1 首轮 rc-review 评审提示词。`
- **完成标志与接力棒**：`.workflow/rc/memo-vault-v0.1.0-rc1-prompt.md` 落盘（嵌入紧凑摘要冻结指纹并通过 `lint-handoff.sh` 质检），回复末尾给出**发往新建评审会话的单行启动指令块**。此后直到裁决确认前不要改动仓库，也不要在 Git 中打 `rc1` 标签。

### 步骤 7｜新建评审会话执行 `rc1` 独立只读评审

- **在哪里**：评审工具中**新建**干净会话（工作区设为主目录 `~`），粘贴步骤 6 末尾的单行启动指令。
- **完成标志与接力棒**：`.workflow/rc/memo-vault-v0.1.0-rc1-report.md` 落盘（给出 `PASS` 或 `HOLD` 二值结论及一行零漂移确认；若沙盒受限写到了 `/tmp/`，先执行回复首行的 `cp` 命令拷回），回复末尾自带**转交裁决会话的分诊指令块**。

### 步骤 8｜裁决会话验零漂移并写 `rc1` 裁决单

- **在哪里**：`arbiter: memo-vault`，粘贴步骤 7 末尾的分诊指令块。
- **完成标志**：运行 `capture-fingerprint.sh` 确认零漂移后，生成 `.workflow/rc/memo-vault-v0.1.0-rc1-decision.md`（状态 `待确认`，通过 `lint-handoff.sh` 质检）。你打开裁决单只看第 1、2、6 节（结论复核、现实性分级与改动上限）。

### 步骤 9｜确认 `rc1` 裁决单

- **在哪里**：`arbiter: memo-vault`
- **发送**：`按推荐确认。`
- **完成标志与接力棒**：裁决单变为 `已确认`，`X` 类风险、`P2` 待办与机制观察账同步记入单份活文档 `memo-vault-risk-contract.md`；回复末尾按结论输出发往编写会话的下一棒指令块（`HOLD` 输出修复并生成 `rc2` 指令；`PASS` 直接输出发版准备指令）。

### 步骤 10–12｜按单修复进入 `rc2` 复签与裁决放行

- **步骤 10（`builder: memo-vault`）**：粘贴修复指令块，完成最小修复、刷新 `memo-vault-builder-handoff.md` 并生成 `v0.1.0-rc2` 的 `rc-signoff` 复签提示词与评审启动指令。
- **步骤 11（新建评审会话）**：粘贴 `rc2` 启动指令完成定点销账复签，拿到转交裁决指令。
- **步骤 12（`arbiter: memo-vault`）**：粘贴转交裁决指令，确认 `PASS` 后拿到发版准备指令块。

### 步骤 13–15｜准备发版、终端亲执与五分钟版本复盘

- **步骤 13（`builder: memo-vault`）**：粘贴发版准备指令块，冻结业务源码、仅做机械升版，在 `/tmp/memo-vault-v0.1.0-release/` 备齐发行包、封包脚本与精简 Release Notes，拿到**终端发布命令块**与**发版后复盘指令块**。
- **步骤 14（终端）**：亲自执行提交推送、等 CI 全绿、封包校验、打正式 `v0.1.0` Tag 发布，并可选备份 `.workflow/`。
- **步骤 15（`arbiter: memo-vault`）**：粘贴复盘指令块完成流程 D 五问复盘并更新 `memo-vault-risk-contract.md`，确认后拿到下一版本 `v0.2.0` 的开工指令块。

---

## 第四部分：长对话中途上下文不足时，如何随时 `/compact`

无论在**编写会话**还是**裁决会话**，上下文偏高时随时发送：

```text
上下文不足，请将当前最新进度、已拍板决策与紧接下一步更新到台账文档，并输出压缩后的恢复指令。
```

- **编写会话**会刷新 `memo-vault-builder-handoff.md`（立项未写码期刷新 `memo-vault-blueprint.md`）；**裁决会话**会更新 `memo-vault-risk-contract.md` 头部的当前进度指针。随后输入 `/compact` 并粘贴生成的恢复代码块即可零损耗续接。

---

## 第五部分：一个版本结束后的业务仓库极简文件树

```text
~/memo-vault/
├── src/ … README.md docs/                           业务代码与公开文档（进入 Git 提交）
├── AGENTS.md                                        工作区守则副本（由 .git/info/exclude 忽略）
└── .workflow/                                       过程文档（顶层 3 份交接真源 + 1 份极简进度总览，由 .git/info/exclude 忽略）
    ├── memo-vault-blueprint.md                      静态架构与实测取证基线（编写整理）
    ├── memo-vault-risk-contract.md                  唯一活风险契约（裁决维护：含进度、观察账、已接受风险与待办）
    ├── memo-vault-builder-handoff.md                编写端动态工作树与 /compact 恢复台账（编写维护）
    ├── memo-vault-progress.md                       面向维护者一屏速览的极简进度总览（≤ 40 行，零哈希与 UUID 噪音）
    ├── rc/
    │   ├── memo-vault-v0.1.0-rc1-prompt.md          首轮候选评审提示词（rc-review）
    │   ├── memo-vault-v0.1.0-rc1-report.md          首轮候选评审报告（HOLD）
    │   ├── memo-vault-v0.1.0-rc1-decision.md        首轮候选裁决单
    │   ├── memo-vault-v0.1.0-rc2-prompt.md          次轮候选复签提示词（rc-signoff）
    │   ├── memo-vault-v0.1.0-rc2-report.md          次轮候选复签报告（PASS）
    │   └── memo-vault-v0.1.0-rc2-decision.md        次轮候选裁决单（同意发布）
    └── archive/                                     历史归档（只读）
```
