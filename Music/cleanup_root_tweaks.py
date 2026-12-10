from pathlib import Path
import re
import shutil
from mutagen import File as MutagenFile
from mutagen.easyid3 import EasyID3
from mutagen.id3 import ID3NoHeaderError

LIBRARY_ROOT = Path(r"C:\Users\brigi\Music\μюζικ")
AUDIO_EXTS = {".mp3", ".flac", ".wav", ".ogg", ".m4a", ".aiff", ".opus"}
INVALID_CHARS = re.compile(r'[<>:"/\\|?*]')
DRY_RUN = True

FOLDER_CONSOLIDATIONS: dict[str, tuple[str, str, str, str | None, str | None]] = {
    # SourceFolder -> (TargetArtistFolder, PrimaryArtistTag, ExtraContributors, GenreOverride, AlbumOverride)
    "Code Pandorum": ("Code - Pandorum", "Code: Pandorum", "", None, None),
    "Code：Pandorum": ("Code - Pandorum", "Code: Pandorum", "", None, None),
    "Code꞉ Pandorum": ("Code - Pandorum", "Code: Pandorum", "", None, None),
    "End.user": ("Enduser", "Enduser", "", None, None),
    "DjEphixa": ("Ephixa", "Ephixa", "", "House", "Zelda Step"),
    "【Glitch】Skope": ("Skope", "Skope", "", "Neurohop", "Wouldn't I"),
    "X": ("X&G", "X&G", "Rohaan", "Neurohop", "Sable Valley Summer Vol. 2"),
    "Love": ("Love & Light", "Love & Light", "kLL sMTH", "Neurohop", "Level Up: Remixes, Pt. 2"),
    "Smash Into Pieces x Zardonic": ("Smash Into Pieces", "Smash Into Pieces", "Zardonic", None, "Arcadia"),
    "PhaseOne x Polaris": ("PhaseOne", "PhaseOne", "Polaris", None, "Transcendency"),
    "Black Tiger Sex Machine x Lektrique": ("Black Tiger Sex Machine", "Black Tiger Sex Machine", "Lektrique", None, "New Worlds"),
    "Kayzo x Sullivan King x Papa Roach": ("Kayzo", "Kayzo", "Sullivan King, Papa Roach", None, "New Breed"),
    "Delta Heavy x Everyone You Know": ("Delta Heavy", "Delta Heavy", "Everyone You Know", None, "Anarchy"),
    "Kleavr x Tantrum": ("Kleavr", "Kleavr", "Tantrum", None, None),
    "Lord Swan3x X Soberts X Code - Pandorum X KRAM": ("Lord Swan3x", "Lord Swan3x", "Soberts, Code: Pandorum, KRAM", None, "Night Of The Crows"),
    "Dragon Roost Island Dubstep": ("Ephixa", "Ephixa", "", "House", "Zelda Step"),
    "Gerudo Valley Dubstep": ("Ephixa", "Ephixa", "", "House", "Zelda Step"),
    "Kirby Gourmet Race": ("Ephixa", "Ephixa", "", "House", "Kirby Gourmet Race"),
    "Midna's Lament Dubstep": ("Ephixa", "Ephixa", "", "House", "Zelda Step"),
    "Overwatch Dubstep": ("Ephixa", "Ephixa", "", "House", "Overwatch Dubstep Remix"),
    "Song Of Storms Dubstep Mix": ("Ephixa", "Ephixa", "", "House", "Zelda Step"),
}


def safe_seg(val: str) -> str:
    s = val.replace(":", " -")
    s = INVALID_CHARS.sub("", s)
    return re.sub(r"\s+", " ", s).strip(" .") or "Singles"


def get_album(path: Path, album_override: str | None) -> str:
    if album_override:
        return album_override
    tags = MutagenFile(path, easy=True)
    if tags and tags.get("album"):
        alb = str(tags["album"][0]).strip()
        if alb:
            return alb
    return "Singles"


def update_tags(path: Path, primary: str, extra_contrib: str, genre_override: str | None, album_val: str) -> None:
    if path.suffix.lower() == ".mp3":
        try:
            tags = EasyID3(path)
        except ID3NoHeaderError:
            tags = EasyID3()
    else:
        tags = MutagenFile(path, easy=True)
        if tags is None:
            return

    existing_artist = tags.get("artist", [""])[0]
    existing_parts = [p.strip() for p in existing_artist.split(",") if p.strip()]
    contribs = [p for p in existing_parts[1:] if p.lower() not in {primary.lower(), "g"}]
    for c in [x.strip() for x in extra_contrib.split(",") if x.strip()]:
        if c.lower() not in {x.lower() for x in contribs}:
            contribs.append(c)

    tags["artist"] = [f"{primary}, {', '.join(contribs)}" if contribs else primary]
    tags["albumartist"] = [primary]
    tags["album"] = [album_val]
    if genre_override:
        tags["genre"] = [genre_override]
    tags.save(path)


for src_artist_name, (dst_artist_name, primary_tag, extra_contrib, genre_override, album_override) in FOLDER_CONSOLIDATIONS.items():
    src_artist_dir = LIBRARY_ROOT / src_artist_name
    if not src_artist_dir.exists():
        continue

    for file_path in sorted(src_artist_dir.rglob("*")):
        if not file_path.is_file() or file_path.suffix.lower() not in AUDIO_EXTS:
            continue

        album_name = get_album(file_path, album_override)
        dst_dir = LIBRARY_ROOT / safe_seg(dst_artist_name) / safe_seg(album_name)
        dst_file = dst_dir / file_path.name
        print(f"{'[DRY]' if DRY_RUN else '[MOVE]'} {file_path} -> {dst_file}")

        if not DRY_RUN:
            dst_dir.mkdir(parents=True, exist_ok=True)
            if dst_file.exists():
                print(f"  [SKIP EXISTS] {dst_file}")
                continue
            update_tags(file_path, primary_tag, extra_contrib, genre_override, album_name)
            shutil.move(str(file_path), str(dst_file))

    if not DRY_RUN:
        for sub in sorted(src_artist_dir.rglob("*"), reverse=True):
            if sub.is_dir() and not any(sub.iterdir()):
                sub.rmdir()
        if src_artist_dir.exists() and not any(src_artist_dir.iterdir()):
            src_artist_dir.rmdir()