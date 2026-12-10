from pathlib import Path
import re
import pandas as pd

TSV_PATH = Path(r"C:\Users\brigi\Music\μюζικ\MetadataAudit_Remaining.tsv")
OUT_MUSIC_TSV = Path(r"C:\Users\brigi\Music\μюζικ\Music_Genre_Filter.tsv")

df = pd.read_csv(TSV_PATH, sep="\t")
genre_clean = df["Genre"].fillna("").astype(str).str.strip()

# 1. Filter all Genre == "Music" rows
music_df = df[genre_clean == "Music"].copy()
music_df["TopFolder"] = music_df["RelativePath"].apply(lambda p: str(p).split("\\")[0])
music_df.to_csv(OUT_MUSIC_TSV, sep="\t", index=False)

print(f"Filtered 'Music' rows: {len(music_df)} -> saved to {OUT_MUSIC_TSV}")
print("\nTop folders in Genre == 'Music':")
print(music_df["TopFolder"].value_counts().head(25).to_string())

# 2. Find potential duplicate filenames/stems across the TSV
def norm_stem(rel_path: str) -> str:
    stem = Path(str(rel_path)).stem.lower()
    # Strip leading artist prefixes and parenthetical/bracket tags for rough duplicate spotting
    stem = re.sub(r"\[[^\]]*\]|\([^)]*\)", " ", stem)
    stem = re.sub(r"[^a-z0-9]+", " ", stem).strip()
    return stem

df["_norm"] = df["RelativePath"].apply(norm_stem)
# Exact basename duplicates (case-insensitive)
df["_base"] = df["RelativePath"].apply(lambda p: Path(str(p)).name.lower())
exact_dupes = df[df.duplicated("_base", keep=False)].sort_values("_base")

print(f"\nExact filename duplicates (case-insensitive): {len(exact_dupes)} rows")
if len(exact_dupes):
    print(exact_dupes[["Artist", "Genre", "Album", "RelativePath"]].head(40).to_string(index=False))