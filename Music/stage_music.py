from __future__ import annotations

import csv
import re
import shutil
import unicodedata
from collections import Counter
from dataclasses import dataclass
from datetime import datetime
from pathlib import Path

from mutagen import File as MutagenFile
from mutagen.easyid3 import EasyID3
from mutagen.id3 import ID3NoHeaderError

# --- Paths & Mode ---
STAGING_ROOT = Path(r"C:\Users\brigi\Music\μюζικ\Staging")
LIBRARY_ROOT = Path(r"C:\Users\brigi\Music\μюζικ")
REPORT_TSV = Path(r"C:\Users\brigi\Music\μюζικ\Staging_DryRun_Report.tsv")
DRY_RUN = False  # Keep True first to inspect report; set False to write tags + move files

AUDIO_EXTS = {".mp3", ".flac", ".wav", ".ogg", ".m4a", ".aiff", ".opus"}

INVALID_PATH_CHARS = re.compile(r'[<>:"/\\|?*]')

MOJIBAKE_REPLACEMENTS: list[tuple[str, str]] = [
    ("´╝î", ", "),
    ("，", ", "),
    ("├ñ", "ä"),
    ("├©", "©"),
    ("├╝", "ü"),
    ("├¡", "í"),
    ("├│", "ó"),
    ("├®", "é"),
    ("├ü", "Á"),
    ("├üg", "Ü"),
    ("ÔÇô", "–"),
    ("┬┤", "'"),
    ("´", "'"),
    ("：", ":")
]

ARTIST_CASE_MAP: dict[str, str] = {
    "avance": "Avance",
    "blacksunempire": "Black Sun Empire",
    "bongra": "Bong-Ra",
    "bong ra": "Bong-Ra",
    "mrbill": "Mr. Bill",
    "mr bill": "Mr. Bill",
    "smoakland": "Smoakland",
    "stazmathejunglechrist": "Stazma The Junglechrist",
    "zircon": "Zircon",
    "sellrude": "SellRude",
    "noisia": "Noisia",
    "phace": "Phace",
    "mefjus": "Mefjus",
    "billain": "Billain",
    "spor": "Spor",
    "currentvalue": "Current Value",
    "rawtekk": "Rawtekk",
    "screamarts": "Screamarts",
    "iridium": "Iridium",
    "unknownerror": "Unknown Error",
    "venetiansnares": "Venetian Snares",
    "resonantlanguage": "Resonant Language",
    "copycatt": "COPYCATT",
    "skope": "Skope",
    "hudsonlee": "Hudson Lee",
    "kllsmth": "kLL sMTH",
    "trippst": "Tripp St.",
    "vctre": "VCTRE",
    "vinja": "Vinja",
    "audeka": "Audeka",
    "rubymydear": "Ruby My Dear",
    "author": "Author & Punisher",
    "codepandorum": "Code: Pandorum",
    "inhuman": "INHUMAN",
}

