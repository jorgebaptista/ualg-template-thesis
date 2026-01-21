# Setup

This repo builds English and Portuguese LaTeX thesis templates and optionally runs checks locally.

## Build (local)

```bash
cd thesis/en
latexmk -pdf -interaction=nonstopmode -file-line-error -outdir=build main.tex
```

Output goes to `thesis/en/build/main.pdf` (gitignored).

```bash
cd thesis/ptpt
latexmk -pdf -interaction=nonstopmode -file-line-error -outdir=build main.tex
```

Output goes to `thesis/ptpt/build/main.pdf` (gitignored).

## Select a single template (optional)

macOS (Finder double-click):

1) Double-click `scripts/select-template.command`
2) Follow the prompts

Windows (Explorer double-click):

1) Double-click `scripts/select-template.cmd`
2) Follow the prompts

Linux (terminal):

```bash
scripts/select-template.sh en --prune
# or
scripts/select-template.sh ptpt --prune
```

This removes the other template and updates CI/release/pre-commit to only use the selected language.

## Pre-commit (optional)

```bash
pip install pre-commit
pre-commit install
```

Requires `chktex` on your PATH.

Guideline checks (optional strict mode):

```bash
python3 thesis/scripts/check_guidelines.py --root thesis/en --language en
python3 thesis/scripts/check_guidelines.py --root thesis/ptpt --language pt
```

Use `--allow-placeholders` while templates still contain placeholder text (pre-commit uses this mode by default).

## CI

GitHub Actions builds the PDFs and uploads them as artifacts on push/PR.

## Metadata

Edit `thesis/en/metadata.tex` or `thesis/ptpt/metadata.tex` for author, title, degree, advisors, and year.
See `docs/THESIS_GUIDELINES.md` for language and summary requirements.

## Release PDF (manual)

Use the GitHub Actions workflow `Release PDF` to build and publish release assets:

1) Provide a tag (e.g., `v1.0-submission` or `draft-2024-10-15`).
2) Optionally set a release name, and mark it as draft/prerelease.
The workflow builds the PDFs and attaches `thesis-en-<tag>.pdf` and `thesis-ptpt-<tag>.pdf` to the GitHub release.
Set `include_overleaf` to `true` to attach Overleaf-ready zips: `ualg-thesis-en-overleaf.zip` and `ualg-thesis-ptpt-overleaf.zip`.
