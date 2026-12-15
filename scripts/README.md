# YouTube Cookie Auto-Sync (Optional, Website Only)

This script safely exports **ONLY `.youtube.com` cookies** (never Gmail/Cloudflare/GitHub/etc.) from your local Chrome browser and updates the `YT_COOKIES` secret on Hugging Face Space `Shakir20072007/linktovideodownloader`.

## One-time Setup (Windows)
1. Create a **Write** token on Hugging Face: https://huggingface.co/settings/tokens
2. Install Python packages:
   ```powershell
   pip install yt-dlp huggingface_hub
   ```
3. Run once to test:
   ```powershell
   $env:HF_TOKEN="hf_YOUR_WRITE_TOKEN"
   python scripts\sync_yt_cookies.py
   ```
   *(Close Chrome first if Chrome locks the cookie database.)*

4. To auto-run daily via **Windows Task Scheduler**:
   - Action: Start a program -> `python`
   - Arguments: `C:\Users\SHAKIR HOSSAIN\.gemini\antigravity\scratch\linktovideodownloader\scripts\sync_yt_cookies.py`
   - Set `HF_TOKEN` as a user environment variable (`setx HF_TOKEN "hf_YOUR_WRITE_TOKEN"`).
