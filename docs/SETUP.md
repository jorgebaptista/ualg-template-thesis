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

## CI
GitHub Actions builds the PDF and uploads it as an artifact on push/PR.

## Metadata
Edit `thesis/metadata.tex` for author, title, degree, advisors, and year.
See `docs/THESIS_GUIDELINES.md` for language and summary requirements.
