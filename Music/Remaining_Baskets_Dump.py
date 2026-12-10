from pathlib import Path
import csv
from mutagen import File as MutagenFile

ROOT = Path(r"C:\Users\brigi\Music\μюζικ")
BASKETS = ["Dubstep", "IDM", "Modern Metal", "Neuro", "Pop", "Rap", "90s", "FL Demos", "Doom Music", "Netflix Music", "THPS"]
AUDIO_EXTS = {".mp3", ".flac", ".wav", ".ogg", ".m4a", ".aiff", ".opus"}

with open(ROOT / "Remaining_Baskets_Dump.tsv", "w", encoding="utf-8", newline="") as f:
    w = csv.writer(f, delimiter="\t")
    w.writerow(["Basket", "Artist", "AlbumArtist", "Title", "Album", "Genre", "RelativePath"])
    for b in BASKETS:
        bdir = ROOT / b
        if not bdir.exists():
            continue
        for p in sorted(bdir.rglob("*")):
            if p.is_file() and p.suffix.lower() in AUDIO_EXTS:
                tags = MutagenFile(p, easy=True) or {}
                w.writerow([
                    b,
                    "; ".join(tags.get("artist", [])),
                    "; ".join(tags.get("albumartist", [])),
                    "; ".join(tags.get("title", [])),
                    "; ".join(tags.get("album", [])),
                    "; ".join(tags.get("genre", [])),
                    str(p.relative_to(ROOT)),
                ])
print("Exported Remaining_Baskets_Dump.tsv")