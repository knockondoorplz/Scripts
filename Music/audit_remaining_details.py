from pathlib import Path
import pandas as pd

TSV_PATH = Path(r"MetadataAudit_Remaining.tsv")
df = pd.read_csv(TSV_PATH, sep="\t")

empty_genre = df[df["Genre"].isna() | (df["Genre"].astype(str).str.strip() == "")]
music_genre = df[df["Genre"].astype(str).str.strip() == "Music"]
empty_artist = df[df["Artist"].isna() | (df["Artist"].astype(str).str.strip() == "")]
empty_album = df[df["Album"].isna() | (df["Album"].astype(str).str.strip() == "")]

print(f"Empty Artist ({len(empty_artist)}):")
print(empty_artist[["Artist", "Album", "RelativePath"]].to_string(index=False))

print(f"\nEmpty Genre ({len(empty_genre)}) - top folders:")
print(empty_genre["RelativePath"].apply(lambda p: str(p).split("\\")[0]).value_counts().head(20).to_string())

print(f"\nGenre == 'Music' ({len(music_genre)}) - top folders:")
print(music_genre["RelativePath"].apply(lambda p: str(p).split("\\")[0]).value_counts().head(20).to_string())

print(f"\nEmpty Album ({len(empty_album)}) - top folders:")
print(empty_album["RelativePath"].apply(lambda p: str(p).split("\\")[0]).value_counts().head(20).to_string())