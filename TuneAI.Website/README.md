# TuneAI Web Studio

Public Bootstrap 5 site: SEO marketing pages + authenticated tuning studio.

## Local

1. Serve this folder (or `npx wrangler pages dev`).
2. For a local API, edit `js/config.local.js`:
   ```js
   window.TUNEAI_API_BASE = "http://127.0.0.1:5000";
   ```
3. Open `index.html` / `app/login.html`.

## Deploy (Cloudflare Pages)

Authenticate once in your own terminal (`npx wrangler login` or set `CLOUDFLARE_API_TOKEN`), then:

```powershell
cd D:\MYOFFICE\TuneAI\TuneAI.Website
npx wrangler pages deploy . --project-name=tuneai-web --branch=master --commit-dirty=true
```

Expected URL: `https://master.tuneai-web-6mf.pages.dev/`  
Full guide: [`docs/DEPLOY-GUIDE.md`](../docs/DEPLOY-GUIDE.md).

`/api/*` is proxied to Azure ACI by `functions/api/[[path]].js`. Add that Pages origin to API `Cors:AllowedOrigins` if you ever call the Azure host cross-origin without the proxy.
