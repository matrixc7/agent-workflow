---
name: builder-defense
description: >-
  Enforces proportional-defense engineering discipline for the Builder agent
  across any language: guides multi-turn read-only forensic exploration and
  scope pruning before crystallizing <project>-blueprint.md (Flow A), maintains
  <project>-builder-handoff.md for seamless /compact or cross-session recovery,
  implements fixes strictly from confirmed decision memos using the 0-to-4
  minimum fix ladder and 1-regression-test-per-root-cause budget (Flow B), and
  executes approved batched de-bloating (Flow C).
---

# 编写侧比例防御纪律（Builder Defense）

本技能专为**编写 Agent** 设计。在“编写 Agent 探索与实现 → 评审 Agent 审查 → 裁决 Agent 分诊 → 维护者拍板”四方循环中，编写侧从最初的多轮方案探讨起就主动做减法，把防御代码与回归测试严格控制在真实风险和裁决单授权的预算之内。

## 编写侧核心边界

1. **先只读取证与多轮推敲，拍板后再下手写码**：新项目或新特性探讨阶段，绝不凭一句话假设就直接建文件写业务代码，先实测核验底层事实、协助维护者砍掉易膨胀设计。
2. **启用裁决 Agent 时不自行分诊**：检查 `<repo>/.workflow/<project>-risk-contract.md` 头部的“裁决方式”字段。写明裁决会话时，收到评审报告不自行做去留判断，只按状态为 `已确认` 的裁决单（`<repo>/.workflow/rounds/<project>-<version>-r<N>-decision.md`）第 3 节修复清单动手，并将第 5 节验收项原样写入下一轮提示词。
3. **罕见异常默认失败即关闭**：检测、停止写入、报清原因、保留现场、交给人处理；不为罕见异常叠加自动补偿或复杂恢复状态机。
4. **单根因单条行为测试**：每个已修根因最多新增 1 个按被保护行为命名的测试；`X`/`D` 类不写测试。
5. **推荐优先与通过即冻结**：待决事项一律附推荐选项、理由与不选代价；评审与裁决给出 `PASS` 后除纯机械升版外不再修改任何源码或文档。

---

## 流程 A：新项目或大版本开局（从多轮探索到固化蓝图）

### 阶段 A0：只读取证探索与多轮方案收敛（不抢跑建仓写码）

当维护者提出初步想法、指向参考代码库或探讨架构可行性时：

1. **实测取证代替猜测**：对参考实现、本机已装工具链、二进制/配置锚点与上下游协议执行只读检查或 `/tmp` 最小探针核验，把事实摸透后再给方案。
2. **在讨论中主动做减法**：
   - 优先选用成熟原语（原子 `rename`、标准文件锁、系统钥匙串、标准库与主流依赖默认用法）及与现有工具正交解耦的方案；
   - 主动指出并建议排除容易导致项目臃肿的附加机制（例如自动发现、侵入式劫持、自研复杂恢复层等）；
   - 每轮讨论分歧点时给出推荐选项、理由与不选代价。
3. **探索期中途上下文存档（按需触发）**：
   - 若多轮调研较深、方案尚未最终敲定但上下文已接近上限，当维护者要求总结交接准备 `/compact` 时：将“已实测核验的底层事实 + 已敲定共识 + 待继续讨论的分歧点”写入 `<repo>/.workflow/<project>-blueprint.md`（顶部标为 `状态：讨论收敛中`；若项目目录尚未敲定，则保存到维护者指定的本地可见路径），并在回复末尾输出供 `/compact` 后恢复讨论的指令块。

### 阶段 A1：方案拍板后初始化工作区并固化 `<project>-blueprint.md`

只有当维护者明确确认方案成熟、准备固化基线（或准备压缩上下文转入构建）时，依次执行：

1. **初始化工作区过程目录与守则软链**：按 [`workflow-directory.md`](../../../shared/workflow-directory.md) 第 3.1 节五步清单，确保目标 Git 仓库、`<repo>/.workflow/{tasks,rounds,archive}`、`<repo>/AGENTS.md` 软链及 `.git/info/exclude` 忽略校验全部就绪。
2. **落盘定稿 `<repo>/.workflow/<project>-blueprint.md`**（顶部标为 `状态：已定稿（<日期>）`，结构见 [`workflow-directory.md`](../../../shared/workflow-directory.md) 第 2.1 节）：
   - **第 1 节**：项目定位、已拍板核心决策与**明确不做清单**（完整记录讨论中否决的死胡同与臃肿特性，供裁决直接吸纳进风险契约范围外）；
   - **第 2 节**：**已实测核验的底层环境与协议事实**（精确文件锚点、哈希、接口怪癖、避坑公式，注明后续无需重复探索）；
   - **第 3–5 节**：目录模块与配置/接口契约、安全与运维边界、分阶段实施与验证步骤。
