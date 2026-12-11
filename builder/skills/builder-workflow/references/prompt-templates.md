# 评审提示词原型骨架（两主一辅 · 跨语言通用）

> 本文件隶属于 `builder-workflow` 技能，存放高频使用的二值放行评审提示词骨架：**`rc-review`**（常规 `rc1` 首审与 `S3` 单阶净空 `c<1..3>-rc1` 首审）与 **`rc-signoff`**（常规 `rc2`/`rc3` 复签与 `c<1..3>-rc2..3` 复签）。非放行类的定靶盘点（日常 **`simplify`** 与重度单层专扫 **`simplify-l1 / l2 / l3`**）独立存放于 `~/agent-workflow/shared/simplify-and-anti-rot.md`，日常功能迭代无需加载。`/tmp` 沙盒脚本与分层门禁命令从同目录 [`sandbox-and-gates.md`](./sandbox-and-gates.md) 按目标仓库实际语言选取嵌入。
>
> 落盘前必须将所有尖括号占位符替换为真实只读输出，严禁保留占位符或虚构数据；正文保持平稳客观陈述语气，零中文全角感叹号（`U+FF01`）。

---

## A. `rc-review`（首轮候选评审 `rc1`：全仓基线或增量版本通用）

新项目或大版本里程碑（无 `<prev-tag>`）按契约范围内模块全仓审查；常规增量版本绑定 `<prev-tag>..当前工作树` 审查增量改动模块。

