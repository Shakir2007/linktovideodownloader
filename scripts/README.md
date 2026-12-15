# YouTube Cookie Auto-Sync (Optional, Website Only)

This script safely exports **ONLY `.youtube.com` cookies** (never Gmail/Cloudflare/GitHub/etc.) from up to 6 local Chrome profiles (multiple Gmail/YouTube accounts) and updates `YT_COOKIES`, `YT_COOKIES_2` ... `YT_COOKIES_6` on Hugging Face Space `Shakir20072007/linktovideodownloader`.

## One-time Setup (Windows)
1. Create a **Write** token on Hugging Face: https://huggingface.co/settings/tokens
2. Install Python packages:
   ```powershell
   pip install yt-dlp huggingface_hub
   ```
3. Run once to test (auto-detects all Chrome profiles):
   ```powershell
   $env:HF_TOKEN="hf_YOUR_WRITE_TOKEN"
   python scripts\sync_yt_cookies.py
   ```
   *(Close Chrome first if Chrome locks the cookie database.)*

## Adding 5 More Gmail Accounts (Up to 6 Slots)
- **Option A (Chrome Profiles):** Create Chrome profiles (`Profile 1` .. `Profile 5`), sign into YouTube in each, and `sync_yt_cookies.py` will automatically sync them to `YT_COOKIES` .. `YT_COOKIES_6`.
- **Option B (Manual `cookies.txt` per account):** Export `.youtube.com` cookies for an account and run:
  ```powershell
  python scripts\sync_yt_cookies.py --cookies-file path\to\youtube_cookies.txt --slot 2
  ```
  (Use `--slot 2` through `--slot 6` for each additional Gmail account.)