3. **输出双代码块（本会话 `/compact` 恢复指令 + 下一棒裁决会话开局指令）**：
   - **代码块一（供本编写会话 `/compact` 或换新窗口后恢复上下文）**：
     ```text
     请读取 <真实仓库绝对路径>/.workflow/<project>-blueprint.md（及定稿后的 <project>-risk-contract.md）恢复项目上下文；待风险契约定稿后按分阶段步骤开始实现。
     ```
   - **代码块二（下一棒交接：供新建裁决会话起草风险契约，零尖括号占位符）**：
     ```text
     你是 <真实项目名> 的裁决 Agent。请依次读取并严格遵循：
     1. <展开后的绝对路径>/agent-workflow/arbiter/skills/arbiter-workflow/SKILL.md
     2. <展开后的绝对路径>/agent-workflow/arbiter/skills/arbiter-workflow/references/arbiter-role.md
     3. <展开后的绝对路径>/agent-workflow/shared/realism-and-disposition.md
     项目文档在 <真实仓库绝对路径>/.workflow/：定稿蓝图 <真实项目名>-blueprint.md。仓库 <真实仓库绝对路径>（只读）。
     你不写代码、不找新问题、不执行 Git 写操作；所有需要我决定的事项给出推荐、理由和不选的代价。
     请读完蓝图（将其中的“明确不做清单”纳入范围外），按 arbiter-workflow 流程 A 起草 <真实仓库绝对路径>/.workflow/<真实项目名>-risk-contract.md（裁决方式写“裁决 Agent（<真实项目名> · 裁决）”），每个待定项附推荐。
     ```
   - *注：若维护者决定不设独立裁决会话（小型工具回退模式），则由编写 Agent 按 [`risk-contract-template.md`](../../../arbiter/skills/arbiter-workflow/references/risk-contract-template.md) 起草 `<project>-risk-contract.md` 并运行 `lint-handoff.sh` 校验。*

### 阶段 A2：按定稿契约实现并建立交接台账

1. 建立测试金字塔（纯逻辑单测为主，CLI 外部契约少量集成测试；重型测试标记默认跳过，32 线程默认档控制在 60 秒内）；公开文档承诺写成有边界的陈述句。
2. 实现并在 `/tmp` 沙盒跑通门禁后，运行 `bash ~/agent-workflow/shared/scripts/defense-metrics.sh <abs-repo-path>` 将基线写入 `<project>-risk-contract.md` 预算节，并按下方交接规范生成首份 `<repo>/.workflow/<project>-builder-handoff.md`。

---

## 上下文检查点与交接（`<project>-builder-handoff.md`）

在完成首版实现、每轮按单修复、准备发版时自动刷新 `<repo>/.workflow/<project>-builder-handoff.md`；**在任何时刻当维护者因上下文限制要求总结或更新交接文档准备 `/compact` 时**，立即按 [`workflow-directory.md`](../../../shared/workflow-directory.md) 第 2.2 节四节结构无损刷新该文件（工作树与测试状态、固定基线指针、本阶段增量实测事实与已排除死胡同、已完成与紧接下一步），并在回复末尾输出填好真实绝对路径的恢复指令代码块：

```text
请依次读取 <真实仓库绝对路径>/.workflow/<真实项目名>-builder-handoff.md、<真实项目名>-blueprint.md 与 <真实项目名>-risk-contract.md 恢复项目上下文；先用三句话复述当前工作树状态、核心避坑约束与紧接下一步，再继续推进：<具体下一步动作>。
```

---

## 流程 B：日常修复与迭代（每次收到已确认裁决单）

详细操作细则与量化上限见 [`builder-discipline.md`](./references/builder-discipline.md)，分级口径见 [`realism-and-disposition.md`](../../../shared/realism-and-disposition.md)：

1. **确认施工依据**：核对 `<project>-<version>-r<N>-decision.md` 头部状态为 `已确认`，只修第 3 节清单（未启用裁决时按 `builder-discipline.md` 第 1 节先出分诊表获确认）。
2. **选择最低可行修复阶梯（0→4 级）**：需要动用第 4 级（新增锁/状态/重试/配置/`unsafe`/自研子系统）或超出改动软上限（单 `P1` 150 行、单轮合计 300 行）时，先暂停并输出发给**裁决会话**的审批请求代码块；同一机制连续两轮被报出新问题时，停止加固并提交回退方案。
3. **严守测试预算**：单根因最多 1 个按行为命名的回归测试。
4. **刷新交接并送审**：清理仓内构建目录，运行 `defense-metrics.sh <repo> <上一已发布 Tag>` 刷新 `<project>-builder-handoff.md`，衔接 [`review-handoff`](../review-handoff/SKILL.md) 组装复签提示词。

---

## 流程 C：执行分批瘦身（针对已过度防御项目）

按已确认的流程 C 三批计划从低风险到高风险逐批执行（第一批仅测试与 CI 零行为改动 → 第二批标准原语替换自研子系统 → 第三批范围外复杂恢复降级为失败即关闭），每批完成后运行 `defense-metrics.sh`、刷新 `<project>-builder-handoff.md` 并送审。

## 与其他技能及共享文件的配合

| 路径 | 配合关系 |
| --- | --- |
| [`builder-discipline.md`](./references/builder-discipline.md) | 行数软上限、测试命名与长度、修复说明措辞禁忌、棘轮阈值 |
| [`review-handoff`](../review-handoff/SKILL.md) | 送审打包与单行交接指令输出 |
| [`github-release-prep`](../github-release-prep/SKILL.md) | 放行冻结后的预编译封包、Release Notes 与发版后复盘交接指令 |
| [`realism-and-disposition.md`](../../../shared/realism-and-disposition.md) | 三方共用的 `M/R/X/D` 现实性分级与处置矩阵 |
| [`workflow-directory.md`](../../../shared/workflow-directory.md) | `<project>-*` 命名规范、双端交接文档结构与工作区初始化清单 |
| [`defense-metrics.sh`](../../../shared/scripts/defense-metrics.sh) | 只读代码与测试膨胀度量脚本 |
