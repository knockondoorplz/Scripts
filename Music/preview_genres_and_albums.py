from pathlib import Path
import re
import pandas as pd

TSV_PATH = Path(r"C:\Users\brigi\Music\μюζικ\MetadataAudit_Remaining.tsv")
df = pd.read_csv(TSV_PATH, sep="\t")

out = df.copy()
out["Artist_new"] = out["Artist"].fillna("").astype(str).str.strip()
out["Genre_new"] = out["Genre"].fillna("").astype(str).str.strip()
out["Album_new"] = out["Album"].fillna("").astype(str).str.strip()

top_folder = out["RelativePath"].apply(lambda p: str(p).split("\\")[0])

# 1. Fill empty Artists
empty_a = out["Artist_new"] == ""
out.loc[empty_a & (top_folder == "P.O.D"), "Artist_new"] = "P.O.D."
out.loc[empty_a & (top_folder == "Code：Pandorum"), "Artist_new"] = "Code: Pandorum"
out.loc[out["RelativePath"].str.startswith("Our Common Collapse\\", na=False), "Artist_new"] = "Our Common Collapse"

# 2. Normalize 90s & Rap variants
nineties_artists = {
    "311", "Alice In Chains", "Alien Ant Farm", "Beastie Boys", "Beck", "Blind Melon",
    "Blur", "Butthole Surfers", "CAKE", "Chumbawamba", "Citizen King", "Eve 6", "Everlast", "Fastball", "Fatboy Slim",
    "Garbage", "Gorillaz", "Green Day", "Harvey Danger", "Hot Action Cop",
    "Len", "Marcy Playground", "Moby", "New Radicals",
    "No Doubt", "OMC", "Red Hot Chili Peppers", "Republica", "Robbie Williams",
    "Sixpence None the Richer", "Soul Coughing", "Spacehog", "Sublime",
    "Sugar Ray", "Suzanne Vega", "The Cardigans", "The Mighty Mighty Bosstones",
    "The Smashing Pumpkins", "The Verve", "White Town",
}
out.loc[
    top_folder.isin(nineties_artists)
    & out["Genre_new"].isin(["Avantgarde", "Alternative;Indie Rock", "Alternative Rock", "AlternRock", "Grunge", "Pop/Rock, Pop/RockÔåÆRock"]),
    "Genre_new",
] = "90s"

GENRE_NORMALIZE = {
    "Hip-Hop/Rap": "Rap",
    "Hip-hop/Rap": "Rap",
    "Rap/Hip Hop": "Rap",
    "Hip-Hop": "Rap",
    "Modern Metal": "Nu-Metalcore",
    "Sound Design": "IDM",
    "Drum&Bass": "Drum & Bass",
    "Liquid Drum and Bass": "Drum & Bass",
    "Ska/Punk": "Ska Punk",
    "AlternRock": "Alternative",
    "Pop/Rock, Pop/RockÔåÆRock": "Rock",
}
out["Genre_new"] = out["Genre_new"].replace(GENRE_NORMALIZE)

# 3. Artist/Folder genre assignments
EXPLICIT_ARTIST_GENRE = {
    "Infant Annihilator": "Slam",
    "Virtuality": "Groovecore",
    "From First To Last": "Screamo",
    "Feast For Crows": "Dubstep",
    "Mr. Bill": "EDM",
    "kLL sMTH": "EDM",
    "Two Fingers": "EDM",
    "Amon Tobin": "EDM",
    "I Broke My Robot": "IDM",
    "Venetian Snares": "IDM",
    "Infekkted": "IDM",
    "Audeka": "IDM",
    "Autechre": "ambient,electronica",
    "null.no": "Avant-Garde Metal",
    "The Dark Atom": "Avant-Garde Metal",
    "Our Common Collapse": "Thall",
    "Reflections": "Nu-Metalcore",
    "生 Conform 死": "Nu-Metalcore",
    "Throatcut": "Nu-Metalcore",
    "Traitors": "Nu-Metalcore",
    "Varials": "Nu-Metalcore",
    "VCTMS": "Nu-Metalcore",
    "Half Me": "Nu-Metalcore",
    "Spliced": "Nu-Metalcore",
    "Loveletter": "Nu-Metalcore",
    "Devilhusk": "Nu-Metalcore",
    "Sugar Spine": "Nu-Metalcore",
    "Resistor": "Streetcore",
    "Thrown": "Streetcore",
    "Ten56": "Streetcore",
    "Loathe": "Metalcore",
    "No Oath": "Thall",
    "Killing Of A Sacred Deer": "Deathcore",
    "Rev3rent": "Deathcore",
    "Monomythic": "Cyber",
    "The Day We Died": "Cyber",
    "Mick Gordon": "Cyber",
    "Doom Music": "Cyber",
    "Adam Szabo": "Trance",
    "COPYCATT": "Neurohop",
    "Broken Note": "Neurohop",
    "Odd Language": "Neurohop",
    "Resonant Language": "Neurohop",
    "Finalfix": "Neurohop",
    "Lumasi": "Neurohop",
    "Floret Loret": "Neurohop",
    "Integrate": "Neurohop",
    "Skope": "Neurohop",
    "Smoakland": "Neurohop",
    "Minnesota": "Neurohop",
    "Mersiv": "Neurohop",
    "Super Future": "Neurohop",
    "crawdad sniper": "Neurohop",
    "Bogtrotter": "Neurohop",
    "Chef Boyarbeatz": "Neurohop",
    "TenGraphs": "Deathstep",
    "Axilon": "Deathstep",
    "Drauga": "Deathstep",
    "Antima": "Deathstep",
    "STVG": "Deathstep",
    "Nimda": "Deathstep",
    "Code：Pandorum": "Deathstep",
    "Code - Pandorum": "Deathstep",
    "Code꞉ Pandorum": "Deathstep",
    "Marauda": "Dubstep",
    "INFEKT": "Dubstep",
    "Bandlez": "Dubstep",
    "Chibs": "Dubstep",
    "Virtual Riot": "Dubstep",
    "Subtronics": "Dubstep",
    "Ray Volpe": "Dubstep",
    "Tynan": "Dubstep",
}