# Wide, high-cohesion genre buckets (no 1-2 artist orphan genres)
ARTIST_GENRE_MAP: dict[str, str] = {
    # 1. Neurofunk (fast, dark, technical 170+ BPM bass & drums)
    "Noisia": "Neurofunk",
    "Phace": "Neurofunk",
    "Mefjus": "Neurofunk",
    "Billain": "Neurofunk",
    "Spor": "Neurofunk",
    "Current Value": "Neurofunk",
    "Screamarts": "Neurofunk",
    "Black Sun Empire": "Neurofunk",
    "Unknown Error": "Neurofunk",
    "Camo & Krooked": "Neurofunk",
    "Misanthrop": "Neurofunk",
    "Sleepnet": "Neurofunk",
    "Former": "Neurofunk",
    "Buunshin": "Neurofunk",
    "IMANU": "Neurofunk",
    # 2. Neurohop (halftime / mid-tempo / wonky neuro sound design & heavy sub)
    "Resonant Language": "Neurohop",
    "COPYCATT": "Neurohop",
    "Skope": "Neurohop",
    "Mr. Bill": "Neurohop",
    "Hudson Lee": "Neurohop",
    "kLL sMTH": "Neurohop",
    "Tripp St.": "Neurohop",
    "VCTRE": "Neurohop",
    "Vinja": "Neurohop",
    "Frequent": "Neurohop",
    "Culprate": "Neurohop",
    "KOAN Sound": "Neurohop",
    "Smoakland": "Neurohop",
    "Super Future": "Neurohop",
    "rSUN": "Neurohop",
    "Lizdek": "Neurohop",
    "Nitepunk": "Neurohop",
    # 3. IDM (1/32 micro-edited glitch, seizure-level rhythmic cutting & hardcore/break chaos)
    "Audeka": "IDM",
    "Rawtekk": "IDM",
    "Ruby My Dear": "IDM",
    "Venetian Snares": "IDM",
    "Stazma": "IDM",
    "Stazma The Junglechrist": "IDM",
    "Bong-Ra": "IDM",
    "Iridium": "IDM",
    # 4. UK Garage (skippy 2-step, swung percussion & subby future garage)
    "Hans Glader": "UK Garage",
    "Oppidan": "UK Garage",
    "Sammy Virji": "UK Garage",
    "DJ Q": "UK Garage",
    # 5. House (4/4 club bounce, bassline & complextro)
    "Zircon": "House",
    "SellRude": "House",
    "Ephixa": "House",
    # 6. Trance (melodic, driving, euphoric/progressive 4/4 leads)
    "Adam Szabo": "Trance",
    "Toby Emerson": "Trance",
    "Olbaid": "Trance",
    "Roman Hope": "Trance",
}

UPLOADER_OR_COMP_KEYWORDS = (
    "crownsnest",
    "oddly godly",
    "ukf ",
    "sable valley",
    "disciple",
    "monstercat",
    "dim mak",
    "ophelia",
    "fixt",
    "ram records",
    "dubstepgutter",
    "dubstep unk",
    "xkito",
)


@dataclass
class StagedTrack:
    source_path: Path
    stage_folder: str
    created_at: str
    modified_at: str
    primary_artist: str
    contributing_artists: str
    title: str
    genre: str
    album: str
    target_folder: Path
    collision: bool
    needs_review: bool
    review_reason: str

def sanitize_path_segment(name: str, colon_replacement: str = " -") -> str:
    """Make a safe Windows folder/file segment while preserving display tags."""
    cleaned = name.replace(":", colon_replacement)
    cleaned = INVALID_PATH_CHARS.sub("", cleaned)
    cleaned = re.sub(r"\s+", " ", cleaned).strip(" .")
    return cleaned or "Unknown"

def repair_text(value: str) -> str:
    text = unicodedata.normalize("NFC", value)
    for bad, good in MOJIBAKE_REPLACEMENTS:
        text = text.replace(bad, good)
    text = re.sub(r"[Ú║╗þù║ð£ðòðÑðÉðØðÿðù]+", "", text)
    text = re.sub(r"\s+", " ", text).strip(" ,-")
    return text


def canonical_key(name: str) -> str:
    return re.sub(r"[^a-z0-9]", "", name.lower())


def normalize_artist_name(raw_name: str) -> str:
    cleaned = repair_text(raw_name)
    cleaned = re.sub(
        r"\s+(Radio Edit|Radio|Remastered|Digital Bonus|VIP|Remix)$",
        "",
        cleaned,
        flags=re.IGNORECASE,
    ).strip()
    key = canonical_key(cleaned)
    return ARTIST_CASE_MAP.get(key, cleaned)


def split_artists(raw_artist_field: str) -> tuple[str, str]:
    repaired = repair_text(raw_artist_field)
    repaired = re.sub(r"\bAuthor\s*&\s*Punisher\b", "Author & Punisher", repaired, flags=re.IGNORECASE)
    # Split on commas, ampersands, or ft./feat. (keeping "Author & Punisher" intact)
    parts = re.split(
        r"\s*(?:,|&|\bft\.?\b|\bfeat\.?\b)\s*(?!Punisher\b)",
        repaired,
        flags=re.IGNORECASE,
    )
    normalized: list[str] = []
    seen_keys: set[str] = set()
    for p in parts:
        norm = normalize_artist_name(p)
        k = canonical_key(norm)
        if norm and k and k not in seen_keys:
            seen_keys.add(k)
            normalized.append(norm)
    if not normalized:
        return "Unknown Artist", ""
    return normalized[0], ", ".join(normalized[1:])


