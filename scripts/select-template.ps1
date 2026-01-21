param(
  [Parameter(Mandatory = $true)]
  [ValidateSet("en", "ptpt")]
  [string]$Lang,
  [switch]$Prune
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Find-RepoRoot {
  param([string]$StartPath)
  $current = Resolve-Path $StartPath
  for ($i = 0; $i -lt 6; $i++) {
    if (Test-Path (Join-Path $current ".github") -PathType Container) {
      return $current
    }
    if (Test-Path (Join-Path $current "thesis") -PathType Container) {
      return $current
    }
    $parent = Split-Path $current -Parent
    if ($parent -eq $current) {
      break
    }
    $current = $parent
  }
  return Resolve-Path (Join-Path $StartPath "..")
}

$repoRoot = Find-RepoRoot -StartPath $PSScriptRoot
Set-Location $repoRoot

function Write-File {
  param(
    [Parameter(Mandatory = $true)][string]$Path,
    [Parameter(Mandatory = $true)][string]$Content
  )
  $dir = Split-Path $Path -Parent
  if ($dir -and -not (Test-Path $dir)) {
    New-Item -ItemType Directory -Force $dir | Out-Null
  }
  $encoding = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($Path, $Content, $encoding)
}

$src = Join-Path $repoRoot (Join-Path "thesis" $Lang)
if (-not (Test-Path $src)) {
  Write-Error "Missing template folder: $src"
  exit 1
}

if ($Prune) {
  Write-Host "WARNING: removing the other template and updating CI/release/pre-commit."
  $other = if ($Lang -eq "en") { Join-Path $repoRoot "thesis/ptpt" } else { Join-Path $repoRoot "thesis/en" }
  if (Test-Path $other) {
    Remove-Item -Recurse -Force $other
  }

  $ci = @'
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
          working_directory: thesis/{{LANG}}
          root_file: main.tex
          args: -pdf -interaction=nonstopmode -file-line-error -outdir=build
      - name: Upload PDF artifact
        uses: actions/upload-artifact@v4
        with:
          name: thesis-{{LANG}}-pdf
          path: thesis/{{LANG}}/build/main.pdf
'@
  $ci = $ci.Replace("{{LANG}}", $Lang)
  Write-File (Join-Path $repoRoot ".github/workflows/ci.yml") $ci

  $release = @'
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
          working_directory: thesis/{{LANG}}
          root_file: main.tex
          args: -pdf -interaction=nonstopmode -file-line-error -outdir=build
      - name: Fix build permissions
        run: sudo chown -R "\$USER:\$USER" thesis/{{LANG}}/build
      - name: Package Overleaf template
        if: ${{ inputs.include_overleaf }}
        run: bash scripts/package-overleaf.sh --force {{LANG}}
      - name: Rename PDF for release
        run: mv thesis/{{LANG}}/build/main.pdf thesis/{{LANG}}/build/thesis-{{LANG}}-${{ inputs.tag }}.pdf
      - name: Build release file list
        id: release_files
        run: |
          {
            echo "files<<EOF"
            echo "thesis/{{LANG}}/build/thesis-{{LANG}}-${{ inputs.tag }}.pdf"
            if [[ "${{ inputs.include_overleaf }}" == "true" ]]; then
              echo "dist/ualg-thesis-{{LANG}}-overleaf.zip"
            fi
            echo "EOF"
          } >> "$GITHUB_OUTPUT"
      - name: Create GitHub release
        uses: softprops/action-gh-release@v2
        with:
          tag_name: ${{ inputs.tag }}
          name: ${{ inputs.release_name || inputs.tag }}
          prerelease: ${{ inputs.prerelease }}
          draft: ${{ inputs.draft }}
          generate_release_notes: true
          files: ${{ steps.release_files.outputs.files }}
'@
  $release = $release.Replace("{{LANG}}", $Lang)
  Write-File (Join-Path $repoRoot ".github/workflows/release.yml") $release

  $langArg = if ($Lang -eq "ptpt") { "pt" } else { $Lang }
  $precommit = @'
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
        name: thesis guideline checks ({{LANG}})
        entry: python thesis/scripts/check_guidelines.py --allow-placeholders --root thesis/{{LANG}} --language {{LANG_ARG}}
        language: python
        pass_filenames: false
        files: ^thesis/{{LANG}}/
'@
  $precommit = $precommit.Replace("{{LANG}}", $Lang).Replace("{{LANG_ARG}}", $langArg)
  Write-File (Join-Path $repoRoot ".pre-commit-config.yaml") $precommit
}

Write-Host "Selected template: $src"
