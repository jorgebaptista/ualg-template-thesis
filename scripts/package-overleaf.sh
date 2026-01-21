#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

usage() {
  cat <<'EOF'
Usage: scripts/package-overleaf.sh [en|ptpt]... [--dest PATH] [--force]

Creates Overleaf-ready zip packages from thesis templates.

Options:
  --dest PATH  Output directory (default: dist)
  --force      Overwrite existing zip files
  -h, --help   Show this help
EOF
}

dest="dist"
force="false"
templates=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    en|ptpt)
      templates+=("$1")
      shift
      ;;
    --dest)
      dest="${2:-}"
      if [[ -z "$dest" ]]; then
        echo "--dest requires a path"
        exit 1
      fi
      shift 2
      ;;
    --dest=*)
      dest="${1#*=}"
      shift
      ;;
    --force)
      force="true"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1"
      usage
      exit 1
      ;;
  esac
done

if [[ ${#templates[@]} -eq 0 ]]; then
  if [[ -d "thesis/en" ]]; then
    templates+=("en")
  fi
  if [[ -d "thesis/ptpt" ]]; then
    templates+=("ptpt")
  fi
  if [[ ${#templates[@]} -eq 0 ]]; then
    echo "No templates found under thesis/"
    exit 1
  fi
fi

mkdir -p "$dest"

package_template() {
  local name="$1"
  local src="thesis/${name}"
  local out="${dest}/ualg-thesis-${name}-overleaf.zip"

  if [[ ! -d "$src" ]]; then
    echo "Missing template folder: $src"
    exit 1
  fi

  if [[ -e "$out" && "$force" != "true" ]]; then
    echo "Output exists: $out (use --force to overwrite)"
    exit 1
  fi

  local tmp
  tmp="$(mktemp -d)"
  cp -R "$src"/. "$tmp"/
  rm -rf "$tmp/build" "$tmp/out"
  rm -f "$tmp/latexmkrc"

  python3 - "$tmp" "$out" <<'PY'
import os
import sys
import zipfile
from pathlib import Path

src = Path(sys.argv[1])
dest = Path(sys.argv[2])

if dest.exists():
    dest.unlink()

with zipfile.ZipFile(dest, "w", compression=zipfile.ZIP_DEFLATED) as zf:
    for path in sorted(src.rglob("*")):
        if path.is_dir():
            continue
        rel = path.relative_to(src)
        zf.write(path, rel.as_posix())
PY

  rm -rf "$tmp"
  echo "Wrote $out"
}

for template in "${templates[@]}"; do
  package_template "$template"
done