def parse_folder_and_file(path: Path, staging_root: Path) -> tuple[str, str, str, str, str]:
    rel = path.relative_to(staging_root)
    stage_folder = rel.parts[0] if len(rel.parts) > 1 else "_Root"
    stem = repair_text(path.stem)

    bracket_match = re.match(r"^\[([^\]]+)\]\s*(.+)$", stem)
    bracket_tag = ""
    if bracket_match:
        bracket_tag = bracket_match.group(1).strip()
        stem = bracket_match.group(2).strip()

    if " - " in stem:
        raw_artist, raw_title = stem.split(" - ", 1)
    else:
        folder_artist = stage_folder.split(" - ", 1)[0] if " - " in stage_folder else stage_folder
        raw_artist, raw_title = folder_artist, stem

    album = ""
    if " - " in stage_folder:
        _, folder_right = stage_folder.split(" - ", 1)
        if not any(kw in folder_right.lower() for kw in UPLOADER_OR_COMP_KEYWORDS):
            album = repair_text(folder_right)

    return stage_folder, raw_artist, repair_text(raw_title), album, bracket_tag


def choose_genre(
    primary_artist: str,
    contributing_artists: str,
    stage_folder: str,
    raw_title: str,
    bracket_tag: str,
) -> tuple[str, bool, str]:
    reasons: list[str] = []
    lower_combined = f"{stage_folder} {raw_title}".lower()

    if any(kw in lower_combined for kw in UPLOADER_OR_COMP_KEYWORDS):
        reasons.append("Uploader/compilation folder or tag")

    if bracket_tag:
        if bracket_tag.isdigit():
            reasons.append(f"Ignored numeric bracket [{bracket_tag}]")
        elif bracket_tag.lower() in {
            "neurofunk",
            "neurohop",
            "idm",
            "uk garage",
            "house",
            "trance",
            "deathstep",
            "dubstep",
        }:
            normalized_tag = (
                "IDM"
                if bracket_tag.lower() == "idm"
                else "UK Garage" if bracket_tag.lower() == "uk garage" else bracket_tag.title()
            )
            return normalized_tag, bool(reasons), "; ".join(reasons)

    # 1. Explicit PrimaryArtist match always wins
    if primary_artist in ARTIST_GENRE_MAP:
        genre = ARTIST_GENRE_MAP[primary_artist]
    else:
        # 2. Fallback: check Contributing artists for a mapped anchor artist
        contrib_tokens = [c.strip() for c in contributing_artists.split(",") if c.strip()]
        matched_anchor = next((c for c in contrib_tokens if c in ARTIST_GENRE_MAP), None)

        if matched_anchor:
            genre = ARTIST_GENRE_MAP[matched_anchor]
            reasons.append(f"Genre from contributing anchor: {matched_anchor}")
        elif "oddly godly" in stage_folder.lower():
            genre = "Neurohop"
            reasons.append("Oddly Godly uploader -> defaulted to Neurohop")
        else:
            genre = "Neurofunk"
            reasons.append("Unmapped artist -> defaulted to Neurofunk")

    if re.search(r"[^\x00-\x7F]", f"{primary_artist} {raw_title}"):
        reasons.append("Non-ASCII characters present")

    return genre, bool(reasons), "; ".join(reasons)

def write_audio_tags(file_path: Path, track: StagedTrack) -> None:
    """Write normalized Artist, Title, Album, and Genre tags using mutagen."""
    full_artist = (
        f"{track.primary_artist}, {track.contributing_artists}"
        if track.contributing_artists
        else track.primary_artist
    )
    if file_path.suffix.lower() == ".mp3":
        try:
            tags = EasyID3(file_path)
        except ID3NoHeaderError:
            tags = EasyID3()
        tags["artist"] = [full_artist]
        tags["albumartist"] = [track.primary_artist]
        tags["title"] = [track.title]
        if track.album:
            tags["album"] = [track.album]
        tags["genre"] = [track.genre]
        tags.save(file_path)
    else:
        audio = MutagenFile(file_path, easy=True)
        if audio is not None:
            audio["artist"] = [full_artist]
            audio["albumartist"] = [track.primary_artist]
            audio["title"] = [track.title]
            if track.album:
                audio["album"] = [track.album]
            audio["genre"] = [track.genre]
            audio.save()


