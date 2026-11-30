# 评审提示词模板、沙盒配方与门禁清单

编写 `<project>-<version>-r<N>-prompt.md` 时按需选用以下模板与配方。落盘前必须将所有尖括号占位符替换为受审仓库与 [`capture-fingerprint.sh`](../../../../shared/scripts/capture-fingerprint.sh) 的真实只读输出，严禁保留占位符或虚构数据；正文保持平稳客观陈述语气，不使用中文全角感叹号（`U+FF01`）。

> **通用硬约束（所有原型）**
> - 候选范围之后必须有“风险契约与已接受风险”小节：写明 `<project>-risk-contract.md` 绝对路径，并声明“契约‘范围外’与‘已接受风险台账’中的场景只记观察，不得作为 HOLD 依据，不要求修复或补测试”。
> - 交付报告一节必须写明结论规则：“仅 M/R 类 P0/P1 与机械门禁失败可导致 HOLD；P2 不阻断放行；X/D 不阻断放行。”现实性分级（M/R/X/D）定义见 [`realism-and-disposition.md`](../../../../shared/realism-and-disposition.md)（`~/agent-workflow/shared/realism-and-disposition.md`）。
> - 修复说明与核验项禁止全称承诺措辞（`全部分支`、`全程`、`全生命周期`、`无盲区`、`任意时刻`、`无论……均`、`绝不`、`100%`）；每个销账项只要求“原始触发场景复现 + 一条正常对照”。
> - 复签原型写明：未改动代码上的新发现仅在属于 M/R 类 P0/P1 时报告。
> - 文件位置：提示词与报告统一带项目名前缀（`<project>-<version>-r<N>-{prompt,report,decision}.md`），位于受审仓库内被 Git 忽略的 `.workflow/rounds/`。只读红线必须写明“仓库内唯一允许写入的位置是本轮报告文件；无法写入时改存 `/tmp/<project>-<version>-r<N>-report.md` 并回报路径”。
> - 启用裁决 Agent 的项目：原型、门禁档位与销账验收项以已确认裁决单第 5 节为准，原样写入；交付报告小节末尾必须写明本轮对应的 `<abs-decision-path>`（`<repo>/.workflow/rounds/<project>-<version>-r<N>-decision.md`），要求评审方收工回复时附带转交裁决会话的下一棒指令块。
> - 交接指令中的 `<abs-discipline-path>` 固定展开为真实路径 `/home/<user>/agent-workflow/reviewer/reviewer-discipline.md`。
> - 交接前必须通过 [`lint-handoff.sh`](../../../../shared/scripts/lint-handoff.sh)。

---

## 一、五类评审原型模板

### A. `round-signoff`（多轮定点复签 / 最终发版复签）

适用于上一轮评审给出 `HOLD` 或 `FAIL` 后，完成定点修复并重新冻结的候选复签，以及发版前的最终只读复签。

