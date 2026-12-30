#!/usr/bin/env python3
"""Fetch & master 15 realistic CC0 SFX files into assets/audio/sfx/ via Openverse/Freesound + ffmpeg."""

import json
import re
import shutil
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SFX_DIR = ROOT / "assets" / "audio" / "sfx"

API_HEADERS = {
    "User-Agent": "ChairRushGodot/1.0",
    "Accept": "application/json",
}

DOWNLOAD_HEADERS = {
    "User-Agent": "ChairRushGodot/1.0",
}

SUPPORTED_EXTS = (".ogg", ".wav", ".mp3")

# (stem_name, is_loop, max_dur_sec, target_rms_db, highpass_hz, [candidate_queries])
SFX_SPECS = [
    ("wheel_roll_loop", True, 3.2, -13.5, 55, ["office chair wheels rolling floor", "skateboard rolling concrete"]),
    ("wheel_drift_loop", True, 2.8, -13.5, 180, ["squeak", "tire screech skid", "rubber squeak"]),
    ("rail_grind_loop", True, 2.8, -12.5, 140, ["metal grinding", "metal scrape loop", "metal scrape"]),
    ("chair_jump", False, 0.45, -12.0, 75, ["pneumatic air release", "pneumatic whoosh", "office chair lift"]),
    ("chair_land", False, 0.45, -10.5, 45, ["thud floor", "skateboard landing", "metal chair thud floor"]),
    ("chair_flip", False, 0.50, -12.0, 90, ["fast air whoosh", "fast air whoosh spin"]),
    ("chair_crash_dead", False, 1.45, -10.5, 45, ["chair crash metal", "chair crash metal clatter"]),
    ("glass_break", False, 1.40, -11.0, 120, ["glass shatter break", "window glass break"]),
    ("door_break", False, 0.85, -10.5, 50, ["door smash break wood", "door slam break"]),
    ("meeting_disrupt", False, 1.65, -12.0, 110, ["crowd gasp surprise", "people gasp panic", "crowd shout gasp"]),
    ("coffee_pickup", False, 0.34, -11.5, 180, ["ceramic cup clink", "mug clink", "spoon cup clink"]),
    ("turbo_boost", False, 0.72, -11.5, 70, ["compressed air burst", "air release whoosh", "jet whoosh"]),
    ("water_splash", False, 0.65, -11.5, 95, ["big water splash", "water splash", "splash pool"]),
    ("checkpoint_chime", False, 0.90, -12.0, 220, ["service desk bell", "reception bell", "elevator ding"]),
    ("desk_clatter", False, 0.70, -11.5, 85, ["objects clatter wood", "plastic rattle impact", "cups clatter"]),
]


def query_openverse(query: str) -> list[dict]:
    params = urllib.parse.urlencode({"q": query, "license": "cc0", "page_size": 6})
    url = f"https://api.openverse.org/v1/audio/?{params}"
    time.sleep(0.4)
    req = urllib.request.Request(url, headers=API_HEADERS)
    with urllib.request.urlopen(req, timeout=25) as resp:
        data = json.loads(resp.read().decode("utf-8"))
    return data.get("results", [])


def query_freesound_cc0(query: str) -> list[dict]:
    params = urllib.parse.urlencode({"q": query, "f": 'license:"Creative Commons 0"'})
    url = f"https://freesound.org/search/?{params}"
    time.sleep(0.4)
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (ChairRushGodot/1.0)"})
    html = urllib.request.urlopen(req, timeout=25).read().decode("utf-8", "ignore")

    blocks = re.findall(r'class="bw-player"[^>]*>', html)
    results: list[dict] = []
    for idx, tag in enumerate(blocks[:10]):
        ogg_m = re.search(r'data-ogg="([^"]+)"', tag)
        mp3_m = re.search(r'data-mp3="([^"]+)"', tag)
        dur_m = re.search(r'data-duration="([^"]+)"', tag)
        title_m = re.search(r'data-title="([^"]+)"', tag)
        ogg_lq = ogg_m.group(1) if ogg_m else ""
        mp3_lq = mp3_m.group(1) if mp3_m else ""
        dur_ms = int(float(dur_m.group(1)) * 1000.0) if dur_m else 0
        title = title_m.group(1) if title_m else f"freesound_{idx}"

        alt_files = []
        if ogg_lq:
            alt_files.append({"url": ogg_lq.replace("-lq.ogg", "-hq.ogg"), "filetype": "ogg"})
            alt_files.append({"url": ogg_lq, "filetype": "ogg"})
        if mp3_lq:
            alt_files.append({"url": mp3_lq.replace("-lq.mp3", "-hq.mp3"), "filetype": "mp3"})
            alt_files.append({"url": mp3_lq, "filetype": "mp3"})

        if alt_files:
            results.append(
                {
                    "id": ogg_lq or mp3_lq,
                    "title": title,
                    "url": alt_files[0]["url"],
                    "filetype": alt_files[0]["filetype"],
                    "alt_files": alt_files[1:],
                    "duration": dur_ms,
                }
            )
    return results


