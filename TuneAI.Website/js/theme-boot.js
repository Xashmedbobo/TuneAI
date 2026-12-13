/** Sync theme before paint (non-module). Keep in <head>. */
(function () {
  try {
    var t = localStorage.getItem("tuneai_web_theme");
    if (t !== "light" && t !== "dark") {
      t = window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light";
    }
    document.documentElement.setAttribute("data-theme", t);
  } catch (_) {}
})();
