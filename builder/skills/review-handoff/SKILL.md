---
name: review-handoff
description: >-
  Builder-side skill that runs the mechanical side of independent code review
  between separate agent sessions: captures read-only Git/SHA-256 freeze
  fingerprints, assembles a self-contained review prompt
  (<project>-<version>-r<N>-prompt.md) with /tmp sandbox recipes and tiered
  release gates, lints it via lint-handoff.sh against universal-claim and
  adversarial-matrix creep, and outputs a ready-to-paste one-line review
  command. Formerly named independent-audit-dispatch.
---

# 评审交接（Review Handoff · 编写 Agent 专用）

本技能仅由**编写 Agent** 调用，负责“把一份可独立复现的评审包打包交给评审方”这一套机械操作。它不决定“查到什么程度”“问题值不值得修”，这些由裁决端的 [`arbiter-workflow`](../../../arbiter/skills/arbiter-workflow/SKILL.md) 决定；评审 Agent 本身也不安装本技能，只按单行交接指令读取 [`reviewer-discipline.md`](../../../reviewer/reviewer-discipline.md)。

| 角色与技能 | 职责边界 |
| --- | --- |
| 裁决端 `arbiter-workflow` | 风险契约、收回报告验零漂移、分诊与裁决单、下一轮验收项定义、版本复盘、维护 `<project>-arbiter-handoff.md` |
| 编写端 `builder-defense` | 多轮取证定蓝图、按已确认裁决单最小修复、测试预算控制、分批瘦身、维护 `<project>-builder-handoff.md` |
| 编写端 `review-handoff`（本技能） | 送审前冻结指纹采集、评审提示词组装与机械质检、输出下一棒评审交接指令 |
| 编写端 `github-release-prep` | 放行冻结后的发布物料封包、精简中文 Release Notes 与复盘交接指令 |

## 文件与目录约定

- **过程文档目录**：受审仓库内的 `.workflow/`，连同工作区本地规则软链一起由 `.git/info/exclude` 忽略，不影响 `git status` / `git diff` 指纹。命名与交接约定见 [`workflow-directory.md`](../../../shared/workflow-directory.md)（`~/agent-workflow/shared/workflow-directory.md`）。
- **本技能读写的轮次文件位置（统一带 `<project>-` 前缀）**：
  - 提示词：`<repo>/.workflow/rounds/<project>-<version>-r<N>-prompt.md`（本技能写入）
  - 报告：`<repo>/.workflow/rounds/<project>-<version>-r<N>-report.md`（评审方写入）
  - 裁决单：`<repo>/.workflow/rounds/<project>-<version>-r<N>-decision.md`（裁决方写入，本技能只读引用第 5 节验收项）
- **评审纪律权威版**：位于 `~/agent-workflow/reviewer/reviewer-discipline.md`（[`reviewer-discipline.md`](../../../reviewer/reviewer-discipline.md)）。编写 Agent 无需改动它，只需在阶段四交接指令中填入其展开后的真实绝对路径。

## 核心不变量

- **风险契约先行且已定稿**：生成任何评审提示词前，确认 `<repo>/.workflow/<project>-risk-contract.md` 存在且头部状态为 `已定稿`（若为 `草案` 或不存在则停止，请维护者先在裁决会话定稿契约）。
- **验收项不由编写方自定**：风险契约启用裁决 Agent 时，复签提示词的原型、门禁档位与销账验收项一律以状态为 `已确认` 的裁决单第 5 节为准，原样写入，不增不删。未启用裁决 Agent 时，每个销账项只写“原始触发场景复现 + 一条正常对照”。
- **比例原则高于完备性**：禁止自行枚举对抗矩阵（终端尺寸矩阵、FIFO/符号链接/目录替换、持续故障注入、精确交错竞态等），除非风险契约“范围内”清单有对应条目。修复说明只写改了什么，不写覆盖范围承诺。
- **放行规则写入每份提示词**：仅 `M`/`R` 类 `P0`/`P1` 与机械门禁失败可导致 `HOLD`；`P2`、`X`、`D` 不影响结论。
- **零虚构事实**：提示词中的提交哈希、diff 摘要、逐文件 SHA-256、文件计数、路径与行号、测试名、`nproc` 与 `/tmp` 容量，全部来自本轮真实只读命令输出。
- **受审仓库只读，唯一例外是本轮报告路径**：起草、评审与回收期间，任何一方都不得修改仓库已跟踪内容、就地构建或执行 Git 写操作。评审方唯一允许的写入是 `.workflow/rounds/` 下本轮指定的 `<project>-<version>-r<N>-report.md`；无法写入时保存到 `/tmp/<project>-<version>-r<N>-report.md` 并在回复中给出路径，由用户拷回。
- **落盘优先、零口头压缩**：交接前完整的提示词必须已写入磁盘，不得用聊天摘要替代指纹、沙盒脚本、验收项或门禁清单。
- **隐私与文风**：提示词与报告要求中只用 `alice@example.com`、`bob@example.com`、`acc-0001` 等占位符，测试与夹具使用中性命名；中文正文用平稳陈述句，不使用中文全角感叹号（`U+FF01`）。

