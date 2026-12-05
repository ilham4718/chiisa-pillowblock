"""Paket chiisa_pillowblock_src -> chiisa_pillowblock_v0.13.0.rbz"""
import os
import sys
import zipfile

SRC = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOT = os.path.dirname(SRC)
VER = "0.13.0"
OUT = os.path.join(ROOT, "chiisa_pillowblock_v%s.rbz" % VER)

SKIP_DIRS = {"_test", "__MACOSX", "out", "_backup"}


def main():
    n = 0
    with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as z:
        for base, dirs, files in os.walk(SRC):
            dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
            for f in files:
                if f.lower().endswith((".rbz", ".pyc", ".obj", ".png.bak")):
                    continue
                full = os.path.join(base, f)
                rel = os.path.relpath(full, SRC).replace("\\", "/")
                z.write(full, rel)
                n += 1
    print("tulis %s (%d berkas)" % (OUT, n))
    return 0


if __name__ == "__main__":
    sys.exit(main())
















