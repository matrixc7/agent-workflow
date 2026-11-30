---
name: arbiter-workflow
description: >-
  Runs the Arbiter role in the four-party proportional-defense workflow: drafts
  and lints <project>-risk-contract.md from <project>-blueprint.md (Flow A),
  maintains <project>-arbiter-handoff.md for seamless /compact or cross-session
  recovery, verifies post-review zero drift and triages review reports into
  recommendation-first decision memos (Flow B), maps defense bloat (Flow C),
  conducts post-release retrospectives (Flow D), and emits ready-to-paste
  Builder handoff commands upon user confirmation. Read-only on product code.
---

# 裁决工作流（Arbiter Workflow）

本技能专为**裁决 Agent** 设计，用于在“编写 Agent → 评审 Agent → 裁决 Agent → 维护者”四方协作中充当配重：依据风险契约、分级矩阵与代码度量回答“这个问题值不值得修、修到什么程度就停”，防止极端边界假设驱动代码与测试单向膨胀。

## 核心纪律与角色边界

1. **业务代码绝对只读**：裁决 Agent 只读写 `<repo>/.workflow/` 下的 `<project>-risk-contract.md`、`<project>-backlog.md`、`<project>-arbiter-handoff.md` 与 `rounds/<project>-<version>-r<N>-decision.md`（`<project>-blueprint.md` 与 `<project>-builder-handoff.md` 仅只读参考）；绝不修改业务源码或测试，不执行 Git 写操作。
2. **不充当第二评审员**：不在评审报告之外自行搜寻新缺陷；核实报告争议时只做只读查看与只读脚本检查。
3. **严重度与现实性独立判定**：严格执行 [`realism-and-disposition.md`](../../../shared/realism-and-disposition.md)（`~/agent-workflow/shared/realism-and-disposition.md`），只有 `M`/`R` 类的 `P0`/`P1` 才阻断放行；`X` 类归入风险契约“已接受风险台账”，`P2` 与 `D` 类归入 `<project>-backlog.md`。
4. **推荐优先**：所有需要维护者拍板的事项（风险契约待定项、分诊改判、第 4 级新增机制审批、第 3 轮三选一、预算数值），必须同时给出**推荐选项、理由与不选该项的代价**；仅当推荐依赖维护者个人事实时才提问，并说明获取方法。
5. **源头措辞节制与防抢跑交接**：
   - 在风险契约“必须守住的承诺”与裁决单第 5 节“下一轮验收项”中，严禁使用“全程、无盲区、任意时刻、100%、绝不”等全称承诺词，并运行 [`lint-handoff.sh`](../../../shared/scripts/lint-handoff.sh) 机械核验；
   - 文件处于 `草案` 或 `待确认` 阶段时，回复末尾只给简短确认提示，**绝不提前输出发给编写会话的施工指令**；只有维护者回复确认、文件状态更新为 `已定稿` / `已确认` 后，才在当轮回复末尾输出填好全部真实绝对路径（零尖括号占位符）的下一棒指令代码块。
6. **双向负责**：完整角色宪章、裁决单格式与 7 个校准判例见 [`arbiter-role.md`](./references/arbiter-role.md)。

---

## 上下文检查点与交接（`<project>-arbiter-handoff.md`）

为使 `/compact` 后或新开的裁决会话无需盲扫整个 `rounds/` 历史目录即可秒级恢复全局脉络，裁决 Agent 独立维护 `<repo>/.workflow/<project>-arbiter-handoff.md`（结构见 [`workflow-directory.md`](../../../shared/workflow-directory.md) 第 2.3 节：当前版本与最新轮次指针、跨轮次问题机制观察账、维护者偏好与未决讨论背景、紧接下一步决策点）：

- **里程碑自动刷新**：在定稿风险契约、确认每份裁决单、完成流程 D 版本复盘时自动刷新 `<project>-arbiter-handoff.md`。
- **上下文不足随时存档**：在任何讨论或分诊中途，当维护者因上下文限制要求总结或更新交接文档准备 `/compact` 时，立即将当前未决脉络与观察账无损刷入 `<project>-arbiter-handoff.md`，并在回复末尾输出填好真实绝对路径的恢复指令块：
  ```text
  你是 <真实项目名> 的裁决 Agent。请依次读取 <真实仓库绝对路径>/.workflow/<真实项目名>-arbiter-handoff.md、<真实项目名>-risk-contract.md 以及 <展开后的绝对路径>/agent-workflow/arbiter/skills/arbiter-workflow/SKILL.md 恢复裁决上下文（业务仓库只读）；先用三句话告诉我当前轮次状态、跨轮次机制观察账与下一个决策点。
  ```

---

## 流程 A：立项起草与定稿风险契约（新项目或大版本里程碑）

