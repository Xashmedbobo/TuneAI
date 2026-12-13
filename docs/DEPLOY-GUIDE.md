# TuneAI — ishlatish, URL va deploy

## Tirik URL lar

| Nima | URL |
| --- | --- |
| Web Studio | https://master.tuneai-web-6mf.pages.dev/ |
| Login | https://master.tuneai-web-6mf.pages.dev/app/login |
| Admin (Studio) | https://master.tuneai-web-6mf.pages.dev/app/admin |
| API via Cloudflare | https://master.tuneai-web-6mf.pages.dev/api/health |
| Azure API | http://tuneai-api-3042.centralus.azurecontainer.io:8080 |
| Azure health | http://tuneai-api-3042.centralus.azurecontainer.io:8080/api/health |
| Swagger | http://tuneai-api-3042.centralus.azurecontainer.io:8080/swagger |
| Admin (API host) | http://tuneai-api-3042.centralus.azurecontainer.io:8080/admin/ |

Cloudflare **project**: `tuneai-web` · **domen**: `tuneai-web-6mf.pages.dev`  
Brauzer → Cloudflare Pages → `/api/*` proxy → Azure ACI `:8080` → SQL

---

## Login / parollar

### Production

| Rol | Email | Parol |
| --- | --- | --- |
| User (Studio) | `ops@tuneai.local` | `TuneAIOps2026!` |
| Admin | — | Hali yo‘q (`AdminSetup__SetupSecret` Azureda sozlanmagan) |

Admin ochish (SetupSecret qo‘yilgach, bir marta):

```powershell
curl -X POST "http://tuneai-api-3042.centralus.azurecontainer.io:8080/api/auth/setup-admin" `
  -H "Content-Type: application/json" `
  -d "{\"email\":\"admin@tuneai.local\",\"password\":\"YOUR_STRONG_ADMIN_PASS!\",\"displayName\":\"System Admin\",\"setupSecret\":\"YOUR_SETUP_SECRET\"}"
```

### Lokal

| Email | Parol |
| --- | --- |
| `dev@tuneai.local` | `Admin123!` |

```powershell
cd D:\MYOFFICE\TuneAI
.\run-local.ps1
```

---

## Ishlatish

1. https://master.tuneai-web-6mf.pages.dev/app/login  
2. Login yoki Register → Garage → Studio → Generate  
3. Admin: faqat Admin role bilan `/app/admin`

OpenAI kaliti Azureda sozlangan (`/api/health` → `openAi: Configured`).

---

## Deploy

### Cloudflare (frontend)

```powershell
cd D:\MYOFFICE\TuneAI\TuneAI.Website
npx wrangler login   # bir marta
npx wrangler pages deploy . --project-name=tuneai-web --branch=master --commit-dirty=true
```

### Azure (backend)

```powershell
cd D:\MYOFFICE\TuneAI
dotnet publish TuneAI.Backend\TuneAI.Backend.csproj -c Release -o publish\azure
```

Keyin Docker/ACI yoki App Service ga yuklang. Zip: `publish\tuneai-api.zip`.

Majburiy env: `ConnectionStrings__DefaultConnection`, `Jwt__Secret`, `AdminSetup__SetupSecret`, `OpenAI__ApiKey`,  
`Cors__AllowedOrigins__0=https://master.tuneai-web-6mf.pages.dev`

### Lokal IIS

```powershell
.\deploy-iis.ps1
```

---

## Smoke

```powershell
Invoke-RestMethod https://master.tuneai-web-6mf.pages.dev/api/health
Invoke-RestMethod http://tuneai-api-3042.centralus.azurecontainer.io:8080/api/health
```
