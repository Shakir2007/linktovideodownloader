# LinkToVideoDownloader

Web + Native Android APK (Flutter, **zero WebView**, 100% identical UI) powered by **Cloudflare + Hugging Face Gradio Space + GitHub**.

## Folder Structure
- `backend/` — Hugging Face Gradio + FastAPI + `yt-dlp` + `ffmpeg` server (real formats only, max 4K/2160p).
- `cloudflare-worker/` — Cloudflare Worker for 24/7 Cron keep-alive (`/health` ping every 30 min) + `/api/*` reverse proxy.
- `flutter_app/` — Single Flutter codebase for both **Website** and **Native Android APK**.
- `.github/workflows/build-and-deploy.yml` — Automatically builds Web & `.apk` on every push to `main`.

## Deployment Steps

### 1. Hugging Face Space (Backend)
1. Create a new **Gradio** Space on Hugging Face (Free CPU Basic).
2. Upload the contents of `backend/` (`app.py`, `requirements.txt`, `packages.txt`, `README.md`).
3. (Optional, recommended for YouTube) Add a Space Secret named `YT_COOKIES` containing your Netscape-format `cookies.txt` text.
4. Copy your Space direct URL (e.g. `https://yourname-linktovideodownloader.hf.space`).

### 2. Cloudflare Worker (Keep-Alive + API Proxy)
1. Edit `cloudflare-worker/wrangler.toml` and set `HF_SPACE_URL` to your Hugging Face Space URL.
2. Deploy with Wrangler (`npx wrangler deploy` inside `cloudflare-worker/`).
3. In Cloudflare Dashboard -> Workers -> Triggers -> **Routes**, add:
   - `linktovideodownloader.quantamnetpro.com/api/*`
   - `linktovideodownloader.quantamnetpro.com/health`

### 3. GitHub + Cloudflare Pages + Android APK
1. Push this entire repo to GitHub.
2. GitHub Actions will automatically build:
   - `web-dist` (upload to Cloudflare Pages or set `CLOUDFLARE_API_TOKEN` & `CLOUDFLARE_ACCOUNT_ID` in GitHub Secrets for auto-deploy).
   - `android-apk` (`app-release.apk` downloadable directly from the GitHub Actions run artifacts).
3. In Cloudflare Pages -> Custom Domains, attach `linktovideodownloader.quantamnetpro.com`.
