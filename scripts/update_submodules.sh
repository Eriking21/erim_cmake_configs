#!/usr/bin/env bash
set -euo pipefail

PINNED=0
PATHS=()

for arg in "$@"; do
    case "$arg" in
        --pinned) PINNED=1 ;;
        *) PATHS+=("$arg") ;;
    esac
done

REPO_DIR="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
echo "[submodules] Repo: $REPO_DIR"

git -C "$REPO_DIR" submodule sync --recursive

CMD=(git -C "$REPO_DIR" submodule update --init --recursive --depth 1)
if [ "$PINNED" -eq 0 ]; then
    CMD+=(--remote)
fi
if [ "${#PATHS[@]}" -gt 0 ]; then
    CMD+=(-- "${PATHS[@]}")
fi

echo "[submodules] ${CMD[*]}"
"${CMD[@]}"

echo "[submodules] Status atual:"
git -C "$REPO_DIR" submodule status --recursive
