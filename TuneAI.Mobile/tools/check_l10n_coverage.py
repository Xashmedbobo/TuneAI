#!/usr/bin/env python3
import re
from pathlib import Path

L10N = Path(__file__).resolve().parents[1] / "lib" / "l10n"


def keys_of(name: str) -> set[str]:
    text = (L10N / name).read_text(encoding="utf-8")
    return set(re.findall(r"^  '([^']+)':", text, re.M))


def main() -> None:
    en = keys_of("strings_en.dart")
    uz = keys_of("strings_uz.dart")
    cyrl = keys_of("strings_uz_cyrl.dart")
    ru = keys_of("strings_ru.dart")
    print(f"EN={len(en)} UZ={len(uz)} CYRL={len(cyrl)} RU={len(ru)}")
    print("missing uz", sorted(en - uz))
    print("missing cyrl", sorted(en - cyrl))
    print("missing ru", sorted(en - ru))


if __name__ == "__main__":
    main()
