#!/usr/bin/env python3
"""Fetch CC0 PBR textures, HDRI, and 3D models from Poly Haven and ToxSam."""

import json
import os
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"

POLYHAVEN_HEADERS = {"User-Agent": "ChairRushGodot/1.0 (local-dev)"}
GITHUB_HEADERS = {"User-Agent": "ChairRushGodot/1.0 (local-dev)"}


def fetch_json(url: str, headers: dict[str, str]):
    req = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(req, timeout=30) as resp:
        return json.loads(resp.read().decode("utf-8"))


def download_file(url: str, dest: Path, headers: dict[str, str]) -> Path:
    dest.parent.mkdir(parents=True, exist_ok=True)
    safe_url = urllib.parse.quote(url, safe=":/?&=%")
    req = urllib.request.Request(safe_url, headers=headers)
    with urllib.request.urlopen(req, timeout=60) as resp:
        data = resp.read()
    dest.write_bytes(data)
    return dest


def pick_best_asset(catalog: dict, keywords: list[str], exclude: list[str] | None = None) -> str | None:
    exclude = exclude or []
    best_id = None
    best_score = -1
    for asset_id, meta in catalog.items():
        haystack = " ".join(
            [asset_id, str(meta.get("name", ""))]
            + [str(c) for c in meta.get("categories", [])]
            + [str(t) for t in meta.get("tags", [])]
        ).lower()
        if any(ex in haystack for ex in exclude):
            continue
        score = 0
        for idx, kw in enumerate(keywords):
            if kw in haystack:
                score += (len(keywords) - idx) * 2
        if score > best_score:
            best_score = score
            best_id = asset_id
    return best_id if best_score > 0 else None


def find_texture_map(files_json: dict, map_candidates: list[str], res_pref: tuple[str, ...] = ("1k", "2k")) -> tuple[str, str] | None:
    for map_name in map_candidates:
        if map_name not in files_json:
            continue
        map_dict = files_json[map_name]
        for res in res_pref:
            if res not in map_dict:
                continue
            res_dict = map_dict[res]
            for fmt in ("jpg", "png"):
                if fmt in res_dict and "url" in res_dict[fmt]:
                    return res_dict[fmt]["url"], fmt
    return None


def fetch_polyhaven_textures(manifest: dict) -> None:
    print("[1/4] Querying Poly Haven textures...")
    tex_catalog = fetch_json("https://api.polyhaven.com/assets?t=textures", POLYHAVEN_HEADERS)
    targets = {
        "floor": (["terrazzo", "marble", "tile", "concrete_floor", "floor", "slate"], ["cobble", "moss", "mud", "grass", "snow"]),
        "cubicle": (["fabric", "felt", "carpet", "linen", "cloth", "weave"], ["leather", "lace", "floral"]),
        "ceiling": (["plaster", "stucco", "concrete", "white", "ceiling"], ["brick", "rust", "mud", "moss"]),
    }

    manifest["textures"] = {}
    for slot, (kws, excl) in targets.items():
        asset_id = pick_best_asset(tex_catalog, kws, excl)
        if not asset_id:
            print(f"  WARN: No texture match for {slot}")
            continue
        files_json = fetch_json(f"https://api.polyhaven.com/files/{asset_id}", POLYHAVEN_HEADERS)
        slot_dir = ASSETS / "textures" / slot
        slot_dir.mkdir(parents=True, exist_ok=True)
        slot_info = {"id": asset_id}

        for role, candidates in [
            ("diffuse", ["Diffuse", "col", "albedo"]),
            ("normal", ["nor_gl", "nor_dx"]),
            ("roughness", ["Rough", "rough_ao", "arm"]),
        ]:
            found = find_texture_map(files_json, candidates)
            if found:
                url, ext = found
                out_path = slot_dir / f"{role}.{ext}"
                download_file(url, out_path, POLYHAVEN_HEADERS)
                slot_info[role] = f"res://assets/textures/{slot}/{role}.{ext}"
        manifest["textures"][slot] = slot_info
        print(f"  Downloaded {slot}: {asset_id} -> {list(slot_info.keys())}")


def fetch_polyhaven_hdri(manifest: dict) -> None:
    print("[2/4] Querying Poly Haven HDRIs...")
    hdri_catalog = fetch_json("https://api.polyhaven.com/assets?t=hdris", POLYHAVEN_HEADERS)
    asset_id = pick_best_asset(
        hdri_catalog,
        ["office", "studio", "lobby", "modern", "hall", "interior", "indoor"],
        ["night", "cave", "forest"],
    )
    if not asset_id:
        asset_id = next(iter(hdri_catalog.keys()))
    files_json = fetch_json(f"https://api.polyhaven.com/files/{asset_id}", POLYHAVEN_HEADERS)
    hdri_dict = files_json.get("hdri", {})
    chosen_url = None
    chosen_ext = "hdr"
    for res in ("1k", "2k"):
        if res in hdri_dict:
            for ext in ("hdr", "exr"):
                if ext in hdri_dict[res] and "url" in hdri_dict[res][ext]:
                    chosen_url = hdri_dict[res][ext]["url"]
                    chosen_ext = ext
                    break
        if chosen_url:
            break
    if chosen_url:
        out_path = ASSETS / "hdri" / f"office_sky.{chosen_ext}"
        download_file(chosen_url, out_path, POLYHAVEN_HEADERS)
        manifest["hdri"] = {"id": asset_id, "path": f"res://assets/hdri/office_sky.{chosen_ext}"}
        print(f"  Downloaded HDRI: {asset_id} -> {out_path.name}")