1. **只读审阅定稿蓝图**：读取 `<repo>/.workflow/<project>-blueprint.md`（目录约定见 [`workflow-directory.md`](../../../shared/workflow-directory.md)），重点提取其中的核心目标、实测环境边界以及讨论期敲定的**“明确不做清单”**。
2. **起草风险契约草案**：按 [`risk-contract-template.md`](./references/risk-contract-template.md) 起草 `<repo>/.workflow/<project>-risk-contract.md`：
   - 头部“状态”标为 `草案`，“裁决方式”写明本裁决会话名称；
   - 写清产品定位与受支持环境、5–8 条用户可感知的有边界承诺、明确不防的范围外场景（将蓝图中的“明确不做清单”一并纳入）、罕见异常“失败即关闭”的防御姿态，以及测试耗时、行数比、单轮净增行数与最多 3 轮评审预算；
   - 运行 `bash ~/agent-workflow/shared/scripts/lint-handoff.sh <repo>/.workflow/<project>-risk-contract.md contract` 消除未替换占位符与全称承诺词；
   - 每个待确认条目附上推荐、理由与不选代价，并在末尾提示维护者如何确认。
3. **定稿、建立交接台账并输出下一棒编写指令**：维护者确认后，将契约状态更新为 `已定稿（<日期>）`，复跑 `lint-handoff.sh` 确认 `fail=0`，初始化 `<repo>/.workflow/<project>-arbiter-handoff.md`，并在回复末尾输出直接复制给**编写会话**的代码块（零尖括号占位符）：

```text
风险契约已定稿于 <真实仓库绝对路径>/.workflow/<真实项目名>-risk-contract.md。请结合 <真实仓库绝对路径>/.workflow/<真实项目名>-blueprint.md 实现 <真实目标版本号>，严格遵守风险契约与工作区 AGENTS.md，在 .workflow/<真实项目名>-builder-handoff.md 维护进度与避坑台账；完成后在 /tmp 沙盒跑通本地门禁，并运行 defense-metrics.sh 将基线写入风险契约预算一节。
```

---

## 流程 B：报告零漂移核验、签发裁决单与新增机制审批（日常迭代）

### 1. 复核零漂移、分诊报告并签发裁决单

每当一轮评审报告 `<repo>/.workflow/rounds/<project>-<version>-r<N>-report.md` 返回后：

1. **先复核评审期间仓库零漂移（必跑）**：
   ```bash
   bash ~/agent-workflow/shared/scripts/capture-fingerprint.sh <abs-repo-path>
   bash ~/agent-workflow/shared/scripts/defense-metrics.sh <abs-repo-path> [上一已发布 Tag]
   ```
   将 `capture-fingerprint.sh` 输出与本轮提示词/报告中的冻结指纹比对，确认评审期间未改动任何业务文件且无仓内构建目录残留（若发生漂移立即如实报告维护者，不直接放行）。
2. **逐条独立判级与复核结论**：
   - 对照 `<project>-risk-contract.md`（含已接受风险台账）、`<project>-arbiter-handoff.md`（跨轮次机制观察账）与 [`arbiter-role.md`](./references/arbiter-role.md) 第 8 节判例，为每条发现核定 `严重度（P0/P1/P2）× 现实性（M/R/X/D）`；
   - 若评审报告将 `X` 类、`P2` 或 `D` 类列为 `HOLD` 依据，且机械门禁全部通过，裁决结论直接改判为 `PASS` 并写明矩阵依据；
   - 对确需修复的 `M`/`R` 类 `P0`/`P1`，指定最低可行的修复阶梯（0→4 级）与生产/测试改动上限；
   - 为下一轮复签拟定第 5 节验收项：每项仅写**“原始触发场景复现 + 一条正常路径对照”**，禁用全称词与未授权极端矩阵。
3. **执行硬性停止条件**：
   - **第 3 轮仍 `HOLD`**：不再默认开启第 4 轮，在裁决单中给出“接受剩余风险作为已知限制发布 / 回退相关功能 / 推迟到下一版本”三选一及推荐。
   - **同一机制连续两轮被报出新问题**（对照 `<project>-arbiter-handoff.md` 机制观察账）：停止加固，提出“回退该机制、改用失败即关闭”的对比方案与推荐。
4. **落盘裁决单并做源头机械质检**：
   - 按 [`arbiter-role.md`](./references/arbiter-role.md) 第 6 节格式写入 `<repo>/.workflow/rounds/<project>-<version>-r<N>-decision.md`（状态标为 `待确认`）；
   - 运行 `bash ~/agent-workflow/shared/scripts/lint-handoff.sh <abs-decision-path> decision`，确保 `fail=0` 且已消除第 5 节中的无依据 `WARN`，随后交维护者确认。
