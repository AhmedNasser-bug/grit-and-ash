import os
import struct
import urllib.request
import zipfile
import zlib

URL = "https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz"
TARGET_FILES = {
    "templates/web_nothreads_release.zip": "web_nothreads_release.zip",
    "templates/web_nothreads_debug.zip": "web_nothreads_debug.zip",
    "templates/version.txt": "version.txt",
}

def http_range(url: str, start: int, end: int) -> bytes:
    req = urllib.request.Request(url, headers={"Range": f"bytes={start}-{end}"})
    with urllib.request.urlopen(req, timeout=120) as resp:
        return resp.read()

def main() -> None:
    appdata = os.environ.get("APPDATA")
    if not appdata:
        raise RuntimeError("APPDATA not set")
    out_dir = os.path.join(appdata, "Godot", "export_templates", "4.7.2.stable")
    os.makedirs(out_dir, exist_ok=True)

    print(f"Target dir: {out_dir}")
    head_req = urllib.request.Request(URL, method="HEAD")
    with urllib.request.urlopen(head_req, timeout=30) as resp:
        final_url = resp.geturl()
        total_size = int(resp.headers["Content-Length"])
    print(f"Remote TPZ size: {total_size / (1024 * 1024):.1f} MB")

    tail_len = min(65536, total_size)
    tail = http_range(final_url, total_size - tail_len, total_size - 1)
    eocd_pos = tail.rfind(b"PK\x05\x06")
    if eocd_pos == -1:
        raise RuntimeError("ZIP EOCD signature not found")
    cd_size, cd_offset = struct.unpack("<II", tail[eocd_pos + 12 : eocd_pos + 20])
    print(f"Central Directory: offset={cd_offset}, size={cd_size}")

    cd = http_range(final_url, cd_offset, cd_offset + cd_size - 1)
    pos = 0
    found = {}
    while pos + 46 <= len(cd):
        sig, ver_made, ver_need, flags, method, mod_time, mod_date, crc, comp_size, uncomp_size, name_len, extra_len, comm_len, disk_start, int_attr, ext_attr, lfh_off = struct.unpack("<4sHHHHHHIIIHHHHHII", cd[pos : pos + 46])
        if sig != b"PK\x01\x02":
            break
        name = cd[pos + 46 : pos + 46 + name_len].decode("utf-8", "replace")
        if name in TARGET_FILES:
            found[name] = (method, comp_size, uncomp_size, lfh_off)
            print(f"  Found {name}: method={method}, comp={comp_size / (1024*1024):.2f} MB, uncomp={uncomp_size / (1024*1024):.2f} MB, offset={lfh_off}")
        pos += 46 + name_len + extra_len + comm_len

    for remote_name, local_name in TARGET_FILES.items():
        if remote_name not in found:
            raise RuntimeError(f"Missing entry in TPZ: {remote_name}")
        method, comp_size, uncomp_size, lfh_off = found[remote_name]
        # Fetch 30-byte LFH + reasonable margin or read LFH first
        lfh = http_range(final_url, lfh_off, lfh_off + 29)
        l_sig, _, _, _, _, _, _, _, _, l_name_len, l_extra_len = struct.unpack("<4sHHHHHIIIHH", lfh)
        if l_sig != b"PK\x03\x04":
            raise RuntimeError(f"Invalid LFH signature for {remote_name}")
        data_start = lfh_off + 30 + l_name_len + l_extra_len
        data_end = data_start + comp_size - 1
        print(f"Downloading {local_name} ({comp_size / (1024*1024):.2f} MB)...")
        raw = http_range(final_url, data_start, data_end)
        if method == 0:
            payload = raw
        elif method == 8:
            payload = zlib.decompress(raw, -15)
        else:
            raise RuntimeError(f"Unsupported compression method {method} for {remote_name}")
        if len(payload) != uncomp_size:
            raise RuntimeError(f"Size mismatch for {local_name}: got {len(payload)}, expected {uncomp_size}")
        dest = os.path.join(out_dir, local_name)
        with open(dest, "wb") as f:
            f.write(payload)
        if local_name.endswith(".zip"):
            with zipfile.ZipFile(dest, "r") as zf:
                bad = zf.testzip()
                if bad is not None:
                    raise RuntimeError(f"Corrupt entry {bad} in {dest}")
            print(f"  VERIFIED ZIP OK: {dest} ({len(payload) / (1024*1024):.2f} MB)")
        else:
            print(f"  WROTE: {dest} -> {payload.decode('utf-8', 'replace').strip()}")

    print("ALL WEB TEMPLATES INSTALLED & VERIFIED!")

if __name__ == "__main__":
    main()
