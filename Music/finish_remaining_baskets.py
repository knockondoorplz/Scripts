from pathlib import Path
import re
import shutil
import pandas as pd
from mutagen import File as MutagenFile
from mutagen.easyid3 import EasyID3
from mutagen.id3 import ID3NoHeaderError

LIBRARY_ROOT = Path(r"C:\Users\brigi\Music\μюζικ")
DUMP_TSV = Path(r"C:\Users\brigi\Music\μюζικ\Remaining_Baskets_Dump.tsv")
TARGET_BASKETS = {"Dubstep", "IDM", "Modern Metal", "Neuro", "Pop", "Rap", "90s"}
INVALID_CHARS = re.compile(r'[<>:"/\\|?*]')

# Set True first to preview, then False to write tags and move files
DRY_RUN = False

# Keyed by RelativePath -> (PrimaryArtist, FullArtistTag, CleanTitle, Album, GenreOverrideOrNone)
TRACK_FIXES: dict[str, tuple[str, str, str, str, str | None]] = {
    # --- Dubstep (missing/noisy albums & uploaders) ---
    r"Dubstep\666 (Original Mix) (mp3cut.net).mp3": ("Moth", "Moth", "666 (Original Mix)", "Legion", None),
    r"Dubstep\Arsonist (ft. PhaseOne & Virus Syndicate).mp3": ("Barely Alive", "Barely Alive, PhaseOne, Virus Syndicate", "Arsonist (ft. PhaseOne & Virus Syndicate)", "We Are Barely Alive", None),
    r"Dubstep\CRIMSON VERDICT.mp3": ("Prosecute", "Prosecute", "CRIMSON VERDICT", "CRIMSON VERDICT", None),
    r"Dubstep\Evilwave & Antima - Crud (feat. Zerarri).mp3": ("Evilwave", "Evilwave, Antima, Zerarri", "Crud (feat. Zerarri)", "Crud", None),
    r"Dubstep\Hi I'm Ghost - Death Games.mp3": ("Hi I'm Ghost", "Hi I'm Ghost", "Death Games", "Death Games", None),
    r"Dubstep\Motion Shifter.mp3": ("Broken Note", "Broken Note", "Motion Shifter", "Exit the Void", None),
    r"Dubstep\MUST_DIE_x_Akeos_x_Skream_-_LOL_OK.mp3": ("MUST DIE!", "MUST DIE!, Akeos, Skream", "LOL OK", "LOL OK", None),
    r"Dubstep\NIMDA - Baddest.mp3": ("NIMDA", "NIMDA", "Baddest", "Baddest", None),
    r"Dubstep\NVADRZ_-_Yugo_Connection_DOWNLOAD.mp3": ("NVADRZ", "NVADRZ", "Yugo Connection", "Yugo Connection", None),
    r"Dubstep\PhaseOne - Reign Of Malice (ft. Qoiet).mp3": ("PhaseOne", "PhaseOne, Qoiet", "Reign Of Malice (ft. Qoiet)", "Transcendency", None),
    r"Dubstep\Poseidon - Minotaur.mp3": ("Poseidon", "Poseidon", "Minotaur", "Minotaur", None),
    r"Dubstep\Prosecute & Automhate - BREAK IT DOWN.mp3": ("Prosecute", "Prosecute, Automhate", "BREAK IT DOWN", "BREAK IT DOWN", None),
    r"Dubstep\SKXLVTOR - I LONG FOR REST.mp3": ("SKXLVTOR", "SKXLVTOR", "I LONG FOR REST", "I LONG FOR REST", None),
    r"Dubstep\Soltan - Beirut.mp3": ("Soltan", "Soltan", "Beirut", "Beirut", None),
    r"Dubstep\Space_Laces_-_Dominate.mp3": ("Space Laces", "Space Laces", "Dominate", "Dominate", None),
    r"Dubstep\Space_Laces_-_Run_DLL.mp3": ("Space Laces", "Space Laces", "Run DLL", "Vaultage 003", None),
    r"Dubstep\Sullivan_King_Kayzo_-_SWEAT_Monstercat_Release.mp3": ("Sullivan King", "Sullivan King, Kayzo", "SWEAT!", "SWEAT!", None),
    r"Dubstep\Sullivan_King_Vastive_-_Slaughter_Monstercat_Release.mp3": ("Sullivan King", "Sullivan King, Vastive", "Slaughter", "Thrones of Blood", None),
    r"Dubstep\TenGraphs - Death Choke.mp3": ("TenGraphs", "TenGraphs", "Death Choke", "Death Choke", None),
    r"Dubstep\UNDERGROUND SHIT (ft. NVADRZ).mp3": ("Crankdat", "Crankdat, NVADRZ", "Underground Shit (ft. NVADRZ)", "Gearworld Vol. 1", None),
    r"Dubstep\Versa_-_Press_Play_To_Die_Instantly_-_OFFICIAL_AUDIO.mp3": ("Versa", "Versa", "Press Play To Die Instantly", "Press Play To Die Instantly", None),
    r"Dubstep\We Don't Play.mp3": ("Disciple", "Disciple", "We Don't Play", "Disciple Alliance Vol. 5", None),
    r"Dubstep\White Eyes - Bloodbearer.mp3": ("White Eyes", "White Eyes", "Bloodbearer", "Bloodbearer", None),
    r"Dubstep\zYnthetic - Engage Annihilation.mp3": ("zYnthetic", "zYnthetic", "Engage Annihilation", "Killing Floor 2 Soundtrack", None),

    # --- Modern Metal (missing albums & uploader tags) ---
    r"Modern Metal\Broken Note - Cold Sweat.mp3": ("Broken Note", "Broken Note", "Cold Sweat", "Terminal Static", None),
    r"Modern Metal\Broken Note mask of gas.mp3": ("Broken Note", "Broken Note", "Mask of Gas", "Terminal Static", None),
    r"Modern Metal\In Your Grave - Gates of Torment (Official Music Video).mp3": ("In Your Grave", "In Your Grave", "Gates of Torment", "Gates of Torment", None),
    r"Modern Metal\Insolaze, Heavy Hitter - Dark Souls ft. Austin Hayes.mp3": ("Insolaze", "Insolaze, Heavy Hitter, Austin Hayes", "Dark Souls (ft. Austin Hayes)", "Dark Souls", None),
    r"Modern Metal\Saltwound - Pound of Flesh (feat. Mugshot) (OFFICIAL MUSIC VIDEO).mp3": ("Saltwound", "Saltwound, Mugshot", "Pound of Flesh (feat. Mugshot)", "The Temptation of Pain", None),

    # --- Pop (missing & truncated albums) ---
    r"Pop\5 Seconds of Summer Youngblood Official Video.mp3": ("5 Seconds of Summer", "5 Seconds of Summer", "Youngblood", "Youngblood", None),
    r"Pop\Adam Lambert - Ghost Town.mp3": ("Adam Lambert", "Adam Lambert", "Ghost Town", "The Original High", None),
    r"Pop\Alessia_Cara_-_Here.mp3": ("Alessia Cara", "Alessia Cara", "Here", "Know-It-All", None),
    r"Pop\Ariana_Grande_-_Break_Free_feat._Zedd_Audio.mp3": ("Ariana Grande", "Ariana Grande, Zedd", "Break Free (ft. Zedd)", "My Everything", None),
    r"Pop\Ariana_Grande_-_no_tears_left_to_cry_Official_Video.mp3": ("Ariana Grande", "Ariana Grande", "no tears left to cry", "Sweetener", None),
    r"Pop\Ariana_Grande_-_positions_official_video.mp3": ("Ariana Grande", "Ariana Grande", "positions", "Positions", None),
    r"Pop\BENEE - Supalonely (ft. Gus Dapperton).mp3": ("BENEE", "BENEE, Gus Dapperton", "Supalonely (ft. Gus Dapperton)", "Hey u x", None),
    r"Pop\Calvin Harris - Blame (ft. John Newman).mp3": ("Calvin Harris", "Calvin Harris, John Newman", "Blame (ft. John Newman)", "Motion", None),
    r"Pop\Calvin Harris - Feel So Close.mp3": ("Calvin Harris", "Calvin Harris", "Feel So Close", "18 Months", None),
    r"Pop\Calvin Harris - How Deel Is Your Love (ft. Disciples).mp3": ("Calvin Harris", "Calvin Harris, Disciples", "How Deep Is Your Love (ft. Disciples)", "How Deep Is Your Love", None),
    r"Pop\Calvin Harris - Summer.mp3": ("Calvin Harris", "Calvin Harris", "Summer", "Motion", None),
    r"Pop\Calvin Harris - Sweet Nothing (ft. Florence Welch.mp3": ("Calvin Harris", "Calvin Harris, Florence Welch", "Sweet Nothing (ft. Florence Welch)", "18 Months", None),
    r"Pop\Calvin_Harris_-_Outside_Official_Video_ft._Ellie_Goulding.mp3": ("Calvin Harris", "Calvin Harris, Ellie Goulding", "Outside (ft. Ellie Goulding)", "Motion", None),
    r"Pop\Capital Cities - Safe and Sound.mp3": ("Capital Cities", "Capital Cities", "Safe and Sound", "In a Tidal Wave of Mystery", None),
    r"Pop\Cardi_B_Bad_Bunny_J_Balvin_-_I_Like_It_Lyrics.mp3": ("Cardi B", "Cardi B, Bad Bunny, J Balvin", "I Like It (ft. Bad Bunny & J Balvin)", "Invasion of Privacy", None),
    r"Pop\Chains_-_Nick_Jonas_Lyrics_Video.mp3": ("Nick Jonas", "Nick Jonas", "Chains", "Nick Jonas", None),
    r"Pop\Clean Bandit - Rather Be (ft. Jess Glynne).mp3": ("Clean Bandit", "Clean Bandit, Jess Glynne", "Rather Be (ft. Jess Glynne)", "New Eyes", None),
    r"Pop\Daft Punk - Get Lucky.mp3": ("Daft Punk", "Daft Punk, Pharrell Williams, Nile Rodgers", "Get Lucky (ft. Pharrell Williams, Nile Rodgers)", "Random Access Memories", None),
    r"Pop\Demi_Lovato_-_Cool_for_the_Summer_Official_Video.mp3": ("Demi Lovato", "Demi Lovato", "Cool for the Summer", "Confident", None),
    r"Pop\Disclosure - Latch (ft. Sam Smith).mp3": ("Disclosure", "Disclosure, Sam Smith", "Latch (ft. Sam Smith)", "Settle", None),
    r"Pop\Doja Cat - Get Into It Yuh.mp3": ("Doja Cat", "Doja Cat", "Get Into It (Yuh)", "Planet Her", None),
    r"Pop\Doja_Cat_-_Need_To_Know_Clean_-_Lyrics.mp3": ("Doja Cat", "Doja Cat", "Need To Know", "Planet Her", None),
    r"Pop\Doja_Cat_-_Say_So_Official_Video.mp3": ("Doja Cat", "Doja Cat", "Say So", "Hot Pink", None),
    r"Pop\Dua_Lipa_-_Don_t_Start_Now_Official_Music_Video.mp3": ("Dua Lipa", "Dua Lipa", "Don't Start Now", "Future Nostalgia", None),
    r"Pop\Dua_Lipa_-_Levitating_Featuring_DaBaby_Official_Music_Video.mp3": ("Dua Lipa", "Dua Lipa, DaBaby", "Levitating (ft. DaBaby)", "Future Nostalgia", None),
    r"Pop\Ellie Goulding - Lights.mp3": ("Ellie Goulding", "Ellie Goulding", "Lights", "Lights", None),
    r"Pop\Fifth_Harmony_-_Work_from_Home_Official_Video_ft._Ty_Dolla_ign.mp3": ("Fifth Harmony", "Fifth Harmony, Ty Dolla $ign", "Work from Home (ft. Ty Dolla $ign)", "7/27", None),
    r"Pop\G-Eazy & Bebe Rexha - Me, Myself and I.mp3": ("G-Eazy", "G-Eazy, Bebe Rexha", "Me, Myself & I (ft. Bebe Rexha)", "When It's Dark Out", None),
    r"Pop\John Newman - Love Me Again.mp3": ("John Newman", "John Newman", "Love Me Again", "Tribute", None),
    r"Pop\Justin_Bieber_-_What_Do_You_Mean.mp3": ("Justin Bieber", "Justin Bieber", "What Do You Mean?", "Purpose", None),
    r"Pop\LMFAO_-_Party_Rock_Anthem_ft._Lauren_Bennett_GoonRock.mp3": ("LMFAO", "LMFAO, Lauren Bennett, GoonRock", "Party Rock Anthem (ft. Lauren Bennett, GoonRock)", "Sorry for Party Rocking", None),
    r"Pop\Major Lazer & DJ Snake - Lean On (ft. MØ).mp3": ("Major Lazer", "Major Lazer, DJ Snake, MØ", "Lean On (ft. MØ, DJ Snake)", "Peace Is the Mission", None),
    r"Pop\Marshmello_ft._Bastille_-_Happier_Official_Music_Video.mp3": ("Marshmello", "Marshmello, Bastille", "Happier (ft. Bastille)", "Happier", None),
    r"Pop\Milky Chance - Stolen Dance.mp3": ("Milky Chance", "Milky Chance", "Stolen Dance", "Sadnecessary", None),
    r"Pop\Mr. Probz - Waves (Robin Schulz Remix).mp3": ("Mr. Probz", "Mr. Probz", "Waves (Robin Schulz Remix)", "Waves", None),
    r"Pop\Nick_Jonas_-_Jealous_Audio.mp3": ("Nick Jonas", "Nick Jonas", "Jealous", "Nick Jonas", None),
    r"Pop\Nick_Jonas_-_Levels.mp3": ("Nick Jonas", "Nick Jonas", "Levels", "Nick Jonas X2", None),
    r"Pop\Nicki_Minaj_-_Super_Bass_Official_Video.mp3": ("Nicki Minaj", "Nicki Minaj", "Super Bass", "Pink Friday", None),
    r"Pop\Ritt Momney - Put Your Records On.mp3": ("Ritt Momney", "Ritt Momney", "Put Your Records On", "Put Your Records On", None),
    r"Pop\Sabrina Carpenter Espresso.mp3": ("Sabrina Carpenter", "Sabrina Carpenter", "Espresso", "Short n' Sweet", None),
    r"Pop\The Chainsmokers - Roses (ft. ROZES).mp3": ("The Chainsmokers", "The Chainsmokers, ROZES", "Roses (ft. ROZES)", "Bouquet", None),
    r"Pop\The_Chainsmokers_-_Closer_Lyric_ft._Halsey.mp3": ("The Chainsmokers", "The Chainsmokers, Halsey", "Closer (ft. Halsey)", "Collage", None),
    r"Pop\Tove_Lo_-_Habits_Stay_High.mp3": ("Tove Lo", "Tove Lo", "Habits (Stay High)", "Queen of the Clouds", None),
    r"Pop\Tove_Lo_-_Talking_Body_Lyric_Video.mp3": ("Tove Lo", "Tove Lo", "Talking Body", "Queen of the Clouds", None),
    r"Pop\You_Know_You_Like_It_-_DJ_Snake_AlunaGeorge_Lyrics.mp3": ("DJ Snake", "DJ Snake, AlunaGeorge", "You Know You Like It (ft. AlunaGeorge)", "You Know You Like It", None),

    # --- Rap (missing & truncated albums) ---
    r"Rap\Blackstreet No Diggity Official Music Video ft. Dr.Dre Queen Pen.mp3": ("Blackstreet", "Blackstreet, Dr. Dre, Queen Pen", "No Diggity (ft. Dr. Dre, Queen Pen)", "Another Level", None),
    r"Rap\BUSTA_RHYMES-BREAK_YA_NECK_CLEAN.mp3": ("Busta Rhymes", "Busta Rhymes", "Break Ya Neck (Clean)", "Genesis", None),
    r"Rap\Busta_Rhymes_-_Put_Your_Hands_Where_My_Eyes_Could_See_Clean.mp3": ("Busta Rhymes", "Busta Rhymes", "Put Your Hands Where My Eyes Could See (Clean)", "When Disaster Strikes...", None),
    r"Rap\Coolio_-_Gangster_s_Paradise_Super_Clean.mp3": ("Coolio", "Coolio, L.V.", "Gangsta's Paradise (Super Clean)", "Gangsta's Paradise", None),
    r"Rap\Fat Joe - What's Luv_ (Clean Version) (feat. Ashanti & Ja Rule) 4.mp3": ("Fat Joe", "Fat Joe, Ashanti, Ja Rule", "What's Luv? (Clean Version)", "Jealous Ones Still Envy (J.O.S.E.)", None),
    r"Rap\Jennifer_Lopez_-_Play_Official_HD_Video.mp3": ("Jennifer Lopez", "Jennifer Lopez", "Play", "J.Lo", None),
    r"Rap\Mary J. Blige - Family Affair (Official Music Video) 4.mp3": ("Mary J. Blige", "Mary J. Blige", "Family Affair", "No More Drama", None),
    r"Rap\Missy_Elliott_-_Get_Ur_Freak_On_Lyrics.mp3": ("Missy Elliott", "Missy Elliott", "Get Ur Freak On", "Miss E... So Addictive", None),
    r"Rap\Missy_Elliott_-_Gossip_Folks_Lyrics.mp3": ("Missy Elliott", "Missy Elliott, Ludacris", "Gossip Folks", "Under Construction", None),
    r"Rap\Mystikal - Danger (Been So Long) ft. Nivea 4.mp3": ("Mystikal", "Mystikal, Nivea", "Danger (Been So Long) (ft. Nivea)", "Let's Get Ready", None),
    r"Rap\Nelly_-_Country_Grammar_Hot_S_t_Clean_Version.mp3": ("Nelly", "Nelly", "Country Grammar (Hot S**t)", "Country Grammar", None),
    r"Rap\Nelly_-_Ride_Wit_Me_Clean_ft._City_Spud.mp3": ("Nelly", "Nelly, City Spud", "Ride Wit Me (Clean) (ft. City Spud)", "Country Grammar", None),
    r"Rap\Shaggy - It Wasn't Me.mp3": ("Shaggy", "Shaggy, Rikrok", "It Wasn't Me", "Hot Shot", None),

    # --- 90s (missing albums & channel-name artists) ---
    r"90s\Brain_Stew_BEST_CLEAN_EDIT.mp3": ("Green Day", "Green Day", "Brain Stew (Clean)", "Insomniac", None),
    r"90s\Butterfly.mp3": ("Crazy Town", "Crazy Town", "Butterfly", "The Gift of Game", None),
    r"90s\CAKE_-_Never_There.mp3": ("CAKE", "CAKE", "Never There", "Prolonging the Magic", None),
    r"90s\Chumbawamba_-_Tubthumping.mp3": ("Chumbawamba", "Chumbawamba", "Tubthumping", "Tubthumper", None),
    r"90s\Eve_6_-_Inside_Out.mp3": ("Eve 6", "Eve 6", "Inside Out", "Eve 6", None),
    r"90s\Flagpole_Sitta.mp3": ("Harvey Danger", "Harvey Danger", "Flagpole Sitta", "Where Have All the Merrymakers Gone?", None),
    r"90s\Garbage_-_Only_Happy_When_It_Rains.mp3": ("Garbage", "Garbage", "Only Happy When It Rains", "Garbage", None),
    r"90s\Garbage_-_Stupid_Girl.mp3": ("Garbage", "Garbage", "Stupid Girl", "Garbage", None),
    r"90s\Gorillaz_-_Feel_Good_Inc_HD.mp3": ("Gorillaz", "Gorillaz, De La Soul", "Feel Good Inc", "Demon Days", None),
    r"90s\Hot_Action_Cop_-_Fever_for_the_Flava_ORIGINAL.mp3": ("Hot Action Cop", "Hot Action Cop", "Fever for the Flava", "Hot Action Cop", None),
    r"90s\Jennifer_Lopez_-_Love_Don_t_Cost_a_Thing_Official_HD_Video.mp3": ("Jennifer Lopez", "Jennifer Lopez", "Love Don't Cost a Thing", "J.Lo", None),
    r"90s\Kiss_Me_-_There_She_Goes_Version_Official.mp3": ("Sixpence None the Richer", "Sixpence None the Richer", "Kiss Me", "Sixpence None the Richer", None),
    r"90s\Len_-_Steal_My_Sunshine.mp3": ("Len", "Len", "Steal My Sunshine", "You Can't Stop the Bum Rush", None),
    r"90s\New_Radicals_-_You_Get_What_You_Give_Official_Music_Video.mp3": ("New Radicals", "New Radicals", "You Get What You Give", "Maybe You've Been Brainwashed Too", None),
    r"90s\Nirvana_-_Smells_Like_Teen_Spirit_Official_Music_Video.mp3": ("Nirvana", "Nirvana", "Smells Like Teen Spirit", "Nevermind", None),
    r"90s\No_Doubt_-_Just_A_Girl.mp3": ("No Doubt", "No Doubt", "Just A Girl", "Tragic Kingdom", None),
    r"90s\No_Doubt_-_Spiderwebs_Official_Music_Video.mp3": ("No Doubt", "No Doubt", "Spiderwebs", "Tragic Kingdom", None),
    r"90s\No_Doubt_-_Sunday_Morning (1).mp3": ("No Doubt", "No Doubt", "Sunday Morning", "Tragic Kingdom", None),
    r"90s\OMC_-_How_Bizarre_Official_Music_Video.mp3": ("OMC", "OMC", "How Bizarre", "How Bizarre", None),
    r"90s\Porcelain.mp3": ("Moby", "Moby", "Porcelain", "Play", None),
    r"90s\Praise_You.mp3": ("Fatboy Slim", "Fatboy Slim", "Praise You", "You've Come a Long Way, Baby", None),
    r"90s\Republica_-_Ready_to_Go_Official_Video.mp3": ("Republica", "Republica", "Ready to Go", "Republica", None),
    r"90s\Spacehog_-_In_the_Meantime_Official_Music_Video.mp3": ("Spacehog", "Spacehog", "In the Meantime", "Resident Alien", None),
    r"90s\Suzanne_Vega_DNA_-_Tom_s_Diner.mp3": ("Suzanne Vega", "Suzanne Vega, DNA", "Tom's Diner", "Solitude Standing", None),
    r"90s\The_Smashing_Pumpkins_-_1979_Official_Music_Video.mp3": ("The Smashing Pumpkins", "The Smashing Pumpkins", "1979", "Mellon Collie and the Infinite Sadness", None),
}

