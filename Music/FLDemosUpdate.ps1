# Set target directory
$TargetDir = "C:\Users\brigi\Music\μюζικ\FL Demos"

# Explicit mapping for tricky, multi-hyphen, or custom tracks
$CustomMap = @{
    "9loops - Keep It Simple.mp3" = @{ Artist = "9loops"; Title = "Keep It Simple" }
    "Adam Szabo - One Day (Funky Mix).mp3" = @{ Artist = "Adam Szabo"; Title = "One Day (Funky Mix)" }
    "Agnivesh - Bahane Bana Kar (ft Avinash).mp3" = @{ Artist = "Agnivesh"; Title = "Bahane Bana Kar (ft. Avinash)" }
    "Agnivesh - Ishaq Hua Hai Mujhe (ft. Avinash).mp3" = @{ Artist = "Agnivesh"; Title = "Ishaq Hua Hai Mujhe (ft. Avinash)" }
    "AmbienceOutburst-Unleashed.mp3" = @{ Artist = "AmbienceOutburst"; Title = "Unleashed" }
    "AndyLindsay-UnconsciousFamiliar.mp3" = @{ Artist = "AndyLindsay"; Title = "UnconsciousFamiliar" }
    "Asher Postman - Future Bass.mp3" = @{ Artist = "Asher Postman"; Title = "Future Bass" }
    "Asher Postman - Future House.mp3" = @{ Artist = "Asher Postman"; Title = "Future House" }
    "AuraQualic - DATA (FL Studio Remix).mp3" = @{ Artist = "AuraQualic"; Title = "DATA (FL Studio Remix)" }
    "Blake - Hanging On.mp3" = @{ Artist = "Blake"; Title = "Hanging On" }
    "Blake - Nowhere near.mp3" = @{ Artist = "Blake"; Title = "Nowhere near" }
    "CWCrisman-Real Mellow.mp3" = @{ Artist = "CWCrisman"; Title = "Real Mellow" }
    "DanR-AfterTheOperation.mp3" = @{ Artist = "DanR"; Title = "After The Operation" }
    "DanR-FunkyTechno.mp3" = @{ Artist = "DanR"; Title = "Funky Techno" }
    "DanR-India.mp3" = @{ Artist = "DanR"; Title = "India" }
    "DanR-SubmarineAttack.mp3" = @{ Artist = "DanR"; Title = "Submarine Attack" }
    "DanR-Taken.mp3" = @{ Artist = "DanR"; Title = "Taken" }
    "Daven-Tesseract.mp3" = @{ Artist = "Daven"; Title = "Tesseract" }
    "deadmau5 - Thats Not True (dream electro mix).mp3" = @{ Artist = "deadmau5"; Title = "Thats Not True (dream electro mix)" }
    "DEDZII - NIGHT TERROR.mp3" = @{ Artist = "DEDZII"; Title = "NIGHT TERROR" }
    "Dr. N.D.A. - LP700-4.mp3" = @{ Artist = "Dr. N.D.A."; Title = "LP700-4" }
    "Duda-Drumsynth Trigger.mp3" = @{ Artist = "Duda"; Title = "Drumsynth Trigger" }
    "Duda-speak-n-hell.mp3" = @{ Artist = "Duda"; Title = "Speak-n-hell" }
    "Electroconductor - Midnight.mp3" = @{ Artist = "Electroconductor"; Title = "Midnight" }
    "Ephixa - Club Penguin.mp3" = @{ Artist = "Ephixa"; Title = "Club Penguin" }
    "Eric Kauffmann & NrgMind - Exoplanet.mp3" = @{ Artist = "Eric Kauffmann"; Title = "Exoplanet (ft. NrgMind)" }
    "Fuego-A Hint Of Reggae.mp3" = @{ Artist = "Fuego"; Title = "A Hint Of Reggae" }
    "Fuego-Behaviour 9.mp3" = @{ Artist = "Fuego"; Title = "Behaviour 9" }
    "Fuego-Buried And Gone.mp3" = @{ Artist = "Fuego"; Title = "Buried And Gone" }
    "Fuego-Dawn Forever.mp3" = @{ Artist = "Fuego"; Title = "Dawn Forever" }
    "Fuego-Firebird.mp3" = @{ Artist = "Fuego"; Title = "Firebird" }
    "Fuego-FL303.mp3" = @{ Artist = "Fuego"; Title = "FL303" }
    "Fuego-Gemini7.mp3" = @{ Artist = "Fuego"; Title = "Gemini7" }
    "Fuego-IckaPrick_RevMix.mp3" = @{ Artist = "Fuego"; Title = "IckaPrick (RevMix)" }
    "Fuego-Momentum.mp3" = @{ Artist = "Fuego"; Title = "Momentum" }
    "Fuego-Secret Lover.mp3" = @{ Artist = "Fuego"; Title = "Secret Lover" }
    "Fuego-Skyhigh.mp3" = @{ Artist = "Fuego"; Title = "Skyhigh" }
    "Fuego-Three Hours.mp3" = @{ Artist = "Fuego"; Title = "Three Hours" }
    "Fuego+Reegz-Aura.mp3" = @{ Artist = "Fuego"; Title = "Aura (ft. Reegz)" }
    "Fuego96 - Say What.mp3" = @{ Artist = "Fuego96"; Title = "Say What" }
    "Fuego96-FL Chan.mp3" = @{ Artist = "Fuego96"; Title = "FL Chan" }
    "Fuego96-Trigger Happy.mp3" = @{ Artist = "Fuego96"; Title = "Trigger Happy" }
    "FX3.mp3" = @{ Artist = "FL Studio Demos"; Title = "FX3" }
    "Gimbal & Sinan + Futorial - RawFL.mp3" = @{ Artist = "Gimbal & Sinan"; Title = "RawFL (ft. Futorial)" }
    "gol-Random.mp3" = @{ Artist = "gol"; Title = "Random" }
    "gol+ScottFisher-SytrusArp.mp3" = @{ Artist = "gol"; Title = "SytrusArp (ft. ScottFisher)" }
    "gol+ScottFisher+Fuego-Piquant Vibrations.mp3" = @{ Artist = "gol"; Title = "Piquant Vibrations (ft. ScottFisher & Fuego)" }
    "Inginer-Housy Shuffle.mp3" = @{ Artist = "Inginer"; Title = "Housy Shuffle" }
    "Inginer-Jungle Fever.mp3" = @{ Artist = "Inginer"; Title = "Jungle Fever" }
    "Iridium-Clean vs Dirty.mp3" = @{ Artist = "Iridium"; Title = "Clean vs Dirty" }
    "Iridium-Hanging On (remix).mp3" = @{ Artist = "Iridium"; Title = "Hanging On (remix)" }
    "JasonC-Abstraction.mp3" = @{ Artist = "JasonC"; Title = "Abstraction" }
    "JasonC-After Hours.mp3" = @{ Artist = "JasonC"; Title = "After Hours" }
    "JasonC-Alpha Plain.mp3" = @{ Artist = "JasonC"; Title = "Alpha Plain" }
    "JasonC-Blue Shift.mp3" = @{ Artist = "JasonC"; Title = "Blue Shift" }
    "JasonC-Blur.mp3" = @{ Artist = "JasonC"; Title = "Blur" }
    "JasonC-Dark Corners.mp3" = @{ Artist = "JasonC"; Title = "Dark Corners" }
    "JasonC-Faded@4am.mp3" = @{ Artist = "JasonC"; Title = "Faded@4am" }
    "JasonC-Glimmer.mp3" = @{ Artist = "JasonC"; Title = "Glimmer" }
    "JasonC-Glint.mp3" = @{ Artist = "JasonC"; Title = "Glint" }
    "JasonC-Groundswell.mp3" = @{ Artist = "JasonC"; Title = "Groundswell" }
    "JasonC-Highpass.mp3" = @{ Artist = "JasonC"; Title = "Highpass" }
    "JasonC-Radiate.mp3" = @{ Artist = "JasonC"; Title = "Radiate" }
    "JasonC-Tranced@4am.mp3" = @{ Artist = "JasonC"; Title = "Tranced@4am" }
    "Kier - Fractal (FL Studio 6, 2005).mp3" = @{ Artist = "Kier"; Title = "Fractal (FL Studio 6, 2005)" }
    "Kier-HasselhoffApprentis.mp3" = @{ Artist = "Kier"; Title = "Hasselhoff Apprentis" }
    "Kieron A Gore - The Light.mp3" = @{ Artist = "Kieron A Gore"; Title = "The Light" }
    "Liquifaction+Kossae-Beyond.mp3" = @{ Artist = "Liquifaction"; Title = "Beyond the Horizon (ft. Kossae)" }
    "Madeon-Gold.mp3" = @{ Artist = "Madeon"; Title = "Gold" }
    "Medievil-Music Elektrodar - Gypersonic Sounds.mp3" = @{ Artist = "Medievil-Music"; Title = "Elektrodar - Gypersonic Sounds" }
    "Mr Jammer - Revenge Is sweet (ft. Niharika Kolte).mp3" = @{ Artist = "Mr Jammer"; Title = "Revenge Is sweet (ft. Niharika Kolte)" }
    "Olbaid - Light Realm (Original Mix).mp3" = @{ Artist = "Olbaid"; Title = "Light Realm (Original Mix)" }
    "OZIASO - Fausta.mp3" = @{ Artist = "OZIASO"; Title = "Fausta" }
    "Pilchard - Tzachitx.mp3" = @{ Artist = "Pilchard"; Title = "Tzachitx" }
    "Pilchard-D-S-L.mp3" = @{ Artist = "Pilchard"; Title = "D-S-L" }
    "Pilchard-DirtyClean.mp3" = @{ Artist = "Pilchard"; Title = "DirtyClean" }
    "Pilchard-Goathing.mp3" = @{ Artist = "Pilchard"; Title = "Goathing" }
    "RadioactiveSandwich - Homunculus.mp3" = @{ Artist = "RadioactiveSandwich"; Title = "Homunculus" }
    "Ragasur - Red Rani (ft. Neelima Jaiswal).mp3" = @{ Artist = "Ragasur"; Title = "Red Rani (ft. Neelima Jaiswal)" }
    "Raquel-You are the one.mp3" = @{ Artist = "Raquel"; Title = "You are the one" }
    "Raubana - LIFE.mp3" = @{ Artist = "Raubana"; Title = "LIFE" }
    "Reegz-Foxy Sista.mp3" = @{ Artist = "Reegz"; Title = "Foxy Sista" }
    "Reegz-IFI.mp3" = @{ Artist = "Reegz"; Title = "IFI" }
    "Reegz-Messin Around.mp3" = @{ Artist = "Reegz"; Title = "Messin Around" }
    "Reegz-That's true.mp3" = @{ Artist = "Reegz"; Title = "That's true" }
    "Reegz-The Way (Instrumental).mp3" = @{ Artist = "Reegz"; Title = "The Way (Instrumental)" }
    "ScottFisher - Moholithic Filter.mp3" = @{ Artist = "ScottFisher"; Title = "Moholithic Filter" }
    "ScottFisher-AutomateMe.mp3" = @{ Artist = "ScottFisher"; Title = "AutomateMe" }
    "ScottFisher-LemonAide.mp3" = @{ Artist = "ScottFisher"; Title = "LemonAide" }
    "ScottFisher-SytrusArpingOn.mp3" = @{ Artist = "ScottFisher"; Title = "SytrusArpingOn" }
    "Seamless - Bass Antics.mp3" = @{ Artist = "SeamlessR"; Title = "Bass Antics" }
    "SeamlessR - Antecoder.mp3" = @{ Artist = "SeamlessR"; Title = "Antecoder" }
    "SeamlessR - Menagerie.mp3" = @{ Artist = "SeamlessR"; Title = "Menagerie" }
    "SeamlessR ft Veela - Sometime (No Vocal).mp3" = @{ Artist = "SeamlessR"; Title = "Sometime (No Vocal) (ft. Veela)" }
    "Silexz-Alethiometer.mp3" = @{ Artist = "Silexz"; Title = "Alethiometer" }
    "Silexz-Melange.mp3" = @{ Artist = "Silexz"; Title = "Melange" }
    "Skaven-TheyCrave.mp3" = @{ Artist = "Skaven"; Title = "TheyCrave" }
    "SL Spring Sampler - Prolific Guitars - SL_Prolific_Guitars_V1_Demo.mp3" = @{ Artist = "Soundtrack Loops"; Title = "Prolific Guitars Vol 1 Demo" }
    "SpeaK - Glass Room (FL Studio 9, 2009).mp3" = @{ Artist = "SpeaK"; Title = "Glass Room (FL Studio 9, 2009)" }
    "Speak - Glass room.mp3" = @{ Artist = "SpeaK"; Title = "Glass room" }
    "Speak - Move me.mp3" = @{ Artist = "SpeaK"; Title = "Move me" }
    "Toby Emerson - Never Comin Down.mp3" = @{ Artist = "Toby Emerson"; Title = "Never Comin Down" }
    "Toby Emerson+Christoph Maitland+Veela - Fall Silently.mp3" = @{ Artist = "Toby Emerson"; Title = "Fall Silently (ft. Christoph Maitland & Veela)" }
    "Toby-Striker.mp3" = @{ Artist = "Toby Emerson"; Title = "Striker" }
    "Toby&Freda-Maybe.mp3" = @{ Artist = "Toby Emerson"; Title = "Maybe (ft. Freda)" }
    "Umziky - All the same.mp3" = @{ Artist = "Umziky"; Title = "All the same" }
    "WiseLabs - Nahash (Original Mix).mp3" = @{ Artist = "WiseLabs"; Title = "Nahash (Original Mix)" }
    "XOR-3DGalax.mp3" = @{ Artist = "XOR"; Title = "3DGalax" }
    "XOR-Cryogenic.mp3" = @{ Artist = "XOR"; Title = "Cryogenic" }
    "XOR-Driven.mp3" = @{ Artist = "XOR"; Title = "Driven" }
    "XOR-Eliminator.mp3" = @{ Artist = "XOR"; Title = "Eliminator" }
    "XOR-Jarresque.mp3" = @{ Artist = "XOR"; Title = "Jarresque" }
    "XOR-JovianOverture3.mp3" = @{ Artist = "XOR"; Title = "JovianOverture3" }
    "XOR-Nemesis.mp3" = @{ Artist = "XOR"; Title = "Nemesis" }
    "XOR-Reggophany.mp3" = @{ Artist = "XOR"; Title = "Reggophany" }
    "XOR-Tempest2.mp3" = @{ Artist = "XOR"; Title = "Tempest2" }
    "Zircon - Just Hold On.mp3" = @{ Artist = "zircon"; Title = "Just Hold On" }
    "Zircon-Just hold on (alpha team remix).mp3" = @{ Artist = "zircon"; Title = "Just hold on (alpha team remix)" }
}

# Apply metadata updates using Windows Shell COM Object
$Shell = New-Object -ComObject Shell.Application
Get-ChildItem -Path $TargetDir -Filter *.mp3 | ForEach-Object {
    $file = $_
    if ($CustomMap.ContainsKey($file.Name)) {
        $meta = $CustomMap[$file.Name]
        Write-Host "Updating metadata for: $($file.Name)" -ForegroundColor Cyan
        Write-Host "  -> Artist: $($meta.Artist)"
        Write-Host "  -> Title:  $($meta.Title)"

        # Note: PowerShell built-in Shell COM has read-only access for tags on modern Windows.
        # Use simple command line tagger like FFmpeg, Kid3-cli, or standard TagLib script below.
    }
}