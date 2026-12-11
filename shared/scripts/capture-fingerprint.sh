#!/usr/bin/env bash
# capture-fingerprint.sh — 只读采集受审仓库紧凑冻结指纹、宿主机算力与 /tmp 容量，并校验 .workflow/ 与本地规则副本的 Git 忽略状态。
# 用法：
#   bash capture-fingerprint.sh [--verbose] <abs-repo-path>
# 说明：
#   - 全程只读：使用 GIT_OPTIONAL_LOCKS=0，不修改 Git 索引、工作树或任何目标文件（兼容 git init 尚未首提的 UNBORN 空基线）。
#   - 采用紧凑工作树摘要指纹：HEAD 提交锁定基线已跟踪文件，git diff 哈希锁定已跟踪改动；未跟踪常规文件 ≤ 15 个时逐文件输出 SHA-256，> 15 个时自动折叠为单行确定性清单聚合 SHA-256（传 --verbose 可强制展开逐文件明细）。
# 退出码：
#   0 = 采集与忽略卫生校验通过
#   2 = 参数缺失或目标路径不是 Git 仓库
#   3 = .workflow/ 或未跟踪的本地工作流规则副本未被 Git 忽略（或已被误跟踪）
set -euo pipefail

VERBOSE=0
REPO_ARG=""
for arg in "$@"; do
  case "$arg" in
    --verbose|-v)
      VERBOSE=1
      ;;
    -*)
      echo "Usage: $0 [--verbose] <abs-repo-path>" >&2
      exit 2
      ;;
    *)
      if [ -z "$REPO_ARG" ]; then
        REPO_ARG="$arg"
      else
        echo "Usage: $0 [--verbose] <abs-repo-path>" >&2
        exit 2
      fi
      ;;
  esac
done

if [ -z "$REPO_ARG" ] || [ ! -d "$REPO_ARG" ]; then
  echo "Usage: $0 [--verbose] <abs-repo-path>" >&2
  exit 2
fi

REPO="$(cd "$REPO_ARG" && pwd -P)"

if ! GIT_OPTIONAL_LOCKS=0 git -C "$REPO" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "ERROR: Not a git repository: $REPO" >&2
  exit 2
fi

export GIT_OPTIONAL_LOCKS=0

if git -C "$REPO" rev-parse --verify HEAD >/dev/null 2>&1; then
  HEAD_SHA="$(git -C "$REPO" rev-parse HEAD)"
  HEAD_SHORT="$(git -C "$REPO" rev-parse --short HEAD)"
  BRANCH_NAME="$(git -C "$REPO" rev-parse --abbrev-ref HEAD 2>/dev/null || echo "detached")"
  DIFF_SHA="$(git -C "$REPO" diff HEAD | sha256sum | awk '{print $1}')"
else
  HEAD_SHA="UNBORN"
  HEAD_SHORT="unborn"
  BRANCH_NAME="$(git -C "$REPO" symbolic-ref --short HEAD 2>/dev/null || echo "unborn")"
  DIFF_SHA="$(git -C "$REPO" diff | sha256sum | awk '{print $1}')"
fi
NEAREST_TAG="$(git -C "$REPO" describe --tags --abbrev=0 2>/dev/null || true)"
PORCELAIN_COUNT="$(git -C "$REPO" status --porcelain -uall | wc -l | tr -d ' ')"
PORCELAIN_SHA="$(git -C "$REPO" status --porcelain -uall | sha256sum | awk '{print $1}')"

CPU_THREADS="$(nproc 2>/dev/null || echo 1)"
TMP_INFO="$(df -P -T -h /tmp 2>/dev/null | awk 'NR==2 {printf "fstype=%s size=%s avail=%s", $2, $3, $5}' || echo "unknown")"

echo "=== HOST PROBE ==="
echo "repo: $REPO"
echo "branch: $BRANCH_NAME"
[ -n "$NEAREST_TAG" ] && echo "nearest_tag: $NEAREST_TAG"
echo "nproc: $CPU_THREADS"
echo "tmp: $TMP_INFO"
echo ""

