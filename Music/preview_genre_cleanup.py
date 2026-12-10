from pathlib import Path
import pandas as pd

TSV_PATH = Path(r"C:\Users\brigi\Music\μюζικ\MetadataAudit_Remaining.tsv")
df = pd.read_csv(TSV_PATH, sep="\t")

out = df.copy()
out["Artist_new"] = out["Artist"].fillna("").astype(str).str.strip()
out["Genre_new"] = out["Genre"].fillna("").astype(str).str.strip()
top_folder = out["RelativePath"].apply(lambda p: str(p).split("\\")[0])

# 1. Fill the 22 empty Artists
empty_a = out["Artist_new"] == ""
out.loc[empty_a & (top_folder == "P.O.D"), "Artist_new"] = "P.O.D."
out.loc[empty_a & (top_folder == "Code：Pandorum"), "Artist_new"] = "Code: Pandorum"

# 2. Force 90s tracks & accidental Avantgarde/compound rock tags on 90s artists -> "90s"
nineties_artists = {
    "311", "Alice In Chains", "Alien Ant Farm", "Beastie Boys", "Beck", "Blind Melon",
    "Blur", "Butthole Surfers", "CAKE", "Chumbawamba", "Citizen King",
    "Eve 6", "Everlast", "Fastball", "Fatboy Slim",
    "Garbage", "Gorillaz", "Green Day", "Harvey Danger", "Hot Action Cop", "Incubus",
    "Len", "Marcy Playground", "Moby", "New Radicals",
    "No Doubt", "OMC", "Red Hot Chili Peppers", "Republica", "Robbie Williams",
    "Sixpence None the Richer", "Soundgarden", "Soul Coughing", "Spacehog", "Sublime",
    "Sugar Ray", "Suzanne Vega", "The Cardigans", "The Mighty Mighty Bosstones",
    "The Offspring", "The Smashing Pumpkins", "The Toadies", "The Verve", "White Town",
}
out.loc[top_folder.isin(nineties_artists) & out["Genre_new"].isin(["Avantgarde", "Alternative;Indie Rock", "Alternative Rock", "AlternRock", "Grunge", "Pop/Rock, Pop/RockÔåÆRock"]), "Genre_new"] = "90s"

# 3. Direct genre normalizations
GENRE_NORMALIZE = {
    "Hip-Hop/Rap": "Rap",
    "Hip-hop/Rap": "Rap",
    "Rap/Hip Hop": "Rap",
    "Hip-Hop": "Rap",
    "Neuro": "Neurohop",
    "Modern Metal": "Nu-Metalcore",
    "IDM / Abstract / Experimental": "abstract, electronic",
    "Sound Design": "EDM",
    "Drum&Bass": "Drum & Bass",
    "Ska/Punk": "Ska Punk",
    "Electro Pop": "Electronic Pop",
    "AlternRock": "Alternative",
}
out["Genre_new"] = out["Genre_new"].replace(GENRE_NORMALIZE)

