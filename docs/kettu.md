# Kettu 桌面端单窗口落地指南：从新项目到存量工程实操

> 在 **Kettu 桌面端**中运行本工作流时，会话自动加载 [`kettu-dispatch.md`](../shared/kettu-dispatch.md)：你全程在 **1 个编写主会话窗口**中对话，开局显式指定三方的“`宿主工具 / 模型 / 思考强度 [ / 工具权限]`”，后台自动调度本对话专属评审与裁决子会话（所有子会话保留在左侧栏不自动归档，无需开启 Kettu 原生“产物”与“工作流”功能），并离线生成本地 HTML 进度看板 `.workflow/<project>-board.html`。

---

## 1. 动手前的三项关键准备（决定运行是否顺畅）

1. **一次性复制技能到本机运行时目录**：
   - 在还没有生成业务仓 `AGENTS.md` 的开局阶段，新建会话依靠全局技能目录发现 `builder-workflow`。首次使用（或更新本仓库后）在终端执行：
     ```bash
     mkdir -p ~/.gemini/config/skills
     cp -r ~/agent-workflow/builder/skills/* ~/.gemini/config/skills/
     cp -r ~/agent-workflow/arbiter/skills/* ~/.gemini/config/skills/
     ```
   - 担任独立评审的运行时（如 Codex）保持**零安装配置**；若裁决方使用独立运行时（如 Pi 或 Claude Code），也可直接按路径直读仓库内的 `arbiter-workflow`，无需额外预装插件。
2. **把目标仓库作为 Kettu 左侧栏的独立 Project 打开**：
   - Kettu 的 `project` 记忆、工作区 `AGENTS.md` 自动加载及 `start_session` 子会话默认工作目录均绑定在当前 Kettu Project 上。
   - 全新项目请先在终端执行 `mkdir -p ~/my-tool && git -C ~/my-tool init -b main`，将其添加为独立 Project 后再新建主会话。
3. **设好编写主会话顶部配置，并在开局主动指定三方运行参数（3 必填 + 1 选填）**：
   - **统一格式**：**`宿主工具（agent）/ 模型（model）/ 思考强度（effort）[ / 工具权限（mode）]`**。前三项必填，第四项“工具权限”选填（如 `pi` 等未注入 Kettu 权限管理的宿主直接省略第四项，派发时自动不传 `mode`）；开局漏填必填项时，主会话仅发 4 行短句提示补齐，绝不替选。
   - **权限与沙盒执行**：编写主会话直接在窗口顶部栏选定（如 `antigravity / gemini-4-neon / xhigh / Full access`）；Codex 担任评审时建议选 `agent`（或 `workspace-write`，勿选会把 `/tmp` 锁为只读的 `read-only`），使子会话直接在 `/tmp` 沙盒跑编译与测试（仓库零改动由 [`capture-fingerprint.sh`](../shared/scripts/capture-fingerprint.sh) 前后字节级指纹校验保障）。

```mermaid
flowchart LR
    U["维护者 (仅在主窗口对话)"] <--> B["编写主会话 (builder-workflow)"]
    B -->|"start_session (所有子会话保留不归档)"| R["评审子会话 (review: <version>-<rc> (<project>))"]
    B <-->|"start_session / send_message (本主对话专属复用，保留不归档)"| A["裁决子会话 (arbiter: <project>)"]
    B -->|"render-board.sh (0 HTML 上下文)"| K["本地静态进度看板 (.workflow/<project>-board.html)"]
```

---

## 2. 场景一：全新项目（`S1`）从 0 到 `v0.1.0` 发版的具体落地

1. **多轮只读探索**：在 Kettu 目标项目下新建 1 个编写主会话（例如选 `antigravity`、模型 `gemini-4-neon`、思考强度 `xhigh`、权限 `Full access`），发出初步想法并注明“先做只读取证和方案推敲，不要写业务代码”；来回探讨摸清底层事实并砍掉臃肿设计。
2. **一句话触发立项、指定三方配置与契约起草**：
   ```text
   方案定了。请按 builder-workflow 进入 v0.1.0 立项（编写为当前 agy / neon / xhigh / full access；评审用 codex / 6-astra / high / agent；裁决用 pi / glm5.3 / max）。
   ```
   - **后台自动发生的 4 件事**：① 在仓内建好 `.workflow/{rc,archive}`、`AGENTS.md`（写入 `.git/info/exclude`，`git status` 保持全空）与 `<project>-blueprint.md`；② 记录当前主对话 `main_session_id` 与三方配置至 `<project>-builder-handoff.md`；③ 左侧栏自动新建本对话专属的 `arbiter: <project>` 起草 `<project>-risk-contract.md`（`草案`）并跑通 `lint-handoff.sh`；④ 裁决回调后，自动运行 [`render-board.sh`](../shared/scripts/render-board.sh) 生成 `.workflow/<project>-board.html`，并在主窗口回复中直接展示契约草案待拍板推荐表与看板 `file://` 链接。