---

## 阶段一：确定原型、门禁档位与上下文

1. **确定原型**（模板见 [`prompt-templates.md`](./references/prompt-templates.md)）：

| 原型 | 适用 | 结论档 |
| --- | --- | --- |
| `full-audit` | 冷启动或大版本里程碑，每个大版本最多一次；维度只覆盖契约范围内承诺 | `PASS` / `CONDITIONAL PASS` / `FAIL` |
| `incremental-review` | 自上一已发布 Tag 以来的增量首次评审 | `PASS` / `HOLD` |
| `round-signoff` | 上一轮 `HOLD` 后的复签；只核验阻断项销账；未改动代码上只报 `M`/`R` 类 `P0`/`P1` | `PASS` / `HOLD` |
| `targeted-signoff` | 改动 1–2 个文件、收口单一问题的复签 | `PASS` / `HOLD` |
| `simplification-review` | 静态复杂度与删除候选复盘，按 `A`（不改契约的精简）/ `B`（需维护者决定的范围取舍）/ `C`（不可删除的范围内保护）分类；可依据契约“范围外”清单提出删除；不是放行签核 | 无放行结论 |

2. **确定门禁档位**：
   - **轻量门禁**：格式检查、`git diff --check`、stable 默认特性 Lint（如 Clippy `-D warnings`）、stable 默认特性测试（不含 `#[ignore]` 重型测试），以及本轮改动触及的特性档。
   - **完整门禁**：多工具链 × 多特性矩阵、`--include-ignored` 重型测试、依赖许可审计、静态交叉构建与冒烟。每个版本只在预期为最终复签的那一轮跑一次；本轮改动了依赖、构建配置、`unsafe`/FFI 时也要跑。
   - 启用裁决 Agent 时，以裁决单第 5 节写明的档位为准。
3. **只读收集上下文**：受审仓库绝对路径、比较基线（上一已发布 Tag）、工作区状态、已定稿 `<project>-risk-contract.md`、上一轮报告与裁决单（复签时）、项目 SOP（如“PASS 前保持预升版版本号”）。

## 阶段二：采集冻结指纹与度量

1. 运行共享指纹脚本 [`capture-fingerprint.sh`](../../../shared/scripts/capture-fingerprint.sh)：

```bash
bash ~/agent-workflow/shared/scripts/capture-fingerprint.sh <abs-repo-path> [extra_invariant_file ...]
```

   - 全程 `GIT_OPTIONAL_LOCKS=0`，不写仓库。
   - 输出宿主机 `nproc` 与 `/tmp` 容量、构建目录检查、`.workflow/` 与本地规则软链忽略校验、工作区摘要、可直接嵌入提示词的冻结指纹 bash 块。
   - 若 `.workflow/` 或本地规则软链未被 Git 忽略，脚本报错退出；按 [`workflow-directory.md`](../../../shared/workflow-directory.md) 第 3.1 节补齐 `info/exclude` 后重跑。
2. 运行共享度量脚本 [`defense-metrics.sh`](../../../shared/scripts/defense-metrics.sh) 并原样写入提示词：

```bash
bash ~/agent-workflow/shared/scripts/defense-metrics.sh <abs-repo-path> [上一已发布 Tag]
```

3. 通读真实 `git diff HEAD`、未跟踪新文件、上一轮报告与裁决单，确保每条核验项绑定真实文件、符号与行号。
4. 存在未提交或未跟踪改动时，提示词必须写明：沙盒副本用 `cp -a` 拷贝整棵工作树，禁止 `git worktree` 或从 `HEAD` 检出。
5. 复签时列出本轮新改动文件与销账编号，并声明其余候选文件与基线文件的 SHA-256 应与上一轮报告一致。

## 阶段三：组装并落盘提示词

按 [`prompt-templates.md`](./references/prompt-templates.md) 对应原型写入 `<repo>/.workflow/rounds/<project>-<version>-r<N>-prompt.md`，结构为：