```markdown
# `<project>` `<version>-rc1` 独立只读候选评审提示词

> **使用方式**：新建干净的评审 Agent 会话（工作区设为 `<workspace-dir>`），直接发送：
> `请严格按照 <abs-prompt-path> 对 <abs-repo-path> 执行 <version>-rc1 冻结候选的独立只读评审，并遵循 <abs-workflow-home>/reviewer/reviewer-discipline.md；除本轮报告文件外不得写入仓库，完成后将报告保存至 <abs-report-path>，并在回复末尾按提示词末尾指定格式给出转交下一步的指令。`

---

请你担任**独立工程与安全评审员**，严格遵循评审纪律 `<abs-workflow-home>/reviewer/reviewer-discipline.md`，对 `<abs-repo-path>` 当前冻结候选按风险契约 `<abs-risk-contract-path>` 执行独立只读评审与放行判断。

### 候选范围与风险契约

- 基线与范围：`HEAD = <40-char-sha>`（对比基线：`<prev-tag 或新项目首版全仓>`；如有架构蓝图结合 `<abs-blueprint-path>`）；当前工作区共 `<N>` 项变更。
- 本版核心变更摘要（只写做了什么，不写全称覆盖承诺）：
  1. **<模块一>**（`<files>`）：<关键实现与边界说明>。
  2. **<模块二>**（`<files>`）：<关键实现与边界说明>。
- SOP 与范围边界（如有）：<如版本清单在 PASS 前保持预升版，勿计为缺陷>。
- 风险契约：`<abs-risk-contract-path>`。契约“范围外”与“已接受风险台账”中的场景只记观察，不得作为 HOLD 依据，不要求修复或补测试。
- 防御度量（`defense-metrics.sh` 输出）：<原样粘贴度量输出>。请在报告中用一句话评价代码与测试规模是否和本版功能相称。

## 一、只读红线、紧凑冻结指纹与隔离沙盒

1. **受审仓库绝对只读**：严禁在 `<abs-repo-path>` 修改、新建或删除任何业务文件或既有档案，严禁执行任何 Git 写操作。**仓库内唯一允许写入的位置是本轮报告文件 `<abs-report-path>`**（无法写入时改存 `/tmp/<report-file-name>` 并回报路径）。如存在未提交或未跟踪改动，沙盒副本须用 `cp -a` 完整拷贝整棵工作树（严禁 `git worktree`）。
2. **紧凑冻结指纹（评审开始前与清场后各核验一次）**：
   <原样粘贴 capture-fingerprint.sh 输出的紧凑 bash 指纹块>
3. **宿主机隔离沙盒**（`nproc = <nproc>`，`/tmp` 状态 `<tmp-info>`，严禁触碰宿主机真实凭据、配置或会话总线）：
   <从 sandbox-and-gates.md 粘贴匹配项目技术栈的沙盒脚本块>
4. **实证与脱敏**：区分本轮实测与源码确认；报告与夹具严禁出现真实个人邮箱、宿主机个人路径或中文全角感叹号（`U+FF01`），统一使用 `alice@example.com`、`acc-0001` 等占位符。

## 二、核验任务与门禁（档位：`<轻量 / 完整>`）

1. **范围内专项核验**（仅覆盖风险契约范围内承诺；每项执行源码复核 + 主路径与一条契约内代表性失败路径实测）：
   - <按本版核心模块列出 2–5 个具体核验项，绑定真实文件与符号>。
2. **机械门禁**：
   <从 sandbox-and-gates.md 选取匹配项目技术栈与本轮档位的门禁清单>
3. **收工清场**：彻底删除 `/tmp/<project>.*` 临时沙盒，在原仓重核第一节紧凑冻结指纹确认零漂移。

## 三、交付报告与收工交接输出

将报告保存至 `<abs-report-path>`，包含：

1. **二值放行结论**：`PASS` 或 `HOLD`。仅 M/R 类 `P0`/`P1` 与机械门禁失败可导致 `HOLD`；`P2` 不阻断放行；`X`/`D` 不阻断放行（现实性 M/R/X/D 定义见 `<abs-workflow-home>/shared/realism-and-disposition.md`）。每条发现标明严重度、现实性、触发条件、`[file:line]` 与最小修法；`P2` 与观察项各最多 5 条。
2. **专项核验与门禁实录简表**（命令、退出码、关键计数与未验证边界声明），以及**一行评审前后冻结指纹零漂移确认**。
3. **回合收工输出**（编写落盘提示词时按当前宿主环境**二选一保留**，删去另一分支）：
   - 【Kettu 只读子会话保留】严禁再调用 `start_session`；直接给出报告实际落盘路径（`<abs-report-path>` 或 `/tmp/<report-file-name>`）、`PASS / HOLD` 结论与计数摘要结束回合，主会话会自动回收并转交裁决。
   - 【独立 CLI 窗口保留】在聊天回复末尾附上转交代码块（报告暂存 `/tmp/` 时先附一行 `cp` 命令）：
     `<project> <version>-rc1 评审报告已落盘于 <abs-report-path>（提示词 <abs-prompt-path>，风险契约 <abs-risk-contract-path>）。请先运行 capture-fingerprint.sh <abs-repo-path> 与 defense-metrics.sh <abs-repo-path> <prev-tag> 复核评审期间零漂移，随后按 arbiter-workflow 流程 B 分诊并生成裁决单 <abs-decision-path>（状态标“待确认”，经 lint-handoff.sh 校验通过后请我确认）。`
```

---

## B. `rc-signoff`（候选复签评审 `rc2` / `rc3`：常规复签与单问题定向复签通用）

适用于上一轮 `HOLD` 后的定点修复复签。若仅改 1–2 个文件收口单一窄问题，可在门禁小节声明源码未动模块免重跑（定向轻量门禁）。

