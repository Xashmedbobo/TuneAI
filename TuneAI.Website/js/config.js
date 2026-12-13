/** Prefer same-origin /api (Cloudflare Pages proxy). Override via window.TUNEAI_API_BASE. */
const configuredBase = String(window.TUNEAI_API_BASE || "")
  .trim()
  .replace(/\/+$/, "");
export const API_ROOT = configuredBase ? `${configuredBase}/api` : "/api";

export const STYLE_CATALOG = [
  { id: "sport", name: "Sport", tag: "Performance", desc: "Sharp body lines and performance stance" },
  { id: "luxury", name: "Luxury VIP", tag: "Executive", desc: "Elegant chrome and refined details" },
  { id: "black_edition", name: "Black Edition", tag: "Stealth", desc: "Murdered-out all-black styling" },
  { id: "racing", name: "Time-Attack Racing", tag: "Motorsport", desc: "Track aero and race livery" },
  { id: "jdm", name: "JDM Midnight", tag: "Street", desc: "Japanese night racer aesthetic" },
  { id: "stance", name: "Stance & Camber", tag: "Show", desc: "Slammed fitment and stretched tires" },
  { id: "offroad", name: "Off-Road Overland", tag: "Adventure", desc: "Lifted stance and rugged tires" },
  { id: "restomod", name: "Vintage Restomod", tag: "Heritage", desc: "Classic lines with modern parts" },
  { id: "cyberpunk", name: "Cyberpunk Neon", tag: "Futuristic", desc: "Neon accents and angular bodykit" },
  { id: "custom", name: "Custom Vision", tag: "Custom", desc: "Prompt-driven custom modifications" },
];

/** Same groupings as Flutter TuningOptionsScreen */
export const TUNING_PART_CATEGORIES = [
  {
    id: "body",
    label: "Body & aero",
    parts: ["Widebody", "Front Bumper", "Side Skirts", "Rear Diffuser"],
  },
  {
    id: "wings",
    label: "Wings & spoilers",
    parts: ["GT Wing", "Ducktail Spoiler", "Roof Spoiler"],
  },
  {
    id: "wheels",
    label: "Wheels & brakes",
    parts: ["Custom Forged Wheels", "Low Profile Tires", "Colored Brake Calipers"],
  },
];

export const DEFAULT_SELECTED_PARTS = ["Widebody", "Custom Forged Wheels"];

export const EXAMPLE_PHOTOS = Array.from({ length: 18 }, (_, i) => {
  const n = String(i + 1).padStart(2, "0");
  return {
    id: `sample_${n}`,
    thumb: `../assets/examples/thumb_sample_${n}.jpg`,
    full: `../assets/examples/sample_${n}.jpg`,
    name: `Sample ${i + 1}`,
  };
});
