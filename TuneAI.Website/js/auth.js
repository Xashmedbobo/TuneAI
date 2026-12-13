const STORAGE_KEY = "tuneai_web_session";

export function loadSession() {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    return raw ? JSON.parse(raw) : null;
  } catch {
    return null;
  }
}

export function saveSession(session) {
  if (session) localStorage.setItem(STORAGE_KEY, JSON.stringify(session));
  else localStorage.removeItem(STORAGE_KEY);
}

export function clearSession() {
  localStorage.removeItem(STORAGE_KEY);
}

export function isLoggedIn() {
  const s = loadSession();
  return Boolean(s?.accessToken);
}

export function getAccessToken() {
  return loadSession()?.accessToken || null;
}

export function getRefreshToken() {
  return loadSession()?.refreshToken || null;
}

export function getUser() {
  return loadSession()?.user || null;
}

export function updateUser(user) {
  const s = loadSession();
  if (!s) return;
  s.user = user;
  saveSession(s);
}

export function requireAuth(loginPath = "login.html") {
  if (!isLoggedIn()) {
    const next = encodeURIComponent(location.pathname.split("/").pop() + location.search);
    location.href = `${loginPath}?next=${next}`;
    return false;
  }
  return true;
}

/** Studio pages that require Admin role (same session as the rest of the app). */
export function requireAdmin(fallbackPath = "home.html") {
  if (!requireAuth()) return false;
  if (getUser()?.role !== "Admin") {
    location.href = fallbackPath;
    return false;
  }
  return true;
}

export function isAdmin() {
  return getUser()?.role === "Admin";
}