```markdown
# `<project>` `<version/round>` 独立只读复签提示词（只读评审 Agent 专用）

> **使用方式**：新建一个干净的只读评审 Agent 会话（工作区为 `<workspace-dir>`），直接发送：  
> `请严格按照 <abs-prompt-path> 对 <abs-repo-path> 执行 <version/round> 冻结候选的独立只读复签，并严格遵循 <abs-discipline-path> 的评审执行纪律；除本轮报告文件外不得写入仓库，完成后将报告保存至 <abs-report-path>，并在回复末尾给出转交裁决会话的下一步指令。`

---

请你担任**独立第三方发版签核与安全评审员（Independent Release & Security Auditor）**，参照上一轮评审报告 `<prior-report-path>`（`<prior-verdict>`，`<prior-counts>`）、上一轮提示词 `<prior-prompt-path>`、交接/蓝图基线 `<baseline-doc-paths>`（如有）及评审纪律 `<abs-discipline-path>`，对 `<abs-repo-path>` 当前冻结候选按风险契约 `<abs-risk-contract-path>` 执行**独立只读复签与发版放行判断**。

### 候选范围与本轮定点修复说明

- 基线提交：`HEAD = <40-char-sha>`（说明已发布的基线版本或前序状态）。
- 当前工作区状态：`<N> 个已跟踪文件修改、<M> 个未跟踪新增文件（<untracked-list>），合计 <N+M> 项工作区变更`（或`干净工作树`）。
- 与上一轮冻结态的差异拆分（多轮复签必填）：
  - 本轮仅新修改 `<K>` 个文件（`<round-changed-files>`）；
  - 其余 `<U>` 个上一轮已验证候选文件以及 `<B>` 个基线文件（如 `LICENSE`、`Cargo.toml`、`Cargo.lock`）SHA-256 应与上一轮报告保持逐字节一致。
- 本轮定点修复/改动摘要（逐条对应真实 diff 与上轮发现编号）：
  1. **`<Finding-ID>`（`<严重度>` · `<主题>`）**（`<files>`，`<symbols/lines>`）：<根因闭合方式、不变量与边界行为>。
  2. **`<测试与文档同步>`**（`<files>`）：<新增单测、集成回归与文档口径更新>。
- **SOP 与范围边界声明**（如有）：
  - 按项目发版 SOP，版本清单文件（如 `Cargo.toml` / `Cargo.lock`）与安装示例仍保持预升版 `<prev-ver>`，将在本轮复签 `PASS` 后另行执行纯机械升版至 `<next-ver>` 与正式封包，请勿将预升版计为缺陷。
  - 已明确的产品边界与延后项（不作为本轮放行门槛）：<逐条列明>。

### 风险契约与已接受风险

- 风险契约：`<abs-risk-contract-path>`。契约“范围外”清单与“已接受风险台账”中的场景只记观察，不得作为 HOLD 依据，不要求修复或补测试，不重复报告。
- 防御度量（`defense-metrics.sh` 输出，对比 `<prev-tag>`）：<原样粘贴>。请在报告中用一句话判断本轮改动量是否与所修问题相称。

---

## 一、只读红线、冻结指纹核验与隔离沙盒要求

1. **受审工作区与既有档案绝对只读保护（最高优先级纪律）**
   - 严禁在 `<abs-repo-path>` 或任何既有交接、蓝图与历史评审档案（含前序轮次报告、提示词与裁决单）中修改、新建或删除任何文件；严禁执行 Git 写操作、升版、封包、提交、推送、打标签或发布。
   - **唯一写入例外**：仓库内唯一允许写入的位置是本轮报告文件 `<abs-report-path>`（位于被 Git 忽略的 `.workflow/rounds/`，不影响下列冻结指纹）。无法写入时改存 `/tmp/<report-file-name>` 并在回复中给出路径。
   - **特别注意**（存在未提交或未跟踪改动时必填）：`<untracked-files>` 为未跟踪新文件，不包含在 `git diff HEAD` 内，也不存在于 `HEAD` 中。准备沙盒副本时必须完整拷贝整个工作树（`cp -a`，严禁使用 `git worktree` 或从 `HEAD` 检出），否则会遗漏本轮候选改动。
   - 评审开始前与清理沙盒结束前，均须在 `<abs-repo-path>` 核验下列冻结指纹逐字节完全一致（零仓内构建目录、零工作区漂移）：
     <原样粘贴 capture-fingerprint.sh 输出的完整 bash 指纹核验块>

2. **宿主机绝对隔离与一次性沙盒要求**
   - 严禁读取、触碰或修改宿主机真实的凭据目录、应用数据目录、桌面会话总线、系统钥匙串、用户级服务管理器或生产网络接口。
   - 宿主机实测资源：`nproc = <nproc>`，`/tmp` 状态 `<tmp-info>`。
   <粘贴下方第二节对应技术栈的沙盒模板>

3. **实证与脱敏规范**
   - 禁止沿用历史报告测试计数、旧 ELF 或作者自检结论替代本轮实测，须严格区分本轮实测证据、源码确认结论、条件性风险与未验证边界。
   - 报告与合成夹具严禁出现真实个人邮箱、宿主机真实用户路径、真实账号 UUID 或私有凭据，统一使用 `alice@example.com`、`bob@example.com`、`acc-0001` 等标准占位符与中性防御性测试命名（`synthetic_*`、`fixture`）；正文采用平稳客观陈述语气且零中文全角感叹号（`U+FF01`）。

---

## 二、独立复签核验任务

### 任务 1：上轮阻断项销账复核、原始场景复现与未改动文件一致性核对

请逐行核对本轮改动的 `<round-changed-files>`，并在仓库外用最小合成夹具独立复现：

1. **源码复核**：
   - <逐条写清本轮改动的文件、函数、行号范围，以及它处理的原始触发场景；只描述改了什么，不写覆盖范围承诺>。
2. **原始场景复现与正常对照**：
   - **复现**：按上一轮报告中的原始触发条件 `<一句话>` 独立复现，确认问题不再出现（记录命令、退出码、关键输出）。
   - **对照**：`<一条正常路径>` 行为不变。
   - 不要求为本项另建异常输入矩阵、终端尺寸矩阵或故障注入矩阵。
3. **未改动文件一致性核对**：
   - 确认除本轮改动的 `<K>` 个文件外，其余 `<U>` 个候选文件与 `<B>` 个基线文件的 SHA-256 与上一轮报告逐条一致。
   - 本轮未改动的代码上，新发现仅在属于 M/R 类 P0/P1 时报告。

### 任务 2：门禁复验（档位：`<轻量 / 完整>`）

<按 SKILL 阶段一门禁分层，从下方第三节粘贴对应档位的门禁清单>

### 任务 3：评审收工与零漂移确认

- 彻底删除一次性 `/tmp/<tag>.*` 沙盒及其中的全部临时构建产物、缓存与合成夹具。
- 再次在 `<abs-repo-path>` 逐项复核第一节冻结指纹，确认评审前后逐字节完全一致。

---

## 三、交付报告要求与收工下一棒指令

请将独立复签报告保存至 `<abs-report-path>`（这是唯一允许写入的位置；切勿修改仓库其他内容或任何历史档案；写入失败时改存 `/tmp/<report-file-name>` 并回报路径），内容须严格遵循评审执行纪律并包含：

1. **最终放行结论（Final Verdict）**：`PASS`（准予进入下一步或机械升版封包）或 `HOLD`。仅 M/R 类 `P0`/`P1` 与机械门禁失败可导致 `HOLD`；`P2` 不阻断放行；`X`/`D` 不阻断放行。每条发现标注严重度、现实性（M/R/X/D，定义见 `/home/<user>/agent-workflow/shared/realism-and-disposition.md`）、触发条件、`[file:line]`、最小修法与预估改动量；`P2` 最多 5 条，观察项最多 5 条且每条一行；注明 `P0` / `P1` / `P2` 计数与实测/未验证边界声明。
2. **任务 1 逐项销账表**（原始场景复现与正常对照的命令、退出码、观察输出，以及未改动文件哈希一致性结果）。
3. **任务 2 门禁实录表**（按本轮档位逐项记录通过/失败/忽略/过滤计数与结果）。
4. **评审前后冻结指纹与只读完整性复核表**。
5. **聊天回复收工输出**：报告写盘完成后，在聊天回复末尾输出一段可直接复制给**裁决会话**的代码块（若报告因只读限制改存了 `/tmp/<report-file-name>`，先在前面附一行 `cp /tmp/<report-file-name> <abs-report-path>` 命令）：
   `报告在 <abs-report-path>，请先运行 capture-fingerprint.sh 复核仓库零漂移，随后按 arbiter-workflow 流程 B 分诊并写裁决单 <abs-decision-path>。`
```