# 4. Artist/Folder overrides (applies to missing/'Music'/YouTube-category rows + explicit overrides)
EXPLICIT_ARTIST_GENRE = {
    "Infant Annihilator": "Slam",
    "Virtuality": "Groovecore",
    "From First To Last": "Screamo",
    "Feast For Crows": "Deathstep",
    "Mr. Bill": "EDM",
    "kLL sMTH": "EDM",
    "Two Fingers": "EDM",
    "Amon Tobin": "EDM",
    "I Broke My Robot": "IDM",
    "Venetian Snares": "IDM",
    "Infekkted": "IDM",
    "null.no": "Avant-Garde Metal",
    "Reflections": "Nu-Metalcore",
    "生 Conform 死": "Nu-Metalcore",
    "Throatcut": "Nu-Metalcore",
    "Traitors": "Nu-Metalcore",
    "Varials": "Nu-Metalcore",
    "VCTMS": "Nu-Metalcore",
    "Half Me": "Nu-Metalcore",
    "Resistor": "Streetcore",
    "Spliced": "Nu-Metalcore",
    "Loveletter": "Nu-Metalcore",
    "Devilhusk": "Nu-Metalcore",
    "Sugar Spine": "Nu-Metalcore",
    "Our Common Collapse": "Thall",
    "Loathe": "Djent",
    "No Oath": "Thall",
    "Killing Of A Sacred Deer": "Deathcore",
    "Rev3rent": "Deathcore",
    "Thrown": "Streetcore",
    "Ten56": "Streetcore",
    "Monomythic": "Cyber",
    "The Day We Died": "Cyber",
    "Mick Gordon": "Cyber",
    "Doom Music": "Cyber",
    "The Dark Atom": "Avant-Gard Metal",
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
    "Mersiv": "Dubstep",
    "Super Future": "Neurohop",
    "crawdad sniper": "Neurohop",
    "Bogtrotter": "Neurohop",
    "Chef Boyarbeatz": "Neurohop",
    "TenGraphs": "Deathstep",
    "Axilon": "Deathstep",
    "Drauga": "Deathstep",
    "Antima": "Deathstep",
    "STVG": "Deathstep",
    "Nimda": "Dubstep",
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

# Remaining Dubstep/Riddim folders that had Genre == 'Music' or empty
DUBSTEP_FOLDERS = {
    "12th Planet", "AIMER", "Ad Astra", "Adair", "Amerzone", "Answerd",
    "Antiserum", "Automhate", "Aweminus", "Azotix", "BAW", "BLVNKSPVCE", "Bainbridge",
    "Barely Alive", "Bemah", "BeutNoise", "Born I", "Boy Kid Cloud", "Bueg", "CRiiOZ",
    "Control Freak", "Crimson Scar", "Cromatik", "Cyclops", "D'LION", "D3vinity",
    "DEUCEZ", "DVEIGHT", "Decimate", "Definitive", "Devath", "Dirt Monkey", "Disinety",
    "Doctor Neiman", "Dodge", "Dodge & Fuski", "Dr.Ushuu", "Dyatic", "ECRAZE", "EH!DE",
    "EVVDE", "Eliderp", "Ephixa", "FLIX", "Faytal", "Frantik", "Ganon", "Graphyt",
    "Growlz", "HELA", "HORZEMAN", "Herculez", "Hi I'm Ghost", "INF1N1TE",
    "Ivory", "Izadi", "Jayceeoh", "Jiqui", "Killin' Void", "Kleavr x Tantrum", "Kozmoz",
    "Kryture", "LAYZ", "LUMBERJVCK", "Leroy", "Lizdek", "Lizzy Jane", "London Nebel",
    "MOB", "MUERTE", "MVRDA", "Magic Bite", "Manly", "Mark The Beast", "Mastadon",
    "Modestep", "Moley", "MurDa", "Myro", "NIRE", "NRVE", "NVADRZ",
    "Nasko", "Nato Feelz", "Nextars", "Nosphere", "Noya", "Nyptane",
    "OG Nixin", "Oddly Godly", "Oolacile", "PIERCE", "PYKE", "Pain", "Perry Wayne",
    "PhaseOne", "Phiso", "Quackson", "Redline District", "Resurge",
    "Roklum", "SNAILS", "SQISHI", "SYZY", "Sadhu", "Samplifire", "Sharks",
    "Simon Said", "Simplifi", "Skrude", "Slimez", "Stabby", "Staysick", "Storyboard",
    "Sub Artillery", "SubDocta", "TRVCY", "TYPHON", "Terravita", "Tryple",
    "UBUR", "UZZI", "VAMPA", "VICEGRIP", "Versa", "Viperactive",
    "Virus Syndicate", "Welon", "XAEBOR", "YOKED", "loompaskettee",
}

unresolved_mask = out["Genre_new"].isin(["", "Music", "Autos & Vehicles", "People & Blogs", "Entertainment", "Misc", "Cult", "Space"])

for folder_or_artist, target_g in EXPLICIT_ARTIST_GENRE.items():
    m = (top_folder == folder_or_artist) | (out["Artist_new"].str.lower() == folder_or_artist.lower())
    out.loc[m, "Genre_new"] = target_g

out.loc[unresolved_mask & top_folder.isin(DUBSTEP_FOLDERS), "Genre_new"] = "Dubstep"

still_left = out[out["Genre_new"].isin(["", "Music", "Autos & Vehicles", "People & Blogs", "Entertainment", "Misc", "Cult", "Space"])]
print(f"Artists updated: {(out['Artist_new'] != df['Artist'].fillna('').str.strip()).sum()}")
print(f"Genres updated: {(out['Genre_new'] != df['Genre'].fillna('').str.strip()).sum()}")
print(f"Remaining unresolved rows: {len(still_left)}")
print(still_left[["Artist_new", "Genre_new", "RelativePath"]].to_string(index=False))