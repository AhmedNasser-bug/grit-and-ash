import os
import urllib.request
import zipfile
import io

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PACKS = [
    ("https://opengameart.org/sites/default/files/gothicvania%20church%20files.zip", os.path.join(ROOT, "assets", "gothic")),
    ("https://opengameart.org/sites/default/files/496_RPG_icons.zip", os.path.join(ROOT, "assets", "icons")),
]

def main() -> None:
    for url, out_dir in PACKS:
        os.makedirs(out_dir, exist_ok=True)
        print(f"Downloading {url} ...")
        req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(req, timeout=60) as resp:
            data = resp.read()
        print(f"  Received {len(data)/1024:.1f} KB, extracting to {out_dir}")
        with zipfile.ZipFile(io.BytesIO(data), "r") as zf:
            names = [n for n in zf.namelist() if not n.startswith("__MACOSX") and not n.endswith("/")]
            for name in names:
                if name.lower().endswith((".png", ".txt", ".md")):
                    dest = os.path.join(out_dir, name.replace("\\", "/"))
                    os.makedirs(os.path.dirname(dest), exist_ok=True)
                    with open(dest, "wb") as f:
                        f.write(zf.read(name))
            print(f"  Extracted {len(names)} entries.")
            for n in sorted(names)[:60]:
                print(f"    {n}")
            if len(names) > 60:
                print(f"    ... (+{len(names)-60} more)")

if __name__ == "__main__":
    main()
