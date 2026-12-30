"""Recover the original city mesh once before importing Rush in Godot."""
import hashlib
import lzma
import os
from pathlib import Path
import tempfile

ROOT = Path(__file__).resolve().parent
ARCHIVE = ROOT / "source/city.glb.xz"
TARGET = ROOT / "assets/models/city.glb"
SIZE = 45_297_284
SHA256 = "631b946236bd0c14214a21401a870361ebf093c592e040c3e6d486718e8911d7"
ARCHIVE_SHA = "b8584421e77df27c5625ecbd74af098ae8e53dbb9975890fb6ed1db095a50c75"


def digest(path):
    h = hashlib.sha256()
    with path.open("rb") as f:
        for block in iter(lambda: f.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()


def restore():
    if TARGET.exists():
        if TARGET.stat().st_size == SIZE and digest(TARGET) == SHA256:
            print("city.glb sudah valid.")
            return
        raise SystemExit("city.glb berbeda. Pindahkan file lokal dahulu agar tidak tertimpa.")
    if digest(ARCHIVE) != ARCHIVE_SHA:
        raise SystemExit("Checksum arsip gagal. Periksa source/city.glb.xz.")
    with tempfile.TemporaryDirectory(dir=TARGET.parent) as folder:
        temp = Path(folder) / "city.tmp"
        with lzma.open(ARCHIVE) as src, temp.open("wb") as dst:
            for block in iter(lambda: src.read(1024 * 1024), b""):
                dst.write(block)
        if temp.stat().st_size != SIZE or digest(temp) != SHA256:
            raise SystemExit("Verifikasi hasil ekstraksi gagal.")
        # Publish only verified bytes. Never replace a concurrent local edit.
        os.link(temp, TARGET)
    print("city.glb berhasil dipulihkan.", SHA256)


if __name__ == "__main__":
    try:
        restore()
    except (OSError, lzma.LZMAError) as exc:
        raise SystemExit(str(exc))
