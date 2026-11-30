# agent-workflow

面向“编写 Agent → 评审 Agent → 裁决 Agent → 维护者”四方协作的通用工程工作流仓库。核心目标是让防御性设计与验证成本和真实风险相称，阻断“评审不断枚举极端边界、编写不断叠加防御机制与巨型测试”的单向膨胀棘轮。

仓库采用**按角色顶层分区 + 纯 `SKILL.md` 按需加载 + 工作区级本地守则软链 + 全链路自动输出下一棒交接指令**设计：不依赖插件包装或黑盒安装脚本，不污染日常闲聊与其他无关项目，同一客户端并行运行多角色窗口也互不冲突。

## 目录结构

| 路径 | 使用者 | 内容与职责 |
| --- | --- | --- |
| [`builder/`](builder/bootstrap.md) | **编写 Agent** | 三个纯技能：[`builder-defense`](builder/skills/builder-defense/SKILL.md)（项目初始化、最低修复阶梯与测试预算）、[`review-handoff`](builder/skills/review-handoff/SKILL.md)（冻结指纹采集与评审提示词组装）、[`github-release-prep`](builder/skills/github-release-prep/SKILL.md)（发布物料与精简中文 Release Notes），及兜底开场卡 |
| [`arbiter/`](arbiter/bootstrap.md) | **裁决 Agent** | 裁决专属技能 [`arbiter-workflow`](arbiter/skills/arbiter-workflow/SKILL.md)（风险契约、报告零漂移复核与裁决单、防御膨胀地图、版本复盘；含 [`arbiter-role.md`](arbiter/skills/arbiter-workflow/references/arbiter-role.md) 判例集与 [`risk-contract-template.md`](arbiter/skills/arbiter-workflow/references/risk-contract-template.md)），及兜底开场与模型校准卡 |
| [`reviewer/`](reviewer/bootstrap.md) | **评审 Agent** | 评审执行纪律权威版 [`reviewer-discipline.md`](reviewer/reviewer-discipline.md) 与会话说明（评审工具保持零安装，每轮新开窗口粘贴单行交接指令直读） |
| [`shared/`](shared/AGENTS.md) | **三方共用底座** | 工作区角色自适应守则 [`AGENTS.md`](shared/AGENTS.md)、唯一分级与处置矩阵 [`realism-and-disposition.md`](shared/realism-and-disposition.md)、过程目录规范 [`workflow-directory.md`](shared/workflow-directory.md)，以及 `scripts/` 下的三个纯只读裁判脚本（[`defense-metrics.sh`](shared/scripts/defense-metrics.sh)、[`capture-fingerprint.sh`](shared/scripts/capture-fingerprint.sh)、[`lint-handoff.sh`](shared/scripts/lint-handoff.sh)） |
| [`docs/`](docs/walkthrough.md) | **人类维护者** | [`walkthrough.md`](docs/walkthrough.md)（端到端演练剧本）、[`maintainer-one-pager.md`](docs/maintainer-one-pager.md)（日常速查一页纸）、[`integration.md`](docs/integration.md)（跨工具配置与脚本完整参考）、[`model-selection.md`](docs/model-selection.md)（异构模型选型）、[`beyond-code.md`](docs/beyond-code.md)（非代码领域迁移） |

## 快速开始

1. 将仓库克隆至约定路径 `~/agent-workflow`：

```bash
git clone https://github.com/<owner>/agent-workflow.git ~/agent-workflow
```

2. 按角色将纯技能目录软链至对应宿主工具（无需修改全局常驻说明文件，完整多工具说明见 [`docs/integration.md`](docs/integration.md)）：

```bash
# 示例一：在 Antigravity 中挂载编写端（及可选裁决端）技能
mkdir -p ~/.gemini/config/skills
ln -sfn ~/agent-workflow/builder/skills/* ~/.gemini/config/skills/
ln -sfn ~/agent-workflow/arbiter/skills/* ~/.gemini/config/skills/

# 示例二：若裁决端使用 Claude Code，单独软链裁决技能即可
mkdir -p ~/.claude/skills
ln -sfn ~/agent-workflow/arbiter/skills/arbiter-workflow ~/.claude/skills/arbiter-workflow

# 评审端工具：保持零挂载配置
```

3. 启动具体业务项目并按接力指令推进：
   - 在新建的编写会话中按 [`builder/bootstrap.md`](builder/bootstrap.md) 第 3 节下达立项需求，编写 Agent 会自动按 [`shared/workflow-directory.md`](shared/workflow-directory.md) 初始化 `.workflow/` 与本地忽略的 `<repo>/AGENTS.md` 软链；
   - 后续每个环节确认完成后，当前 Agent 均会在回复末尾自动输出下一环节的交接指令代码块，直接复制粘贴即可流转；
   - 首次上手可对照 [`docs/walkthrough.md`](docs/walkthrough.md)，日常拍板只需参考 [`docs/maintainer-one-pager.md`](docs/maintainer-one-pager.md)。

## 仓库维护与首次推送至 GitHub

根目录的 [`lint-repo.sh`](lint-repo.sh) 用于提交前检查本仓库自身的脚本语法、权限、`SKILL.md` 元数据、相对链接、文风与隐私脱敏：

```bash
cd ~/agent-workflow
bash lint-repo.sh
git init -b main
git add .
git commit -m "feat: initialize role-partitioned proportional-defense agent workflow"
gh repo create agent-workflow --public --source=. --remote=origin --push
```

若希望仓库保持私有，将 `--public` 改为 `--private` 即可。

## 许可证

尚未指定开源许可证。公开发布仓库前，可按需要在根目录补充 `LICENSE` 文件。
