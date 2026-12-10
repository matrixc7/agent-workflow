# agent-workflow

面向“编写 Agent → 评审 Agent → 裁决 Agent → 维护者”四方协作的通用比例防御工程工作流。核心目标是让防御性设计与测试验证成本和真实风险相称，从机制上阻断多轮 AI 编程与审查中“评审不断枚举极端边界、编写不断叠加锁/状态机/补偿逻辑与巨型测试”的单向膨胀棘轮。

---

## 核心设计

- **四方异构角色分离**：编写负责探索实现与最小修复，评审负责独立只读证据核验，裁决负责按风险契约与现实性矩阵过滤过度防御并签发裁决单，维护者只在关键节点拍板确认。
- **按角色分区的纯技能架构**：顶层直接按调用角色划分目录，采用全宿主工具通用的纯 `SKILL.md` 复制安装与工作区级按需守则，不依赖特定客户端插件外壳或安装脚本，不污染日常全局对话。
- **先只读取证收敛，再动手实现**：开局通过多轮只读取证与方案推敲主动做减法，沉淀含“实测底层事实”与“明确不做清单”的架构蓝图；`.workflow/` 顶层仅维护“架构蓝图、风险契约、编写台账”三份精炼文档，支持随时 `/compact` 无损续接。
- **宿主传输层自动适应（Kettu 单窗口自动调度 / 通用 CLI 跨窗口接力）**：同一套技能自动检测运行环境——在 **Kettu 桌面端**中由编写主会话按维护者显式指定的三方运行四元组（宿主工具 / 模型 / 思考强度 / 工具权限），自动后台派发隶属当前对话的专属只读评审与裁决子会话（保留侧边栏完整会话记录不自动归档）并渲染右侧单活 Artifact 看板（零手工复制粘贴，详见 [`docs/kettu.md`](docs/kettu.md)）；在**通用 CLI / 独立 IDE** 中自动切换为在确认节点输出填好真实绝对路径的下一棒交接代码块。
- **新项目与存量项目双入口立契约，三道只读机械裁判**：新项目多轮只读取证定蓝图后起草风险契约；存量工程在修改第一行新代码前逆向盘点既有承诺与干净基线实测棘轮指标定稿全局契约；内置三个纯只读裁判脚本拦截全称承诺词、极端对抗矩阵、冻结指纹漂移与测试膨胀。

---

## 目录结构

| 路径 | 使用者 | 内容与职责 |
| --- | --- | --- |
| [`builder/`](builder/skills/builder-workflow/SKILL.md) | **编写 Agent** | 核心闭环技能 [`builder-workflow`](builder/skills/builder-workflow/SKILL.md)（多轮取证定蓝图、最低修复阶梯、测试预算与 `rc<N>` 冻结送审打包；按需延迟加载两主一辅提示词骨架与分技术栈沙盒门禁），及可选发布插件 [`github-release-prep`](builder/skills/github-release-prep/SKILL.md)（预打包与精简中文 Release Notes） |
| [`arbiter/`](arbiter/skills/arbiter-workflow/SKILL.md) | **裁决 Agent** | 裁决专属技能 [`arbiter-workflow`](arbiter/skills/arbiter-workflow/SKILL.md)（维护单份活风险契约、报告零漂移复核与裁决单、防御膨胀地图、版本复盘；含 [`arbiter-discipline.md`](arbiter/skills/arbiter-workflow/references/arbiter-discipline.md) 纪律判例、[`risk-contract-template.md`](arbiter/skills/arbiter-workflow/references/risk-contract-template.md) 与 [`decision-template.md`](arbiter/skills/arbiter-workflow/references/decision-template.md)） |
| [`reviewer/`](reviewer/reviewer-discipline.md) | **评审 Agent** | 评审执行纪律权威版 [`reviewer-discipline.md`](reviewer/reviewer-discipline.md)（评审工具保持零安装，每个 `rc<N>` 候选轮次新开窗口粘贴单行交接指令直读） |
| [`shared/`](shared/AGENTS.md) | **三方共用底座** | 工作区角色与宿主自适应守则 [`AGENTS.md`](shared/AGENTS.md)、唯一分级与处置矩阵 [`realism-and-disposition.md`](shared/realism-and-disposition.md)、Kettu 星型自动派发协议 [`kettu-dispatch.md`](shared/kettu-dispatch.md)、CLI 跨角色交接模板 [`handoff-templates.md`](shared/handoff-templates.md)、过程目录规范 [`workflow-directory.md`](shared/workflow-directory.md)，以及 `scripts/` 下三个只读裁判脚本 |
| [`docs/`](docs/walkthrough.md) | **人类维护者** | 面向零基础读者的 Kettu 单窗口落地专篇、通用操作剧本、速查一页纸、跨工具接入与存量风险契约引入参考及非代码领域迁移指南 |