3. **确认契约并原地编码**：查看对话中的推荐表（或浏览器打开 `<project>-board.html` 一屏纵览全景），在主窗口回复 `按推荐确认，开始实现 v0.1.0`。主会话通知裁决定稿契约后，在当前窗口写完代码并在 `/tmp` 沙盒跑通本地测试、运行 [`defense-metrics.sh`](../shared/scripts/defense-metrics.sh) 写入基线。
4. **一键跑完“独立评审 → 裁决分诊”两跳（所有子会话保留不归档）**：你在终端试用核心命令满意后，在主窗口发送 `开始 rc1 评审`。主会话自动完成：
   - 采集紧凑冻结指纹生成 `rc1-prompt.md` → 按已确认配置拉起评审子会话（`review: v0.1.0-rc1 (<project>)`）；
   - 评审在 `/tmp` 沙盒实测完回调 → 主会话自动拷回 `/tmp/` 报告（如有）、清除未读角标并**保留全部子会话在左侧栏供你随时查阅**、不自行分诊直接 `send_message` 转交本对话专属的 `arbiter: <project>`；
   - 裁决验零漂移、过滤掉 `X` 类极端假想写出 `rc1-decision.md`（`待确认`）回调 → 主会话刷新 `.workflow/<project>-board.html` 并在主窗口贴出 `rc1` 待拍板分诊表等待你确认。
5. **原地修复放行与发版复盘**：
   - 若为 `HOLD`：回复 `按推荐确认`，主会话保留完整编码记忆原地最小修复并自动跑 `rc2` 复签；
   - 获得 `PASS` 后：主会话冻结业务代码、仅做机械升版，在 `/tmp/<project>-v0.1.0-release/` 备齐产物与终端发布命令；你在终端亲自完成提交推送与 GitHub Release 后，回主窗口说一句 `v0.1.0 已发布`，主会话自动呼叫裁决完成五分钟复盘并刷新本地 `<project>-board.html` 看板。

---

## 3. 场景二：已有存量项目首次接入（先初诊分流 `S2 / S3`，再立契约与演进）

面对已经有数千行历史代码、已发过历史版本（如 `v1.2.0`）、甚至根目录已有自有 `AGENTS.md` 的存量仓库，**绝对不要等新版本代码改完了才补契约**，也**不要在未判定代码健康度前盲目往上叠新功能**。按以下顺序落地：

### 3.1 入口只读初诊（分流 `S2 健康存量` vs. `S3 重度腐化存量`）与契约三项输入

- **第一步先做 1 分钟只读初诊定态**：在存量仓库处于**干净已发布基线**（如 `v1.2.0` Tag 或干净 `HEAD`）时，编写主会话先跑一次 `defense-metrics.sh` 并抽检核心主干模块，向你推荐归入以下两态之一（详见 [`simplify-and-anti-rot.md`](../shared/simplify-and-anti-rot.md)）：
  - **`S2 健康存量项目`**：主干清晰、无大规模极端防御堆积，定稿首份全局风险契约后**直接进入新版本业务功能开发**（日常走轨道一轻量保养）。
  - **`S3 重度防御化 / 结构腐化存量项目`**：测试/生产比畸高、含大量编号测试或故障钩子、巨型模块特判缠绕；定稿“止血版风险契约”后**暂停新业务功能开发，先进入轨道二串行跑通 `C1 → C2 → C3` 深度净空战役**。
- **首份全局风险契约的三项真实来源**：
  1. **存量公开承诺逆向盘点**：裁决子会话直接只读扫描存量仓的 `README.md`、`docs/`、构建清单（如 `Cargo.toml`/`pyproject.toml`/`package.json`）及核心安全/持久化入口，提取既有支持平台与安全底线（若老文档存在过度绝对化表述，在推荐表提请你收紧）。
  2. **干净基线实测棘轮起点（绝不盲套新项目默认数值）**：先在干净基线跑一次 `defense-metrics.sh <abs-repo-path>` 与默认测试测耗时。例如存量代码当前测试/生产比已是 `1.15`、历史遗留编号测试已有 `14` 个，契约第 5 节预算即以实测值为起点定为“本版比值不超过 `1.20`、违规命名测试只减不增 `≤ 14`”，防止首轮门禁假报警。
  3. **本版不做边界与陈年不修项**：把本次砍掉的特性（以及 `S3` 老代码中防同 UID 篡改、特定位置持续故障自动回填等过度设计）划入契约第 3 节“范围外”，把已知历史边缘问题提前填入第 7 节“已接受风险台账”。

### 3.2 存量项目首次接入的三步操作

1. **打开存量项目做只读初诊**：在 Kettu 左侧栏打开该存量项目新建主会话（如 `antigravity / gemini-4-neon / xhigh / Full access`），发送：
   ```text
   这是已发到 v1.2.0 的存量项目，下一版我计划往 XX 方向演进。请先跑当前干净基线的 defense-metrics.sh 并只读抽检核心模块，不要改代码，先初诊判断本项目属于 S2 健康存量还是 S3 重度治理，并和我敲定范围边界。
   ```