---

### B. `targeted-signoff`（极简定向复签）

适用于仅改动 1–2 个文件、只收口单个已明确窄问题的最后一轮复签，避免对源码未动的重型门禁做无谓重复，但须明确界定复测与未重跑边界。

```markdown
# `<project>` `<version/round>` 极简定向只读复签提示词（只读评审 Agent 专用）

> **使用方式**：新建一个干净的只读评审 Agent 会话（工作区为 `<workspace-dir>`），直接发送：  
> `请严格按照 <abs-prompt-path> 对 <abs-repo-path> 执行 <version/round> 候选的极简定向只读复签，并严格遵循 <abs-discipline-path> 的评审执行纪律；除本轮报告文件外不得写入仓库，完成后将报告保存至 <abs-report-path>，并在回复末尾给出转交裁决会话的下一步指令。`

---

请你担任**独立第三方发版签核员**，承接上一轮复验报告 `<prior-report-path>`（剩余唯一待销账项：`<Finding-ID>`）及评审纪律 `<abs-discipline-path>`，对 `<abs-repo-path>` 执行**极简定向只读复签**。

### 一、本次修订范围与更新后冻结指纹

- 自上一轮冻结快照起，本轮**仅修改 `<1–2 files>`**（简述最小修复内容），其余 `<U>` 项候选变更与基线文件（`<invariants>`）SHA-256 逐字节未变。
- **范围裁剪声明**：请聚焦核验 `<Finding-ID>` 闭环及下方指定的必要回归；<明确指出哪些已通过且源码未动的模块/外部检查本轮无需重跑，若本次改动触及发布二进制则须明确说明最小或完整重建要求>。
- 风险契约：`<abs-risk-contract-path>`。契约“范围外”与“已接受风险台账”中的场景只记观察，不得作为 HOLD 依据；本轮未改动代码上的新发现仅在属于 M/R 类 P0/P1 时报告。
- 评审开始前与清理沙盒结束前，均须在 `<abs-repo-path>` 核验下列指纹逐字节匹配、零构建目录、零漂移（如含未跟踪文件须 `cp -a` 完整拷贝工作树，严禁 `git worktree`）：
  <原样粘贴 capture-fingerprint.sh 输出的完整 bash 指纹核验块>

### 二、隔离纪律与定向核验清单

- **只读与宿主机隔离**：仓库内唯一允许写入的位置是本轮报告文件 `<abs-report-path>`，严禁修改 `<abs-repo-path>` 其他内容或任何既有档案；在一次性 `/tmp/<tag>.XXXXXX` 沙盒中隔离运行（`nproc = <nproc>`，`/tmp` 状态 `<tmp-info>`），收工前彻底删除临时目录。
- **核验 1（`<Finding-ID>` 闭环复核与正反实测）**：
  - 源码复核：<精确文件、符号、不变量>。
  - 独立复现与正常对照：<原始触发条件的复现命令、预期退出码与状态不变断言；一条正常路径对照>。
- **核验 2（未变动文件一致性与必要回归门禁）**：
  - 核对未变动的 `<U>` 个文件 SHA-256 与上一轮报告逐条一致。
  - <列出本轮确需执行的最小或受影响编译、Lint、单测/集成测试与必要的二进制冒烟命令>。

### 三、精简复签报告与收工下一棒指令

请将精简复签报告写入 `<abs-report-path>`（唯一允许写入的位置，不覆盖历史报告、零 `U+FF01`、零真实隐私信息；写入失败时改存 `/tmp/<report-file-name>` 并回报路径），包含：

1. **最终签核结论**：`PASS` 或 `HOLD`，注明 `P0`/`P1`/`P2` 计数及本轮定向边界。仅 M/R 类 P0/P1 与机械门禁失败可导致 HOLD；P2 不阻断放行；X/D 不阻断放行。
2. **`<Finding-ID>` 闭环复测实录**（正反对照命令、退出码与观察结果）。
3. **指定门禁实录、未改动文件哈希核对结果与清理后冻结指纹零漂移对照表**。
4. **聊天回复收工输出**：在回复末尾输出转交裁决会话的代码块：`报告在 <abs-report-path>，请先运行 capture-fingerprint.sh 复核仓库零漂移，随后按 arbiter-workflow 流程 B 分诊并写裁决单 <abs-decision-path>。`
```

