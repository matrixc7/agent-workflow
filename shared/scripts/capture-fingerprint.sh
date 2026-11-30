#!/usr/bin/env bash
set -euo pipefail

# Read-only repository fingerprint & host capability probe for independent review and post-review drift checks.
# Never modifies git index, working tree, or target files (uses GIT_OPTIONAL_LOCKS=0).

if [ "$#" -lt 1 ]; then
  echo "Usage: $0 <repo_path> [extra_invariant_file ...]" >&2
  exit 2
fi

REPO_RAW="$1"
shift
REPO="$(cd "$REPO_RAW" && pwd -P)"

if ! GIT_OPTIONAL_LOCKS=0 git -C "$REPO" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "ERROR: Not a git repository: $REPO" >&2
  exit 2
fi

export GIT_OPTIONAL_LOCKS=0

HEAD_SHA="$(git -C "$REPO" rev-parse HEAD)"
HEAD_SHORT="$(git -C "$REPO" rev-parse --short HEAD)"
BRANCH_NAME="$(git -C "$REPO" rev-parse --abbrev-ref HEAD 2>/dev/null || echo "detached")"
EXACT_TAG="$(git -C "$REPO" describe --tags --exact-match 2>/dev/null || true)"
NEAREST_TAG="$(git -C "$REPO" describe --tags --abbrev=0 2>/dev/null || true)"
DIFF_SHA="$(git -C "$REPO" diff HEAD | sha256sum | awk '{print $1}')"
PORCELAIN_COUNT="$(git -C "$REPO" status --porcelain -uall | wc -l | tr -d ' ')"
PORCELAIN_SHA="$(git -C "$REPO" status --porcelain -uall | sha256sum | awk '{print $1}')"

CPU_THREADS="$(nproc 2>/dev/null || echo 1)"
TMP_INFO="$(df -P -T -h /tmp 2>/dev/null | awk 'NR==2 {printf "fstype=%s size=%s avail=%s", $2, $3, $5}' || echo "unknown")"

echo "=== HOST PROBE ==="
echo "repo: $REPO"
echo "branch: $BRANCH_NAME"
if [ -n "$EXACT_TAG" ]; then
  echo "exact_tag: $EXACT_TAG"
elif [ -n "$NEAREST_TAG" ]; then
  echo "nearest_tag: $NEAREST_TAG"
fi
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
    echo "Add '/.workflow/' to $(git -C "$REPO" rev-parse --git-path info/exclude) per ~/agent-workflow/shared/workflow-directory.md" >&2
    exit 3
  fi
else
  echo "WORKFLOW_DIR: absent (legacy layout: process documents live outside the repository)"
fi

for rf in AGENTS.md CLAUDE.md GEMINI.md .agents/rules/agent-workflow.md; do
  if [ -L "$REPO/$rf" ]; then
    link_target="$(readlink "$REPO/$rf" || true)"
    case "$link_target" in
      *agent-workflow*)
        if [ -n "$(git -C "$REPO" ls-files -- "$rf" | head -n 1)" ]; then
          echo "ERROR: local workflow rule symlink '$rf' is tracked by Git; remove from index (git rm --cached $rf)." >&2
          exit 3
        fi
        if git -C "$REPO" check-ignore -q "$rf" 2>/dev/null; then
          echo "LOCAL_RULE_FILE: $REPO/$rf -> $link_target (ignored by Git; excluded from freeze fingerprint)"
        else
          echo "ERROR: local workflow rule symlink '$REPO/$rf' is not ignored by Git." >&2
          echo "Add '/$rf' to $(git -C "$REPO" rev-parse --git-path info/exclude) per ~/agent-workflow/shared/workflow-directory.md" >&2
          exit 3
        fi
        ;;
    esac
  elif [ -f "$REPO/$rf" ] && [ -z "$(git -C "$REPO" ls-files -- "$rf" | head -n 1)" ]; then
    if grep -q 'agent-workflow 工作区常驻守则' "$REPO/$rf" 2>/dev/null; then
      if git -C "$REPO" check-ignore -q "$rf" 2>/dev/null; then
        echo "LOCAL_RULE_FILE: $REPO/$rf (copied workflow rule, ignored by Git; excluded from freeze fingerprint)"
      else
        echo "ERROR: untracked workflow rule copy '$REPO/$rf' is not ignored by Git." >&2
        echo "Add '/$rf' to $(git -C "$REPO" rev-parse --git-path info/exclude) per ~/agent-workflow/shared/workflow-directory.md" >&2
        exit 3
      fi
    fi
  fi
done
echo ""

echo "=== WORKTREE SUMMARY ==="
python3 - "$REPO" <<'PYEOF'
import os
import subprocess
import sys

repo = sys.argv[1]
env = dict(os.environ, GIT_OPTIONAL_LOCKS="0")
raw = subprocess.check_output(
    ["git", "-C", repo, "status", "--porcelain=v1", "-z", "-uall"],
    env=env,
)