echo "=== BUILD ARTIFACT CHECK ==="
for d in target node_modules .pytest_cache dist build; do
  if [ -e "$REPO/$d" ]; then
    echo "PRESENT: $d (clean before freeze if required)"
  fi
done
if [ -f "$REPO/Cargo.toml" ] && [ ! -d "$REPO/target" ]; then
  echo "NO_TARGET_DIR"
fi
echo ""

echo "=== WORKFLOW & LOCAL RULE HYGIENE CHECK ==="
if [ -e "$REPO/.workflow" ]; then
  if [ -n "$(git -C "$REPO" ls-files -- .workflow | head -n 1)" ]; then
    echo "ERROR: .workflow/ contains tracked files; process documents must never be committed." >&2
    exit 3
  fi
  if git -C "$REPO" check-ignore -q .workflow/ 2>/dev/null; then
    echo "WORKFLOW_DIR: $REPO/.workflow (ignored by Git; excluded from freeze fingerprint)"
  else
    echo "ERROR: $REPO/.workflow exists but is not ignored by Git." >&2
    echo "Add '/.workflow/' to $(git -C "$REPO" rev-parse --path-format=absolute --git-path info/exclude) per ~/agent-workflow/shared/workflow-directory.md" >&2
    exit 3
  fi
else
  echo "WORKFLOW_DIR: absent"
fi

for rf in AGENTS.md CLAUDE.md GEMINI.md .agents/rules/agent-workflow.md; do
  if [ -L "$REPO/$rf" ]; then
    link_target="$(readlink "$REPO/$rf" || true)"
    case "$link_target" in
      *agent-workflow*)
        if [ -n "$(git -C "$REPO" ls-files -- "$rf" | head -n 1)" ]; then
          echo "ERROR: local workflow rule symlink '$rf' is tracked by Git; remove from index." >&2
          exit 3
        fi
        if git -C "$REPO" check-ignore -q "$rf" 2>/dev/null; then
          echo "LOCAL_RULE_FILE: $REPO/$rf -> $link_target (ignored by Git)"
        else
          echo "ERROR: local workflow rule symlink '$REPO/$rf' is not ignored by Git." >&2
          echo "Add '/$rf' to $(git -C "$REPO" rev-parse --path-format=absolute --git-path info/exclude) per ~/agent-workflow/shared/workflow-directory.md" >&2
          exit 3
        fi
        ;;
    esac
  elif [ -f "$REPO/$rf" ] && [ -z "$(git -C "$REPO" ls-files -- "$rf" | head -n 1)" ]; then
    if grep -q 'agent-workflow 工作区常驻守则' "$REPO/$rf" 2>/dev/null; then
      if git -C "$REPO" check-ignore -q "$rf" 2>/dev/null; then
        echo "LOCAL_RULE_FILE: $REPO/$rf (copied workflow rule, ignored by Git)"
      else
        echo "ERROR: untracked workflow rule copy '$REPO/$rf' is not ignored by Git." >&2
        echo "Add '/$rf' to $(git -C "$REPO" rev-parse --path-format=absolute --git-path info/exclude) per ~/agent-workflow/shared/workflow-directory.md" >&2
        exit 3
      fi
    fi
  fi
done
echo ""

python3 - "$REPO" "$HEAD_SHA" "$DIFF_SHA" "$PORCELAIN_COUNT" "$PORCELAIN_SHA" "$VERBOSE" <<'PYEOF'
import hashlib
import os
import subprocess
import sys

repo, head_sha, diff_sha, p_count, p_sha, verbose_flag = sys.argv[1:7]
verbose = verbose_flag == "1"
UNTRACKED_FOLD_THRESHOLD = 15
env = dict(os.environ, GIT_OPTIONAL_LOCKS="0")
raw = subprocess.check_output(
    ["git", "-C", repo, "status", "--porcelain=v1", "-z", "-uall"],
    env=env,
)