---

### C. `incremental-review`（自基线版本以来的首次增量评审）

与 `round-signoff` 共享相同的只读、隔离、门禁骨架与收工下一棒指令要求，关键差异如下：

- 在“候选范围”中同时绑定**上一已签核基线提交/Tag**与**当前 `HEAD` + 工作区变更**，防止遗漏基线之后已提交但尚未评审的中间补丁。
- 将第二节按功能模块拆分为多个带编号的专项审查任务（每项含“源码复核”与“主路径及一条代表性失败路径的独立实测”两段，失败路径须属于风险契约“范围内”）。
- 结论可选用 `PASS` / `CONDITIONAL PASS` / `HOLD` / `FAIL`，并配套对应档位门禁。

---

### D. `full-audit`（冷启动 / 大里程碑全仓审计）

与 `round-signoff` 的关键差异如下：

- 增加**对照基准文档与代码源**章节：列出 `<project>-blueprint.md`、历史缺陷台账、上游只读参考仓及其冻结基线提交（要求核验上游仓零修改）。
- 将第二节组织为编号**深水区审计维度**（如：构建与公开发版就绪度、凭据安全与对抗输入、锁序/原子持久化/崩溃恢复、鉴权/网络/代理边界、核心算法保真度、进程/守护状态机、测试套件比例审计：识别重复覆盖、按评审编号堆叠的场景剧本测试与拖慢门禁的重型测试，给出合并或删除建议）。各维度只覆盖风险契约“范围内”承诺；范围外场景最多列 5 条一行观察。
- 第三节采用三档结论：**`PASS`** / **`CONDITIONAL PASS`** / **`FAIL`**，逐条输出 `[file:line]` 分级发现清单（`P0`/`P1`/`P2`）、契约核验矩阵及收工转交裁决会话指令块。

