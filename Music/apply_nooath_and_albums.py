from pathlib import Path
import re
import pandas as pd
from mutagen import File as MutagenFile
from mutagen.easyid3 import EasyID3
from mutagen.id3 import ID3NoHeaderError

LIBRARY_ROOT = Path(r"C:\Users\brigi\Music\μюζικ")
TSV_PATH = Path(r"C:\Users\brigi\Music\μюζικ\MetadataAudit_Remaining.tsv")
DRY_RUN = False  # Flip to False to write tags to disk

GENRE_SUBFOLDERS = {"neurofunk", "neurohop", "dubstep", "neuro"}

KNOWN_ALBUMS: dict[str, str] = {
    # Broken Note
    "Channel Zero.mp3": "Exit The Void",
    "Dubversion (Original Mix).mp3": "Exit The Void",
    "Knuckle Dust.mp3": "Exit The Void",
    "MilkPlus.mp3": "Exit The Void",
    "Mortal Bass (Original Mix).mp3": "Exit The Void",
    "Pyrotek (Original Mix).mp3": "Exit The Void",
    "Pyrotek (Cooh Remix).mp3": "Exit The Void",
    "The Fury (Original Mix).mp3": "The Fury",
    "War In The Making (Original Mix).mp3": "War In The Making",
    "War in the Making (Remix by Niveau Zero).mp3": "War In The Making",

    # Zardonic
    "Zardonic - Against All Odds.mp3": "Against All Odds",
    "Zardonic - Against All Odds (Rusty K Remix).mp3": "Against All Odds",
    "Zardonic - Army Of One.mp3": "Media Revolution",
    "Zardonic - Bring It On (ft Mikey Rukus) [WSOF 22 Official Theme 2015].mp3": "Bring It On",
    "Zardonic - For Justice.mp3": "For Justice",
    "Zardonic - Monster (ft Malke & A.P.E).mp3": "Monster",
    "Zardonic - Pure Power (Premiere).mp3": "Pure Power",
    "Zardonic - Revelation.mp3": "Revelation",
    "Zardonic - Takeover (ft The Qemists).mp3": "Takeover",
    "Zardonic - Transhuman (ft Jørgen Munkeby).mp3": "Transhuman",
    "ZARDONIC & VOICIANS - Bring Back The Glory.mp3": "Bring Back The Glory",
    "Zardonic ft Mikey Rukus - Revelation (AEW Revolution Remix).mp3": "Revelation",

    # Thrown
    "THROWN - fast forward (OFFICIAL VIDEO).mp3": "fast forward",
    "THROWN - new low (OFFICIAL VISUALIZER).mp3": "new low",
    "THROWN - split (OFFICIAL VIDEO).mp3": "split",
    "THROWN – rehearsed (OFFICIAL VIDEO).mp3": "rehearsed",

    # Svdden Death
    "SVDDEN_DEATH_NEONIX_-_Torsion.mp3": "Torsion",
    "SVDDEN DEATH x yvm3 - DISSENT (Official Music Video).mp3": "DISSENT",

    # Skope
    "Mr. Bill & Skope - 2020.mp3": "2020",
    "Skope - Back To Me.mp3": "Back To Me",
    "Skope - Don't Let Go.mp3": "Don't Let Go",
    "Skope - Wanderer.mp3": "Wanderer",
    "Skope - Wouldn't I [PREMIERE].mp3": "Wouldn't I",
    "Skope & Seppa - Outlaw.mp3": "Outlaw",
}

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
    parts = [
        p.strip()
        for p in re.split(r",|\bft\.?\b|\bfeat\.?\b|&", artist_str, flags=re.IGNORECASE)
        if p.strip()
    ]
    if not parts:
        return "No Oath", ""
    return parts[0], ", ".join(parts[1:])


def update_tags(path: Path, *, artist: str | None = None, composer: str | None = None, title: str | None = None, album: str | None = None, genre: str | None = None) -> None:
    if path.suffix.lower() == ".mp3":
        try:
            tags = EasyID3(path)
        except ID3NoHeaderError:
            tags = EasyID3()
    else:
        tags = MutagenFile(path, easy=True)
        if tags is None:
            return
    if artist:
        tags["artist"] = [artist]
        tags["albumartist"] = [artist]
    if composer is not None and composer != "":
        tags["composer"] = [composer]
    if title:
        tags["title"] = [title]
    if album:
        tags["album"] = [album]
    if genre:
        tags["genre"] = [genre]
    tags.save(path)


def main() -> None:
    df = pd.read_csv(TSV_PATH, sep="\t")

    # 1. Process No Oath folder
    for _, r in df[df["RelativePath"].str.startswith("No Oath\\", na=False)].iterrows():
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
        print(f"{'[DRY]' if DRY_RUN else '[TAG]'} [No Oath] {fname} -> Artist={primary!r} | Composer={extras!r} | Album={album!r}")
        if not DRY_RUN and full_path.exists():
            update_tags(full_path, artist=primary, composer=extras, title=title, album=album, genre="Thall")

    # 2. Fill ONLY rows where Album is currently empty/missing
    empty_alb = df[df["Album"].isna() | (df["Album"].astype(str).str.strip() == "")]
    for _, r in empty_alb.iterrows():
        rel = str(r["RelativePath"])
        if rel.startswith("No Oath\\"):
            continue
        fname = Path(rel).name
        parts = Path(rel).parts

        if fname in KNOWN_ALBUMS:
            album = KNOWN_ALBUMS[fname]
        elif len(parts) >= 3 and parts[1].strip().lower() not in GENRE_SUBFOLDERS:
            album = parts[1].strip()
        else:
            album = "Singles"

        full_path = LIBRARY_ROOT / rel
        print(f"{'[DRY]' if DRY_RUN else '[ALB]'} {rel} -> Album={album!r}")
        if not DRY_RUN and full_path.exists():
            update_tags(full_path, album=album)


if __name__ == "__main__":
    main()