1. **顶部使用方式块**：填好真实绝对路径的一行交接指令。
2. **角色、基线与候选范围**：精确 `HEAD`、工作区变更计数、改动摘要（只写改了什么）、SOP 例外与既定产品边界。
3. **风险契约与已接受风险**：`<project>-risk-contract.md` 绝对路径；声明范围外与台账场景只记观察、不得作为 HOLD 依据；度量输出与“比例性一句话判断”的要求。
4. **第一节：只读红线、冻结指纹与沙盒**：
   - 原样嵌入阶段二的冻结指纹块；
   - 声明唯一允许写入的路径是本轮报告文件 `<project>-<version>-r<N>-report.md`，写入失败时改存 `/tmp/<project>-<version>-r<N>-report.md` 并回报路径；
   - 宿主机隔离红线（真实凭据、用户配置、桌面会话总线、用户级服务管理器、生产接口）；
   - 匹配技术栈与真实 `nproc` / `/tmp` 容量的一次性沙盒模板。
5. **第二节：核验任务**：
   - 销账核验：验收项按裁决单第 5 节原样写入（或按“原始场景 + 正常对照”撰写）；
   - 门禁：按档位列命令，不超出档位；
   - 收工：删除沙盒并重核冻结指纹。
6. **第三节：报告契约与收工下一棒指令要求**：
   - 报告绝对路径、放行规则、每条发现分级格式（`P2` 与观察项各最多 5 条）、门禁实录表与前后指纹对照表；
   - **明确要求评审方收工回复附下一棒指令**：若启用了裁决会话，要求评审方在保存报告后，在聊天回复末尾输出一段已填好真实 `<project>-<version>-r<N>-report.md` 与 `<project>-<version>-r<N>-decision.md` 绝对路径的裁决分诊交接指令块。

### 落盘前机械质检并同步交接台账

- 运行 [`lint-handoff.sh`](../../../shared/scripts/lint-handoff.sh)，退出码必须为 `0`；逐条处理 `WARN`：
  ```bash
  bash ~/agent-workflow/shared/scripts/lint-handoff.sh <abs-prompt-path> <archetype>
  ```
- 同步将“已冻结生成 `<project>-<version>-r<N>-prompt.md` 等待评审”的状态写入 `.workflow/<project>-builder-handoff.md`。

## 阶段四：交付交接包（输出下一棒评审指令块）

向维护者回复三项内容：

1. 可点击链接：提示词文件与评审纪律文件。
2. 冻结态简报：`HEAD` 短哈希、变更文件计数（是否含未跟踪文件）、本轮核验焦点、门禁档位、报告路径、`lint-handoff` 结果。
3. **下一棒交接指令代码块**（填好全部真实绝对路径、零尖括号占位符），供维护者直接粘贴到**新建的**评审会话（工作区设为能同时读取受审仓库与 `~/agent-workflow` 的上层目录，如主目录 `~`）：

```text
请严格按照 <真实提示词绝对路径> 对 <真实仓库绝对路径> 执行独立只读评审，并严格遵循 <展开后的真实路径>/agent-workflow/reviewer/reviewer-discipline.md 的评审执行纪律；除本轮报告文件外不得写入仓库，完成后将报告保存至 <真实报告绝对路径>，并在回复末尾给出转交裁决会话的下一步指令。
```

交接后提醒维护者：报告返回并由裁决确认前不要改动仓库。

## 阶段五：未启用裁决会话时的回退接收流程

启用裁决会话的项目，评审报告直接交裁决会话处理（见 [`arbiter-workflow`](../../../arbiter/skills/arbiter-workflow/SKILL.md) 流程 B），不走本阶段。仅当项目风险契约写明未启用裁决会话、维护者将报告直接交回本编写会话时：

1. 先运行 `bash ~/agent-workflow/shared/scripts/capture-fingerprint.sh <abs-repo-path>` 确认评审期间仓库零漂移。
2. 完整读取报告，按 [`builder-discipline.md`](../builder-defense/references/builder-discipline.md) 第 1 节输出分诊表（附推荐、理由与不选代价）等待维护者确认。
3. 确认后按最低修复阶梯修复并进入下一轮，或冻结进入 [`github-release-prep`](../github-release-prep/SKILL.md)。

## 文件索引

| 文件 | 用途 |
| --- | --- |
| [`prompt-templates.md`](./references/prompt-templates.md) | 五类原型模板、沙盒配方、按技术栈裁剪的门禁清单 |
| [`capture-fingerprint.sh`](../../../shared/scripts/capture-fingerprint.sh) | 共享只读冻结指纹采集与 `.workflow/` 及本地规则软链忽略检查 |
| [`lint-handoff.sh`](../../../shared/scripts/lint-handoff.sh) | 共享交接文档防加码与脱敏质检（支持契约、裁决单与提示词） |
| [`reviewer-discipline.md`](../../../reviewer/reviewer-discipline.md) | 外部评审 Agent 读取的评审执行纪律权威版 |
