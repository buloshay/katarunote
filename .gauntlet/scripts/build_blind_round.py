#!/usr/bin/env python3
"""
Prepare pure inner-viewport blind A/B visual comparison packs for KataruNote vs MarginNote 5 x Bear.
Usage: python3 build_blind_round.py <round_num>
"""
import json
import os
import random
import shutil
import sys
from PIL import Image

ROOT = "/Users/xia/mobile_project/katarunote"
BAR_DIR = os.path.join(ROOT, ".gauntlet/bar/clean")


def crop_inner_viewport(src_path: str, dst_path: str, is_ipad: bool) -> tuple[int, int]:
    """Strip iOS status bar & home indicator from simulator capture so Critics see pure UI viewport."""
    im = Image.open(src_path).convert("RGB")
    w, h = im.size
    if is_ipad:
        # iPad (A16) Landscape (2360x1640) or Portrait (1640x2360)
        # Status bar is ~52px at 2x, bottom home bar is ~38px
        top = int(round(h * 0.032))
        bot = int(round(h * 0.978))
    else:
        # iPhone 13 Pro Max (1284x2778): status bar ~141px (~5.1%), home indicator ~66px (~2.4%)
        top = int(round(h * 0.052))
        bot = int(round(h * 0.976))
    cropped = im.crop((0, top, w, bot))
    # Resize large Retina simulator screenshots (~1284w / ~2360w) down to high-res editorial scale
    # comparable to App Store clean viewports (~720w iPhone / ~1200w iPad) so resolution is never a tell
    max_w = 1280 if is_ipad else 720
    cw, ch = cropped.size
    if cw > max_w:
        new_h = int(round(ch * (max_w / cw)))
        cropped = cropped.resize((max_w, new_h), Image.Resampling.LANCZOS)
    cropped.save(dst_path, optimize=True)
    return cropped.size


def main():
    if len(sys.argv) < 2:
        print("Usage: build_blind_round.py <round_num>")
        sys.exit(1)

    round_num = sys.argv[1]
    cap_dir = os.path.join(ROOT, f".gauntlet/captures/round_{round_num}")
    blind_dir = os.path.join(ROOT, f".gauntlet/blind/round_{round_num}")
    if os.path.exists(blind_dir):
        shutil.rmtree(blind_dir)
    os.makedirs(blind_dir, exist_ok=True)

    rng = random.SystemRandom()

    units = {
        "unit_library": {
            "kataru": [
                ("iphone_library_light.png", False),
                ("iphone_library_dark.png", False),
                ("ipad_library_light.png", True),
            ],
            "bar": [
                "bear_iphone_6.png",
                "bear_ipad_1.png",
                "bear_ipad_6.png",
            ],
            "focus": "Library, tag hierarchy, search, Light & Dark contrast, typographic calm",
        },
        "unit_studio": {
            "kataru": [
                ("iphone_studio_light.png", False),
                ("iphone_studio_dark.png", False),
                ("ipad_studio_dark.png", True),
            ],
            "bar": [
                "bear_iphone_2.png",
                "bear_iphone_3.png",
                "bear_ipad_2.png",
                "bear_ipad_3.png",
            ],
            "focus": "Focused editor/writing craft, structured diagnostics/highlights, Dark & Light typography",
        },
        "unit_graph": {
            "kataru": [
                ("iphone_graph_light.png", False),
                ("iphone_graph_dark.png", False),
                ("ipad_graph_light.png", True),
            ],
            "bar": [
                "mn_iphone_2.png",
                "mn_ipad_4.png",
                "mn_ipad_5.png",
            ],
            "focus": "2D concept graph clarity, card typography & hierarchy, edge legibility, zero overlap",
        },
        "unit_workbench": {
            "kataru": [
                ("ipad_workbench_light.png", True),
                ("ipad_workbench_dark.png", True),
            ],
            "bar": [
                "mn_ipad_1.png",
                "mn_ipad_5.png",
                "bear_ipad_3.png",
            ],
            "focus": "Multi-pane tablet study workspace (source + graph + synthesis), layout balance & polish",
        },
        "unit_review_oral": {
            "kataru": [
                ("iphone_review_light.png", False),
                ("iphone_oral_dark.png", False),
                ("ipad_review_light.png", True),
            ],
            "bar": [
                "mn_iphone_3.png",
                "mn_ipad_2.png",
                "mn_ipad_3.png",
            ],
            "focus": "Active recall, spaced repetition / teach-back UX, actionable feedback & visual craft",
        },
    }

    manifest = {"round": round_num, "units": {}}

    for unit_name, cfg in units.items():
        udir = os.path.join(blind_dir, unit_name)
        os.makedirs(udir, exist_ok=True)

        kataru_side = rng.choice(["A", "B"])
        bar_side = "B" if kataru_side == "A" else "A"

        manifest["units"][unit_name] = {
            "kataru_side": kataru_side,
            "bar_side": bar_side,
            "focus": cfg["focus"],
            "files": {},
        }

        for idx, (fname, is_ipad) in enumerate(cfg["kataru"], start=1):
            src = os.path.join(cap_dir, fname)
            if not os.path.exists(src):
                raise FileNotFoundError(f"Missing capture: {src}")
            dst_name = f"{kataru_side}_{idx}.png"
            dst = os.path.join(udir, dst_name)
            sz = crop_inner_viewport(src, dst, is_ipad=is_ipad)
            manifest["units"][unit_name]["files"][dst_name] = {"source": fname, "size": list(sz)}

        for idx, fname in enumerate(cfg["bar"], start=1):
            src = os.path.join(BAR_DIR, fname)
            if not os.path.exists(src):
                raise FileNotFoundError(f"Missing bar image: {src}")
            dst_name = f"{bar_side}_{idx}.png"
            dst = os.path.join(udir, dst_name)
            shutil.copyfile(src, dst)
            manifest["units"][unit_name]["files"][dst_name] = {"source": fname}

        print(f"Prepared {unit_name}: {len(cfg['kataru'])} vs {len(cfg['bar'])} screens")

    manifest_path = os.path.join(blind_dir, "hidden_manifest.json")
    with open(manifest_path, "w", encoding="utf-8") as fh:
        json.dump(manifest, fh, indent=2, ensure_ascii=False)
    print(f"Saved hidden manifest to {manifest_path}")


if __name__ == "__main__":
    main()