ARTIST_NORMALIZE = {
    "Chainsmokers": "The Chainsmokers",
    "Smashing Pumpkins": "The Smashing Pumpkins",
    "Stazma the Junglechrist": "Stazma The Junglechrist",
    "Mary J Blige": "Mary J. Blige",
}


def safe_seg(val: str) -> str:
    s = val.replace(":", " -")
    s = INVALID_CHARS.sub("", s)
    return re.sub(r"\s+", " ", s).strip(" .") or "Singles"


def primary_from_artist(artist_val: str) -> str:
    first = re.split(
        r"\s*(?:,|&|\bft\.?\b|\bfeat\.?\b)\s*",
        artist_val.strip(),
        maxsplit=1,
        flags=re.IGNORECASE,
    )[0].strip()
    return ARTIST_NORMALIZE.get(first, first)


def write_tags(path: Path, primary: str, full_artist: str, title: str, album: str, genre: str) -> None:
    if path.suffix.lower() == ".mp3":
        try:
            tags = EasyID3(path)
        except ID3NoHeaderError:
            tags = EasyID3()
    else:
        tags = MutagenFile(path, easy=True)
        if tags is None:
            return
    tags["artist"] = [full_artist]
    tags["albumartist"] = [primary]
    tags["title"] = [title]
    tags["album"] = [album]
    tags["genre"] = [genre]
    tags.save(path)


