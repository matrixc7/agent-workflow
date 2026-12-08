---
name: builder-workflow
description: >-
  Runs the core Builder lifecycle in the four-party proportional-defense
  workflow across any language: guides multi-turn read-only forensic exploration
  and scope pruning before crystallizing <project>-blueprint.md (Flow A),
  maintains <project>-builder-handoff.md for seamless /compact recovery,
  implements rc<N> fixes strictly from confirmed decision memos using the 0-to-4
  minimum fix ladder and 1-regression-test-per-root-cause budget (Flow B),
  executes approved batched de-bloating (Flow C), and packages frozen rc<N>
  review prompts with capture-fingerprint.sh and lint-handoff.sh (Stage R).
---

# 编写工作流（Builder Workflow）

本技能专为**编写 Agent** 设计，覆盖“多轮只读取证定蓝图 → 按风险契约实现 → 按已确认裁决单最小修复 → 冻结工作区打包 `rc<N>` 送审 → 分批瘦身”的完整核心闭环。GitHub 平台专属的发布预打包与精简 Release Notes 独立放在可选伴生技能 `github-release-prep`（`~/agent-workflow/builder/skills/github-release-prep/SKILL.md`）中，仅在获得 `PASS` 放行后按需调用。

## 编写侧核心边界

1. **先只读取证与多轮推敲，拍板后再下手写码**：新项目或新特性探讨阶段，绝不凭一句话假设就直接建文件写业务代码，先实测核验底层事实、协助维护者砍掉易膨胀设计。
2. **启用裁决 Agent 时不自行分诊**：检查 `<abs-repo-path>/.workflow/<project>-risk-contract.md` 头部的“裁决方式”字段。写明裁决会话时，收到评审报告不自行做去留判断，只按状态为 `已确认` 的裁决单（`<abs-repo-path>/.workflow/rc/<project>-<version>-rc<N>-decision.md`）第 3 节修复清单动手，并将第 5 节验收项原样写入下一候选轮次（`rc<N+1>`）提示词。
3. **罕见异常默认失败即关闭**：检测、停止写入、报清原因、保留现场、交给人处理；不为罕见异常叠加自动补偿或复杂恢复状态机。
4. **单根因单条行为测试**：每个已修根因最多新增 1 个按被保护行为命名的测试；`X`/`D` 类不写测试。
5. **推荐优先与通过即冻结**：待决事项一律附推荐选项、理由与不选代价；评审与裁决给出 `PASS` 后除纯机械升版外不再修改任何源码或文档。

---

## 流程 A：新项目或大版本开局（从多轮探索到固化蓝图）

### 阶段 A0：只读取证探索与多轮方案收敛（不抢跑建仓写码）

1. **实测取证代替猜测**：对参考实现、本机工具链、配置锚点与上下游协议执行只读检查或 `/tmp` 最小探针核验，摸清事实再给方案。
2. **讨论中主动做减法**：优先选用成熟系统原语与正交解耦方案，主动建议排除易膨胀的附加机制，每轮对分歧点附推荐、理由与不选代价。
3. **探索期中途存档（按需）**：若方案未定完但上下文接近上限，按 `~/agent-workflow/shared/workflow-directory.md` 第 2.1 节骨架暂存 `<project>-blueprint.md`（标 `状态：讨论收敛中`）并输出恢复短句。

### 阶段 A1：方案拍板后初始化工作区并固化 `<project>-blueprint.md`

1. **初始化工作区过程目录与常驻守则**：按 `~/agent-workflow/shared/workflow-directory.md` 第 3 节五步清单，确保 Git 仓库、`<abs-repo-path>/.workflow/{rc,archive}`、工作区 `AGENTS.md` 及 `.git/info/exclude` 忽略校验全部就绪。
2. **落盘定稿 `<abs-repo-path>/.workflow/<project>-blueprint.md`**（标 `状态：已定稿（<date>）`，套用 `workflow-directory.md` 第 2.1 节五节骨架）。
3. **输出双代码块**（按 `~/agent-workflow/shared/handoff-templates.md` 第 1 节与第 5 节填好真实绝对路径，零尖括号占位符）：① 供本编写会话 `/compact` 后的恢复指令；② 供新建裁决会话起草风险契约的开局指令（若小型工具不设独立裁决会话，则由本会话按 `risk-contract-template.md` 起草契约并跑 `lint-handoff.sh`）。

### 阶段 A2：按定稿契约实现并建立交接台账

1. 读取 [`builder-discipline.md`](./references/builder-discipline.md) 严守编码与测试预算（纯逻辑单测为主，重型测试默认跳过，32 线程默认档控制在 60 秒内；公开文档写成有边界的陈述句）。
2. 在 `/tmp` 隔离沙盒跑通本地门禁后，运行 `bash ~/agent-workflow/shared/scripts/defense-metrics.sh <abs-repo-path>` 将基线写入风险契约预算节，生成首份 `<project>-builder-handoff.md`，随后进入下方**阶段 R** 组装 `<version>-rc1` 评审提示词。

