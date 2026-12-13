#!/usr/bin/env python3
"""Build Uzbek Cyrillic + synced Russian Dart maps from exported JSON."""
from __future__ import annotations

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
JSON_DIR = ROOT / "tools" / "l10n_json"
L10N = ROOT / "lib" / "l10n"


def latin_uz_to_cyrillic(text: str) -> str:
    parts = re.split(r"(\{[^}]+\})", text)
    out: list[str] = []
    for part in parts:
        if part.startswith("{") and part.endswith("}"):
            out.append(part)
            continue
        s = part
        for a in ("ʻ", "ʼ", "'", "‘", "’", "`"):
            s = s.replace(f"O{a}", "Ў").replace(f"o{a}", "ў")
            s = s.replace(f"G{a}", "Ғ").replace(f"g{a}", "ғ")
        for a, b in [
            ("Sh", "Ш"), ("SH", "Ш"), ("sh", "ш"),
            ("Ch", "Ч"), ("CH", "Ч"), ("ch", "ч"),
            ("Ng", "Нг"), ("NG", "НГ"), ("ng", "нг"),
            ("Yo", "Ё"), ("YO", "Ё"), ("yo", "ё"),
            ("Yu", "Ю"), ("YU", "Ю"), ("yu", "ю"),
            ("Ya", "Я"), ("YA", "Я"), ("ya", "я"),
            ("Ye", "Е"), ("YE", "Е"), ("ye", "е"),
            ("Ts", "Ц"), ("TS", "Ц"), ("ts", "ц"),
        ]:
            s = s.replace(a, b)
        for a in ("ʻ", "ʼ", "'", "‘", "’", "`"):
            s = s.replace(a, "")
        table = str.maketrans(
            {
                "A": "А", "B": "Б", "D": "Д", "E": "Е", "F": "Ф", "G": "Г",
                "H": "Ҳ", "I": "И", "J": "Ж", "K": "К", "L": "Л", "M": "М",
                "N": "Н", "O": "О", "P": "П", "Q": "Қ", "R": "Р", "S": "С",
                "T": "Т", "U": "У", "V": "В", "X": "Х", "Y": "Й", "Z": "З",
                "a": "а", "b": "б", "d": "д", "e": "е", "f": "ф", "g": "г",
                "h": "ҳ", "i": "и", "j": "ж", "k": "к", "l": "л", "m": "м",
                "n": "н", "o": "о", "p": "п", "q": "қ", "r": "р", "s": "с",
                "t": "т", "u": "у", "v": "в", "x": "х", "y": "й", "z": "з",
            }
        )
        out.append(s.translate(table))
    return "".join(out)


KEEP_AS_IS = {
    "appName", "google", "apple", "telegram", "JDM", "Tuner Pro",
    "Starter Pack", "Garage Master", "emailOrPhone", "faq",
}

# Protect Latin brand / tech tokens inside converted sentences.
_PROTECT = [
    "TuneAI", "OpenAI", "ASP.NET Core", "ASP.NET", "Microsoft SQL Server",
    "Microsoft", "SQL Server", "VARBINARY(MAX)", "VARBINARY", "BCrypt", "JWT",
    "Image-to-Image", "FAQ", "App Store", "Google Play", "Downloads", "Wi‑Fi",
    "USB", "LAN", "Android", "iOS", "Windows", "Flutter", "Azure", "Sandbox",
    "HTTP", "API", "PNG", "JDM", "GT", "Ducktail", "widebody", "Widebody",
    "stance", "google_fonts", "shared_preferences", "provider", "http",
    "MIT", "BSD", "timeout", "prompt", "backend", "Core",
]


def protect_latin_tokens(text: str) -> tuple[str, dict[str, str]]:
    stubs: dict[str, str] = {}
    out = text
    for i, token in enumerate(_PROTECT):
        if token in out:
            stub = f"§§{i}§§"
            stubs[stub] = token
            out = out.replace(token, stub)
    return out, stubs


def restore_latin_tokens(text: str, stubs: dict[str, str]) -> str:
    out = text
    for stub, token in stubs.items():
        out = out.replace(stub, token)
    return out


def escape_dart(s: str) -> str:
    return (
        s.replace("\\", "\\\\")
        .replace("'", "\\'")
        .replace("\n", "\\n")
        .replace("$", "\\$")
    )


def write_map(path: Path, const_name: str, data: dict[str, str], header: str) -> None:
    lines = [f"const Map<String, String> {const_name} = {{", f"  // {header}"]
    for k, v in data.items():
        lines.append(f"  '{escape_dart(k)}': '{escape_dart(v)}',")
    lines.append("};")
    lines.append("")
    path.write_text("\n".join(lines), encoding="utf-8")
    print(f"Wrote {path.name}: {len(data)} keys")


