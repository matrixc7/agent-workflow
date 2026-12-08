# Kettu 桌面端单窗口落地指南：从新项目到存量工程实操

> 当你在 **Kettu 桌面端**中运行本工作流时，Agent 会自动检测到 `kettu` MCP 服务并加载 [`kettu-dispatch.md`](../shared/kettu-dispatch.md)：你全程只需在 **1 个编写主会话窗口**中对话，跨会话只读评审、异构裁决分诊、`/tmp` 报告回收、一次性评审窗口归档以及右侧栏看板更新全部在后台自动完成。本文面向零基础使用者拆解本机准备、界面设置、新项目落地与存量项目引入风险契约的每一个物理细节。

---

## 1. 动手前的三项关键准备（决定运行是否顺畅）

1. **一次性复制技能到本机运行时目录**：
   - 在还没有生成业务仓 `AGENTS.md` 的开局阶段，新建会话依靠全局技能目录发现 `builder-workflow`。首次使用（或更新本仓库后）在终端执行：
     ```bash
     mkdir -p ~/.gemini/config/skills
     cp -r ~/agent-workflow/builder/skills/* ~/.gemini/config/skills/
     cp -r ~/agent-workflow/arbiter/skills/* ~/.gemini/config/skills/
     ```
   - 担任只读评审的 Codex 运行时保持**零安装配置**，无需复制任何文件。
2. **把目标仓库作为 Kettu 左侧栏的独立 Project 打开**：
   - **底层原因**：Kettu 的**右侧栏 Artifact 看板**、**`project` 级持久化记忆**、工作区 `AGENTS.md` 自动加载，以及 `start_session` 子会话默认继承的工作目录，全部绑定在当前会话所属的 Kettu Project 上。
   - 若是**全新项目**，不要在主目录 Project 里直接开聊：先在终端执行 `mkdir -p ~/my-tool && git -C ~/my-tool init -b main`，在 Kettu 左侧栏将该目录添加为独立 Project，再在它下面新建主会话。
3. **将编写主会话的权限模式（Mode）设为 `auto`（或 Full access）**：
   - **底层原因**：主会话在后台拉起 `arbiter: <project>` 子会话时省略了 `mode` 参数以继承主会话权限。若主会话处于每步需手动点击卡片批准的保守模式，裁决子会话在后台写 `.workflow/` 或跑 [`lint-handoff.sh`](../shared/scripts/lint-handoff.sh) 时会静默停在左侧栏它自己的窗口里等待点击批准。
   - 主会话开启自动执行权限后，后台裁决才能无人值守跑完自动回调；而评审子会话因为显式硬传了 `mode: "read-only"`，依然由宿主层强制锁死只读，不会误改业务代码。

```mermaid
flowchart LR
    U["维护者 (仅在主窗口对话)"] <--> B["编写主会话 (builder-workflow)"]
    B -->|"start_session (mode=read-only) + 跑完自动 archive_session"| R["评审子会话 (review: <version>-<rc> (<project>))"]
    B <-->|"start_session / send_message 长期复用"| A["裁决子会话 (arbiter: <project>)"]
    B -->|"create_artifact / update_artifact (edits) + read_comments"| K["右侧栏单活看板 (board: <project>)"]
```

---

## 2. 场景一：全新项目从 0 到 `v0.1.0` 发版的具体落地

1. **多轮只读探索**：在 Kettu 目标项目下新建 1 个 Antigravity 主会话（权限 `auto`），发出初步想法并注明“先做只读取证和方案推敲，不要写业务代码”；来回探讨摸清底层事实并砍掉臃肿设计。
2. **一句话触发立项与契约起草**：
   ```text
   方案定了。请按 builder-workflow 进入立项（目标版本 v0.1.0；评审固定用 Codex 的 gpt-6.2-sol，裁决固定用 claude-opus-5-5，记入项目记忆）。
   ```
   - **后台自动发生的 4 件事**：① 在仓内建好 `.workflow/{rc,archive}`、`AGENTS.md`（写入 `.git/info/exclude`，`git status` 保持全空）与 `<project>-blueprint.md`；② 调用 `remember(layer="project")` 存入模型绑定与环境事实；③ 左侧栏自动拉起 `arbiter: <project>` 起草 `<project>-risk-contract.md`（`草案`）并跑通 `lint-handoff.sh`；④ 裁决回调后，**右侧栏自动弹出《`board: <project>`》看板**展示契约草案与推荐项。
3. **确认契约并原地编码**：查看右侧栏看板（可直接在文字上划词留批注），在主窗口回复 `按推荐确认，开始实现 v0.1.0`。主会话通知裁决定稿契约后，在当前窗口写完代码并在 `/tmp` 沙盒跑通本地测试、运行 [`defense-metrics.sh`](../shared/scripts/defense-metrics.sh) 写入基线。
4. **一键跑完“只读评审 → 归档清理 → 裁决分诊”两跳**：你在终端试用核心命令满意后，在主窗口发送 `开始 rc1 评审`。主会话自动完成：
   - 采集紧凑冻结指纹生成 `rc1-prompt.md` → 拉起 `mode: "read-only"` 评审子会话（`review: v0.1.0-rc1 (<project>)`）；
   - 评审在 `/tmp` 沙盒实测完回调 → 主会话自动拷回 `/tmp/` 报告（如有）、**立即调用 `archive_session` 归档关掉该评审窗口**、不自行分诊直接 `send_message` 转交 `arbiter: <project>`；
   - 裁决验零漂移、过滤掉 `X` 类极端脑洞写出 `rc1-decision.md`（`待确认`）回调 → **右侧栏看板自动翻新为 `rc1` 分诊表**等待你拍板。