---

## 上下文检查点与交接（`<project>-builder-handoff.md`）

在完成首版实现、每轮按单修复、冻结送审、准备发版时自动刷新 `<abs-repo-path>/.workflow/<project>-builder-handoff.md`；当维护者要求总结存档准备 `/compact` 时，立即按 `workflow-directory.md` 第 2.2 节四节骨架刷新该文件，并按 `handoff-templates.md` 第 5 节输出零占位符恢复指令块。

---

## 流程 B：日常修复与候选迭代（收到已确认裁决单）

进入修复前读取 [`builder-discipline.md`](./references/builder-discipline.md)，分级口径见 `~/agent-workflow/shared/realism-and-disposition.md`：

1. **确认施工依据**：核对 `<project>-<version>-rc<N>-decision.md` 状态为 `已确认`，只修第 3 节清单（未启用裁决会话时按 `builder-discipline.md` 第 1 节先验零漂移并出分诊表获确认）。
2. **遵守 0→4 级最低修复阶梯**：需要动用第 4 级新增机制或超出改动软上限（单 `P1` 150 行、单轮合计 300 行）时，**立即暂停写码**，按 `handoff-templates.md` 第 3 节输出报批请求代码块交裁决会话拍板；同一机制连续两轮出问题时停止加固转提回退方案。
3. **严守单根因单条行为命名测试预算**（严禁 `rc1`、`p1`、版本号等测试命名）。
4. **刷新台账并衔接阶段 R 送审 `rc<N+1>`**：清理仓内构建目录，运行 `defense-metrics.sh <abs-repo-path> [<prev-tag>]` 刷新 `<project>-builder-handoff.md`，**紧接着读取 [`review-handoff.md`](./references/review-handoff.md) 执行阶段 R** 生成复签提示词。

---

## 流程 C：执行分批瘦身（针对已过度防御项目）

按风险契约第 8 节确认的三批计划从低风险到高风险逐批执行，每批完成后运行 `defense-metrics.sh`、刷新 `<project>-builder-handoff.md`，并按**阶段 R** 生成 `<next-version>-rc1` 评审提示词验证零回归。

---

## 阶段 R：冻结工作区与组装 `rc<N>` 评审交接包（按需延迟加载）

每当需要把当前工作区冻结送交独立评审会话（首审 `rc1`、复签 `rc2`/`rc3` 或可选静态瘦身盘点 `simplify`）时，**依次按需读取以下内部参考文件并严格执行**（日常写码无需预读）：

1. **必读规程**：读取 [`review-handoff.md`](./references/review-handoff.md)，确认风险契约已定稿、采集紧凑冻结指纹与度量、落盘提示词、运行 `lint-handoff.sh` 确保 `fail=0`，并输出单行评审启动指令。
2. **按轮次选读模板**：读取 [`prompt-templates.md`](./references/prompt-templates.md) 中对应的原型骨架（首轮 `rc1` 用 **`rc-review`**，复签 `rc2`/`rc3` 用 **`rc-signoff`**，静态瘦身盘点用 **`simplify`**）。
3. **按技术栈选读沙盒与门禁**：读取 [`sandbox-and-gates.md`](./references/sandbox-and-gates.md) 中匹配目标仓库语言的沙盒脚本与门禁清单。

---

## 放行后衔接：版本发布预打包

当裁决单同意 `PASS` 放行时，立即冻结业务源码与测试，仅执行纯机械升版；若通过 GitHub Release 发布，读取 `~/agent-workflow/builder/skills/github-release-prep/SKILL.md` 完成 `/tmp` 预打包与终端发布命令输出。

## 关联文件索引

| 路径 | 按需读取时机与职责 |
| --- | --- |
| [`builder-discipline.md`](./references/builder-discipline.md) | 阶段 A2 / 流程 B 写码与修补时读取：修复阶梯、改动软上限与测试预算 |
| [`review-handoff.md`](./references/review-handoff.md) | 阶段 R 送审打包时必读：紧凑冻结指纹采集、质检与交接输出规程 |
| [`prompt-templates.md`](./references/prompt-templates.md) | 阶段 R 送审打包时选读：`rc-review`（首审）、`rc-signoff`（复签）与 `simplify` 骨架 |
| [`sandbox-and-gates.md`](./references/sandbox-and-gates.md) | 阶段 R 送审打包时按技术栈选读：`/tmp` 沙盒配方与分层门禁清单 |
| `~/agent-workflow/shared/handoff-templates.md` | 各阶段下一棒交接与 `/compact` 恢复短句模板 |