---

### E. `simplification-review`（静态复杂度、重复度与安全边界复盘）

编写精简复盘提示词时必须显式写入以下边界与分类结构：

- **定位声明**：明确写明“本次为静态架构与复杂度复盘，面向维护者与后续编写 Agent，**不是发版放行签核，也不授权删除功能、修改仓库文件或削弱历轮已证实的安全不变量**”。
- **基线与资料范围**：绑定当前冻结 `HEAD` 与工作区指纹，注明可对照的历史评审报告、路线图与 `<project>-builder-handoff.md`（说明归档压缩包与原始 CI 日志仅作清点，不批量展开重跑）。
- **三类强制输出结构**：
  - **`A` 类（保持现有契约的内部精简）**：确证重复点 `[file:line]`、具体改法、省掉了哪次重复工作、原有安全不变量由哪条路径继续承担，以及定向回归验收标准。
  - **`B` 类（需维护者决策的行为或支持范围取舍）**：说明收益、用户可见代价与可选方案，严禁以“顺手整理”名义混入必修项。
  - **`C` 类（不可为减行数而删除的安全保护）**：点明高价值防线及其历史实测依据，防止后续重构误删。
- **行动排序建议与收工指令**：给出清晰的低风险实施批次顺序与停止点，并在回复末尾输出转交裁决会话审定分批计划的指令块。

---

## 二、一次性 `/tmp` 隔离沙盒模板

始终根据 `capture-fingerprint.sh` 实测得到的 `nproc` 与 `/tmp` 剩余空间填入具体数值（例如 32 线程主机固定 `CARGO_BUILD_JOBS=32`、`-j 32`、`--test-threads=32`），并保留 `CARGO_INCREMENTAL=0` 以控制空间占用。

