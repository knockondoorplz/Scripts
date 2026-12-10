from pathlib import Path
import shutil
from mutagen.easyid3 import EasyID3
from mutagen.id3 import ID3NoHeaderError

LIBRARY_ROOT = Path(r"C:\Users\brigi\Music\μюζικ")
DRY_RUN = True  # Flip to False after previewing

UKF_TRACKS: list[tuple[str, str, str, str, str]] = [
    ("Adam F - Elements (Official Video).mp3", "Adam F", "", "Elements (Official Video)", "Neurofunk"),
    ("Alvin Risk - Survival (Ft. Sirah).mp3", "Alvin Risk", "Sirah", "Survival (Ft. Sirah)", "Dubstep"),
    ("Asa & Stumbleine - Without You.mp3", "Asa", "Stumbleine", "Without You", "UK Garage"),
    ("Boy Kid Cloud - 89.mp3", "Boy Kid Cloud", "", "89", "Dubstep"),
    ("Chimpo - Blowfish (Official Video).mp3", "Chimpo", "", "Blowfish (Official Video)", "Neurofunk"),
    ("Culprate - Finger (Ft. Linguistics).mp3", "Culprate", "Linguistics", "Finger (Ft. Linguistics)", "Neurohop"),
    ("Culprate - Nightmares In Reality (Ft. Maksim).mp3", "Culprate", "Maksim", "Nightmares In Reality (Ft. Maksim)", "Neurohop"),
    ("Datsik & Kill The Noise - Lightspeed.mp3", "Datsik", "Kill The Noise", "Lightspeed", "Dubstep"),
    ("Disclosure - What's In Your Head.mp3", "Disclosure", "", "What's In Your Head", "UK Garage"),
    ("Doctor P & Dillon Francis - Music Is Dead.mp3", "Doctor P", "Dillon Francis", "Music Is Dead", "Dubstep"),
    ("Don Diablo - Lights Out Hit (Ft. Angela Hunte) (Hostage Remix).mp3", "Don Diablo", "Angela Hunte", "Lights Out Hit (Ft. Angela Hunte) (Hostage Remix)", "House"),
    ("Feed Me - One Click Headshot.mp3", "Feed Me", "", "One Click Headshot", "House"),
    ("Flux Pavilion - Daydreamer (Ft. Example) (Dillon Francis Remix).mp3", "Flux Pavilion", "Example", "Daydreamer (Ft. Example) (Dillon Francis Remix)", "Dubstep"),
    ("Gemini - Fire Inside (Ft. Greta Svabo Bech).mp3", "Gemini", "Greta Svabo Bech", "Fire Inside (Ft. Greta Svabo Bech)", "Dubstep"),
    ("Knife Party - Destroy Them With Lazers.mp3", "Knife Party", "", "Destroy Them With Lazers", "House"),
    ("Knife Party - Rage Valley.mp3", "Knife Party", "", "Rage Valley", "House"),
    ("Labrinth - Last Time (Knife Party Remix).mp3", "Labrinth", "", "Last Time (Knife Party Remix)", "Dubstep"),
    ("Madeon - Finale (Dillon Francis Remix).mp3", "Madeon", "", "Finale (Dillon Francis Remix)", "House"),
    ("Neoteric & Wax Motif - Go Deep (Torro Torro Remix).mp3", "Neoteric", "Wax Motif", "Go Deep (Torro Torro Remix)", "House"),
    ("Revived Pleasure - Let Me See.mp3", "Revived Pleasure", "", "Let Me See", "UK Garage"),
    ("Rollz - Be Glad.mp3", "Rollz", "", "Be Glad", "Neurofunk"),
    ("SKisM - Red Heat.mp3", "SKisM", "", "Red Heat", "Dubstep"),
    ("Skrillex - Kill Everybody (KOAN Sound Remix).mp3", "Skrillex", "", "Kill Everybody (KOAN Sound Remix)", "Neurohop"),
    ("Submerse - Always, Like This.mp3", "Submerse", "", "Always, Like This", "UK Garage"),
    ("Tha New Team - Mosh Pit.mp3", "Tha New Team", "", "Mosh Pit", "House"),
    ("Zeds Dead - Hit Me.mp3", "Zeds Dead", "", "Hit Me", "Dubstep"),
]

for filename, primary, contrib, title, old_genre in UKF_TRACKS:
    src = LIBRARY_ROOT / primary / old_genre / filename
    dest_dir = LIBRARY_ROOT / primary / "UKF"
    dest = dest_dir / filename
    full_artist = f"{primary}, {contrib}" if contrib else primary

    if not src.exists():
        print(f"[SKIP/MISSING] {src}")
        continue

    print(f"{'[DRY]' if DRY_RUN else '[MOVE]'} {src} -> {dest}")
    if not DRY_RUN:
        dest_dir.mkdir(parents=True, exist_ok=True)
        try:
            tags = EasyID3(src)
        except ID3NoHeaderError:
            tags = EasyID3()
        tags["artist"] = [full_artist]
        tags["albumartist"] = ["Various Artists"]
        tags["album"] = ["UKF"]
        tags["compilation"] = ["1"]
        tags["title"] = [title]
        tags["genre"] = [old_genre]
        tags.save(src)
        shutil.move(str(src), str(dest))
        old_dir = LIBRARY_ROOT / primary / old_genre
        if old_dir.exists() and not any(old_dir.iterdir()):
            old_dir.rmdir()