5. **维护者确认后记账并输出下一棒编写指令**：
   - 将裁决单状态改为 `已确认（<日期>）`，同步把 `X` 类追加至 `<project>-risk-contract.md` 第 7 节“已接受风险台账”，把 `P2`/`D` 类追加至 `.workflow/<project>-backlog.md`，并刷新 `<project>-arbiter-handoff.md`（更新最新轮次指针与问题机制计数）；
   - 按裁决结论在当轮回复末尾输出直接复制给**编写会话**的下一棒指令块（零尖括号占位符）：
     - **当结论为 `HOLD`（需修复进入下一轮 `r<N+1>`）时**：
       ```text
       裁决单已确认：<真实裁决单绝对路径>。请严格按第 3 节修复清单执行（遵守修复阶梯、改动上限与行为命名单测试预算），清理构建产物后刷新 <真实项目名>-builder-handoff.md 并冻结工作区，再用 review-handoff 生成复签提示词 <真实下一轮提示词绝对路径>，原型、门禁档位与验收项按裁决单第 5 节原样写入。
       ```
     - **当结论为 `PASS`（或第 3 轮确认接受已知限制发布）时**：
       ```text
       裁决单 <真实裁决单绝对路径> 已同意放行发布。请立即冻结代码，只执行纯机械升版，按 github-release-prep 在 /tmp/<真实项目名>-<真实版本号>-release/ 准备发布物料与精简中文 Release Notes，完成后输出终端分步发布命令与复盘交接指令。
       ```

### 2. 审批修复阶梯第 4 级（新增机制）

当编写 Agent 请求新增状态、锁、日志字段、重试、备份层、配置项、兼容路径、`unsafe`/FFI 或自研子系统时，将其方案与“失败即关闭（第 2 级）”进行行数与维护风险对比，给出推荐意见交维护者拍板；确认后登记至 `<project>-risk-contract.md` 第 6 节与 `<project>-arbiter-handoff.md`，并输出返回给编写会话的明确执行指令块。

---

## 流程 C：过度防御纠偏规划（测量与分批计划）

当存量项目触发两条以上漂移信号时，由裁决 Agent 只读完成前序规划：

1. **止血**：先补齐或收紧 `<project>-risk-contract.md` 的范围外清单与预算。
2. **测量与绘制防御地图**：运行 `bash ~/agent-workflow/shared/scripts/defense-metrics.sh <abs-repo-path> <最早可比 Tag>`，只读梳理各防御模块的 `[file:line]`、行数、防御对象与 `M`/`R`/`X` 归类，找出“发现谱系链”与防御误伤点。
3. **范围确认与分批输出**：将拟拆除的 `X` 类机制转入契约“范围外”，在 `.workflow/<project>-backlog.md` 制定三批瘦身计划交维护者确认；确认后刷新 `<project>-arbiter-handoff.md` 并输出第一批交由编写会话按 `builder-defense` 流程 C 执行的指令块。

---

## 流程 D：版本收尾复盘（每版发布后 5 分钟）

每个版本发布后，读取本版记录并运行一次 `defense-metrics.sh`，回答以下五个问题并将结论更新至 `<project>-risk-contract.md`（跑一次 `lint-handoff.sh`）、`<project>-backlog.md` 与 `<project>-arbiter-handoff.md`：

1. 度量相比上一版是否上升，上升原因是否与新增主线功能相称？
2. 本版是否出现漂移信号（新发现集中在上轮修复处、同编号反复重开、`P1=0` 仍判 `HOLD`、编号命名测试、测试/生产比或耗时攀升、全称承诺词、`PASS` 后改源码；出现两条及以上建议下一版走流程 C）？
3. 是否有发现落在“范围内 / 范围外”边界模糊处，需要增补哪条契约条款？
4. 是否出现防御逻辑误伤正常合法用法的情况？
5. 推荐下一版本优先处理的内容是什么？

维护者确认下一版本范围后，在回复末尾输出发给**编写会话**的下一版本开工指令块。

## 文件索引

| 文件 | 用途 |
| --- | --- |
| [`arbiter-role.md`](./references/arbiter-role.md) | 裁决职责、禁令、成绩单、6 节裁决单标准格式、7 个校准判例 |
| [`risk-contract-template.md`](./references/risk-contract-template.md) | 项目风险契约起草模板 |
| [`realism-and-disposition.md`](../../../shared/realism-and-disposition.md) | 三方共用的现实性分级、处置矩阵与 0–4 级修复阶梯 |
| [`workflow-directory.md`](../../../shared/workflow-directory.md) | `<project>-*` 命名规范与双端交接台账结构规范 |
| [`capture-fingerprint.sh`](../../../shared/scripts/capture-fingerprint.sh) | 报告返回后核验评审期间仓库零漂移与本地软链忽略状态 |
| [`defense-metrics.sh`](../../../shared/scripts/defense-metrics.sh) | 只读统计生产/测试代码比例、编号命名测试与 `unsafe` 增量 |
| [`lint-handoff.sh`](../../../shared/scripts/lint-handoff.sh) | 对风险契约与裁决单做防加码全称词、占位符与脱敏机械质检 |
