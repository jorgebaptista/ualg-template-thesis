# Architecture

This repo separates thesis sources from code and tooling.

## Structure

- `thesis/` LaTeX sources, styles, and build config
- `code/` thesis-related code and experiments
- `.github/workflows/` CI pipelines
- `.pre-commit-config.yaml` local checks

## Thesis layout

- `thesis/main.tex` entry point
- `thesis/metadata.tex` author/title/degree/advisors/year
- `thesis/styles/fct-ualg-thesis.sty` formatting rules
- `thesis/frontmatter/` cover, title page, declarations, lists
- `thesis/chapters/` main chapters
- `thesis/backmatter/` appendices and annexes
- `thesis/bibliography/` references
- `thesis/build/` build output (gitignored)

## Code layout

- `code/src/` implementation
- `code/tests/` validation and experiments
- `code/scripts/` tooling and automation
- `code/notebooks/` exploratory work

## Rules and tooling

- `docs/THESIS_GUIDELINES.md` UAlg requirements (English)
- Build and pre-commit commands live in `docs/SETUP.md`