5. **原地修复放行与发版复盘**：
   - 若为 `HOLD`：回复 `按推荐确认`，主会话保留完整编码记忆原地最小修复并自动跑 `rc2` 复签；
   - 获得 `PASS` 后：主会话冻结业务代码、仅做机械升版，在 `/tmp/<project>-v0.1.0-release/` 备齐产物与终端发布命令；你在终端亲自完成提交推送与 GitHub Release 后，回主窗口说一句 `v0.1.0 已发布`，主会话自动呼叫裁决完成五分钟复盘并刷新右侧看板。

---

## 3. 场景二：已有存量项目首次引入风险契约与后续版本演进

面对已经有数千行历史代码、已发过历史版本（如 `v1.2.0`）、甚至根目录已有自有 `AGENTS.md` 的存量仓库，**绝对不要等新版本代码改完了才补契约**，也**无需为常规迭代强行虚造一份全仓 `blueprint.md`**。按以下顺序落地：

### 3.1 引入时机与三项合成输入

- **精确引入时机**：在存量仓库处于**干净已发布基线**（如 `v1.2.0` Tag 或当前干净 `HEAD`）时，在动手修改新版本（如 `v1.3.0`）的**第一行业务代码之前**，先建立项目级全局 `<project>-risk-contract.md`。
- **首份全局风险契约的三项真实来源**：
  1. **存量公开承诺逆向盘点**：裁决子会话直接只读扫描存量仓的 `README.md`、`docs/`、构建清单（如 `Cargo.toml`/`pyproject.toml`/`package.json`）及核心安全/持久化入口，提取既有支持平台与安全底线（若老文档存在过度绝对化表述，在推荐表提请你收紧）。
  2. **干净基线实测棘轮起点（绝不盲套新项目默认数值）**：先在干净基线跑一次 `defense-metrics.sh <abs-repo-path>` 与默认测试测耗时。例如存量代码当前测试/生产比已是 `1.15`、历史遗留编号测试已有 `14` 个，契约第 5 节预算即以实测值为起点定为“本版比值不超过 `1.20`、违规命名测试只减不增 `≤ 14`”，防止首轮门禁假报警。
  3. **本版不做边界与陈年不修项**：把本次 `v1.3.0` 探讨砍掉的特性划入契约第 3 节“范围外”；把你已知不打算修的老代码历史边缘问题提前填入第 7 节“已接受风险台账”，防止评审拿陈年边缘点阻断本版发布。

### 3.2 存量项目首次接入的三步操作

1. **打开存量项目做只读摸底**：在 Kettu 左侧栏打开该存量项目新建主会话（权限 `auto`），发送：
   ```text
   这是已发到 v1.2.0 的存量项目，下一版 v1.3.0 我想做 XX。请先只读摸清相关老代码结构，并跑一次当前干净基线的 defense-metrics.sh，不要改代码，我们先敲定 v1.3.0 范围与明确不做边界。
   ```
2. **零侵入初始化并拉起裁决起草全局契约**：聊定边界后发送：
   ```text
   方案定了。这是存量项目首次接入 builder-workflow，请初始化 .workflow/（保留原仓 AGENTS.md 不动，用 .agents/rules/agent-workflow.md 本地忽略并存），并拉起裁决会话结合本仓现有 README/构建清单、v1.2.0 实测度量基线以及刚才敲定的 v1.3.0 不做边界，起草首份全局风险契约。
   ```
3. **右侧看板拍板定稿 → 开始改码**：审阅右侧栏弹出的契约草案（补充任何历史已知不修项），回复 `按推荐确认，开始写 v1.3.0`。契约定稿后主会话才开始改业务代码，后续 `rc1` 自动按 `v1.2.0..当前工作树` 做增量只读评审。

### 3.3 存量项目接入后的三种后续演进

- **常规后续小版本（如 `v1.3.1`、`v1.4.0`，未新增风险面）**：`.workflow/<project>-risk-contract.md` 已处于 `已定稿` 状态，直接跳过立契约环节进入编码与 `rc1` 送审。
- **跨大版本新增全新风险面（如离线工具新增网络同步）**：改码前主会话先通过 `send_message` 请常驻裁决子会话在原契约上做增量条款修订草案，右侧看板确认后再开写。
- **已严重过度防御的老项目专门“减肥瘦身（流程 C）”**：先不加新功能，按 3.2 定稿一份“止血版风险契约”（将老代码里防同 UID 篡改、防持续故障注入自动回填等过度机制明确划入第 3 节“范围外”），随即让裁决子会话对照契约在**第 8 节拟定三批拆除计划**，确认后由主会话分批安全删减臃肿代码。

---

## 4. 主会话上下文节流、`/compact` 与重启 Kettu 后的无损重连

- **日常自动节流（无需拆分独立编写子会话）**：编写主会话保持唯一亲手写码人身份以确保试用微调与 `rc2` 修复时的第一作者记忆连续，同时通过三项规则剥离过程噪音——大范围只读源码检索优先下沉给宿主内置同回合只读 subagent（仅回传 `[file:line]` 事实摘要）、`/tmp` 沙盒编译测试将完整日志落临时文件（对话仅回显报错与计数摘要）、右侧看板演进优先走 `update_artifact(edits=[...])` 局部增量替换。
- **`/compact` 与跨重启恢复**：`.workflow/<project>-builder-handoff.md` 中持久保存了常驻裁决子会话 ID（标题 `arbiter: <project>`）与右侧看板 `artifact_id`（标题 `board: <project>`）。上下文偏高时说一句 `刷新 builder-handoff 准备压缩` 后执行 `/compact`（或重启 Kettu 新开主会话），首句只需发送 `读取 .workflow/<project>-builder-handoff.md 继续推进`，主会话即会自动通过 `list_sessions` 与 `list_artifacts` 重新接回原裁决子会话与右侧看板。
