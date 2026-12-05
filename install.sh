#!/usr/bin/env bash
# Install antigravity-leads-codex skills into ~/.gemini/config/skills/
set -euo pipefail

repo_dir=$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
target_dir=${AGY_SKILLS_DIR:-"$HOME/.gemini/config/skills"}
mode=copy
[[ ${1:-} == --link ]] && mode=link

mkdir -p -- "$target_dir"
chmod +x "$repo_dir/skills/codex-delegate/scripts/codex_dispatch.sh"

for skill in codex-delegate codex-worker; do
  src="$repo_dir/skills/$skill"
  dst="$target_dir/$skill"
  rm -rf -- "$dst"
  if [[ $mode == link ]]; then
    ln -s -- "$src" "$dst"
  else
    cp -a -- "$src" "$dst"
  fi
  echo "Installed $skill -> $dst ($mode)"
done

echo ""
echo "Optional: append GEMINI.example.md to ~/.gemini/config/GEMINI.md to enable read-only auto-triggers."
