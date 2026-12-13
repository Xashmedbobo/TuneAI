export function toast(message, type = "danger") {
  let host = document.getElementById("toast-host");
  if (!host) {
    host = document.createElement("div");
    host.id = "toast-host";
    document.body.appendChild(host);
  }
  const el = document.createElement("div");
  el.className = `alert alert-${type} shadow-sm mb-0 py-2 px-3`;
  el.setAttribute("role", "alert");
  el.textContent = message;
  host.appendChild(el);
  setTimeout(() => el.remove(), 4200);
}

export function fmtDate(iso) {
  if (!iso) return "—";
  try {
    return new Date(iso).toLocaleString();
  } catch {
    return iso;
  }
}

export function escapeHtml(str) {
  return String(str ?? "")
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;");
}

export function setBusy(btn, busy, label) {
  if (!btn) return;
  if (busy) {
    btn.dataset.prevText = btn.innerHTML;
    btn.disabled = true;
    btn.innerHTML = label || "…";
  } else {
    btn.disabled = false;
    if (btn.dataset.prevText) btn.innerHTML = btn.dataset.prevText;
  }
}

export function downloadBlob(blob, fileName) {
  const url = URL.createObjectURL(blob);
  const a = document.createElement("a");
  a.href = url;
  a.download = fileName;
  a.click();
  URL.revokeObjectURL(url);
}

export function param(name) {
  return new URLSearchParams(location.search).get(name);
}
