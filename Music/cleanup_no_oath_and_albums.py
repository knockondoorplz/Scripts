from pathlib import Path
import re
import pandas as pd
from mutagen import File as MutagenFile
from mutagen.easyid3 import EasyID3
from mutagen.id3 import ID3NoHeaderError

LIBRARY_ROOT = Path(r"C:\Users\brigi\Music\μюζικ")
TSV_PATH = Path(r"C:\Users\brigi\Music\μюζικ\MetadataAudit_Remaining.tsv")
DRY_RUN = True  # Set to False to write tags to disk

df = pd.read_csv(TSV_PATH, sep="\t")

# Specific overrides for No Oath folder tracks:
# RelFileName -> (PrimaryArtist, ComposerCredits, CleanTitle, Album)
NO_OATH_FIXES: dict[str, tuple[str, str, str, str]] = {
    "#thall and all i can say is ~ are (ft.no oath, our common collapse) instrumental.mp3": (
        "and all i can say is", "No Oath, Our Common Collapse", "are (Instrumental)", "Singles"
    ),
    "A Sheep In The Sand (Official Video).mp3": ("No Oath", "", "A Sheep In The Sand", "A Sheep In The Sand"),
    "APEX MODE.mp3": ("No Oath", "Jarf", "APEX MODE", "APEX MODE"),
    "Arafel ⧸⧸ Stillsuit (Official Video).mp3": ("No Oath", "", "Arafel // Stillsuit", "Arafel // Stillsuit"),
    "Arafel ⧸⧸ Stillsuit (Teaser).mp3": ("No Oath", "", "Arafel // Stillsuit (Teaser)", "Arafel // Stillsuit"),
    "Arafel ⧸⧸ Stillsuit.mp3": ("No Oath", "", "Arafel // Stillsuit", "Arafel // Stillsuit"),
    "Artefact (Dat Riff!).mp3": ("No Oath", "Daniel Crawford", "Artefact (Dat Riff!)", "Silicon"),
    "Artefact.mp3": ("No Oath", "", "Artefact", "Silicon"),
    "Back To Dust - Dal Av.mp3": ("Dal Av", "No Oath, Johnny Ciardullo", "Back to Dust", "Back to Dust"),
    "Back to Dust.mp3": ("Dal Av", "No Oath, Johnny Ciardullo", "Back to Dust", "Back to Dust"),
    "CTRL + ALT + DEL.mp3": ("Dal Av", "No Oath, Johnny Ciardullo", "CTRL + ALT + DEL", "CTRL + ALT + DEL"),
    "Impossible Hopes.mp3": ("No Oath", "", "Impossible Hopes", "Singles"),
    "Keep Moving (Official Video).mp3": ("No Oath", "", "Keep Moving", "Keep Moving"),
    "Nine (Official Music Video) Thall ⧸ Djent ｜ The Circle Pit.mp3": ("No Oath", "", "Nine", "Liminal"),
    "Nine.mp3": ("No Oath", "", "Nine", "Liminal"),
    "no thnk u.mp3": ("No Oath", "Darknet, no1 Darknet, g.h0st Darknet, Scott Seigel", "no thnk u", "TSP Vol-2: SYMBIOSIS"),
    "Winter (feat. Nephisto) (Official Video).mp3": ("No Oath", "Nephisto FR", "Winter (feat. Nephisto)", "Winter"),
    "Winter.mp3": ("No Oath", "", "Winter", "Winter"),
}

def split_primary_and_extras(artist_str: str) -> tuple[str, str]:
    parts = [p.strip() for p in re.split(r",|\bft\.?\b|\bfeat\.?\b|&", artist_str, flags=re.IGNORECASE) if p.strip()]
    if not parts:
        return "No Oath", ""
    primary = parts[0]
    extras = ", ".join(parts[1:])
    return primary, extras

def write_mp3_tags(path: Path, artist: str, composer: str, title: str, album: str, genre: str) -> None:
    if path.suffix.lower() == ".mp3":
        try:
            tags = EasyID3(path)
        except ID3NoHeaderError:
            tags = EasyID3()
    else:
        tags = MutagenFile(path, easy=True)
        if tags is None:
            return
    tags["artist"] = [artist]
    tags["albumartist"] = [artist]
    if composer:
        tags["composer"] = [composer]
    if title:
        tags["title"] = [title]
    if album:
        tags["album"] = [album]
    if genre:
        tags["genre"] = [genre]
    tags.save(path)

no_oath_rows = df[df["RelativePath"].str.startswith("No Oath\\", na=False)]
for _, r in no_oath_rows.iterrows():
    rel = str(r["RelativePath"])
    fname = Path(rel).name
    raw_artist = "" if pd.isna(r["Artist"]) else str(r["Artist"]).strip()
    raw_album = "" if pd.isna(r["Album"]) else str(r["Album"]).strip()

    if fname in NO_OATH_FIXES:
        primary, extras, title, album = NO_OATH_FIXES[fname]
    else:
        primary, extras = split_primary_and_extras(raw_artist)
        title = Path(fname).stem
        album = raw_album.rstrip("_") if raw_album else "Singles"

    full_path = LIBRARY_ROOT / rel
    print(f"{'[DRY]' if DRY_RUN else '[TAG]'} {fname} -> Artist={primary!r} | Composer={extras!r} | Album={album!r}")
    if not DRY_RUN and full_path.exists():
        write_mp3_tags(full_path, primary, extras, title, album, "Thall")

# Also preview all 383 empty-Album rows across the TSV
empty_alb = df[df["Album"].isna() | (df["Album"].astype(str).str.strip() == "")]
print(f"\nTotal empty-Album rows in TSV: {len(empty_alb)}")
for _, r in empty_alb.iterrows():
    parts = Path(str(r["RelativePath"])).parts
    inferred = parts[1] if len(parts) >= 3 else "Singles"
    print(f"  {r['RelativePath']} -> Album={inferred!r}")