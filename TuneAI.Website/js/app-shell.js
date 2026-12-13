import { api } from "./api.js";
import { getUser, isAdmin, requireAuth } from "./auth.js";
import { toast } from "./ui.js";
import { getTheme, toggleTheme } from "./theme.js";
import { applyI18n, applyPageTitle, getLang, LANGS, switchLang, t } from "./i18n.js";

const SIDE_NAV = [
  { id: "home", href: "home.html", labelKey: "navHome", icon: "⌂" },
  { id: "garage", href: "garage.html", labelKey: "navGarage", icon: "▣" },
  { id: "history", href: "history.html", labelKey: "navHistory", icon: "◷" },
  { id: "credits", href: "credits.html", labelKey: "navCredits", icon: "✦" },
  { id: "profile", href: "profile.html", labelKey: "navProfile", icon: "☺" },
  { id: "settings", href: "settings.html", labelKey: "navSettings", icon: "⚙" },
  { id: "help", href: "help.html", labelKey: "navHelp", icon: "?" },
];

const ADMIN_NAV = { id: "admin", href: "admin.html", labelKey: "navAdmin", icon: "◆" };

const BOTTOM_NAV = [
  { id: "home", href: "home.html", labelKey: "navHome", icon: "⌂" },
  { id: "garage", href: "garage.html", labelKey: "navGarage", icon: "▣" },
  { id: "add", href: "garage.html?new=1", labelKey: "navAdd", icon: "+", fab: true },
  { id: "history", href: "history.html", labelKey: "navHistory", icon: "◷" },
  { id: "profile", href: "profile.html", labelKey: "navProfile", icon: "☺" },
];

function initial(user) {
  const name = user?.displayName || user?.email || "T";
  return String(name).trim().charAt(0).toUpperCase() || "T";
}

const TITLE_BY_ACTIVE = {
  home: "titleHome",
  garage: "titleGarage",
  history: "titleHistory",
  credits: "titleCredits",
  profile: "titleProfile",
  settings: "titleSettings",
  help: "titleHelp",
  admin: "titleAdmin",
};

