# Architecture

This repo hosts Portuguese and English thesis templates.

## Structure

- `thesis/en/` English thesis template
- `thesis/ptpt/` Portuguese thesis template
- `thesis/scripts/` guideline checks
- `.github/workflows/` CI pipelines
- `.pre-commit-config.yaml` local checks

## Thesis layout

- `thesis/en/main.tex` English entry point
- `thesis/en/metadata.tex` English metadata placeholders
- `thesis/ptpt/main.tex` Portuguese entry point
- `thesis/ptpt/metadata.tex` Portuguese metadata placeholders
- `thesis/*/styles/fct-ualg-thesis.sty` formatting rules
- `thesis/*/frontmatter/` cover, title page, declarations, lists
- `thesis/*/chapters/` main chapters
- `thesis/*/backmatter/` appendices and annexes
- `thesis/*/bibliography/` references
- `thesis/*/build/` build output (gitignored)

## Rules and tooling

- `docs/THESIS_GUIDELINES.md` UAlg requirements (English)
- Build and pre-commit commands live in `docs/SETUP.md`
