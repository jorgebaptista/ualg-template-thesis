# Setup

This repo builds an English LaTeX thesis and optionally runs checks locally.

## Build (local)

```bash
cd thesis
latexmk -pdf -interaction=nonstopmode -file-line-error -outdir=build main.tex
```

Output goes to `thesis/build/main.pdf` (gitignored).

## Pre-commit (optional)

```bash
pip install pre-commit
pre-commit install
```

Requires `chktex` on your PATH.

Guideline checks (optional strict mode):

```bash
python3 thesis/scripts/check_guidelines.py
```

Use `--allow-placeholders` while templates still contain placeholder text (pre-commit uses this mode by default).

## CI

GitHub Actions builds the PDF and uploads it as an artifact on push/PR.

## Metadata

Edit `thesis/metadata.tex` for author, title, degree, advisors, and year.
See `docs/THESIS_GUIDELINES.md` for language and summary requirements.

## Language toggle

Set the thesis language in `thesis/metadata.tex`:

```tex
\thesisenglishtrue  % English thesis (default)
% \thesisenglishfalse  % Portuguese thesis
```

English theses still include the required Portuguese sections (Resumo and the >=1000-word summary). The `*-pt.tex` files are the Portuguese templates used to switch the thesis language to Portuguese.

## Release PDF (manual)

Use the GitHub Actions workflow `Release PDF` to build and publish a release asset:

1) Provide a tag (e.g., `v1.0-submission` or `draft-2024-10-15`).
2) Optionally set a release name, and mark it as draft/prerelease.
The workflow builds the PDF and attaches `thesis-<tag>.pdf` to the GitHub release.
