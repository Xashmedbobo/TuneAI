(() => {
  const API = "/api";
  const STORAGE_KEY = "tuneai_admin_session";

  const els = {
    viewLogin: document.getElementById("view-login"),
    viewApp: document.getElementById("view-app"),
    loginForm: document.getElementById("login-form"),
    loginEmail: document.getElementById("login-email"),
    loginPassword: document.getElementById("login-password"),
    loginError: document.getElementById("login-error"),
    loginSubmit: document.getElementById("login-submit"),
    logoutBtn: document.getElementById("logout-btn"),
    refreshBtn: document.getElementById("refresh-btn"),
    adminChip: document.getElementById("admin-chip"),
    pageTitle: document.getElementById("page-title"),
    analyticsGrid: document.getElementById("analytics-grid"),
    stylesList: document.getElementById("styles-list"),
    usersTbody: document.getElementById("users-tbody"),
    usersPageLabel: document.getElementById("users-page-label"),
    usersPrev: document.getElementById("users-prev"),
    usersNext: document.getElementById("users-next"),
    globalError: document.getElementById("global-error"),
    tabOverview: document.getElementById("tab-overview"),
    tabUsers: document.getElementById("tab-users"),
    creditsDialog: document.getElementById("credits-dialog"),
    creditsForm: document.getElementById("credits-form"),
    creditsUserLabel: document.getElementById("credits-user-label"),
    creditsAmount: document.getElementById("credits-amount"),
    creditsReason: document.getElementById("credits-reason"),
    creditsError: document.getElementById("credits-error"),
    creditsCancel: document.getElementById("credits-cancel"),
  };

  const state = {
    session: null,
    tab: "overview",
    usersPage: 1,
    usersPageSize: 20,
    usersTotalPages: 1,
    creditsUserId: null,
  };

  function loadSession() {
    try {
      const raw = sessionStorage.getItem(STORAGE_KEY);
      return raw ? JSON.parse(raw) : null;
    } catch {
      return null;
    }
  }

  function saveSession(session) {
    state.session = session;
    if (session) sessionStorage.setItem(STORAGE_KEY, JSON.stringify(session));
    else sessionStorage.removeItem(STORAGE_KEY);
  }

  function showError(el, message) {
    if (!message) {
      el.hidden = true;
      el.textContent = "";
      return;
    }
    el.hidden = false;
    el.textContent = message;
  }

  async function api(path, options = {}) {
    const headers = {
      Accept: "application/json",
      ...(options.body ? { "Content-Type": "application/json" } : {}),
      ...(options.headers || {}),
    };
    if (state.session?.accessToken) {
      headers.Authorization = `Bearer ${state.session.accessToken}`;
    }

    const res = await fetch(`${API}${path}`, { ...options, headers });
    let data = null;
    const text = await res.text();
    if (text) {
      try {
        data = JSON.parse(text);
      } catch {
        data = { message: text };
      }
    }

    if (!res.ok) {
      const msg = data?.message || data?.title || `HTTP ${res.status}`;
      const err = new Error(msg);
      err.status = res.status;
      throw err;
    }
    return data;
  }

  function setView(authed) {
    els.viewLogin.classList.toggle("hidden", authed);
    els.viewApp.classList.toggle("hidden", !authed);
  }

  function setTab(tab) {
    state.tab = tab;
    document.querySelectorAll(".nav-item").forEach((btn) => {
      btn.classList.toggle("active", btn.dataset.tab === tab);
    });
    els.tabOverview.classList.toggle("hidden", tab !== "overview");
    els.tabUsers.classList.toggle("hidden", tab !== "users");
    els.pageTitle.textContent = tab === "users" ? "Users" : "Overview";
  }

  function money(n) {
    return new Intl.NumberFormat(undefined, { style: "currency", currency: "USD" }).format(n ?? 0);
  }

  function formatDate(iso) {
    if (!iso) return "—";
    const d = new Date(iso);
    return d.toLocaleDateString(undefined, { year: "numeric", month: "short", day: "numeric" });
  }

  function renderAnalytics(a) {
    const cards = [
      ["Total users", a.totalUsers],
      ["Active users", a.activeUsers],
      ["Projects", a.totalProjects],
      ["Generations", a.totalGenerations],
      ["Successful", a.successfulGenerations],
      ["Failed", a.failedGenerations],
      ["Credits issued", a.totalCreditsIssued],
      ["Credits used", a.totalCreditsConsumed],
      ["Revenue", money(a.totalRevenue)],
    ];
    els.analyticsGrid.innerHTML = cards
      .map(
        ([label, value]) => `
      <article class="stat">
        <div class="label">${label}</div>
        <div class="value">${value ?? 0}</div>
      </article>`
      )
      .join("");

    const styles = a.popularStyles || [];
    const max = Math.max(1, ...styles.map((s) => s.count || 0));
    els.stylesList.innerHTML = styles.length
      ? styles
          .map(
            (s) => `
        <div class="style-row">
          <div>
            <strong>${escapeHtml(s.style || "—")}</strong>
            <div class="style-bar"><span style="width:${Math.round(((s.count || 0) / max) * 100)}%"></span></div>
          </div>
          <span>${s.count || 0}</span>
        </div>`
          )
          .join("")
      : `<p class="muted">No generation style stats yet.</p>`;
  }

  function escapeHtml(s) {
    return String(s)
      .replaceAll("&", "&amp;")
      .replaceAll("<", "&lt;")
      .replaceAll(">", "&gt;")
      .replaceAll('"', "&quot;");
  }

  function renderUsers(page) {
    const items = page.items || [];
    state.usersTotalPages = Math.max(1, page.totalPages || 1);
    state.usersPage = page.pageNumber || state.usersPage;
    els.usersPageLabel.textContent = `Page ${state.usersPage} / ${state.usersTotalPages} · ${page.totalCount ?? 0} users`;
    els.usersPrev.disabled = state.usersPage <= 1;
    els.usersNext.disabled = state.usersPage >= state.usersTotalPages;

    els.usersTbody.innerHTML = items
      .map((u) => {
        const active = !!u.isActive;
        return `
      <tr data-id="${u.id}">
        <td class="user-cell">
          <strong>${escapeHtml(u.displayName || "—")}</strong>
          <span>${escapeHtml(u.email || "")}</span>
        </td>
        <td><span class="badge role">${escapeHtml(u.role || "User")}</span></td>
        <td>${u.availableCredits ?? 0}</td>
        <td>${u.projectCount ?? 0}</td>
        <td>${u.generationCount ?? 0}</td>
        <td><span class="badge ${active ? "ok" : "off"}">${active ? "Active" : "Disabled"}</span></td>
        <td>${formatDate(u.createdAtUtc)}</td>
        <td>
          <div class="row-actions">
            <button type="button" class="btn secondary" data-action="credits">Credits</button>
            <button type="button" class="btn ${active ? "danger" : "secondary"}" data-action="toggle">
              ${active ? "Disable" : "Enable"}
            </button>
          </div>
        </td>
      </tr>`;
      })
      .join("");
  }

  async function refreshOverview() {
    const analytics = await api("/admin/analytics");
    renderAnalytics(analytics);
  }

  async function refreshUsers() {
    const page = await api(
      `/admin/users?page=${state.usersPage}&pageSize=${state.usersPageSize}`
    );
    renderUsers(page);
  }

  async function refreshAll() {
    showError(els.globalError, "");
    try {
      if (state.tab === "users") await refreshUsers();
      else await refreshOverview();
    } catch (e) {
      if (e.status === 401 || e.status === 403) {
        logout("Session expired or not an Admin account.");
        return;
      }
      showError(els.globalError, e.message || "Failed to load data.");
    }
  }

  async function login(email, password) {
    const data = await api("/auth/login", {
      method: "POST",
      body: JSON.stringify({ email, password }),
    });
    const role = data?.user?.role;
    if (role !== "Admin") {
      throw new Error("This account is not an Admin. Use an Admin user.");
    }
    saveSession({
      accessToken: data.accessToken,
      refreshToken: data.refreshToken,
      user: data.user,
    });
  }

  function logout(message) {
    saveSession(null);
    setView(false);
    if (message) showError(els.loginError, message);
  }

  function openCreditsModal(user) {
    state.creditsUserId = user.id;
    els.creditsUserLabel.textContent = `${user.displayName} · ${user.email} · balance ${user.availableCredits}`;
    els.creditsAmount.value = "10";
    els.creditsReason.value = "Admin adjustment";
    showError(els.creditsError, "");
    els.creditsDialog.showModal();
  }

  // Events
  els.loginForm.addEventListener("submit", async (ev) => {
    ev.preventDefault();
    showError(els.loginError, "");
    els.loginSubmit.disabled = true;
    try {
      await login(els.loginEmail.value.trim(), els.loginPassword.value);
      els.adminChip.textContent = state.session.user.email;
      setView(true);
      setTab("overview");
      await refreshAll();
    } catch (e) {
      showError(els.loginError, e.message || "Login failed.");
    } finally {
      els.loginSubmit.disabled = false;
    }
  });

  els.logoutBtn.addEventListener("click", () => logout(""));
  els.refreshBtn.addEventListener("click", () => refreshAll());

  document.querySelectorAll(".nav-item").forEach((btn) => {
    btn.addEventListener("click", async () => {
      setTab(btn.dataset.tab);
      await refreshAll();
    });
  });

  els.usersPrev.addEventListener("click", async () => {
    if (state.usersPage > 1) {
      state.usersPage -= 1;
      await refreshUsers();
    }
  });
  els.usersNext.addEventListener("click", async () => {
    if (state.usersPage < state.usersTotalPages) {
      state.usersPage += 1;
      await refreshUsers();
    }
  });

  els.usersTbody.addEventListener("click", async (ev) => {
    const btn = ev.target.closest("button[data-action]");
    if (!btn) return;
    const tr = btn.closest("tr");
    const id = tr?.dataset.id;
    if (!id) return;

    const email = tr.querySelector(".user-cell span")?.textContent || "";
    const name = tr.querySelector(".user-cell strong")?.textContent || "";
    const credits = Number(tr.children[2]?.textContent || 0);

    try {
      if (btn.dataset.action === "credits") {
        openCreditsModal({ id, email, displayName: name, availableCredits: credits });
        return;
      }
      if (btn.dataset.action === "toggle") {
        btn.disabled = true;
        await api(`/admin/users/${id}/toggle-status`, { method: "POST" });
        await refreshUsers();
      }
    } catch (e) {
      showError(els.globalError, e.message || "Action failed.");
    } finally {
      btn.disabled = false;
    }
  });

  els.creditsCancel.addEventListener("click", () => els.creditsDialog.close());
  els.creditsForm.addEventListener("submit", async (ev) => {
    ev.preventDefault();
    showError(els.creditsError, "");
    const amount = Number(els.creditsAmount.value);
    const reason = els.creditsReason.value.trim();
    if (!state.creditsUserId || !Number.isFinite(amount) || amount === 0 || !reason) {
      showError(els.creditsError, "Enter a non-zero adjustment and reason.");
      return;
    }
    try {
      await api(`/admin/users/${state.creditsUserId}/credits`, {
        method: "POST",
        body: JSON.stringify({ creditAdjustment: amount, reason }),
      });
      els.creditsDialog.close();
      await refreshUsers();
    } catch (e) {
      showError(els.creditsError, e.message || "Could not adjust credits.");
    }
  });

  // Boot
  state.session = loadSession();
  if (state.session?.accessToken && state.session?.user?.role === "Admin") {
    els.adminChip.textContent = state.session.user.email;
    setView(true);
    setTab("overview");
    refreshAll();
  } else {
    saveSession(null);
    setView(false);
  }
})();