def iter_playable_options(item: dict) -> list[tuple[str, str]]:
    raw: list[tuple[str, str]] = []
    raw.append((str(item.get("url", "")), str(item.get("filetype") or "").lower().strip(".")))
    for alt in item.get("alt_files") or []:
        if isinstance(alt, dict):
            raw.append((str(alt.get("url", "")), str(alt.get("filetype") or "").lower().strip(".")))

    ordered: list[tuple[str, str]] = []
    seen: set[str] = set()
    for target_ext in SUPPORTED_EXTS:
        for url, ft in raw:
            if not url.startswith("http") or "freesound.org/apiv2/" in url or url in seen:
                continue
            ext = ""
            if ft in ("ogg", "oga"):
                ext = ".ogg"
            elif ft in ("wav", "wave"):
                ext = ".wav"
            elif ft == "mp3":
                ext = ".mp3"
            else:
                url_path = urllib.parse.urlparse(url).path.lower()
                for cand_ext in SUPPORTED_EXTS:
                    if url_path.endswith(cand_ext):
                        ext = cand_ext
                        break
            if ext == target_ext:
                seen.add(url)
                ordered.append((url, ext))
    return ordered


def score_candidate(item: dict, is_loop: bool, keywords: list[str] | None = None) -> float:
    opts = iter_playable_options(item)
    if not opts:
        return -1.0
    _, ext = opts[0]
    dur_ms = item.get("duration") or 0
    dur_s = float(dur_ms) / 1000.0 if dur_ms else 0.0
    title_l = str(item.get("title", "")).lower()

    score = 30.0 if ext == ".ogg" else (20.0 if ext == ".wav" else 10.0)
    if keywords:
        for kw in keywords:
            if kw in title_l:
                score += 35.0
    if is_loop:
        if 2.0 <= dur_s <= 25.0:
            score += 30.0
        elif 1.0 <= dur_s <= 60.0:
            score += 12.0
        elif dur_s > 60.0:
            score -= 15.0
    else:
        if 0.15 <= dur_s <= 2.5:
            score += 32.0
        elif 0.10 <= dur_s <= 6.0:
            score += 15.0
        elif dur_s > 10.0:
            score -= 22.0
    return score


def download_audio(url: str, dest: Path) -> bool:
    req = urllib.request.Request(url, headers=DOWNLOAD_HEADERS)
    with urllib.request.urlopen(req, timeout=30) as resp:
        if resp.status >= 400:
            return False
        data = resp.read()
    if len(data) < 512:
        return False
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_bytes(data)
    return True


def remove_existing_variants(stem: str) -> None:
    for ext in SUPPORTED_EXTS:
        for suffix in ("", ".import"):
            p = SFX_DIR / f"{stem}{ext}{suffix}"
            if p.exists():
                p.unlink()


def find_existing(stem: str) -> Path | None:
    for ext in SUPPORTED_EXTS:
        p = SFX_DIR / f"{stem}{ext}"
        if p.exists() and p.stat().st_size >= 512:
            return p
    return None