tracked_modified = []
tracked_deleted = []
untracked = []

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
        tracked_deleted.append(rel)
    else:
        tracked_modified.append(rel)

total = len(tracked_modified) + len(tracked_deleted) + len(untracked)
print(f"total_entries: {total}")
print(f"tracked_modified: {len(tracked_modified)}")
print(f"tracked_deleted: {len(tracked_deleted)}")
print(f"untracked_files: {len(untracked)}")
if untracked:
    print("untracked_list:")
    for rel in sorted(untracked):
        print(f"  - {rel}")
if total > 0:
    print("sandbox_copy_note: Uncommitted or untracked changes detected; copy full working tree (cp -a) into /tmp sandbox, NEVER use git worktree or checkout HEAD.")
else:
    print("sandbox_copy_note: Clean working tree matching HEAD.")
PYEOF
echo ""

echo "=== FREEZE FINGERPRINT BLOCK (COPY INTO PROMPT) ==="
echo '```bash'
echo "cd $REPO"
if [ -f "$REPO/Cargo.toml" ]; then
  echo 'test ! -d target && echo "NO_TARGET_DIR"'
fi
echo "GIT_OPTIONAL_LOCKS=0 git rev-parse HEAD"
echo "# 预期：$HEAD_SHA"
echo "GIT_OPTIONAL_LOCKS=0 git diff HEAD | sha256sum"
echo "# 预期：$DIFF_SHA  -"
echo "GIT_OPTIONAL_LOCKS=0 git status --porcelain -uall | wc -l"
echo "# 预期：$PORCELAIN_COUNT"
echo "GIT_OPTIONAL_LOCKS=0 git status --porcelain -uall | sha256sum"
echo "# 预期：$PORCELAIN_SHA  -"

python3 - "$REPO" "$@" <<'PYEOF'
import hashlib
import os
import subprocess
import sys

repo = sys.argv[1]
extra_args = sys.argv[2:]

env = dict(os.environ, GIT_OPTIONAL_LOCKS="0")
raw = subprocess.check_output(
    ["git", "-C", repo, "status", "--porcelain=v1", "-z", "-uall"],
    env=env,
)

changed_paths = []
deleted_paths = []
entries = raw.split(b"\0")
i = 0
while i < len(entries):
    entry = entries[i]
    i += 1
    if not entry:
        continue
    status = entry[:2].decode("utf-8", errors="replace")
    rel_bytes = entry[3:]
    rel = rel_bytes.decode("utf-8", errors="surrogateescape")
    if status[0] in ("R", "C") or status[1] in ("R", "C"):
        # Rename/copy in -z outputs new path then old path
        if i < len(entries):
            i += 1
    full = os.path.join(repo, rel)
    if "D" in status and not os.path.lexists(full):
        deleted_paths.append(rel)
    else:
        changed_paths.append(rel)

auto_invariants = [
    "LICENSE",
    "LICENSE-MIT",
    "LICENSE-APACHE",
    "Cargo.toml",
    "Cargo.lock",
    "package.json",
    "package-lock.json",
    "pnpm-lock.yaml",
    "yarn.lock",
    "go.mod",
    "go.sum",
    "pyproject.toml",
    "uv.lock",
    "poetry.lock",
    "requirements.txt",
]

candidates = set(changed_paths)
for rel in auto_invariants + extra_args:
    norm = os.path.normpath(rel)
    if os.path.isabs(norm):
        try:
            norm = os.path.relpath(norm, repo)
        except ValueError:
            continue
    if norm.startswith(".."):
        continue
    if os.path.lexists(os.path.join(repo, norm)):
        candidates.add(norm)

regular_files = []
special_notes = []
for rel in sorted(candidates):
    full = os.path.join(repo, rel)
    if os.path.islink(full):
        special_notes.append(f"# SYMLINK: {rel} -> {os.readlink(full)}")
    elif os.path.isfile(full):
        h = hashlib.sha256()
        with open(full, "rb") as f:
            for chunk in iter(lambda: f.read(1024 * 1024), b""):
                h.update(chunk)
        regular_files.append((rel, h.hexdigest()))
    elif os.path.isdir(full):
        special_notes.append(f"# DIRECTORY: {rel}")

for rel in sorted(deleted_paths):
    special_notes.append(f"# DELETED IN WORKING TREE: {rel}")

if regular_files:
    quoted = " ".join(
        "'" + p.replace("'", "'\"'\"'") + "'" if any(c in p for c in " \t\"'()[]{}$!&;") else p
        for p, _ in regular_files
    )
    print(f"sha256sum {quoted}")
    print("# 预期：")
    for rel, digest in regular_files:
        print(f"# {digest}  {rel}")

for note in special_notes:
    print(note)
PYEOF

echo '```'
echo ""
echo "=== HEAD INFO ==="
echo "short: $HEAD_SHORT"
git -C "$REPO" log -1 --format="subject: %s%nauthor_date: %ai"