def scan_staging(staging_root: Path, library_root: Path) -> list[StagedTrack]:
    results: list[StagedTrack] = []
    if not staging_root.exists():
        return results

    for file_path in sorted(staging_root.rglob("*")):
        if not file_path.is_file() or file_path.suffix.lower() not in AUDIO_EXTS:
            continue

        stat = file_path.stat()
        created_str = datetime.fromtimestamp(stat.st_ctime).strftime("%Y-%m-%d %H:%M:%S")
        modified_str = datetime.fromtimestamp(stat.st_mtime).strftime("%Y-%m-%d %H:%M:%S")

        stage_folder, raw_artist, title, album, bracket_tag = parse_folder_and_file(
            file_path, staging_root
        )
        primary_artist, contributing = split_artists(raw_artist)
        genre, needs_review, reason = choose_genre(
            primary_artist, contributing, stage_folder, title, bracket_tag
        )

        safe_artist_folder = sanitize_path_segment(primary_artist)
        safe_genre_folder = sanitize_path_segment(genre)
        target_folder = library_root / safe_artist_folder / safe_genre_folder

        collision = target_folder.exists()
        if collision:
            needs_review = True
            reason = f"{reason}; Target folder exists" if reason else "Target folder exists"

        results.append(
            StagedTrack(
                source_path=file_path,
                stage_folder=stage_folder,
                created_at=created_str,
                modified_at=modified_str,
                primary_artist=primary_artist,
                contributing_artists=contributing,
                title=title,
                genre=genre,
                album=album,
                target_folder=target_folder,
                collision=collision,
                needs_review=needs_review,
                review_reason=reason,
            )
        )
    return results


def execute_staging(tracks: list[StagedTrack], dry_run: bool) -> None:
    if dry_run:
        return
    for t in tracks:
        t.target_folder.mkdir(parents=True, exist_ok=True)
        dest_path = t.target_folder / t.source_path.name
        if dest_path.exists():
            print(f"[SKIP EXISTS] {dest_path}")
            continue
        write_audio_tags(t.source_path, t)
        shutil.move(str(t.source_path), str(dest_path))


def write_report(tracks: list[StagedTrack], report_path: Path) -> None:
    report_path.parent.mkdir(parents=True, exist_ok=True)
    with report_path.open("w", encoding="utf-8", newline="") as f:
        writer = csv.writer(f, delimiter="\t")
        writer.writerow([
            "Created",
            "Modified",
            "StageFolder",
            "PrimaryArtist",
            "Contributing",
            "Title",
            "Genre",
            "Album",
            "TargetFolder",
            "Collision",
            "NeedsReview",
            "ReviewReason",
            "SourcePath",
        ])
        for t in tracks:
            writer.writerow([
                t.created_at,
                t.modified_at,
                t.stage_folder,
                t.primary_artist,
                t.contributing_artists,
                t.title,
                t.genre,
                t.album,
                str(t.target_folder),
                t.collision,
                t.needs_review,
                t.review_reason,
                str(t.source_path),
            ])


def main() -> None:
    tracks = scan_staging(STAGING_ROOT, LIBRARY_ROOT)
    write_report(tracks, REPORT_TSV)
    execute_staging(tracks, DRY_RUN)

    total = len(tracks)
    flagged = sum(1 for t in tracks if t.needs_review)
    collisions = sum(1 for t in tracks if t.collision)

    # Audit genre depth (tracks + unique primary artists per genre)
    genre_tracks = Counter(t.genre for t in tracks)
    genre_artists: dict[str, set[str]] = {}
    for t in tracks:
        genre_artists.setdefault(t.genre, set()).add(t.primary_artist)

    print(f"Scanned {total} audio files (DRY_RUN={DRY_RUN}).")
    print(f"Flagged for review: {flagged} | Existing target folder collisions: {collisions}\n")
    print("Genre Breakdown (Tracks / Unique Artists):")
    for g, count in genre_tracks.most_common():
        artist_count = len(genre_artists[g])
        warn = "  <-- WARNING: < 3 artists!" if artist_count < 3 else ""
        print(f"  - {g}: {count} tracks across {artist_count} artists{warn}")
    print(f"\nReport written to: {REPORT_TSV}")


if __name__ == "__main__":
    main()