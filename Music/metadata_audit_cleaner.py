from pathlib import Path
import pandas as pd

TSV_PATH = Path(r"C:\Users\brigi\Music\μюζικ\MetadataAudit_Remaining.tsv")
df = pd.read_csv(TSV_PATH, sep="\t")

proposed = df.copy()
proposed["Artist_clean"] = proposed["Artist"].fillna("").astype(str).str.strip()
proposed["Genre_clean"] = proposed["Genre"].fillna("").astype(str).str.strip()

# 1. Fill empty Artist from folder
mask_empty_artist = proposed["Artist_clean"] == ""
proposed.loc[mask_empty_artist & proposed["RelativePath"].str.startswith("P.O.D"), "Artist_clean"] = "P.O.D."
proposed.loc[mask_empty_artist & proposed["RelativePath"].str.startswith("Code：Pandorum"), "Artist_clean"] = "Code: Pandorum"

# 2. Normalize Hip-Hop/Rap -> Rap and Avantgarde -> Alternative
rap_variants = {"Hip-Hop/Rap", "Hip-hop/Rap", "Rap/Hip Hop", "Hip-Hop"}
proposed.loc[proposed["Genre_clean"].isin(rap_variants), "Genre_clean"] = "Rap"
proposed.loc[proposed["Genre_clean"] == "Avantgarde", "Genre_clean"] = "Alternative"

# 3. Map known artist/folder 'Music' & empty genres
ARTIST_GENRE_MAP = {
    "Infant Annihilator": "Deathcore",
    "Reflections": "Groovecore",
    "No Oath": "Thall",
    "Killing Of A Sacred Deer": "Deathcore",
    "生 Conform 死": "Deathcore",
    "Monomythic": "Metalcore",
    "Throatcut": "Metalcore",
    "Thrown": "Metalcore",
    "Ten56": "Groovecore",
    "Traitors": "Deathcore",
    "Varials": "Metalcore",
    "VCTMS": "Metalcore",
    "Half Me": "Metalcore",
    "Loathe": "Metalcore",
    "The Day We Died": "Metalcore",
    "Mick Gordon": "Industrial",
    "Venetian Snares": "Breakcore",
    "Adam Szabo": "Trance",
    "Two Fingers": "UK Garage",
    "COPYCATT": "IDM",
    "Broken Note": "IDM",
    "Odd Language": "IDM",
    "Resonant Language": "IDM",
    "TenGraphs": "Deathstep",
    "Finalfix": "Deathstep",
    "Resistor": "Deathstep",
    "Lumasi": "Dubstep",
    "Floret Loret": "Dubstep",
    "Axilon": "Deathstep",
    "Rev3rent": "Deathstep",
    "Drauga": "Deathstep",
    "Integrate": "Dubstep",
    "Antima": "Dubstep",
    "Spliced": "Dubstep",
    "Skope": "Dubstep",
    "INFEKT": "Dubstep",
    "Bandlez": "Dubstep",
    "Chibs": "Dubstep",
    "Virtual Riot": "Dubstep",
    "Subtronics": "Dubstep",
    "Marauda": "Deathstep",
    "Ray Volpe": "Dubstep",
    "Tynan": "Dubstep",
}

needs_genre = proposed["Genre_clean"].isin(["", "Music", "Autos & Vehicles", "People & Blogs", "Entertainment", "Misc", "Cult", "Space"])
for folder_or_artist, target_g in ARTIST_GENRE_MAP.items():
    m = needs_genre & (
        proposed["RelativePath"].str.startswith(folder_or_artist + "\\", na=False)
        | (proposed["Artist_clean"].str.lower() == folder_or_artist.lower())
    )
    proposed.loc[m, "Genre_clean"] = target_g

still_unresolved = proposed[proposed["Genre_clean"].isin(["", "Music", "Autos & Vehicles", "People & Blogs", "Entertainment", "Misc", "Cult", "Space"])]
print(f"Artists filled: {(proposed['Artist_clean'] != df['Artist'].fillna('').str.strip()).sum()}")
print(f"Genres updated: {(proposed['Genre_clean'] != df['Genre'].fillna('').str.strip()).sum()}")
print(f"Still needing a genre rule: {len(still_unresolved)}")
print("\nTop remaining unresolved folders:")
print(still_unresolved["RelativePath"].apply(lambda p: str(p).split("\\")[0]).value_counts().head(20).to_string())