### Rust / Cargo + 系统 CLI 隔离沙盒

```bash
AUDIT_SB="$(mktemp -d /tmp/<tag>.XXXXXX)"
export CARGO_HOME="${CARGO_HOME:-$HOME/.cargo}"
export RUSTUP_HOME="${RUSTUP_HOME:-$HOME/.rustup}"
export PATH="$CARGO_HOME/bin:/usr/bin:/bin"
export HOME="$AUDIT_SB/home"
export XDG_DATA_HOME="$AUDIT_SB/data"
export XDG_CACHE_HOME="$AUDIT_SB/cache"
export XDG_CONFIG_HOME="$AUDIT_SB/config"
export XDG_RUNTIME_DIR="$AUDIT_SB/run"
export TMPDIR="$AUDIT_SB/tmp"
export DBUS_SESSION_BUS_ADDRESS="unix:path=$AUDIT_SB/run/no-bus"
export NO_PROXY='*'
export CARGO_BUILD_JOBS=<nproc>
export CARGO_INCREMENTAL=0
export CARGO_TARGET_DIR="$AUDIT_SB/target"
mkdir -p "$HOME" "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME" "$XDG_RUNTIME_DIR" "$TMPDIR"
cp -a <abs-repo-path> "$AUDIT_SB/src"
```

补充操作要点（按项目需要写入提示词）：

- **工作树完整性**：当受审仓库含未提交修改或未跟踪新文件时，必须用 `cp -a <abs-repo-path> "$AUDIT_SB/src"` 复制整棵工作树，或以只读方式绑定挂载该工作树，严禁使用 `git worktree` 或从 `HEAD` 检出。
- **Bubblewrap（`bwrap`）进阶隔离**：若评审环境使用 `bwrap` 运行测试，应保持独立可写 `/tmp`、提供包含 `127.0.0.1 localhost` 的 `/etc/hosts` 以及与宿主机一致的 `/etc/localtime`（或固定时区），避免回环端口测试、日期/跨午夜统计测试或 `PrivateTmp` 校验产生假阴性。
- **非特权 DAC 权限测试**：在用户命名空间内验证 `chmod 000` / `0500` / `0600` 权限拦截时，使用 `setpriv --bounding-set=-dac_override,-dac_read_search` 避免特权能力绕过权限校验。
- **`/tmp` `tmpfs` 容量管理**：执行 MSRV、Release Clippy 或双架构 `musl` 交叉构建后，及时清理对应的临时 `target/` 子目录以防触发 `ENOSPC`（`os error 28`）；评审结束前执行 `rm -rf "$AUDIT_SB"` 彻底清场。

### Node / TypeScript / Python / Go 隔离沙盒

```bash
AUDIT_SB="$(mktemp -d /tmp/<tag>.XXXXXX)"
export HOME="$AUDIT_SB/home"
export XDG_DATA_HOME="$AUDIT_SB/data"
export XDG_CACHE_HOME="$AUDIT_SB/cache"
export XDG_CONFIG_HOME="$AUDIT_SB/config"
export XDG_RUNTIME_DIR="$AUDIT_SB/run"
export TMPDIR="$AUDIT_SB/tmp"
export npm_config_cache="$AUDIT_SB/npm-cache"
export PIP_CACHE_DIR="$AUDIT_SB/pip-cache"
export GOCACHE="$AUDIT_SB/go-build"
export GOPATH="$AUDIT_SB/gopath"
export NO_PROXY='*'
mkdir -p "$HOME" "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME" "$XDG_RUNTIME_DIR" "$TMPDIR"
cp -a <abs-repo-path> "$AUDIT_SB/src"
```

---

## 三、按技术栈裁剪的门禁检查清单

仅选用与目标项目实际匹配的门禁项，禁止在提示词中堆砌与当前项目无关的检查。