```markdown
# `<project>` `<version>-<rc>` 独立只读复签提示词

> **使用方式**：新建干净的评审 Agent 会话（工作区设为 `<workspace-dir>`），直接发送：
> `请严格按照 <abs-prompt-path> 对 <abs-repo-path> 执行 <version>-<rc> 冻结候选的独立只读评审，并遵循 <abs-workflow-home>/reviewer/reviewer-discipline.md；除本轮报告文件外不得写入仓库，完成后将报告保存至 <abs-report-path>，并在回复末尾按提示词末尾指定格式给出转交下一步的指令。`

---

请你担任**独立发版签核评审员**，承接上一轮报告 `<prior-report-path>` 与已确认裁决单，遵循评审纪律 `<abs-workflow-home>/reviewer/reviewer-discipline.md` 与风险契约 `<abs-risk-contract-path>`，对 `<abs-repo-path>` 执行定点销账复签。

### 本轮定点修订与风险契约

- 基线与改动范围：`HEAD = <40-char-sha>`；自上一轮候选起本轮仅修改 `<rc-changed-files>`：
  1. **`<Finding-ID>`**（`<files>`，`<symbols/lines>`）：<只描述改了什么与闭合的原始触发场景，禁写全称覆盖承诺>。
- 风险契约：`<abs-risk-contract-path>`。契约“范围外”与“已接受风险台账”中的场景只记观察，不得作为 HOLD 依据；**本轮未改动代码上的新发现仅在属于 M/R 类 P0/P1 时报告**。
- 防御度量（`defense-metrics.sh` 输出，对比 `<prev-tag>`）：<原样粘贴度量输出>。请用一句话判断本轮改动量是否与所修问题相称。

## 一、只读红线、紧凑冻结指纹与隔离沙盒

1. **受审仓库绝对只读**：仓库内唯一允许写入的位置是本轮报告文件 `<abs-report-path>`（无法写入时改存 `/tmp/<report-file-name>` 并回报路径）；严禁修改其他文件或执行 Git 写操作。存在未提交/未跟踪改动时沙盒须用 `cp -a` 完整拷贝工作树。
2. **紧凑冻结指纹（评审前后各核验一次）**：
   <原样粘贴 capture-fingerprint.sh 输出的紧凑 bash 指纹块>
3. **宿主机隔离沙盒**（`nproc = <nproc>`，`/tmp` 状态 `<tmp-info>`，严格隔离宿主机真实凭据与总线，零 `U+FF01` 与隐私信息）：
   <从 sandbox-and-gates.md 粘贴匹配项目技术栈的沙盒脚本块>

## 二、阻断项销账核验与门禁（档位：`<轻量 / 完整>`）

1. **阻断项销账复核**（按裁决单第 5 节验收项原样核验，不另建对抗矩阵）：
   - **`<Finding-ID>`**：源码核对 `<文件与行号>`；独立复现原始触发条件 `<一句话条件>` 确认已闭合；运行 `<一条正常路径对照>` 确认行为不变。
2. **门禁复验**（若为单文件定向复签，写明免重跑边界）：
   <从 sandbox-and-gates.md 选取对应档位的门禁命令>
3. **收工清场**：删除 `/tmp/<project>.*` 沙盒并在原仓重核第一节紧凑冻结指纹一致。

## 三、交付报告与收工交接输出

将复签报告保存至 `<abs-report-path>`，包含：

1. **二值放行结论**：`PASS` 或 `HOLD`（仅 M/R 类 `P0`/`P1` 与机械门禁失败可导致 `HOLD`；`P2` 不阻断放行；`X`/`D` 不阻断放行）。
2. **逐项销账实测记录、门禁结果简表，以及一行评审前后冻结指纹零漂移确认**。
3. **回合收工输出**（编写落盘提示词时按当前宿主环境**二选一保留**，删去另一分支）：
   - 【Kettu 只读子会话保留】直接返回报告实际保存路径、`PASS / HOLD` 结论与计数摘要结束回合。
   - 【独立 CLI 窗口保留】在回复末尾输出转交代码块：
     `<project> <version>-<rc> 评审报告已落盘于 <abs-report-path>（提示词 <abs-prompt-path>，风险契约 <abs-risk-contract-path>）。请先运行 capture-fingerprint.sh <abs-repo-path> 与 defense-metrics.sh <abs-repo-path> <prev-tag> 复核评审期间零漂移，随后按 arbiter-workflow 流程 B 分诊并生成裁决单 <abs-decision-path>（状态标“待确认”，经 lint-handoff.sh 校验通过后请我确认）。`
```

---

## C. `simplify` 与 `simplify-l<1|2|3>`（按需延迟加载专篇）

当执行 `S1 / S2` 轨道一轻量保养（`<project>-<version>-simplify-prompt.md`）或 `S3` 轨道二三阶深度净空（单层定靶 `<project>-<version>-simplify-l<1|2|3>-prompt.md` 与单阶放行 `<project>-<version>-c<1|2|3>-rc<1..3>-prompt.md`）时，请直接读取 `~/agent-workflow/shared/simplify-and-anti-rot.md` 第 3、4 节的完整提示词骨架与专项核验要求。