---

## 快速开始

1. 将仓库克隆至约定路径 `~/agent-workflow`（各角色提示词与只读裁判脚本默认从该路径读取共享底座）：

```bash
git clone https://github.com/matrixc7/agent-workflow.git ~/agent-workflow
```

2. 按角色将技能目录复制到对应宿主工具的技能目录（更新本仓库后重新执行相同 `cp -r` 命令即可覆盖刷新；多工具与特殊环境完整说明见 [`docs/integration.md`](docs/integration.md)）：

```bash
# 示例一：在 Antigravity 中安装编写端（及可选裁决端）技能
mkdir -p ~/.gemini/config/skills
cp -r ~/agent-workflow/builder/skills/* ~/.gemini/config/skills/
cp -r ~/agent-workflow/arbiter/skills/* ~/.gemini/config/skills/

# 示例二：若裁决端独立使用 Claude Code，仅复制裁决技能即可
mkdir -p ~/.claude/skills
cp -r ~/agent-workflow/arbiter/skills/arbiter-workflow ~/.claude/skills/

# 评审端工具：保持零安装配置
```

3. 推进具体项目：
   - 新建编写会话展开前期只读取证与方案探讨；方案拍板后由编写 Agent 按 [`shared/workflow-directory.md`](shared/workflow-directory.md) 初始化业务仓库 `.workflow/` 与本地忽略的工作区 `AGENTS.md` 守则（存量已有 `AGENTS.md` 工程的无损移植方式见该文档第 3 节）；
   - 此后每个里程碑确认完毕，当前 Agent 均会在回复末尾自动输出下一环节的交接指令代码块，直接复制粘贴即可流转。

---

## 文档导航

| 文档 | 内容概要 |
| --- | --- |
| **[《Kettu 桌面端单窗口落地指南》](docs/kettu.md)** | 在 Kettu 中单窗口自动调度只读评审与裁决、右侧 Artifact 看板批注、全新项目与存量工程引入风险契约的逐帧实操 |
| **[《通用落地操作手册》](docs/walkthrough.md)** | 跨任意 CLI / IDE 环境的端到端分步剧本：从多轮取证探索、定稿蓝图与契约、`rc1..rc2` 评审分诊到发版复盘 |
| **[《维护者一页纸》](docs/maintainer-one-pager.md)** | 日常高频查阅卡片：角色分工、三个拍板时刻、七类膨胀漂移信号与随时存档恢复短句 |
| **[《跨工具接入与存量工程移植说明》](docs/integration.md)** | 各主流宿主工具配置、存量项目首次引入风险契约与实测棘轮基线定法、全部只读脚本参数与退出码参考 |
| **[《超出代码：跨领域迁移指南》](docs/beyond-code.md)** | 将比例防御工作流迁移至学科命题审查、技术文档、学术论文、合规合同等非代码领域的完整范例 |

---

## 许可证

本项目基于 [MIT License](LICENSE) 发布。
