import json
import os
import re
import shutil
import tempfile
import time
import urllib.parse
import urllib.request
from pathlib import Path
from typing import Any, Optional

import gradio as gr
import spaces
import uvicorn
import yt_dlp
from fastapi import BackgroundTasks, FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from pydantic import BaseModel, HttpUrl

MAX_VIDEO_HEIGHT = 2160  # 4K limit

app = FastAPI(
    title="LinkToVideoDownloader API",
    version="1.0.0",
    description="Real-format video & audio extractor/downloader up to 4K (2160p).",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


class FormatRequest(BaseModel):
    url: HttpUrl


_SHEET_CACHE: dict[str, Any] = {"ts": 0.0, "entries": []}
_SHEET_CACHE_TTL = 60.0


def _filter_youtube_cookies(raw_text: str) -> str:
    """Keep Netscape header and only .youtube.com cookie lines to avoid conflicts."""
    lines = ["# Netscape HTTP Cookie File", ""]
    for line in raw_text.splitlines():
        stripped = line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        parts = line.split("\t")
        if len(parts) < 7:
            continue
        domain = parts[0].lstrip(".").lower()
        if domain == "youtube.com" or domain.endswith(".youtube.com"):
            lines.append(line)
    return "\n".join(lines) + "\n" if len(lines) > 2 else ""


def _fetch_sheet_cookie_entries() -> list[str]:
    """Fetch isolated per-row cookie strings from private Google Sheet Web App."""
    sheet_url = os.getenv("SHEET_COOKIES_URL", "").strip()
    if not sheet_url:
        return []

    now = time.time()
    if now - float(_SHEET_CACHE["ts"]) < _SHEET_CACHE_TTL:
        return list(_SHEET_CACHE["entries"])

    sheet_key = os.getenv("SHEET_COOKIES_KEY", "").strip()
    req_url = sheet_url
    if sheet_key:
        sep = "&" if "?" in req_url else "?"
        req_url = f"{req_url}{sep}key={urllib.parse.quote(sheet_key)}"

    try:
        req = urllib.request.Request(req_url, headers={"User-Agent": "LinkToVideoDownloader/1.0"})
        with urllib.request.urlopen(req, timeout=8) as resp:
            data = json.loads(resp.read().decode("utf-8", errors="ignore"))
        raw_list = data.get("cookies") or []
        entries = [str(item).strip() for item in raw_list if str(item).strip()]
        _SHEET_CACHE["ts"] = now
        _SHEET_CACHE["entries"] = entries
        return entries
    except Exception:
        return list(_SHEET_CACHE["entries"])


def _get_cookie_files() -> list[str]:
    """Write Google Sheet rows and YT_COOKIES..YT_COOKIES_N to isolated temp files."""
    paths: list[str] = []

    for idx, raw_entry in enumerate(_fetch_sheet_cookie_entries(), start=1):
        filtered = _filter_youtube_cookies(raw_entry)
        if not filtered:
            continue
        cookie_path = Path(tempfile.gettempdir()) / f"yt_cookies_sheet_{idx}.txt"
        cookie_path.write_text(filtered, encoding="utf-8")
        paths.append(str(cookie_path))

    keys: list[tuple[int, str]] = []
    if os.getenv("YT_COOKIES", "").strip():
        keys.append((1, "YT_COOKIES"))
    for env_key in os.environ:
        m = re.fullmatch(r"YT_COOKIES_(\d+)", env_key)
        if m and os.getenv(env_key, "").strip():
            keys.append((int(m.group(1)), env_key))
    keys.sort(key=lambda item: item[0])

    for idx, env_key in keys:
        cookies_raw = os.getenv(env_key, "").strip()
        if not cookies_raw:
            continue
        cookie_path = Path(tempfile.gettempdir()) / f"yt_cookies_{idx}.txt"
        cookie_path.write_text(cookies_raw, encoding="utf-8")
        paths.append(str(cookie_path))
    return paths


def _base_ydl_opts(cookie_file: Optional[str] = None) -> dict[str, Any]:
    opts: dict[str, Any] = {
        "quiet": True,
        "no_warnings": True,
        "noplaylist": True,
        "geo_bypass": True,
        "nocheckcertificate": True,
        "http_headers": {
            "User-Agent": (
                "Mozilla/5.0 (Windows NT 10.0; Win64; x64) "
                "AppleWebKit/537.36 (KHTML, like Gecko) "
                "Chrome/131.0.0.0 Safari/537.36"
            )
        },
    }
    if shutil.which("node"):
        opts["js_runtimes"] = {"node": {}}
    if cookie_file:
        opts["cookiefile"] = cookie_file
    return opts


def _sanitize_filename(name: str) -> str:
    cleaned = re.sub(r'[\\/:*?"<>|]+', "_", name).strip()
    return cleaned[:120] or "download"


def _format_size(num_bytes: Optional[int]) -> Optional[str]:
    if not num_bytes or num_bytes <= 0:
        return None
    for unit in ("B", "KB", "MB", "GB"):
        if num_bytes < 1024:
            return f"{num_bytes:.1f} {unit}"
        num_bytes /= 1024  # type: ignore[assignment]
    return f"{num_bytes:.1f} TB"


def _quality_label(height: int) -> str:
    if height >= 2160:
        return "4K (2160p)"
    if height >= 1440:
        return "2K (1440p)"
    return f"{height}p"


def _run_ydl_with_fallback(
    url: str,
    extra_opts: Optional[dict[str, Any]] = None,
    download: bool = False,
) -> tuple[dict[str, Any], Optional[str]]:
    """Try each configured cookie account + fallback YouTube player clients."""
    cookie_files: list[Optional[str]] = list(_get_cookie_files()) or [None]
    is_youtube = "youtube.com" in url or "youtu.be" in url

    attempts: list[dict[str, Any]] = []
    for cookie_file in cookie_files:
        base = _base_ydl_opts(cookie_file)
        if extra_opts:
            base.update(extra_opts)
        attempts.append(base)
        if is_youtube:
            for clients in (["tv_embedded", "web"], ["android_vr"], ["ios", "web_safari"]):
                alt = dict(base)
                alt["extractor_args"] = {"youtube": {"player_client": clients}}
                attempts.append(alt)

    last_exc: Optional[Exception] = None
    for opts in attempts:
        try:
            with yt_dlp.YoutubeDL(opts) as ydl:
                info = ydl.extract_info(url, download=download)
                if info:
                    filename = ydl.prepare_filename(info) if download else None
                    return info, filename
        except Exception as exc:
            last_exc = exc
            msg = str(exc).lower()
            retryable = (
                "sign in to confirm",
                "bot",
                "requested format",
                "429",
                "too many requests",
                "cookies",
                "login",
            )
            if not any(token in msg for token in retryable):
                raise

    if last_exc:
        raise last_exc
    raise HTTPException(status_code=400, detail="Could not extract video info.")


def _extract_real_formats(url: str) -> dict[str, Any]:
    info, _ = _run_ydl_with_fallback(url, download=False)

    raw_formats: list[dict[str, Any]] = info.get("formats") or []

    # Best audio size estimate for video-only streams that will be merged
    audio_candidates = [
        f
        for f in raw_formats
        if f.get("vcodec") == "none" and f.get("acodec") not in (None, "none")
    ]
    best_audio_size = 0
    if audio_candidates:
        best_audio = max(
            audio_candidates,
            key=lambda f: (f.get("abr") or 0, f.get("tbr") or 0),
        )
        best_audio_size = (
            best_audio.get("filesize") or best_audio.get("filesize_approx") or 0
        )

    # Deduplicate real video formats by (height, ext), keeping highest bitrate/fps
    video_map: dict[tuple[int, str], dict[str, Any]] = {}
    for f in raw_formats:
        vcodec = f.get("vcodec")
        height = f.get("height")
        if not vcodec or vcodec == "none" or not height:
            continue
        if height > MAX_VIDEO_HEIGHT:
            continue

        ext = (f.get("ext") or "mp4").lower()
        # Normalize merged output ext to mp4/webm
        out_ext = "mp4" if ext in ("mp4", "m4v", "mov") else ext
        has_audio = f.get("acodec") not in (None, "none")
        size = f.get("filesize") or f.get("filesize_approx") or 0
        if not has_audio and size and best_audio_size:
            size += best_audio_size

        key = (int(height), out_ext)
        score = (
            1 if has_audio else 0,
            f.get("fps") or 0,
            f.get("tbr") or 0,
        )
        existing = video_map.get(key)
        if not existing or score > existing["_score"]:
            video_map[key] = {
                "format_id": f["format_id"],
                "quality": _quality_label(int(height)),
                "height": int(height),
                "fps": f.get("fps"),
                "ext": out_ext,
                "has_audio": has_audio,
                "needs_merge": not has_audio,
                "filesize": size if size > 0 else None,
                "filesize_text": _format_size(size) if size > 0 else None,
                "vcodec": vcodec.split(".")[0],
                "_score": score,
            }

    video_formats = sorted(
        video_map.values(),
        key=lambda x: (x["height"], 1 if x["ext"] == "mp4" else 0, x["fps"] or 0),
        reverse=True,
    )
    for item in video_formats:
        item.pop("_score", None)

    # Real audio formats only
    audio_map: dict[tuple[int, str], dict[str, Any]] = {}
    for f in audio_candidates:
        ext = (f.get("ext") or "m4a").lower()
        abr = int(round(f.get("abr") or f.get("tbr") or 0))
        size = f.get("filesize") or f.get("filesize_approx") or 0
        key = (abr, ext)
        existing = audio_map.get(key)
        if not existing or size > (existing.get("filesize") or 0):
            audio_map[key] = {
                "format_id": f["format_id"],
                "quality": f"{abr} kbps" if abr > 0 else "Original Audio",
                "abr": abr,
                "ext": ext,
                "filesize": size if size > 0 else None,
                "filesize_text": _format_size(size) if size > 0 else None,
                "acodec": (f.get("acodec") or "").split(".")[0],
            }

    audio_formats = sorted(
        audio_map.values(),
        key=lambda x: (x["abr"], 1 if x["ext"] == "m4a" else 0),
        reverse=True,
    )

    # Fallback: if site only has combined streams and zero separate audio streams,
    # expose best combined audio extraction only when video_formats exist.
    if not audio_formats and video_formats:
        audio_formats.append(
            {
                "format_id": "bestaudio/best",
                "quality": "Original Audio (M4A)",
                "abr": 0,
                "ext": "m4a",
                "filesize": None,
                "filesize_text": None,
                "acodec": "aac",
                "extract_audio": True,
            }
        )

    return {
        "title": info.get("title") or "Untitled Video",
        "thumbnail": info.get("thumbnail"),
        "duration": info.get("duration"),
        "uploader": info.get("uploader") or info.get("channel"),
        "extractor": info.get("extractor_key") or info.get("extractor"),
        "webpage_url": info.get("webpage_url") or url,
        "video_formats": video_formats,
        "audio_formats": audio_formats,
    }


@app.get("/health")
def health() -> dict[str, Any]:
    return {
        "status": "ok",
        "ffmpeg": str(bool(shutil.which("ffmpeg"))),
        "nodejs": str(bool(shutil.which("node"))),
        "sheet_configured": bool(os.getenv("SHEET_COOKIES_URL", "").strip()),
        "cookie_slots": len(_get_cookie_files()),
    }


@app.post("/api/formats")
def get_formats(payload: FormatRequest) -> dict[str, Any]:
    try:
        return _extract_real_formats(str(payload.url))
    except HTTPException:
        raise
    except Exception as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc


@app.get("/api/download")
def download_media(
    background_tasks: BackgroundTasks,
    url: str = Query(..., description="Source video URL"),
    format_id: str = Query(..., description="Exact yt-dlp format_id"),
    media_type: str = Query("video", pattern="^(video|audio)$"),
    needs_merge: bool = Query(False),
    extract_audio: bool = Query(False),
    ext: str = Query("mp4"),
):
    tmp_dir = tempfile.mkdtemp(prefix="ltvd_")
    background_tasks.add_task(shutil.rmtree, tmp_dir, True)

    opts = _base_ydl_opts()
    opts["outtmpl"] = os.path.join(tmp_dir, "%(title).100s.%(ext)s")

    if media_type == "video":
        if needs_merge:
            opts["format"] = f"{format_id}+bestaudio/best"
            opts["merge_output_format"] = ext if ext in ("mp4", "mkv", "webm") else "mp4"
        else:
            opts["format"] = format_id
    else:
        opts["format"] = format_id
        if extract_audio:
            opts["postprocessors"] = [
                {
                    "key": "FFmpegExtractAudio",
                    "preferredcodec": "m4a",
                }
            ]

    try:
        info, prepared = _run_ydl_with_fallback(url, extra_opts=opts, download=True)
        downloaded_path = prepared or ""
        if media_type == "video" and needs_merge and downloaded_path:
            merged_ext = opts.get("merge_output_format", "mp4")
            candidate = str(Path(downloaded_path).with_suffix(f".{merged_ext}"))
            if os.path.exists(candidate):
                downloaded_path = candidate
        elif media_type == "audio" and extract_audio and downloaded_path:
            candidate = str(Path(downloaded_path).with_suffix(".m4a"))
            if os.path.exists(candidate):
                downloaded_path = candidate

        if not downloaded_path or not os.path.exists(downloaded_path):
            files = list(Path(tmp_dir).glob("*"))
            if not files:
                raise HTTPException(status_code=500, detail="Download produced no file.")
            downloaded_path = str(files[0])

        title = _sanitize_filename(info.get("title") or "video")
        final_ext = Path(downloaded_path).suffix or f".{ext}"
        download_name = f"{title}{final_ext}"

        return FileResponse(
            path=downloaded_path,
            filename=download_name,
            media_type="application/octet-stream",
        )
    except HTTPException:
        raise
    except Exception as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc


@spaces.GPU
def _zerogpu_keep_satisfied() -> str:
    return "ZeroGPU runtime ready"


with gr.Blocks(title="LinkToVideoDownloader Backend") as demo:
    gr.Markdown(
        "# LinkToVideoDownloader Backend\n"
        "API endpoints active: `GET /health`, `POST /api/formats`, `GET /api/download`."
    )
    url_in = gr.Textbox(label="Test Video URL", placeholder="https://...")
    out_json = gr.JSON(label="Available Real Formats (Max 4K)")
    btn = gr.Button("Inspect Formats")
    btn.click(fn=_extract_real_formats, inputs=url_in, outputs=out_json)
    gpu_btn = gr.Button("Runtime Check", visible=False)
    gpu_out = gr.Textbox(visible=False)
    gpu_btn.click(fn=_zerogpu_keep_satisfied, inputs=None, outputs=gpu_out)

app = gr.mount_gradio_app(app, demo, path="/")

if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=int(os.getenv("PORT", "7860")))
