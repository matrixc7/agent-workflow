# agent-workflow

面向“编写 Agent → 评审 Agent → 裁决 Agent → 维护者”四方协作的比例防御工程工作流，使防御性设计与测试验证成本同真实风险相称。

---

## 核心设计

- **四方角色分离**：编写负责取证实现与最小修复，评审负责独立证据核验，裁决负责按风险契约与现实性矩阵过滤过度防御并签发裁决单，维护者仅在关键节点拍板。
- **按角色分区的纯技能架构**：采用全宿主通用的纯 `SKILL.md` 复制安装与工作区级按需守则，不依赖特定客户端插件外壳或安装脚本，不污染无关对话。
- **先取证收敛，再动手实现**：`.workflow/` 顶层仅维护“架构蓝图、风险契约、编写台账”三份交接真源与 40 行内的极简进度总览 `<project>-progress.md`，支持随时 `/compact` 无损续接。
- **宿主传输层自动适应**：在 **Kettu 桌面端**中由编写主会话按维护者显式指定的三方配置（`宿主工具 / 模型 / 思考强度 [ / 工具权限]`），后台调度本对话专属评审与裁决子会话（所有子会话保留不自动归档）并同步更新 `<project>-progress.md`（详见 [`docs/kettu.md`](docs/kettu.md)）；在**通用 CLI / 独立 IDE** 中自动切换为在确认节点输出真实绝对路径交接代码块。
- **接入三态初诊（`S1 / S2 / S3`）、双轨精简防腐化与三款只读共享脚本**：首次接入先初诊分流 `S1 全新立项`、`S2 健康存量` 与 `S3 重度防御化/结构腐化存量`；`S1/S2` 定契约后直接推进功能并配轻量保养，`S3` 先定止血契约并串行跑通 `C1（去重）→ C2（削防）→ C3（除腐）`（编写按层施工，每阶均须经独立评审与裁决 `c<n>-rc` 拿到 `PASS` 才进入下一阶）；内置三款纯只读共享脚本完成度量、指纹与防加码质检。

---

## 目录结构

| 路径 | 使用者 | 内容与职责 |
| --- | --- | --- |
| [`builder/`](builder/skills/builder-workflow/SKILL.md) | **编写 Agent** | 核心闭环技能 [`builder-workflow`](builder/skills/builder-workflow/SKILL.md)（多轮取证定蓝图、最低修复阶梯、日常防结构腐化、测试预算、`rc<N>` 与 `c<1..3>-rc<N>` 送审打包；按需延迟加载首审与复签两套提示词骨架与分技术栈沙盒门禁），及可选发布插件 [`github-release-prep`](builder/skills/github-release-prep/SKILL.md)（预打包与精简中文 Release Notes） |
| [`arbiter/`](arbiter/skills/arbiter-workflow/SKILL.md) | **裁决 Agent** | 裁决专属技能 [`arbiter-workflow`](arbiter/skills/arbiter-workflow/SKILL.md)（维护单份活风险契约、报告零漂移复核与裁决单、流程 C 三层精简与结构防腐化把关、版本复盘；含 [`arbiter-discipline.md`](arbiter/skills/arbiter-workflow/references/arbiter-discipline.md) 纪律判例、[`risk-contract-template.md`](arbiter/skills/arbiter-workflow/references/risk-contract-template.md) 与 [`decision-template.md`](arbiter/skills/arbiter-workflow/references/decision-template.md)） |
| [`reviewer/`](reviewer/reviewer-discipline.md) | **评审 Agent** | 评审执行纪律权威版 [`reviewer-discipline.md`](reviewer/reviewer-discipline.md)（评审工具保持零安装，每个 `rc<N>` 或 `c<1..3>-rc<N>` 放行候选轮次新开会话直读） |
| [`shared/`](shared/AGENTS.md) | **三方共用底座** | 工作区角色与宿主自适应守则 [`AGENTS.md`](shared/AGENTS.md)、唯一分级与处置矩阵 [`realism-and-disposition.md`](shared/realism-and-disposition.md)、双轨精简与 `C1..C3` 深度净空协议 [`simplify-and-anti-rot.md`](shared/simplify-and-anti-rot.md)、Kettu 星型派发协议 [`kettu-dispatch.md`](shared/kettu-dispatch.md)、CLI 交接模板 [`handoff-templates.md`](shared/handoff-templates.md)、过程目录规范 [`workflow-directory.md`](shared/workflow-directory.md)，以及 `scripts/` 下三款只读脚本 |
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
   - 此后每个里程碑确认完毕，Kettu 环境中由编写主会话自动后台调度子会话并更新 `.workflow/<project>-progress.md` 进度总览，通用 CLI / IDE 环境中自动在回复末尾输出下一环节的交接指令代码块。

---

## 文档导航

| 文档 | 内容概要 |
| --- | --- |
| **[《Kettu 桌面端单窗口落地指南》](docs/kettu.md)** | 在 Kettu 中单窗口自动调度专属评审与裁决、极简 `.workflow/<project>-progress.md` 进度总览、新项目与存量工程引入风险契约的逐帧实操 |
| **[《通用落地操作手册》](docs/walkthrough.md)** | 跨任意 CLI / IDE 环境的端到端分步剧本：从多轮取证探索、定稿蓝图与契约、`rc1..rc2` 评审分诊到发版复盘 |
| **[《维护者一页纸》](docs/maintainer-one-pager.md)** | 日常高频查阅卡片：角色分工、三个拍板时刻、七类膨胀漂移信号与随时存档恢复短句 |
| **[《跨工具接入与存量工程移植说明》](docs/integration.md)** | 各主流宿主工具配置、存量项目首次引入风险契约与实测棘轮基线定法、全部只读脚本参数与退出码参考 |
| **[《超出代码：跨领域迁移指南》](docs/beyond-code.md)** | 将比例防御工作流迁移至学科命题审查、技术文档、学术论文、合规合同等非代码领域的完整范例 |

---

## 许可证

本项目基于 [MIT License](LICENSE) 发布。
