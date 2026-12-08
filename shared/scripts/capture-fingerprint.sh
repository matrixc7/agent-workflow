#!/usr/bin/env bash
# capture-fingerprint.sh — 只读采集受审仓库紧凑冻结指纹、宿主机算力与 /tmp 容量，并校验 .workflow/ 与本地规则副本的 Git 忽略状态。
# 用法：
#   bash capture-fingerprint.sh <abs-repo-path>
# 说明：
#   - 全程只读：使用 GIT_OPTIONAL_LOCKS=0，不修改 Git 索引、工作树或任何目标文件。
#   - 采用紧凑工作树摘要指纹：HEAD 提交已锁定全部基线已跟踪文件，git diff HEAD 哈希锁定全部已跟踪改动，仅对未跟踪新文件补充逐文件 SHA-256。
# 退出码：
#   0 = 采集与忽略卫生校验通过
#   2 = 参数缺失或目标路径不是 Git 仓库
#   3 = .workflow/ 或未跟踪的本地工作流规则副本未被 Git 忽略（或已被误跟踪）
set -euo pipefail

if [ "$#" -lt 1 ]; then
  echo "Usage: $0 <abs-repo-path>" >&2
  exit 2
fi

REPO="$(cd "$1" && pwd -P)"

if ! GIT_OPTIONAL_LOCKS=0 git -C "$REPO" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "ERROR: Not a git repository: $REPO" >&2
  exit 2
fi

export GIT_OPTIONAL_LOCKS=0

HEAD_SHA="$(git -C "$REPO" rev-parse HEAD)"
HEAD_SHORT="$(git -C "$REPO" rev-parse --short HEAD)"
BRANCH_NAME="$(git -C "$REPO" rev-parse --abbrev-ref HEAD 2>/dev/null || echo "detached")"
NEAREST_TAG="$(git -C "$REPO" describe --tags --abbrev=0 2>/dev/null || true)"
DIFF_SHA="$(git -C "$REPO" diff HEAD | sha256sum | awk '{print $1}')"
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

python3 - "$REPO" "$HEAD_SHA" "$DIFF_SHA" "$PORCELAIN_COUNT" "$PORCELAIN_SHA" <<'PYEOF'
import hashlib
import os
import subprocess
import sys

repo, head_sha, diff_sha, p_count, p_sha = sys.argv[1:6]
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
print(f"head_short: {head_sha[:7]}")
print(f"total_entries: {total} (modified={len(tracked_mod)}, deleted={len(tracked_del)}, untracked={len(untracked)})")
if total > 0:
    print("sandbox_copy_note: Copy full working tree (cp -a) into /tmp sandbox; NEVER use git worktree or checkout HEAD.")
else:
    print("sandbox_copy_note: Clean working tree matching HEAD.")
print("")

print("=== FREEZE FINGERPRINT BLOCK (COPY INTO PROMPT) ===")
print("```bash")
print(f"cd {repo}")
print("GIT_OPTIONAL_LOCKS=0 git rev-parse HEAD")
print(f"# 预期：{head_sha}")
print("GIT_OPTIONAL_LOCKS=0 git diff HEAD | sha256sum")
print(f"# 预期：{diff_sha}  -")
print("GIT_OPTIONAL_LOCKS=0 git status --porcelain -uall | sha256sum")
print(f"# 预期：{p_sha}  - （共 {p_count} 项变更）")

untracked_regular = []
for rel in sorted(untracked):
    full = os.path.join(repo, rel)
    if os.path.isfile(full) and not os.path.islink(full):
        h = hashlib.sha256()
        with open(full, "rb") as f:
            for chunk in iter(lambda: f.read(1024 * 1024), b""):
                h.update(chunk)
        untracked_regular.append((rel, h.hexdigest()))

if untracked_regular:
    quoted = " ".join(
        "'" + p.replace("'", "'\"'\"'") + "'" if any(c in p for c in " \t\"'()[]{}$!&;") else p
        for p, _ in untracked_regular
    )
    print(f"sha256sum {quoted}")
    print("# 预期（未跟踪新增文件）：")
    for rel, digest in untracked_regular:
        print(f"# {digest}  {rel}")
print("```")
PYEOF