def main() -> None:
    en = json.loads((JSON_DIR / "en.json").read_text(encoding="utf-8"))
    uz = json.loads((JSON_DIR / "uz.json").read_text(encoding="utf-8"))
    ru_existing = json.loads((JSON_DIR / "ru.json").read_text(encoding="utf-8"))
    print(f"EN={len(en)} UZ={len(uz)} RU={len(ru_existing)}")

    uz_cyrl: dict[str, str] = {}
    for key, en_val in en.items():
        src = uz.get(key, en_val)
        if key in (
            "languageEnglish",
            "languageUzbek",
            "languageUzbekCyrillic",
            "languageRussian",
        ):
            continue
        if key in KEEP_AS_IS:
            uz_cyrl[key] = src
        else:
            protected, stubs = protect_latin_tokens(src)
            uz_cyrl[key] = restore_latin_tokens(latin_uz_to_cyrillic(protected), stubs)

    uz_cyrl["languageEnglish"] = "English"
    uz_cyrl["languageUzbek"] = "Oʻzbek (Lotin)"
    uz_cyrl["languageUzbekCyrillic"] = "Ўзбек (Кирилл)"
    uz_cyrl["languageRussian"] = "Русский"

    print("delete =", uz_cyrl.get("delete"))
    print("no =", uz_cyrl.get("no"))

    ru_overrides = {
        "healthNoResponse": "Нет ответа от /api/health",
        "stylesUnavailable": "Стили тюнинга недоступны. Проверьте соединение и попробуйте снова.",
        "generationPollTimeout": "Истекло время ожидания завершения генерации на сервере.",
        "Tuning styles are unavailable. Check your connection and try again.":
            "Стили тюнинга недоступны. Проверьте соединение и попробуйте снова.",
        "Timed out waiting for the server to finish generation.":
            "Истекло время ожидания завершения генерации на сервере.",
        "No response from /api/health": "Нет ответа от /api/health",
        "Failed to delete account.": "Не удалось удалить аккаунт.",
        "Could not start password reset.": "Не удалось начать сброс пароля.",
        "Password reset failed.": "Сброс пароля не удался.",
        "Registration failed.": "Регистрация не удалась.",
        "Login failed. Check your credentials.": "Вход не удался. Проверьте данные.",
        "Failed to register push device.": "Не удалось зарегистрировать push-устройство.",
        "Failed to load tuning styles": "Не удалось загрузить стили тюнинга",
        "Failed to load credit balance": "Не удалось загрузить баланс кредитов",
        "Failed to load credit transactions": "Не удалось загрузить транзакции кредитов",
        "Tuning generation returned an empty response.":
            "Генерация тюнинга вернула пустой ответ.",
        "Tuning generation failed.": "Генерация тюнинга не удалась.",
        "A generation is already in progress.": "Генерация уже выполняется.",
        "failedLoadStylesHttp": "Не удалось загрузить стили тюнинга (HTTP {statusCode})",
        "failedLoadBalanceHttp": "Не удалось загрузить баланс кредитов (HTTP {statusCode})",
        "failedLoadTransactionsHttp":
            "Не удалось загрузить транзакции кредитов (HTTP {statusCode})",
        "tuningGenerationFailedHttp": "Генерация тюнинга не удалась (HTTP {statusCode})",
        "Widebody": "Widebody",
        "tuningPartWidebody": "Widebody",
        "creditPackageStarterName": "Стартовый пакет",
        "creditPackageTunerProName": "Tuner Pro",
        "creditPackageGarageMasterName": "Мастер гаража",
        "presetWindowsIosSim": "Windows / iOS sim",
        "presetUsbAndroid": "USB Android (adb reverse)",
        "presetProductionAzure": "Azure production",
        "appStoreGooglePlay": "App Store / Google Play",
        "adminBadge": "ADMIN",
    }
    ru = {k: ru_overrides.get(k, ru_existing.get(k, v)) for k, v in en.items()}
    ru["languageEnglish"] = "English"
    ru["languageUzbek"] = "Oʻzbek (Lotin)"
    ru["languageUzbekCyrillic"] = "Ўзбек (Кирилл)"
    ru["languageRussian"] = "Русский"

    write_map(L10N / "strings_uz_cyrl.dart", "stringsUzCyrl", uz_cyrl, "Oʻzbek (Kirill)")
    write_map(L10N / "strings_ru.dart", "stringsRu", ru, "Русский")


if __name__ == "__main__":
    main()
