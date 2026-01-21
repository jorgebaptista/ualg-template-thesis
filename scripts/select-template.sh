#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$script_dir/.."
for _ in 1 2 3 4 5 6; do
  if [[ -d "$repo_root/.github" || -d "$repo_root/thesis" ]]; then
    break
  fi
  repo_root="$(cd "$repo_root/.." && pwd)"
done
cd "$repo_root"

usage() {
  cat <<'EOF'
Usage: scripts/select-template.sh <en|ptpt> [--prune]

Selects a single template. With --prune, it deletes the other template and
updates CI, release, and pre-commit configs to only use the selected language.

Options:
  --prune      Remove the other template folder and update CI/release/pre-commit.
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

prune="false"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --prune)
      prune="true"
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

if [[ "$prune" == "true" ]]; then
  echo "WARNING: removing the other template and updating CI/release/pre-commit."
  other="thesis/ptpt"
  if [[ "$lang" == "en" ]]; then
    other="thesis/ptpt"
  else
    other="thesis/en"
  fi
  if [[ -d "$other" ]]; then
    rm -rf "$other"
  fi

  mkdir -p .github/workflows

  cat > .github/workflows/ci.yml <<EOF
name: CI

on:
  push:
    branches: [main]
  pull_request:

permissions:
  contents: read

jobs:
  pre-commit:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with:
          python-version: '3.x'
      - name: Install pre-commit
        run: pip install pre-commit
      - name: Install chktex
        run: sudo apt-get update && sudo apt-get install -y chktex
      - name: Run pre-commit
        run: pre-commit run --all-files

  latex:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Build PDF
        uses: xu-cheng/latex-action@v3
        with:
          working_directory: thesis/${lang}
          root_file: main.tex
          args: -pdf -interaction=nonstopmode -file-line-error -outdir=build
      - name: Upload PDF artifact
        uses: actions/upload-artifact@v4
        with:
          name: thesis-${lang}-pdf
          path: thesis/${lang}/build/main.pdf
EOF

  cat > .github/workflows/release.yml <<EOF
name: Release PDF

on:
  workflow_dispatch:
    inputs:
      tag:
        description: "Release tag (e.g., v1.0-submission)"
        required: true
        type: string
      release_name:
        description: "Release name (optional)"
        required: false
        type: string
      prerelease:
        description: "Mark as prerelease"
        required: false
        default: false
        type: boolean
      draft:
        description: "Mark as draft"
        required: false
        default: false
        type: boolean
      include_overleaf:
        description: "Attach Overleaf-ready zip packages"
        required: false
        default: false
        type: boolean

permissions:
  contents: write

jobs:
  build-and-release:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Build PDF
        uses: xu-cheng/latex-action@v3
        with:
          working_directory: thesis/${lang}
          root_file: main.tex
          args: -pdf -interaction=nonstopmode -file-line-error -outdir=build
      - name: Fix build permissions
        run: sudo chown -R "\$USER:\$USER" thesis/${lang}/build
      - name: Package Overleaf template
        if: \${{ inputs.include_overleaf }}
        run: bash scripts/package-overleaf.sh --force ${lang}
      - name: Rename PDF for release
        run: mv thesis/${lang}/build/main.pdf thesis/${lang}/build/thesis-${lang}-\${{ inputs.tag }}.pdf
      - name: Build release file list
        id: release_files
        run: |
          {
            echo "files<<EOF"
            echo "thesis/${lang}/build/thesis-${lang}-\${{ inputs.tag }}.pdf"
            if [[ "\${{ inputs.include_overleaf }}" == "true" ]]; then
              echo "dist/ualg-thesis-${lang}-overleaf.zip"
            fi
            echo "EOF"
          } >> "\$GITHUB_OUTPUT"
      - name: Create GitHub release
        uses: softprops/action-gh-release@v2
        with:
          tag_name: \${{ inputs.tag }}
          name: \${{ inputs.release_name || inputs.tag }}
          prerelease: \${{ inputs.prerelease }}
          draft: \${{ inputs.draft }}
          generate_release_notes: true
          files: \${{ steps.release_files.outputs.files }}
EOF

  lang_label="$lang"
  lang_arg="$lang"
  if [[ "$lang" == "ptpt" ]]; then
    lang_arg="pt"
  fi

  cat > .pre-commit-config.yaml <<EOF
repos:
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v4.6.0
    hooks:
      - id: trailing-whitespace
      - id: end-of-file-fixer
      - id: check-yaml
      - id: check-json
      - id: check-merge-conflict
      - id: check-added-large-files
  - repo: local
    hooks:
      - id: chktex
        name: chktex (LaTeX linter)
        entry: chktex -q -n1 -n2 -n3 -n6 -n8
        language: system
        types_or: [tex]
      - id: thesis-guidelines
        name: thesis guideline checks (${lang_label})
        entry: python thesis/scripts/check_guidelines.py --allow-placeholders --root thesis/${lang} --language ${lang_arg}
        language: python
        pass_filenames: false
        files: ^thesis/${lang}/
EOF
fi

echo "Selected template: $src"