2. **确认状态路线、零侵入初始化并起草全局契约**：确认 `S2`（直接做 `v1.3.0` 新功能）或 `S3`（先定止血契约走 `C1→C2→C3`）后发送：
   ```text
   同意定为 S2（或 S3）。这是存量项目首次接入 builder-workflow（编写为当前 agy / neon / xhigh / full access；评审用 codex / 6-astra / high / agent；裁决用 pi / glm5.3 / max），请初始化 .workflow/（保留原仓 AGENTS.md 不动，用 .agents/rules/agent-workflow.md 本地忽略并存），并拉起裁决会话结合本仓现有 README/构建清单、v1.2.0 实测度量基线与刚敲定的范围外清单，起草首份全局风险契约。
   ```
3. **主窗口拍板定稿 → 按 `S2 / S3` 轨道分流推进**：
   - 若为 **`S2`**：回复 `按推荐确认，开始写 v1.3.0`，主会话改业务代码并按 `v1.2.0..当前工作树` 跑 `rc1` 增量评审；
   - 若为 **`S3`**：回复 `按推荐确认止血版契约，开始 C1 第一阶去重定靶`，主会话按下方 3.3 的轨道二逐阶闯关。

### 3.3 `S3` 深度净空闯关（轨道二）与 `S2` 常规演进

- **`S3` 项目的 `C1 → C2 → C3` 串行深度净空（每阶必须拿到 `PASS` 才进下一阶）**：
  1. **`C1`（L1 基线去重）**：`simplify-l1` 单层只读深扫 → 裁决锁单 → 编写去重施工 → **`c1-rc1` 独立评审与裁决签发 `PASS`** → 冻结干净基线 1；
  2. **`C2`（L2 剥离极端防御与测试）**：在基线 1 上跑 `simplify-l2` 深扫 → 裁决核对不伤 `M/R` 底线后锁单 → 成套切除 `X` 类防御、对抗测试与测试注入钩子 → **`c2-rc1` 独立评审实测 `M/R` 零受损并由裁决签发 `PASS`** → 冻结脱水基线 2；
  3. **`C3`（L3 结构除腐与演进重塑）**：在脱水基线 2 上结合下一阶段方向跑 `simplify-l3` 深扫 → 跨模块重整先写入 `<project>-blueprint.md`（严禁混入新业务功能）→ 结构理顺施工 → **`c3-rc1` 完整门禁评审与裁决签发 `PASS`** → 裁决将契约更新为 `S2 健康存量` 并收紧棘轮预算，正式毕业转入常规开发。
- **`S2` 项目的常规演进**：常规小版本直接沿用 `已定稿` 契约进入编码与 `rc1` 送审；跨大版本新增风险面时先请本对话裁决子会话做契约增量修订；版本间偶有小幅冗余时跑单轮综合 `simplify`（轨道一）顺手保养。

---

## 4. 主会话上下文节流、新开对话隔离与 `/compact` 重连

- **日常自动节流（无需拆分独立编写子会话）**：编写主会话保持唯一亲手写码人身份以确保试用微调与 `rc2` 修复时的第一作者记忆连续，同时通过三项规则剥离过程噪音——大范围只读源码检索优先下沉给宿主内置同回合只读 subagent（仅回传 `[file:line]` 事实摘要）、`/tmp` 沙盒编译测试将完整日志落临时文件（对话仅回显报错与计数摘要）、HTML 进度看板统一通过 `render-board.sh` 脚本离线生成至 `.workflow/<project>-board.html`（主会话零 HTML 上下文占用）。
- **新开主对话严格隔离 vs. 同主对话 `/compact` 重连**：
  - `.workflow/<project>-builder-handoff.md` 同时记录了当前编写主会话 `main_session_id` 与本对话专属裁决子会话 `arbiter_session_id`（标题 `arbiter: <project>`）。
  - **在同一个主对话内**执行 `/compact`（或重启 Kettu 后仍在原主对话继续输入 `读取 .workflow/<project>-builder-handoff.md 继续推进`）时，因 `main_session_id` 一致，主会话会自动接回原专属裁决子会话。
  - **当你在项目中新开一个主对话**时，因 `main_session_id` 已变，新主对话**绝不会跨对话串用旧对话名下的裁决子会话**，而是重新确认本对话三方配置，并新建全部隶属于当前新对话的 `arbiter: <project>` 与 `review: <version>-<rc> (<project>)` 子会话（项目级活契约仍从磁盘 `.workflow/<project>-risk-contract.md` 无缝继承）。
- **全部子会话保留与 8 会话上限兜底**：所有子会话（含评审、裁决及其他按需子会话）全程均保留在左侧栏不自动归档；若你在**同一个**主对话内连续跨多版本迭代、累计未归档子会话达到 Kettu 单父会话 `8` 个硬上限时，主会话会提示你手动归档部分旧会话或开启新主对话。