### Rust CLI / 系统工程门禁

1. **格式与空白差异**：
   - 在沙盒副本内执行 `cargo +stable fmt --all -- --check`；
   - 在原仓只读执行 `GIT_OPTIONAL_LOCKS=0 git diff --check HEAD`（须退出 `0`）。
2. **多工具链多特性 Clippy 与全量测试**（仅完整门禁档执行；轻量门禁档只跑 stable 默认特性的 Clippy 与测试，不含 `#[ignore]` 重型测试）：
   - 根据 `Cargo.toml` 的 `rust-version`（MSRV）与 `[features]` 组合，覆盖 `stable` 与精确 `MSRV` 的各特性档（如 `--no-default-features`、指定特性子集、默认全功能），执行 `cargo clippy --locked -j <nproc> --all-targets ... -- -D warnings`（另补充 `stable` `--release --bins --lib` Clippy `-D warnings`）与 `cargo test --locked -j <nproc> --no-fail-fast ... -- --test-threads=<nproc>`。
   - 精确记录每档顶层 `passed / failed / ignored / filtered` 计数，并核实适用档的真实 PTY 与私有 `dbus-daemon` 用例均实际运行、零静默跳过。
3. **供应链与许可证合规**：
   - 执行 `cargo deny --offline --locked check`（如项目门禁允许联网查库则明确写明网络边界与环境变量清理）与 `cargo audit --no-fetch`，并记录离线库快照提交日期。
   - 核验 `LICENSE` 文件 SHA-256 与基线一致。
4. **双架构纯静态发布构建与隔离冒烟**（仅完整门禁档执行；适用于发布静态二进制的项目）：
   - 构建配置的发布目标（如 `x86_64-unknown-linux-musl` 与 `aarch64-unknown-linux-musl` via `cargo zigbuild --release --locked`）。
   - 使用 `readelf -lW` / `readelf -dW` 验证 `PT_INTERP = 0`、`NEEDED = 0`；使用 `strings -a` 核验 Release 产物中已编译移除测试专用故障注入环境变量或钩子。
   - 分别在原生架构与 `qemu-aarch64-static` 上执行隔离冒烟（涵盖核心命令、本轮新增或修复路径的负例/正例、错误脱敏与 Release 故障变量忽略验证）。
5. **`systemd` 用户单元校验**（适用于自动生成 unit 的项目）：
   - 在隔离沙盒中生成 unit 文件并通过 `/usr/bin/systemd-analyze --user --man=no --generators=no verify <unit>` 校验语法，严禁触碰宿主机真实 `~/.config/systemd` 或执行真实 `systemctl --user`。

### 通用软件 / CLI / 终端 / 文档与隐私门禁

- **只读命令零副作用**：在只读目录或无写权限数据目录中验证只读命令不新建任何文件/目录/锁文件/数据库伴生文件（`-wal`/`-shm`），且不发起网络或钥匙串解锁请求。
- **凭据与路径脱敏**：针对拼写错误、误粘凭据字符串与坏配置三类代表性输入，验证 `stdout`、`stderr` 与 `--json` 模式零明文凭据回显。
- **终端与 PTY 安全**：在风险契约声明的最小支持尺寸及一个常见宽屏尺寸下验证无行宽越界、无崩溃；低于最小尺寸只验证不崩溃。按键退出与 `SIGINT`/`SIGTERM` 后完整恢复备用屏与原始 `termios`（`ECHO | ICANON`）。
- **文档准确性、链接与隐私扫描**：
  - 核验新增或改动的命令选项、配置字段、行为边界与实际代码严格一致。
  - 核验全部公开文档本地相对链接与 GFM 标题锚点 100% 可解析，且中文全角感叹号（`U+FF01`）计数为 `0`（匹配仓库文风要求时）。
  - 扫描全部新增与修改文件，确认零真实个人邮箱、宿主机真实用户路径、真实账号 UUID 或私有凭据残留。
