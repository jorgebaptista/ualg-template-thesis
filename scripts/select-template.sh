#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: scripts/select-template.sh <en|ptpt> [--dest PATH] [--prune] [--force]

Copies thesis/<lang> into a destination folder (default: thesis/selected).

Options:
  --dest PATH  Destination folder for the selected template.
  --prune      Remove the other template folder after copying.
  --force      Overwrite destination if it already exists.
  -h, --help   Show this help.
EOF
}

if [[ $# -lt 1 ]]; then
  usage
  exit 1
fi

lang="$1"
shift

case "$lang" in
  en|ptpt) ;;
  -h|--help)
    usage
    exit 0
    ;;
  *)
    echo "Unknown template: $lang"
    usage
    exit 1
    ;;
esac

dest="thesis/selected"
prune="false"
force="false"

while [[ $# -gt 0 ]]; do
  case "$1" in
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
    --prune)
      prune="true"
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

src="thesis/${lang}"
if [[ ! -d "$src" ]]; then
  echo "Missing template folder: $src"
  exit 1
fi

if [[ -e "$dest" ]]; then
  if [[ "$force" == "true" ]]; then
    rm -rf "$dest"
  else
    echo "Destination exists: $dest (use --force to overwrite)"
    exit 1
  fi
fi

mkdir -p "$(dirname "$dest")"
cp -R "$src" "$dest"

if [[ "$prune" == "true" ]]; then
  if [[ "$lang" == "en" ]]; then
    rm -rf "thesis/ptpt"
  else
    rm -rf "thesis/en"
  fi
fi

echo "Selected template copied to $dest"