def fetch_polyhaven_models(manifest: dict) -> None:
    print("[3/4] Querying Poly Haven models...")
    model_catalog = fetch_json("https://api.polyhaven.com/assets?t=models", POLYHAVEN_HEADERS)
    wanted_groups = [
        ("plant", ["potted", "plant", "monstera", "fern", "palm"]),
        ("chair", ["office_chair", "armchair", "chair", "stool"]),
        ("table", ["coffee_table", "side_table", "table", "desk"]),
        ("box", ["cardboard", "crate", "box"]),
        ("lamp", ["lamp", "desk_lamp", "floor_lamp"]),
        ("mug", ["mug", "cup", "coffee"]),
    ]
    manifest["polyhaven_models"] = {}
    used_ids: set[str] = set()

    for slot, kws in wanted_groups:
        # Filter out already picked IDs
        filtered = {k: v for k, v in model_catalog.items() if k not in used_ids}
        asset_id = pick_best_asset(filtered, kws, ["ruin", "medieval", "broken", "log"])
        if not asset_id:
            continue
        files_json = fetch_json(f"https://api.polyhaven.com/files/{asset_id}", POLYHAVEN_HEADERS)
        gltf_dict = files_json.get("gltf", {})
        entry = None
        for res in ("1k", "2k"):
            if res in gltf_dict and "gltf" in gltf_dict[res]:
                entry = gltf_dict[res]["gltf"]
                break
        if not entry or "url" not in entry:
            continue

        used_ids.add(asset_id)
        model_dir = ASSETS / "models" / "polyhaven" / asset_id
        main_url = entry["url"]
        main_name = Path(urllib.parse.urlparse(main_url).path).name
        download_file(main_url, model_dir / main_name, POLYHAVEN_HEADERS)

        for rel_path, inc_info in entry.get("include", {}).items():
            if isinstance(inc_info, dict) and "url" in inc_info:
                download_file(inc_info["url"], model_dir / rel_path, POLYHAVEN_HEADERS)

        manifest["polyhaven_models"][slot] = {
            "id": asset_id,
            "path": f"res://assets/models/polyhaven/{asset_id}/{main_name}",
        }
        print(f"  Downloaded Poly Haven model ({slot}): {asset_id} -> {main_name}")


def fetch_toxsam_models(manifest: dict) -> None:
    print("[4/4] Querying ToxSam open-source-3d-assets...")
    projects = fetch_json(
        "https://raw.githubusercontent.com/ToxSam/open-source-3d-assets/main/data/projects.json",
        GITHUB_HEADERS,
    )
    target_projects = ["avatar-show", "ca-world", "chromatic-chaos"]
    collected_items: list[dict] = []
    for p in projects:
        if p.get("name") in target_projects and p.get("asset_data_file"):
            rel = str(p["asset_data_file"]).lstrip("/")
            url = f"https://raw.githubusercontent.com/ToxSam/open-source-3d-assets/main/data/{rel}"
            try:
                items = fetch_json(url, GITHUB_HEADERS)
                if isinstance(items, list):
                    collected_items.extend(items)
            except Exception as exc:
                print(f"  WARN: failed to fetch {url}: {exc}")

    # Pick 6 clean office-compatible props
    desired_keywords = [
        ("armchair", ["arm_chair", "chair", "sofa"]),
        ("plant", ["plant", "pot"]),
        ("mug", ["coffeemug", "mug", "cup"]),
        ("bin", ["bin_01", "bin", "trash"]),
        ("bench", ["bench_01", "bench", "table", "desk"]),
        ("lamp", ["lamp", "light", "monitor", "screen", "camera"]),
    ]

    manifest["toxsam_models"] = {}
    used_names: set[str] = set()
    toxsam_dir = ASSETS / "models" / "toxsam"
    toxsam_dir.mkdir(parents=True, exist_ok=True)

    for slot, kws in desired_keywords:
        chosen = None
        for kw in kws:
            for item in collected_items:
                name = str(item.get("name", ""))
                url = str(item.get("model_file_url", ""))
                if not url.lower().endswith(".glb") or name in used_names:
                    continue
                if kw in name.lower():
                    chosen = item
                    break
            if chosen:
                break
        if not chosen:
            continue
        name = str(chosen["name"])
        used_names.add(name)
        safe_name = "".join(c if c.isalnum() or c in ("_", "-") else "_" for c in name).lower() + ".glb"
        out_path = toxsam_dir / safe_name
        try:
            download_file(chosen["model_file_url"], out_path, GITHUB_HEADERS)
            manifest["toxsam_models"][slot] = {
                "name": name,
                "project": chosen.get("project_id", ""),
                "path": f"res://assets/models/toxsam/{safe_name}",
            }
            print(f"  Downloaded ToxSam model ({slot}): {name} -> {safe_name}")
        except Exception as exc:
            print(f"  WARN: failed downloading {name}: {exc}")


def main() -> int:
    manifest: dict = {}
    fetch_polyhaven_textures(manifest)
    fetch_polyhaven_hdri(manifest)
    fetch_polyhaven_models(manifest)
    fetch_toxsam_models(manifest)

    manifest_path = ASSETS / "asset_manifest.json"
    manifest_path.parent.mkdir(parents=True, exist_ok=True)
    manifest_path.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"Saved manifest to {manifest_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
