---
title: LinkToVideoDownloader API
emoji: 🎬
colorFrom: indigo
colorTo: purple
sdk: gradio
sdk_version: 4.44.0
app_file: app.py
pinned: false
---

# LinkToVideoDownloader Backend

FastAPI + Gradio + `yt-dlp` + `ffmpeg` backend for `linktovideodownloader.quantamnetpro.com`.
- Extracts only **real available** video (up to 4K / 2160p) and audio formats.
- Remuxes video+audio streams with `ffmpeg` (`-c copy` when compatible) for fast 4K downloads.
- Optional `YT_COOKIES` Hugging Face Space Secret (raw Netscape `cookies.txt` content) to avoid bot checks on datacenter IPs.