DUBSTEP_FOLDERS = {
    "12th Planet", "AIMER", "Ad Astra", "Adair", "Alamander", "Amerzone", "Answerd",
    "Antiserum", "Automhate", "Aweminus", "Azotix", "BAW", "BLVNKSPVCE", "Bainbridge",
    "Barely Alive", "Bemah", "BeutNoise", "Born I", "Boy Kid Cloud", "Bueg", "CRiiOZ",
    "Control Freak", "Crimson Scar", "Cromatik", "Cyclops", "D'LION", "D3vinity",
    "DEUCEZ", "DVEIGHT", "Decimate", "Definitive", "Devath", "Dirt Monkey",
    "Doctor Neiman", "Dodge", "Dodge & Fuski", "Dr.Ushuu", "Dyatic", "ECRAZE", "EH!DE",
    "EVVDE", "Eliderp", "Ephixa", "FLIX", "Faytal", "Frantik", "Ganon", "Graphyt",
    "Growlz", "HELA", "HORZEMAN", "Herculez", "INF1N1TE",
    "Ivory", "Izadi", "Jayceeoh", "Jiqui", "Killin' Void", "Kleavr x Tantrum", "Kozmoz",
    "Kryture", "LAYZ", "LUMBERJVCK", "Leroy", "Lizdek", "Lizzy Jane", "London Nebel",
    "MOB", "MUERTE", "MVRDA", "Magic Bite", "Manly", "Mark The Beast", "Mastadon",
    "Modestep", "Moley", "MurDa", "Myro", "NIRE", "NRVE", "NVADRZ",
    "Nasko", "Nato Feelz", "Nextars", "Nosphere", "Noya", "Nyptane",
    "OG Nixin", "Oolacile", "PIERCE", "PYKE", "Pain", "Perry Wayne",
    "PhaseOne", "Phiso", "Quackson", "Redline District", "Resurge",
    "Roklum", "SNAILS", "SQISHI", "SYZY", "Sadhu", "Samplifire", "Sharks",
    "Simon Said", "Simplifi", "Skrude", "Slimez", "Stabby", "Staysick", "Storyboard",
    "Sub Artillery", "SubDocta", "TRVCY", "TYPHON", "Terravita", "Tryple",
    "UBUR", "UZZI", "VAMPA", "VICEGRIP", "Versa", "Viperactive",
    "Virus Syndicate", "Welon", "XAEBOR", "YOKED", "loompaskettee",
}

NON_ALBUM_SUBFOLDERS = {
    "dubstep", "neurohop", "neurofunk", "deathstep", "slam", "thall", "cyber",
    "streetcore", "nu-metalcore", "idm", "edm", "90s", "rap", "pop", "trance",
    "house", "metalcore", "deathcore", "groovecore", "breakcore", "drum & bass",
}

needs_genre = out["Genre_new"].isin(["", "Music", "Autos & Vehicles", "People & Blogs", "Entertainment", "Misc", "Space"])

for folder_or_artist, target_g in EXPLICIT_ARTIST_GENRE.items():
    m = (top_folder == folder_or_artist) | (out["Artist_new"].str.lower() == folder_or_artist.lower())
    out.loc[m, "Genre_new"] = target_g

out.loc[needs_genre & top_folder.isin(DUBSTEP_FOLDERS), "Genre_new"] = "Dubstep"

# 4. Infer missing Albums from subfolder or default to "Singles"
for idx, r in out[out["Album_new"] == ""].iterrows():
    parts = Path(str(r["RelativePath"])).parts
    if len(parts) >= 3:
        sub = parts[1].strip()
        if sub.lower() not in NON_ALBUM_SUBFOLDERS:
            # Strip leading "<Artist> - " if present
            cleaned_sub = re.sub(r"^[^-]+-\s*", "", sub, count=1).strip() or sub
            out.at[idx, "Album_new"] = cleaned_sub
            continue
    out.at[idx, "Album_new"] = "Singles"

still_unresolved_g = out[out["Genre_new"].isin(["", "Music", "Autos & Vehicles", "People & Blogs", "Entertainment"])]
print(f"Artists updated: {(out['Artist_new'] != df['Artist'].fillna('').str.strip()).sum()}")
print(f"Genres updated: {(out['Genre_new'] != df['Genre'].fillna('').str.strip()).sum()}")
print(f"Albums filled: {(out['Album_new'] != df['Album'].fillna('').str.strip()).sum()}")
print(f"Still needing a genre rule: {len(still_unresolved_g)}")
print("\nSample inferred/filled albums:")
filled_alb = out[out["Album"].isna() | (out["Album"].astype(str).str.strip() == "")]
print(filled_alb[["Artist_new", "Genre_new", "Album_new", "RelativePath"]].head(25).to_string(index=False))