import { applyI18n, getLang, LANGS, langLabel, switchLang, t } from "./i18n.js";
import { isLoggedIn } from "./auth.js";

export function mountPublicNav({ active = "", rootPrefix = "" } = {}) {
  const nav = document.getElementById("site-nav");
  if (!nav) return;

  const loggedIn = isLoggedIn();
  const studioHref = loggedIn ? `${rootPrefix}app/home.html` : `${rootPrefix}app/login.html`;
  const loginHref = `${rootPrefix}app/login.html`;
  const homeHref = rootPrefix ? `${rootPrefix}index.html` : "index.html";

  nav.innerHTML = `
    <div class="container">
      <a class="navbar-brand ta-brand" href="${homeHref}">
        <span class="ta-logo-mark" aria-hidden="true">T</span>
        Tune<span>AI</span>
      </a>
      <button class="navbar-toggler" type="button" data-bs-toggle="collapse" data-bs-target="#publicNav" aria-controls="publicNav" aria-expanded="false" aria-label="${t("toggleNavAria")}">
        <span class="navbar-toggler-icon"></span>
      </button>
      <div class="collapse navbar-collapse" id="publicNav">
        <ul class="navbar-nav ms-auto align-items-lg-center gap-lg-1">
          <li class="nav-item"><a class="nav-link ${active === "features" ? "active" : ""}" href="${rootPrefix}features.html" data-i18n="navFeatures">Features</a></li>
          <li class="nav-item"><a class="nav-link ${active === "styles" ? "active" : ""}" href="${rootPrefix}styles.html" data-i18n="navStyles">Styles</a></li>
          <li class="nav-item"><a class="nav-link ${active === "pricing" ? "active" : ""}" href="${rootPrefix}pricing.html" data-i18n="navPricing">Pricing</a></li>
          <li class="nav-item"><a class="nav-link ${active === "faq" ? "active" : ""}" href="${rootPrefix}faq.html" data-i18n="navFaq">FAQ</a></li>
          <li class="nav-item dropdown">
            <a class="nav-link dropdown-toggle" href="#" role="button" data-bs-toggle="dropdown" aria-label="${t("langLabel")}">${langLabel()}</a>
            <ul class="dropdown-menu dropdown-menu-end">
              ${LANGS.map((l) => `<li><button class="dropdown-item ${getLang() === l.id ? "active" : ""}" type="button" data-lang="${l.id}">${l.label}</button></li>`).join("")}
            </ul>
          </li>
          <li class="nav-item"><a class="nav-link" href="${loginHref}" data-i18n="navLogin">Log in</a></li>
          <li class="nav-item"><a class="btn btn-ta btn-sm ms-lg-2" href="${studioHref}" data-i18n="navStudio">Open Studio</a></li>
        </ul>
      </div>
    </div>`;

  nav.querySelectorAll("[data-lang]").forEach((btn) => {
    btn.addEventListener("click", () => switchLang(btn.getAttribute("data-lang")));
  });

  applyI18n(nav);
}

export function mountPublicFooter({ rootPrefix = "" } = {}) {
  const footer = document.getElementById("site-footer");
  if (!footer) return;
  footer.innerHTML = `
    <div class="container">
      <div class="row g-4">
        <div class="col-md-5">
          <div class="ta-brand text-white mb-2">
            <span class="ta-logo-mark" aria-hidden="true">T</span>
            Tune<span>AI</span>
          </div>
          <p class="mb-0 small opacity-75" data-i18n="footerRights">Design. Customize. Reimagine.</p>
        </div>
        <div class="col-6 col-md-3">
          <div class="fw-semibold text-white mb-2" data-i18n="footerProduct">Product</div>
          <ul class="list-unstyled small mb-0">
            <li class="mb-1"><a href="${rootPrefix}features.html" data-i18n="navFeatures">Features</a></li>
            <li class="mb-1"><a href="${rootPrefix}styles.html" data-i18n="navStyles">Styles</a></li>
            <li class="mb-1"><a href="${rootPrefix}pricing.html" data-i18n="navPricing">Pricing</a></li>
            <li class="mb-1"><a href="${rootPrefix}faq.html" data-i18n="navFaq">FAQ</a></li>
          </ul>
        </div>
        <div class="col-6 col-md-4">
          <div class="fw-semibold text-white mb-2" data-i18n="footerLegal">Legal</div>
          <ul class="list-unstyled small mb-0">
            <li class="mb-1"><a href="${rootPrefix}privacy.html" data-i18n="footerPrivacy">Privacy Policy</a></li>
            <li class="mb-1"><a href="${rootPrefix}terms.html" data-i18n="footerTerms">Terms of Service</a></li>
            <li class="mb-1"><a href="${rootPrefix}app/login.html" data-i18n="footerStudio">Studio login</a></li>
          </ul>
        </div>
      </div>
      <hr class="border-secondary my-4 opacity-25" />
      <p class="small mb-0 opacity-75">&copy; ${new Date().getFullYear()} TuneAI</p>
    </div>`;
  applyI18n(footer);
}
