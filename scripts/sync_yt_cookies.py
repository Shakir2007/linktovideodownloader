"""
Safely extract ONLY `.youtube.com` cookies from one or more local Chrome profiles
(e.g., multiple Gmail/YouTube accounts) and push them to Hugging Face Space secrets:
  Slot 1 -> YT_COOKIES
  Slot 2 -> YT_COOKIES_2
  ...
  Slot 6 -> YT_COOKIES_6

Never uploads cookies from any other website (Google/Gmail, GitHub, Cloudflare, etc.).

Usage:
  pip install yt-dlp huggingface_hub
  set HF_TOKEN=hf_xxxxxxxxx
  python scripts/sync_yt_cookies.py
  python scripts/sync_yt_cookies.py --profile "Profile 1" --slot 2
  python scripts/sync_yt_cookies.py --cookies-file path\\to\\youtube_cookies.txt --slot 3
"""

import argparse
import os
import sys
import tempfile
from pathlib import Path
from typing import Optional

SPACE_REPO_ID = os.getenv("HF_SPACE_REPO_ID", "Shakir20072007/linktovideodownloader")
BROWSER = os.getenv("COOKIE_BROWSER", "chrome")
MAX_SLOTS = int(os.getenv("MAX_COOKIE_SLOTS", "6"))


def secret_name_for_slot(slot: int) -> str:
    return "YT_COOKIES" if slot <= 1 else f"YT_COOKIES_{slot}"


def filter_youtube_only(raw_cookie_text: str) -> tuple[str, int]:
    """Keep ONLY .youtube.com Netscape cookie lines."""
    lines = [
        "# Netscape HTTP Cookie File",
        "# YouTube-only cookies synced automatically",
        "",
    ]
    kept = 0
    for line in raw_cookie_text.splitlines():
        if not line or line.startswith("#"):
            continue
        parts = line.split("\t")
        if len(parts) < 7:
            continue
        domain = parts[0].lstrip(".").lower()
        if domain == "youtube.com" or domain.endswith(".youtube.com"):
            lines.append(line)
            kept += 1
    return "\n".join(lines) + "\n", kept


def discover_chrome_profiles() -> list[str]:
    """Return existing Chrome profile directory names (Default, Profile 1, ...)."""
    env_profiles = os.getenv("COOKIE_PROFILES", "").strip()
    if env_profiles:
        return [p.strip() for p in env_profiles.split(",") if p.strip()]

    local_app = os.getenv("LOCALAPPDATA", "")
    chrome_user_data = Path(local_app) / "Google" / "Chrome" / "User Data"
    if not chrome_user_data.exists():
        return ["Default"]

    profiles: list[str] = []
    if (chrome_user_data / "Default").is_dir():
        profiles.append("Default")
    for p in sorted(chrome_user_data.glob("Profile *")):
        if p.is_dir():
            profiles.append(p.name)
    return profiles or ["Default"]


def extract_youtube_only_cookies(browser: str, profile: Optional[str] = None) -> tuple[str, int]:
    """Use yt-dlp's cookie jar reader for a browser/profile and keep ONLY youtube.com."""
    try:
        import yt_dlp
    except ImportError:
        sys.exit("Missing dependency: run `pip install yt-dlp huggingface_hub`")

    browser_spec = (browser, profile) if profile else (browser,)
    with tempfile.TemporaryDirectory(prefix="yt_cookie_sync_") as tmp_dir:
        out_file = Path(tmp_dir) / "all_cookies.txt"
        ydl_opts = {
            "quiet": True,
            "no_warnings": True,
            "cookiesfrombrowser": browser_spec,
            "cookiefile": str(out_file),
            "skip_download": True,
        }
        with yt_dlp.YoutubeDL(ydl_opts) as ydl:
            ydl.cookiejar.save(str(out_file), ignore_discard=True, ignore_expires=True)

        if not out_file.exists():
            return "", 0

        return filter_youtube_only(out_file.read_text(encoding="utf-8", errors="ignore"))


def push_secret_to_hf(cookie_text: str, secret_name: str, repo_id: str, token: str) -> None:
    try:
        from huggingface_hub import HfApi
    except ImportError:
        sys.exit("Missing dependency: run `pip install huggingface_hub`")

    api = HfApi(token=token)
    api.add_space_secret(repo_id=repo_id, key=secret_name, value=cookie_text)
    print(f"Synced {secret_name} to Hugging Face Space: {repo_id}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Sync YouTube-only cookies to Hugging Face.")
    parser.add_argument("--profile", help="Specific Chrome profile name (e.g. 'Default', 'Profile 1').")
    parser.add_argument("--slot", type=int, help="Target secret slot 1..6 (1=YT_COOKIES, 2=YT_COOKIES_2).")
    parser.add_argument("--cookies-file", help="Path to an exported Netscape cookies.txt file.")
    args = parser.parse_args()

    token = os.getenv("HF_TOKEN", "").strip()
    if not token:
        sys.exit("Set HF_TOKEN environment variable (Hugging Face Write Token) first.")

    if args.cookies_file:
        raw = Path(args.cookies_file).read_text(encoding="utf-8", errors="ignore")
        cookie_text, count = filter_youtube_only(raw)
        if count == 0:
            sys.exit("No .youtube.com cookies found in the provided file.")
        slot = args.slot or 1
        secret_name = secret_name_for_slot(slot)
        print(f"Filtered {count} YouTube-only cookies from {args.cookies_file} -> {secret_name}.")
        push_secret_to_hf(cookie_text, secret_name, SPACE_REPO_ID, token)
        return

    if args.profile:
        profiles = [args.profile]
    elif BROWSER.lower() == "chrome":
        profiles = discover_chrome_profiles()[:MAX_SLOTS]
    else:
        profiles = [None]  # type: ignore[list-item]

    synced = 0
    for idx, profile in enumerate(profiles, start=1):
        slot = args.slot if (args.slot and len(profiles) == 1) else idx
        secret_name = secret_name_for_slot(slot)
        label = f"{BROWSER}/{profile}" if profile else BROWSER
        try:
            cookie_text, count = extract_youtube_only_cookies(BROWSER, profile)
        except Exception as exc:
            print(f"Skipped {label}: {exc}")
            continue

        if count == 0:
            print(f"Skipped {label}: no .youtube.com cookies found.")
            continue

        print(f"Extracted {count} YouTube-only cookies from {label} -> {secret_name}.")
        push_secret_to_hf(cookie_text, secret_name, SPACE_REPO_ID, token)
        synced += 1

    if synced == 0:
        sys.exit("No profiles were synced. Close Chrome if locked, or use --cookies-file.")


if __name__ == "__main__":
    main()
