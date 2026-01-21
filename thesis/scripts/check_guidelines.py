#!/usr/bin/env python3
from __future__ import annotations

import argparse
import pathlib
import re
import sys
import unicodedata


DEFAULT_BASE_DIR = pathlib.Path(__file__).resolve().parents[1] / "en"

REQUIRED_DECLARATION_HEADING = "Declara\\c{c}\\~{a}o de autoria de trabalho"
REQUIRED_DECLARATION_TEXT = (
    "Declaro ser o(a) autor(a) deste trabalho, que \\'{e} original e in\\'{e}dito. "
    "Autores e trabalhos consultados est\\~{a}o devidamente citados no texto e constam da "
    "listagem de refer\\^{e}ncias inclu\\'{\\i}da."
)
REQUIRED_COPYRIGHT_TEXT = (
    "A Universidade do Algarve reserva para si o direito, em conformidade com o disposto "
    "no C\\'{o}digo do Direito de Autor e dos Direitos Conexos, de arquivar, reproduzir e "
    "publicar a obra, independentemente do meio utilizado, bem como de a divulgar "
    "atrav\\'{e}s de reposit\\'{o}rios cient\\'{\\i}ficos e de admitir a sua c\\'{o}pia e "
    "distribui\\c{c}\\~{a}o para fins meramente educacionais ou de investiga\\c{c}\\~{a}o "
    "e n\\~{a}o comerciais, conquanto seja dado o devido cr\\'{e}dito ao autor e editor "
    "respetivos."
)


def strip_comments(text: str) -> str:
    lines = []
    for line in text.splitlines():
        # Remove unescaped % comments.
        line = re.sub(r"(?<!\\)%.*", "", line)
        lines.append(line)
    return "\n".join(lines)


def normalize_space(text: str) -> str:
    return re.sub(r"\s+", " ", text).strip()


def normalize_text(text: str) -> str:
    return unicodedata.normalize("NFC", normalize_space(text))


def has_placeholder(text: str) -> bool:
    for line in text.splitlines():
        stripped = line.strip()
        if stripped.startswith("[") and stripped.endswith("]"):
            return True
    return False


def strip_tex(text: str) -> str:
    text = strip_comments(text)
    text = re.sub(r"\\textbf\{Keywords:\}.*", " ", text)
    text = re.sub(r"\\textbf\{Palavras-chave:\}.*", " ", text)
    text = re.sub(r"\\begin\{[^}]*\}|\\end\{[^}]*\}", " ", text)
    text = re.sub(r"\\[A-Za-z@]+\*?(?:\[[^\]]*\])?(?:\{[^}]*\})?", " ", text)
    text = text.replace("{", " ").replace("}", " ")
    return text


def word_count(text: str) -> int:
    cleaned = strip_tex(text)
    words = re.findall(r"[\w'-]+", cleaned, re.UNICODE)
    return len([word for word in words if word.strip()])


def keyword_count(text: str, label: str) -> int | None:
    pattern = rf"\\textbf\{{{re.escape(label)}\}}\s*([^\n]+)"
    match = re.search(pattern, text)
    if not match:
        return None
    keywords_text = match.group(1)
    keywords = [item.strip() for item in re.split(r"[;,]", keywords_text) if item.strip()]
    return len(keywords)


def read_text(path: pathlib.Path) -> str:
    return path.read_text(encoding="utf-8")


def thesis_language_is_english(metadata: str) -> bool | None:
    metadata = strip_comments(metadata)
    if "\\thesisenglishtrue" in metadata:
        return True
    if "\\thesisenglishfalse" in metadata:
        return False
    return None


def thesis_language_from_root(root: pathlib.Path) -> bool | None:
    name = root.name.lower()
    if name in {"en", "english"}:
        return True
    if name in {"pt", "ptpt", "portuguese"}:
        return False
    return None


def thesis_language_from_frontmatter(frontmatter_dir: pathlib.Path) -> bool | None:
    if (frontmatter_dir / "abstract-pt-long.tex").exists():
        return True
    if (frontmatter_dir / "title-page-pt.tex").exists():
        return False
    return None