export async function mountAppShell({ active = "", titleKey = "", title = "", docTitleKey = "" } = {}) {
  if (!requireAuth("login.html")) return null;

  const shell = document.getElementById("app-shell");
  if (!shell) return getUser();

  document.body.classList.add("has-bottom-nav", "ta-app-body");
  applyPageTitle(docTitleKey || TITLE_BY_ACTIVE[active] || titleKey);

  const user = getUser();
  const pageTitle =
    title ||
    (titleKey ? t(titleKey) : "") ||
    t(SIDE_NAV.find((n) => n.id === active)?.labelKey || "navHome");

  shell.innerHTML = `
    <div class="ta-app-layout">
      <aside class="ta-sidebar">
        <a class="ta-brand" href="home.html">
          <span class="ta-logo-mark" aria-hidden="true">T</span>
          Tune<span>AI</span>
        </a>
        <nav class="nav flex-column" id="app-nav" aria-label="${t("navStudioAria")}"></nav>
        <div class="ta-sidebar-spacer"></div>
        <label class="small px-1 mb-1 opacity-75" for="lang-select-side">${t("langLabel")}</label>
        <select class="form-select form-select-sm mb-2" id="lang-select-side" aria-label="${t("langLabel")}">
          ${LANGS.map((l) => `<option value="${l.id}" ${getLang() === l.id ? "selected" : ""}>${l.label}</option>`).join("")}
        </select>
        <div class="ta-sidebar-user d-flex align-items-center gap-2">
          <span class="ta-avatar">${initial(user)}</span>
          <div class="min-w-0">
            <div class="small fw-semibold text-white text-truncate">${user?.displayName || t("defaultUser")}</div>
            <div class="small text-truncate" style="opacity:.65;color:#fff">${user?.email || ""}</div>
          </div>
        </div>
        <button type="button" class="btn btn-outline-light btn-sm w-100 mt-3" id="logout-btn">${t("signOut")}</button>
      </aside>
      <div class="ta-app-main-col">
        <header class="ta-topbar">
          <div class="d-flex align-items-center gap-2 min-w-0">
            <span class="ta-logo-mark d-lg-none" aria-hidden="true">T</span>
            <div class="min-w-0">
              <div class="ta-topbar-title text-truncate">${pageTitle}</div>
              <div class="small text-muted text-truncate d-none d-sm-block">${user?.displayName || user?.email || ""}</div>
            </div>
          </div>
          <div class="d-flex align-items-center gap-2">
            <select class="form-select form-select-sm d-lg-none" id="lang-select-top" style="width:auto;max-width:7.5rem" aria-label="${t("langLabel")}">
              ${LANGS.map((l) => `<option value="${l.id}" ${getLang() === l.id ? "selected" : ""}>${l.label}</option>`).join("")}
            </select>
            <button type="button" class="theme-toggle" id="theme-toggle" title="${t("toggleTheme")}" aria-label="${t("toggleTheme")}"></button>
            <a class="ta-credit-pill" href="credits.html" id="credit-pill">✦ <span id="credit-count">${user?.availableCredits ?? "—"}</span></a>
          </div>
        </header>
        <main id="app-main"></main>
      </div>
    </div>
    <nav class="ta-bottom-nav" id="bottom-nav" aria-label="${t("navPrimaryAria")}"></nav>`;

  const sideItems = [...SIDE_NAV];
  if (isAdmin()) {
    const helpIdx = sideItems.findIndex((n) => n.id === "help");
    sideItems.splice(helpIdx >= 0 ? helpIdx : sideItems.length, 0, ADMIN_NAV);
  }

  shell.querySelector("#app-nav").innerHTML = sideItems.map(
    (item) =>
      `<a class="nav-link ${active === item.id ? "active" : ""}" href="${item.href}">
        <span class="nav-ico" aria-hidden="true">${item.icon}</span>${t(item.labelKey)}
      </a>`
  ).join("");

  shell.querySelector("#bottom-nav").innerHTML = BOTTOM_NAV.map((item) => {
    const isActive = !item.fab && active === item.id;
    return `<a class="${item.fab ? "bn-fab" : ""} ${isActive ? "active" : ""}" href="${item.href}" ${item.fab ? `aria-label="${t("addVehicle")}"` : ""}>
      <span class="bn-ico" aria-hidden="true">${item.icon}</span>
      ${item.fab ? "" : `<span>${t(item.labelKey)}</span>`}
    </a>`;
  }).join("");

  const onLang = (e) => switchLang(e.target.value);
  shell.querySelector("#lang-select-side")?.addEventListener("change", onLang);
  shell.querySelector("#lang-select-top")?.addEventListener("change", onLang);

  const themeBtn = shell.querySelector("#theme-toggle");
  const syncThemeIcon = () => {
    themeBtn.textContent = getTheme() === "dark" ? "☀" : "☾";
  };
  syncThemeIcon();
  themeBtn.addEventListener("click", () => {
    toggleTheme();
    syncThemeIcon();
  });

  shell.querySelector("#logout-btn").addEventListener("click", async () => {
    await api.logout();
    location.href = "login.html";
  });

  const page = document.getElementById("page-content");
  const main = shell.querySelector("#app-main");
  if (page && main) {
    while (page.firstChild) main.appendChild(page.firstChild);
    page.remove();
  }

  applyI18n(main || document);
  refreshCredits().catch(() => {});
  return user;
}

export async function refreshCredits() {
  try {
    const bal = await api.getCreditBalance();
    const n = bal?.availableCredits ?? 0;
    api.syncUserCredits(n);
    const el = document.getElementById("credit-count");
    if (el) el.textContent = String(n);
    return n;
  } catch (e) {
    toast(e.message || t("creditsLoadFail"));
    return null;
  }
}