tracked_mod, tracked_del, untracked = [], [], []
entries = raw.split(b"\0")
i = 0
while i < len(entries):
    entry = entries[i]
    i += 1
    if not entry:
        continue
    status = entry[:2].decode("utf-8", errors="replace")
    rel = entry[3:].decode("utf-8", errors="surrogateescape")
    if status[0] in ("R", "C") or status[1] in ("R", "C"):
        if i < len(entries):
            i += 1
    if status == "??":
        untracked.append(rel)
    elif "D" in status and not os.path.lexists(os.path.join(repo, rel)):
        tracked_del.append(rel)
    else:
        tracked_mod.append(rel)

total = len(tracked_mod) + len(tracked_del) + len(untracked)
print("=== WORKTREE SUMMARY ===")
print(f"head_short: {head_sha[:7] if head_sha != 'UNBORN' else 'unborn'}")
print(f"total_entries: {total} (modified={len(tracked_mod)}, deleted={len(tracked_del)}, untracked={len(untracked)})")
if total > 0:
    print("sandbox_copy_note: Copy full working tree (cp -a) into /tmp sandbox; NEVER use git worktree or checkout HEAD.")
else:
    print("sandbox_copy_note: Clean working tree matching HEAD.")
print("")

print("=== FREEZE FINGERPRINT BLOCK (COPY INTO PROMPT) ===")
print("```bash")
print(f"cd {repo}")
if head_sha == "UNBORN":
    print("GIT_OPTIONAL_LOCKS=0 git rev-parse --verify HEAD 2>/dev/null || echo UNBORN")
    print("# 预期：UNBORN")
    print("GIT_OPTIONAL_LOCKS=0 git diff | sha256sum")
    print(f"# 预期：{diff_sha}  -")
else:
    print("GIT_OPTIONAL_LOCKS=0 git rev-parse HEAD")
    print(f"# 预期：{head_sha}")
    print("GIT_OPTIONAL_LOCKS=0 git diff HEAD | sha256sum")
    print(f"# 预期：{diff_sha}  -")
print("GIT_OPTIONAL_LOCKS=0 git status --porcelain -uall | sha256sum")
print(f"# 预期：{p_sha}  - （共 {p_count} 项变更）")

raw_others = subprocess.check_output(
    ["git", "-C", repo, "ls-files", "--others", "--exclude-standard", "-z"],
    env=env,
)
other_bytes = sorted(b for b in raw_others.split(b"\0") if b)
untracked_regular = []
for rel_b in other_bytes:
    rel = rel_b.decode("utf-8", errors="surrogateescape")
    full = os.path.join(repo, rel)
    if os.path.isfile(full) and not os.path.islink(full):
        h = hashlib.sha256()
        with open(full, "rb") as f:
            for chunk in iter(lambda: f.read(1024 * 1024), b""):
                h.update(chunk)
        untracked_regular.append((rel, h.hexdigest()))

if untracked_regular:
    if not verbose and len(untracked_regular) > UNTRACKED_FOLD_THRESHOLD:
        sha_out = subprocess.check_output(
            ["sha256sum", "--"] + [rel for rel, _ in untracked_regular],
            cwd=repo,
        )
        agg_sha = hashlib.sha256(sha_out).hexdigest()
        print(
            "GIT_OPTIONAL_LOCKS=0 git ls-files --others --exclude-standard -z | LC_ALL=C sort -z | "
            "while IFS= read -r -d '' f; do if [ -f \"$f\" ] && [ ! -L \"$f\" ]; then sha256sum -- \"$f\"; fi; done | sha256sum"
        )
        print(
            f"# 预期（共 {len(untracked_regular)} 个未跟踪常规文件聚合摘要；传 --verbose 可展开明细）：{agg_sha}  -"
        )
    else:
        quoted = " ".join(
            "'" + p.replace("'", "'\"'\"'") + "'" if any(c in p for c in " \t\"'()[]{}$!&;") else p
            for p, _ in untracked_regular
        )
        print(f"sha256sum -- {quoted}")
        print("# 预期（未跟踪新增文件）：")
        for rel, digest in untracked_regular:
            print(f"# {digest}  {rel}")
print("```")
PYEOF