def measure_audio(path: Path) -> tuple[float, float, float]:
    """Return (duration_sec, mean_volume_db, max_volume_db)."""
    dur_res = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "default=noprint_wrappers=1:nokey=1", str(path)],
        capture_output=True,
        text=True,
    )
    dur = float(dur_res.stdout.strip() or "0.0")
    vol_res = subprocess.run(
        ["ffmpeg", "-i", str(path), "-af", "volumedetect", "-f", "null", "-"],
        capture_output=True,
        text=True,
    )
    mean_m = re.search(r"mean_volume:\s*([-\d.]+)\s*dB", vol_res.stderr)
    max_m = re.search(r"max_volume:\s*([-\d.]+)\s*dB", vol_res.stderr)
    mean_db = float(mean_m.group(1)) if mean_m else -30.0
    max_db = float(max_m.group(1)) if max_m else -30.0
    return dur, mean_db, max_db


def master_audio(src: Path, dest_ogg: Path, is_loop: bool, max_dur: float, target_rms_db: float, hp_hz: int) -> None:
    """Trim leading silence, cap duration, crossfade loops, and master loudness with ffmpeg."""
    ffmpeg_exe = shutil.which("ffmpeg")
    if not ffmpeg_exe:
        if src != dest_ogg:
            shutil.copy2(src, dest_ogg)
        return

    with tempfile.TemporaryDirectory() as tmpdir:
        tmp = Path(tmpdir)
        trimmed_wav = tmp / "trimmed.wav"

        # Step 1: High-pass + remove leading quiet pre-roll + remove dead gaps > 0.20s + cap duration
        af_trim = (
            f"highpass=f={hp_hz},"
            f"silenceremove=start_periods=1:start_duration=0.0:start_threshold=-28dB:detection=peak,"
            f"silenceremove=stop_periods=-1:stop_duration=0.20:stop_threshold=-36dB:detection=peak,"
            f"atrim=0:{max_dur:.3f},"
            f"acompressor=threshold=-18dB:ratio=3.5:attack=3:release=50"
        )
        subprocess.run(
            [ffmpeg_exe, "-y", "-i", str(src), "-ac", "1", "-ar", "44100", "-af", af_trim, str(trimmed_wav)],
            check=True,
            capture_output=True,
        )

        dur, mean_db, max_db = measure_audio(trimmed_wav)
        # Fallback if aggressive threshold trimmed the file too short
        if dur < 0.08 or max_db < -60.0:
            subprocess.run(
                [ffmpeg_exe, "-y", "-i", str(src), "-ac", "1", "-ar", "44100", "-af", f"highpass=f={hp_hz},atrim=0:{max_dur:.3f}", str(trimmed_wav)],
                check=True,
                capture_output=True,
            )
            dur, mean_db, max_db = measure_audio(trimmed_wav)

        # Step 2: Calculate gain so sound is punchy without clipping beyond -0.8 dB
        desired_gain = target_rms_db - mean_db
        headroom = -0.8 - max_db
        gain_db = min(desired_gain, headroom + 7.5)  # compressor + limiter preserve punch cleanly

        loop_wav = tmp / "looped.wav"
        if is_loop and dur >= 0.9:
            fade = min(0.22, dur * 0.16)
            split_t = max(dur - fade, 0.35)
            # Overlap tail into head for click-free seamless looping
            fc = (
                f"[0:a]atrim=0:{split_t:.3f},asetpts=PTS-STARTPTS[head];"
                f"[0:a]atrim={split_t:.3f}:{dur:.3f},asetpts=PTS-STARTPTS[tail];"
                f"[tail][head]acrossfade=d={fade:.3f}:c1=tri:c2=tri[out]"
            )
            subprocess.run(
                [ffmpeg_exe, "-y", "-i", str(trimmed_wav), "-filter_complex", fc, "-map", "[out]", str(loop_wav)],
                check=True,
                capture_output=True,
            )
        else:
            fade_out = min(0.12 if dur >= 0.4 else 0.05, dur * 0.25)
            fade_start = max(dur - fade_out, 0.0)
            subprocess.run(
                [ffmpeg_exe, "-y", "-i", str(trimmed_wav), "-af", f"afade=t=in:ss=0:d=0.004,afade=t=out:st={fade_start:.3f}:d={fade_out:.3f}", str(loop_wav)],
                check=True,
                capture_output=True,
            )

        # Step 3: Apply gain + soft brickwall limiter -> .ogg
        af_master = f"volume={gain_db:.2f}dB,alimiter=limit=0.92:attack=2:release=40"
        out_tmp = tmp / "master.ogg"
        subprocess.run(
            [ffmpeg_exe, "-y", "-i", str(loop_wav), "-af", af_master, "-c:a", "libvorbis", "-q:a", "6", str(out_tmp)],
            check=True,
            capture_output=True,
        )
        shutil.copy2(out_tmp, dest_ogg)


