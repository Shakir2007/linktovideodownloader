"""
Safely extract ONLY `.youtube.com` cookies from local Chrome/Edge/Firefox
and push them to the Hugging Face Space secret `YT_COOKIES`.

Never uploads cookies from any other website (Google/Gmail, GitHub, Cloudflare, etc.).

Usage:
  pip install yt-dlp huggingface_hub
  set HF_TOKEN=hf_xxxxxxxxx
  python scripts/sync_yt_cookies.py
"""

import os
import sys
import tempfile
from pathlib import Path

SPACE_REPO_ID = os.getenv("HF_SPACE_REPO_ID", "Shakir20072007/linktovideodownloader")
BROWSER = os.getenv("COOKIE_BROWSER", "chrome")
SECRET_NAME = "YT_COOKIES"


def extract_youtube_only_cookies(browser: str) -> str:
    """Use yt-dlp's cookie jar reader and keep ONLY youtube.com entries."""
    try:
        import yt_dlp
    except ImportError:
        sys.exit("Missing dependency: run `pip install yt-dlp huggingface_hub`")

    with tempfile.TemporaryDirectory(prefix="yt_cookie_sync_") as tmp_dir:
        out_file = Path(tmp_dir) / "all_cookies.txt"
        ydl_opts = {
            "quiet": True,
            "no_warnings": True,
            "cookiesfrombrowser": (browser,),
            "cookiefile": str(out_file),
            "skip_download": True,
        }
        # Reading a lightweight info URL forces yt-dlp to load & dump cookies
        try:
            with yt_dlp.YoutubeDL(ydl_opts) as ydl:
                ydl.cookiejar.save(str(out_file), ignore_discard=True, ignore_expires=True)
        except Exception as exc:
            sys.exit(f"Could not read cookies from {browser}: {exc}")

        if not out_file.exists():
            sys.exit(f"No cookie file produced from {browser}.")

        lines = [
            "# Netscape HTTP Cookie File",
            "# YouTube-only cookies synced automatically",
            "",
        ]
        kept = 0
        for line in out_file.read_text(encoding="utf-8", errors="ignore").splitlines():
            if not line or line.startswith("#"):
                continue
            parts = line.split("\t")
            if len(parts) < 7:
                continue
            domain = parts[0].lstrip(".").lower()
            if domain == "youtube.com" or domain.endswith(".youtube.com"):
                lines.append(line)
                kept += 1

        if kept == 0:
            sys.exit("No .youtube.com cookies found. Make sure you are logged into youtube.com.")

        return "\n".join(lines) + "\n"


def push_secret_to_hf(cookie_text: str, repo_id: str, token: str) -> None:
    try:
        from huggingface_hub import HfApi
    except ImportError:
        sys.exit("Missing dependency: run `pip install huggingface_hub`")

    api = HfApi(token=token)
    api.add_space_secret(repo_id=repo_id, key=SECRET_NAME, value=cookie_text)
    print(f"Synced {SECRET_NAME} to Hugging Face Space: {repo_id}")


def main() -> None:
    token = os.getenv("HF_TOKEN", "").strip()
    if not token:
        sys.exit("Set HF_TOKEN environment variable (Hugging Face Write Token) first.")

    cookie_text = extract_youtube_only_cookies(BROWSER)
    count = sum(1 for l in cookie_text.splitlines() if l and not l.startswith("#"))
    print(f"Extracted {count} YouTube-only cookies from {BROWSER}.")
    push_secret_to_hf(cookie_text, SPACE_REPO_ID, token)


if __name__ == "__main__":
    main()