def check_declaration(frontmatter_dir: pathlib.Path, errors: list[str]) -> None:
    path = frontmatter_dir / "declaration.tex"
    if not path.exists():
        errors.append(f"Missing declaration file: {path}")
        return
    content = normalize_text(strip_comments(read_text(path)))
    if REQUIRED_DECLARATION_HEADING not in content:
        errors.append("Declaration heading missing: 'Declaracao de Autoria de Trabalho'")
    required_text = normalize_text(REQUIRED_DECLARATION_TEXT)
    if required_text not in content:
        errors.append("Declaration text does not match the required Portuguese statement.")
    copyright_text = normalize_text(REQUIRED_COPYRIGHT_TEXT)
    if copyright_text not in content:
        errors.append("Copyright statement missing or does not match the required text.")


def check_abstract(
    name: str,
    path: pathlib.Path,
    max_words: int | None,
    min_words: int | None,
    label: str | None,
    allow_placeholders: bool,
    errors: list[str],
    warnings: list[str],
) -> None:
    if not path.exists():
        errors.append(f"Missing {name} file: {path}")
        return
    text = read_text(path)
    if has_placeholder(text):
        msg = f"{name} contains placeholder text."
        if allow_placeholders:
            warnings.append(msg)
            return
        errors.append(msg)
        return

    count = word_count(text)
    if max_words is not None and count > max_words:
        errors.append(f"{name} exceeds {max_words} words (found {count}).")
    if min_words is not None and count < min_words:
        errors.append(f"{name} is below {min_words} words (found {count}).")

    if label is not None:
        kw_count = keyword_count(text, label)
        if kw_count is None:
            errors.append(f"{name} keywords line not found ({label}).")
        elif not 4 <= kw_count <= 6:
            errors.append(f"{name} must have 4 to 6 keywords (found {kw_count}).")


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Check thesis guideline constraints for abstracts and declaration."
    )
    parser.add_argument(
        "--root",
        default=str(DEFAULT_BASE_DIR),
        help="Root folder containing metadata.tex and frontmatter/.",
    )
    parser.add_argument(
        "--language",
        choices=["en", "pt"],
        help="Template language (en or pt). Overrides metadata language switch.",
    )
    parser.add_argument(
        "--allow-placeholders",
        action="store_true",
        help="Allow placeholder text in abstracts (warn only).",
    )
    args = parser.parse_args()

    errors: list[str] = []
    warnings: list[str] = []

    base_dir = pathlib.Path(args.root).resolve()
    frontmatter_dir = base_dir / "frontmatter"

    metadata_path = base_dir / "metadata.tex"
    if not metadata_path.exists():
        errors.append(f"Missing thesis metadata: {metadata_path}")
        metadata = ""
    else:
        metadata = read_text(metadata_path)

    english_thesis = None
    if args.language:
        english_thesis = args.language == "en"
    else:
        english_thesis = thesis_language_is_english(metadata)
        if english_thesis is None:
            english_thesis = thesis_language_from_root(base_dir)
        if english_thesis is None:
            english_thesis = thesis_language_from_frontmatter(frontmatter_dir)
        if english_thesis is None:
            warnings.append(
                "Could not determine thesis language from metadata, root path, or frontmatter files."
            )

    check_declaration(frontmatter_dir, errors)

    check_abstract(
        name="Resumo (Portuguese abstract)",
        path=frontmatter_dir / "abstract-pt.tex",
        max_words=300,
        min_words=None,
        label="Palavras-chave:",
        allow_placeholders=args.allow_placeholders,
        errors=errors,
        warnings=warnings,
    )

    check_abstract(
        name="Abstract (English)",
        path=frontmatter_dir / "abstract-en.tex",
        max_words=300,
        min_words=None,
        label="Keywords:",
        allow_placeholders=args.allow_placeholders,
        errors=errors,
        warnings=warnings,
    )

    if english_thesis is True:
        check_abstract(
            name="Portuguese summary (>=1000 words)",
            path=frontmatter_dir / "abstract-pt-long.tex",
            max_words=None,
            min_words=1000,
            label=None,
            allow_placeholders=args.allow_placeholders,
            errors=errors,
            warnings=warnings,
        )

    if warnings:
        for warning in warnings:
            print(f"WARNING: {warning}")

    if errors:
        for error in errors:
            print(f"ERROR: {error}")
        return 1

    return 0


if __name__ == "__main__":
    sys.exit(main())