def main() -> int:
    force_download = "--force" in sys.argv
    master_only = "--master-existing" in sys.argv
    SFX_DIR.mkdir(parents=True, exist_ok=True)
    processed: list[tuple[str, float, float, float]] = []
    openverse_rate_limited = False

    with tempfile.TemporaryDirectory() as raw_tmp:
        raw_dir = Path(raw_tmp)

        for stem, is_loop, max_dur, target_rms_db, hp_hz, queries in SFX_SPECS:
            existing = find_existing(stem)
            dest_ogg = SFX_DIR / f"{stem}.ogg"

            if existing is not None and (not force_download or master_only):
                print(f"\n[{stem}] Mastering existing -> {existing.name}", flush=True)
                raw_copy = raw_dir / existing.name
                shutil.copy2(existing, raw_copy)
                remove_existing_variants(stem)
                master_audio(raw_copy, dest_ogg, is_loop, max_dur, target_rms_db, hp_hz)
                d, m, p = measure_audio(dest_ogg)
                print(f"  MASTERED -> {dest_ogg.name} (dur={d:.2f}s, mean={m:.1f}dB, max={p:.1f}dB)", flush=True)
                processed.append((dest_ogg.name, d, m, p))
                continue

            print(f"\n[{stem}] Searching CC0 audio...", flush=True)
            candidates: list[tuple[float, dict]] = []
            seen_ids: set[str] = set()

            for q in queries:
                results: list[dict] = []
                if not openverse_rate_limited:
                    try:
                        results = query_openverse(q)
                        print(f"  Openverse '{q}' -> {len(results)} results", flush=True)
                    except urllib.error.HTTPError as exc:
                        if exc.code == 429:
                            openverse_rate_limited = True
                            print("  Openverse 429 rate limit reached; using Freesound CC0 fallback.", flush=True)
                        else:
                            print(f"  WARN Openverse '{q}' failed: {exc}", flush=True)
                    except Exception as exc:
                        print(f"  WARN Openverse '{q}' failed: {exc}", flush=True)

                if not results:
                    try:
                        results = query_freesound_cc0(q)
                        print(f"  Freesound CC0 '{q}' -> {len(results)} results", flush=True)
                    except Exception as exc:
                        print(f"  WARN Freesound CC0 '{q}' failed: {exc}", flush=True)

                for item in results:
                    item_id = str(item.get("id", item.get("url", "")))
                    if item_id in seen_ids:
                        continue
                    seen_ids.add(item_id)
                    sc = score_candidate(item, is_loop, [w for q_str in queries for w in q_str.split()])
                    if sc >= 0.0:
                        candidates.append((sc, item))

                if any(sc >= 45.0 for sc, _ in candidates):
                    break

            candidates.sort(key=lambda x: x[0], reverse=True)
            success = False
            for _, item in candidates:
                title = str(item.get("title", "untitled"))
                for url, ext in iter_playable_options(item):
                    raw_dest = raw_dir / f"{stem}_raw{ext}"
                    try:
                        if download_audio(url, raw_dest):
                            remove_existing_variants(stem)
                            master_audio(raw_dest, dest_ogg, is_loop, max_dur, target_rms_db, hp_hz)
                            d, m, p = measure_audio(dest_ogg)
                            print(f"  OK -> {dest_ogg.name} ('{title}', dur={d:.2f}s, mean={m:.1f}dB, max={p:.1f}dB)", flush=True)
                            processed.append((dest_ogg.name, d, m, p))
                            success = True
                            break
                    except Exception as exc:
                        print(f"  WARN download/master failed ({url}): {exc}", flush=True)
                if success:
                    break

            if not success:
                print(f"  ERROR: Could not download any CC0 file for {stem}", flush=True)
                return 1

    print("\n=== Mastered 15 SFX Files ===", flush=True)
    for fname, d, m, p in processed:
        print(f"  {fname:24s} dur={d:.2f}s  mean={m:6.1f}dB  max={p:5.1f}dB", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
