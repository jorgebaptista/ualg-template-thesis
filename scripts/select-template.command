#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."

echo "Select template (en or ptpt):"
read -r lang

case "$lang" in
  en|ptpt) ;;
  *)
    echo "Invalid option: $lang"
    echo "Valid options: en, ptpt"
    read -r -p "Press Enter to close..."
    exit 1
    ;;
esac

echo "This will delete the other template and update CI/release/pre-commit."
read -r -p "Continue? [y/N]: " confirm

if [[ "$confirm" =~ ^[Yy]$ ]]; then
  scripts/select-template.sh "$lang" --prune
  echo "Done."
else
  echo "Canceled."
fi

read -r -p "Press Enter to close..."
