from pathlib import Path

LIBRARY_ROOT = Path(r"C:\Users\brigi\Music\μюζικ")
DRY_RUN = True  # Set to False for non-dry delete

# Exact/specific matchers so we don't hit rSUN, Culprate, Flux Pavilion, or Skope
DELETE_EXACT_OR_SPECIFIC = [
    # The 5 you called out:
    "Brave This World",
    "Ruthless Decapitation",
    "Cognitive Mutilation",
    "Aural Anguish",
    "Meathead",

    # Specific uncrossed tracks from your screenshot:
    "Jacob Plant - Mosh Pit",
    "Asa & Stumbleine - Without You",
    "COPYCATT",
    "Neoteric & Wax Motif - Go Deep",
    "Chimpo - Blowfish",
    "Make Ya Move",
    "Zeds Dead - Hit Me",
]

matched: list[Path] = []
for f in LIBRARY_ROOT.rglob("*"):
    if f.is_file() and f.suffix.lower() in {".mp3", ".flac", ".m4a", ".wav", ".ogg", ".webm", ".mp4"}:
        rel = str(f.relative_to(LIBRARY_ROOT))
        if any(t.lower() in rel.lower() for t in DELETE_EXACT_OR_SPECIFIC):
            matched.append(f)

for f in matched:
    print(f"{'[DRY DELETE]' if DRY_RUN else '[DELETED]'} {f}")
    if not DRY_RUN:
        f.unlink()

if not DRY_RUN:
    for d in sorted(LIBRARY_ROOT.rglob("*"), reverse=True):
        if d.is_dir() and not any(d.iterdir()):
            d.rmdir()