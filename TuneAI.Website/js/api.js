import { API_ROOT } from "./config.js";
import {
  clearSession,
  getAccessToken,
  getRefreshToken,
  loadSession,
  saveSession,
  updateUser,
} from "./auth.js";

class ApiError extends Error {
  constructor(message, status, data) {
    super(message);
    this.name = "ApiError";
    this.status = status;
    this.data = data;
  }
}

async function parseBody(res) {
  const text = await res.text();
  if (!text) return null;
  try {
    return JSON.parse(text);
  } catch {
    return { message: text };
  }
}

async function refreshSession() {
  const refreshToken = getRefreshToken();
  if (!refreshToken) return null;
  const res = await fetch(`${API_ROOT}/auth/refresh`, {
    method: "POST",
    headers: { Accept: "application/json", "Content-Type": "application/json" },
    body: JSON.stringify({ refreshToken }),
  });
  const data = await parseBody(res);
  if (!res.ok || !data?.accessToken) {
    clearSession();
    return null;
  }
  saveSession({
    accessToken: data.accessToken,
    refreshToken: data.refreshToken,
    expiresInSeconds: data.expiresInSeconds,
    user: data.user,
  });
  return data;
}

async function request(path, options = {}, allowRefresh = true) {
  const headers = {
    Accept: "application/json",
    ...(options.body && !(options.body instanceof FormData)
      ? { "Content-Type": "application/json" }
      : {}),
    ...(options.headers || {}),
  };
  const token = getAccessToken();
  if (token && options.auth !== false) {
    headers.Authorization = `Bearer ${token}`;
  }

  const res = await fetch(`${API_ROOT}${path}`, { ...options, headers });
  if (res.status === 401 && allowRefresh && options.auth !== false) {
    const refreshed = await refreshSession();
    if (refreshed) return request(path, options, false);
  }

  const data = await parseBody(res);
  if (!res.ok) {
    const msg =
      data?.message || data?.title || data?.detail || `HTTP ${res.status}`;
    throw new ApiError(msg, res.status, data);
  }
  return data;
}

export const api = {
  ApiError,

  health() {
    return request("/health", { auth: false });
  },

  register(email, password, displayName) {
    return request("/auth/register", {
      method: "POST",
      auth: false,
      body: JSON.stringify({ email, password, displayName }),
    });
  },

  login(email, password) {
    return request("/auth/login", {
      method: "POST",
      auth: false,
      body: JSON.stringify({ email, password }),
    });
  },

  forgotPassword(email) {
    return request("/auth/forgot-password", {
      method: "POST",
      auth: false,
      body: JSON.stringify({ email }),
    });
  },

  resetPassword(email, token, newPassword) {
    return request("/auth/reset-password", {
      method: "POST",
      auth: false,
      body: JSON.stringify({ email, token, newPassword }),
    });
  },

  async logout() {
    try {
      await request("/auth/logout", { method: "POST" });
    } catch {
      /* ignore */
    }
    clearSession();
  },

  getProfile() {
    return request("/auth/profile");
  },

  updateProfile(payload) {
    return request("/auth/profile", {
      method: "PUT",
      body: JSON.stringify(payload),
    });
  },

  deleteAccount() {
    return request("/auth/account", { method: "DELETE" });
  },

  getProjects({ page = 1, pageSize = 30, includeArchived = false } = {}) {
    const q = new URLSearchParams({
      page: String(page),
      pageSize: String(pageSize),
      includeArchived: String(includeArchived),
    });
    return request(`/carprojects?${q}`);
  },

  getProject(id) {
    return request(`/carprojects/${id}`);
  },

  createProject(payload) {
    return request("/carprojects", {
      method: "POST",
      body: JSON.stringify(payload),
    });
  },

  updateProject(id, payload) {
    return request(`/carprojects/${id}`, {
      method: "PUT",
      body: JSON.stringify(payload),
    });
  },

  deleteProject(id) {
    return request(`/carprojects/${id}`, { method: "DELETE" });
  },

  async uploadProjectImage(projectId, file) {
    const form = new FormData();
    form.append("file", file, file.name || "vehicle.jpg");
    return request(`/carprojects/${projectId}/image`, {
      method: "POST",
      body: form,
    });
  },

  projectImageUrl(id) {
    return `${API_ROOT}/carprojects/${id}/image`;
  },

  projectThumbUrl(id, size = 256) {
    return `${API_ROOT}/carprojects/${id}/image/thumb?size=${size}`;
  },

  generatedImageUrl(id) {
    return `${API_ROOT}/tuning/images/${id}`;
  },

  generatedThumbUrl(id, size = 256) {
    return `${API_ROOT}/tuning/images/${id}/thumb?size=${size}`;
  },

  async fetchAuthorizedBlob(url) {
    const headers = { Accept: "*/*" };
    const token = getAccessToken();
    if (token) headers.Authorization = `Bearer ${token}`;
    let res = await fetch(url, { headers });
    if (res.status === 401) {
      const refreshed = await refreshSession();
      if (refreshed) {
        headers.Authorization = `Bearer ${getAccessToken()}`;
        res = await fetch(url, { headers });
      }
    }
    if (!res.ok) throw new ApiError(`Image HTTP ${res.status}`, res.status);
    return res.blob();
  },

  getTuningStyles() {
    return request("/tuning/styles", { auth: false });
  },

  generateTuning(payload) {
    return request("/tuning/generate", {
      method: "POST",
      body: JSON.stringify(payload),
    });
  },

  getTuningRequest(id) {
    return request(`/tuning/requests/${id}`);
  },

  getTuningHistory({ page = 1, pageSize = 30 } = {}) {
    const q = new URLSearchParams({ page: String(page), pageSize: String(pageSize) });
    return request(`/tuning/history?${q}`);
  },

  toggleFavorite(imageId) {
    return request(`/tuning/images/${imageId}/favorite`, { method: "POST" });
  },

  getCreditBalance() {
    return request("/credits/balance");
  },

  getCreditTransactions({ page = 1, pageSize = 30 } = {}) {
    const q = new URLSearchParams({ page: String(page), pageSize: String(pageSize) });
    return request(`/credits/transactions?${q}`);
  },

  getCreditPackages() {
    return request("/credits/packages", { auth: false });
  },

  purchaseCredits(payload) {
    return request("/credits/purchase", {
      method: "POST",
      body: JSON.stringify(payload),
    });
  },

  applyAuthResponse(data) {
    saveSession({
      accessToken: data.accessToken,
      refreshToken: data.refreshToken,
      expiresInSeconds: data.expiresInSeconds,
      user: data.user,
    });
    return loadSession();
  },

  syncUserCredits(credits) {
    const user = loadSession()?.user;
    if (user) {
      updateUser({ ...user, availableCredits: credits });
    }
  },

  getAdminAnalytics() {
    return request("/admin/analytics");
  },

  getAdminUsers({ page = 1, pageSize = 20 } = {}) {
    const q = new URLSearchParams({ page: String(page), pageSize: String(pageSize) });
    return request(`/admin/users?${q}`);
  },

  adjustAdminUserCredits(userId, { creditAdjustment, reason }) {
    return request(`/admin/users/${userId}/credits`, {
      method: "POST",
      body: JSON.stringify({ creditAdjustment, reason }),
    });
  },

  toggleAdminUserStatus(userId) {
    return request(`/admin/users/${userId}/toggle-status`, { method: "POST" });
  },
};
