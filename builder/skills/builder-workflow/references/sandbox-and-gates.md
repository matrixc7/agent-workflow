# `/tmp` 隔离沙盒配方与按技术栈分层门禁清单

> 本文件隶属于 `builder-workflow` 技能，供阶段 R 组装 `<project>-<version>-<rc>-prompt.md` 时**按目标项目实际技术栈选读嵌入**。始终根据 `capture-fingerprint.sh` 实测得到的 `nproc` 与 `/tmp` 剩余空间填入具体数值（例如 32 线程主机固定 `-j 32`），严禁在提示词中堆砌与当前项目技术栈无关的检查项。

---

## 1. 通用隔离原则与跨语言公共门禁（所有技术栈适用）

### 1.1 工作树拷贝与 `/tmp` 容量通用规则

- **工作树完整性**：当受审仓库含未提交修改或未跟踪新文件时，必须用 `cp -a <abs-repo-path> "$AUDIT_SB/src"` 复制整棵工作树（或以只读方式绑定挂载该工作树），严禁使用 `git worktree` 或从 `HEAD` 检出。
- **进阶容器/命名空间隔离（可选方式）**：若评审环境使用 Bubblewrap（`bwrap`）运行测试，应保持独立可写 `/tmp`、提供包含 `127.0.0.1 localhost` 的 `/etc/hosts` 以及与宿主机一致的 `/etc/localtime`（或固定时区）；在用户命名空间内测试 `chmod 000/0500/0600` DAC 权限拦截时，可使用 `setpriv --bounding-set=-dac_override,-dac_read_search` 避免特权能力绕过校验。
- **`/tmp` 容量管理**：多阶段构建之间及时清理临时构建缓存以防触发 `ENOSPC`；评审结束前必须执行 `rm -rf "$AUDIT_SB"` 彻底清场。

### 1.2 通用 CLI、终端、文档与隐私门禁（按项目形态选用）

- **空白差异检查**：在原仓只读执行 `GIT_OPTIONAL_LOCKS=0 git diff --check HEAD`（须退出 `0`）。
- **只读命令零副作用**：在只读目录或无写权限数据目录中验证只读命令不新建任何文件、目录、锁文件或数据库伴生文件（`-wal`/`-shm`），且不发起网络或钥匙串解锁请求。
- **凭据与路径脱敏**：针对拼写错误、误粘凭据字符串与坏配置三类代表性输入，验证 `stdout`、`stderr` 与结构化输出（如 `--json`）零明文凭据回显。
- **终端与 PTY 安全**（适用于 TUI 或交互式 CLI）：在风险契约声明的最小支持尺寸及一个常见宽屏尺寸下验证无行宽越界、无崩溃；低于最小尺寸只验证不崩溃。按键退出与 `SIGINT`/`SIGTERM` 后完整恢复备用屏与原始 `termios`（`ECHO | ICANON`）。
- **文档准确性、链接与隐私扫描**：
  - 核验新增或改动的命令选项、配置字段、行为边界与实际代码严格一致；
  - 核验全部公开文档本地相对链接与 GFM 标题锚点 100% 可解析，且中文全角感叹号（`U+FF01`）计数为 `0`（匹配仓库文风要求时）；
  - 扫描全部新增与修改文件，确认零真实个人邮箱、宿主机真实用户路径、真实账号 UUID 或私有凭据残留。

---

## 2. Node / TypeScript / Python / Go 技术栈配方

### 2.1 `/tmp` 隔离沙盒脚本

```bash
AUDIT_SB="$(mktemp -d /tmp/<project>.XXXXXX)"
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

### 2.2 分层门禁选取参考

- **Python**：
  - 轻量门禁：`ruff format --check` / `ruff check`（或项目配置的 `flake8`/`mypy`）、`pytest -n <nproc> -m "not heavy"`；
  - 完整门禁：全量 `pytest`（含重型标记用例）、打包构建校验（`python -m build` / `uv build`）与隔离虚拟环境安装冒烟、许可证与依赖锁定一致性核验。
- **Node / TypeScript**：
  - 轻量门禁：锁文件一致性安装、格式检查、`tsc --noEmit`、ESLint/Biome 检查、默认单元测试套件；
  - 完整门禁：生产打包构建（`npm run build`）、全量集成测试、依赖许可证核对与产物离线启动冒烟。
- **Go**：
  - 轻量门禁：`gofmt -l .`（输出为空）、`go vet ./...`、`go test -race -p <nproc> -short ./...`；
  - 完整门禁：全量 `go test -race ./...`、`staticcheck`/`golangci-lint`、目标平台静态编译（如 `CGO_ENABLED=0`）与二进制隔离冒烟。

---

## 3. Rust CLI / 系统工程专项配方

### 3.1 `/tmp` 隔离沙盒脚本（强制 `CARGO_INCREMENTAL=0` 控制空间）

```bash
AUDIT_SB="$(mktemp -d /tmp/<project>.XXXXXX)"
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

### 3.2 分层门禁清单

1. **格式检查**（轻量 + 完整必跑）：在沙盒副本内执行 `cargo +stable fmt --all -- --check`。
2. **Clippy 与测试套件**：
   - **轻量门禁档**：仅跑 `stable` 默认特性（及本轮改动触及的特性档）的 `cargo clippy --locked -j <nproc> --all-targets -- -D warnings` 与 `cargo test --locked -j <nproc> -- --test-threads=<nproc>`（不含 `#[ignore]` 重型测试）。
   - **完整门禁档**：根据 `Cargo.toml` 的 `rust-version`（MSRV）与 `[features]` 组合，覆盖 `stable` 与精确 `MSRV` 各特性档的 Clippy `-D warnings`（另补 `stable --release --bins --lib` Clippy）与全量测试（含 `--include-ignored` 重型测试）；精确记录每档 `passed / failed / ignored / filtered` 计数，确认真实 PTY 或私有 `dbus-daemon` 用例零静默跳过。
3. **供应链与许可证合规**（完整门禁档，或改动依赖时必跑）：
   - 执行 `cargo deny --offline --locked check` 与 `cargo audit --no-fetch`，记录离线库快照日期，并核验 `LICENSE` 文件 SHA-256 与基线一致。
4. **双架构纯静态发布构建与隔离冒烟**（仅完整门禁档执行；适用于发布静态二进制的项目）：
   - 构建配置的发布目标（如 `x86_64-unknown-linux-musl` 与 `aarch64-unknown-linux-musl` via `cargo zigbuild --release --locked`）；
   - 使用 `readelf -lW` / `readelf -dW` 验证 `PT_INTERP = 0`、`NEEDED = 0`，使用 `strings -a` 确认 Release 产物已编译移除测试专用故障注入钩子；
   - 分别在原生架构与 `qemu-aarch64-static` 上执行隔离冒烟。
5. **`systemd` 用户单元语法校验**（适用于自动生成 unit 的项目）：
   - 在隔离沙盒中生成 unit 文件并通过 `/usr/bin/systemd-analyze --user --man=no --generators=no verify <unit>` 校验，严禁触碰宿主机真实 `~/.config/systemd` 或执行真实 `systemctl --user`。
