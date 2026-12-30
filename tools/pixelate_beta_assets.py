import os
from pathlib import Path
from PIL import Image, ImageFilter

ART_DIR = Path(r"C:\Users\enjoy\.gemini\antigravity\brain\f2b01228-a4ef-40ea-b11c-e98bd126d0d1")
ROOT = Path(r"d:\Study\Programming\Projects\fightinggame")
ICONS_OUT = ROOT / "assets" / "ui_icons"
BOSSES_OUT = ROOT / "assets" / "bosses"
STAGES_OUT = ROOT / "assets" / "stage"

ICONS_OUT.mkdir(parents=True, exist_ok=True)
BOSSES_OUT.mkdir(parents=True, exist_ok=True)
STAGES_OUT.mkdir(parents=True, exist_ok=True)

def chroma_key_green(img: Image.Image) -> Image.Image:
    rgba = img.convert("RGBA")
    px = rgba.load()
    w, h = rgba.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            # Remove bright green background & despilled halo pixels
            if g > 120 and g > r * 1.28 and g > b * 1.28:
                px[x, y] = (0, 0, 0, 0)
            elif g > r * 1.15 and g > b * 1.15 and (g - max(r, b)) > 35:
                # Despill edge green gently
                new_g = max(r, b)
                px[x, y] = (r, new_g, b, a)
    return rgba

def crop_to_alpha(img: Image.Image, pad: int = 4) -> Image.Image:
    bbox = img.getbbox()
    if not bbox:
        return img
    x0, y0, x1, y1 = bbox
    x0 = max(0, x0 - pad)
    y0 = max(0, y0 - pad)
    x1 = min(img.width, x1 + pad)
    y1 = min(img.height, y1 + pad)
    return img.crop((x0, y0, x1, y1))

def pixelate_icon(img: Image.Image, target_size: int = 32, colors: int = 24) -> Image.Image:
    # Center inside a square canvas keeping aspect ratio
    cropped = crop_to_alpha(img, pad=2)
    s = max(cropped.width, cropped.height)
    canvas = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    canvas.paste(cropped, ((s - cropped.width) // 2, (s - cropped.height) // 2), cropped)
    small = canvas.resize((target_size, target_size), Image.Resampling.BILINEAR)
    # Quantize RGB using palette, preserving crisp alpha
    alpha = small.split()[3].point(lambda v: 255 if v >= 110 else 0)
    rgb = small.convert("RGB").quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    out = rgb.convert("RGBA")
    out.putalpha(alpha)
    return out

def process_weapons_and_runes():
    src = ART_DIR / "raw_weapons_runes_1798557438805.jpg"
    sheet = Image.open(src).convert("RGBA")
    w, h = sheet.size
    cw, ch = w / 4.0, h / 2.0
    names = [
        ["scythes", "spear", "warhammer", "chakram"],
        ["volt", "venom", "aura_crest", "fighter_rank"],
    ]
    for r in range(2):
        for c in range(4):
            box = (int(c * cw), int(r * ch), int((c + 1) * cw), int((r + 1) * ch))
            cell = sheet.crop(box)
            keyed = chroma_key_green(cell)
            pix = pixelate_icon(keyed, target_size=32, colors=24)
            out_path = ICONS_OUT / f"{names[r][c]}.png"
            pix.save(out_path)
            print("Saved icon:", out_path)

def process_boss_portraits():
    src = ART_DIR / "raw_boss_portraits_1798557439028.jpg"
    sheet = Image.open(src).convert("RGB")
    w, h = sheet.size
    cw = w / 5.0
    names = ["varek", "sera", "bram", "kaelen", "malakor"]
    for i, name in enumerate(names):
        box = (int(i * cw), 0, int((i + 1) * cw), h)
        cell = sheet.crop(box)
        # Fit square centered
        s = min(cell.width, cell.height)
        sq = cell.crop(((cell.width - s) // 2, (cell.height - s) // 2, (cell.width + s) // 2, (cell.height + s) // 2))
        pix = sq.resize((64, 64), Image.Resampling.BILINEAR)
        pix = pix.quantize(colors=28, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG).convert("RGB")
        out_path = BOSSES_OUT / f"portrait_{name}.png"
        pix.save(out_path)
        print("Saved portrait:", out_path)

def process_stage(src_path: Path, out_name: str, colors: int = 36):
    if not src_path.exists():
        print("Missing stage source:", src_path)
        return
    im = Image.open(src_path).convert("RGB")
    pix = im.resize((480, 270), Image.Resampling.BILINEAR)
    pix = pix.quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG).convert("RGB")
    out_path = STAGES_OUT / out_name
    pix.save(out_path)
    print("Saved stage:", out_path)

def main():
    process_weapons_and_runes()
    process_boss_portraits()
    process_stage(ART_DIR / "raw_stage_belfry_1798557448001.jpg", "stage_belfry.png", 36)
    process_stage(ART_DIR / "raw_stage_courtyard_1798557440294.jpg", "stage_courtyard.png", 36)
    process_stage(ART_DIR / "raw_stage_throne_1798557459267.jpg", "stage_throne.png", 36)
    # Check for any spire file
    spires = sorted(ART_DIR.glob("raw_stage_spire*.jpg")) + sorted(ART_DIR.glob("raw_stage_spire*.png"))
    if spires:
        process_stage(spires[-1], "stage_spire.png", 36)
    else:
        print("WARN: No raw_stage_spire found yet!")

if __name__ == "__main__":
    main()
