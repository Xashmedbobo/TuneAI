"""Resize example car images for mobile thumbs and backend mock."""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
MOBILE = ROOT / "TuneAI.Mobile" / "assets" / "examples"
BACKEND = ROOT / "TuneAI.Backend" / "Assets" / "Examples"


def main() -> None:
    MOBILE.mkdir(parents=True, exist_ok=True)
    BACKEND.mkdir(parents=True, exist_ok=True)

    for path in sorted(MOBILE.glob("sample_*.jpg")):
        if path.name.startswith("sample_tuned"):
            continue
        image = Image.open(path).convert("RGB")
        image.thumbnail((512, 384), Image.Resampling.LANCZOS)
        out = MOBILE / f"thumb_{path.name}"
        image.save(out, "JPEG", quality=82, optimize=True)
        print(f"{path.name} -> {out.name} ({out.stat().st_size} bytes)")

    tuned = BACKEND / "sample_car_tuned_mock.jpg"
    if tuned.exists():
        mock = Image.open(tuned).convert("RGB")
        mock = mock.resize((1024, 768), Image.Resampling.LANCZOS)
        out = BACKEND / "mock_generated.jpg"
        mock.save(out, "JPEG", quality=85, optimize=True)
        print(f"mock_generated.jpg ({out.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