def main() -> None:
    if not DUMP_TSV.exists():
        raise FileNotFoundError(f"Dump TSV not found at: {DUMP_TSV}")

    df = pd.read_csv(DUMP_TSV, sep="\t")
    missing_audit: list[str] = []

    for _, row in df.iterrows():
        basket = str(row["Basket"]).strip()
        if basket not in TARGET_BASKETS:
            continue

        rel_path = str(row["RelativePath"]).strip()
        src = LIBRARY_ROOT / rel_path
        if not src.exists():
            print(f"[MISSING ON DISK] {src}")
            continue

        if rel_path in TRACK_FIXES:
            primary, full_artist, clean_title, album, genre_override = TRACK_FIXES[rel_path]
            genre = genre_override or basket
        else:
            raw_artist = "" if pd.isna(row["Artist"]) else str(row["Artist"]).strip()
            raw_title = "" if pd.isna(row["Title"]) else str(row["Title"]).strip()
            raw_album = "" if pd.isna(row["Album"]) else str(row["Album"]).strip()

            if not raw_album or not raw_artist or not raw_title:
                missing_audit.append(f"{rel_path} (artist={raw_artist!r}, title={raw_title!r}, album={raw_album!r})")

            primary = primary_from_artist(raw_artist) if raw_artist else "Unknown"
            full_artist = ARTIST_NORMALIZE.get(raw_artist, raw_artist) if raw_artist else primary
            clean_title = raw_title or src.stem
            album = raw_album or "Singles"
            genre = basket

        dst_dir = LIBRARY_ROOT / safe_seg(primary) / safe_seg(album)
        dst_file = dst_dir / src.name

        print(f"{'[DRY]' if DRY_RUN else '[MOVE]'} [{genre}] {primary} -> {album}\\{src.name}")
        if not DRY_RUN:
            if not dst_dir.exists():
                dst_dir.mkdir(parents=True, exist_ok=True)
            if dst_file.exists():
                print(f"  [SKIP EXISTS] {dst_file}")
                continue
            write_tags(src, primary, full_artist, clean_title, album, genre)
            shutil.move(str(src), str(dst_file))

    print(f"\nRemaining unmapped missing-field rows: {len(missing_audit)}")
    for item in missing_audit:
        print("  AUDIT:", item)

    if not DRY_RUN:
        for b in TARGET_BASKETS:
            bdir = LIBRARY_ROOT / b
            if bdir.exists():
                for sub in sorted(bdir.rglob("*"), reverse=True):
                    if sub.is_dir() and not any(sub.iterdir()):
                        sub.rmdir()
                if not any(bdir.iterdir()):
                    bdir.rmdir()


if __name__ == "__main__":
    main()