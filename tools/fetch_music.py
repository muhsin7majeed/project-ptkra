"""Fetches the radio's music, levels it and writes the list the game reads.

Usage: python3 tools/fetch_music.py <folder for downloads>
Needs ffmpeg. Everything comes from archive.org (CC0) or incompetech.com (CC BY 4.0).
"""
import json
import subprocess
import sys
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "assets/audio/radio"
CC0 = "CC0"
BY = "CC BY 4.0"
LOFI = ("loyalty-freak-music-lofi-ambient-songs", "Loyalty Freak Music")
CHILL = ("loyalty-freak-music-chill-for-real", "Loyalty Freak Music")
BEATS = ("LoyaltyFreakMusic-INSTRUMENTALRBBEATSTOSINGORRAPON", "Loyalty Freak Music")
HAPPY = ("LoyaltyFreakMusicPOSITIVEATTITUDE20170920175908839", "Loyalty Freak Music")
ROCK = ("PrettyAndInvisible", "Monplaisir")
FREE = ("Monplaisir-FreeToUse", "Monplaisir")
CHOPIN = ("musopen-chopin", "Chopin, played for Musopen")
KEVIN = ("incompetech", "Kevin MacLeod")
# Station: id, name on the dial, and tracks as (source, part of the file name, title).
STATIONS = [
    ("calm", "Theeram Calm", [(CHILL, "05 Soft as a dry pillow", "Soft as a Dry Pillow"), (("komiku-cliff-road-chill", "Komiku"), "Cliff Road Chill", "Cliff Road Chill"), (LOFI, "02 Lack", "Lack of Color: Dancing"), (LOFI, "03 Lack", "Lack of Color: Aeroplane"), (CHILL, "02 Happy Sadie", "Happy Sadie"), (LOFI, "04 Lack", "Lack of Color: I'm Glad"), (LOFI, "06 This pain", "This Pain Is Soft but Here"), (LOFI, "07 I hope", "I Hope You're Happy")]),
    ("sunny", "Sunny Side", [(HAPPY, "01_-_Go_to_the_Picnic", "Go to the Picnic"), (FREE, "03 Free To Use 3", "Free to Use 3"), (HAPPY, "04_-_Sweet_Sun", "Sweet Sun"), (FREE, "01 Free To Use 1", "Free to Use 1")]),
    ("classic", "Backwater Classics", [(CHOPIN, "Nocturne Op. 9 no. 2", "Nocturne Op. 9 No. 2"), (CHOPIN, "Prelude Op. 28 no. 15", "Prelude Op. 28 No. 15, Raindrop"), (CHOPIN, "Nocturne B. 49 in C sharp minor 'Lento con gran espressione' (2)", "Nocturne in C sharp minor"), (CHOPIN, "Waltz Op. 64 no. 1", "Waltz Op. 64 No. 1")]),
    ("beats", "Kayal Beats", [(BEATS, "01_-_Sunglasses", "Sunglasses"), (BEATS, "02_-_Friend_to_friend", "Friend to Friend"), (BEATS, "04_-_Dirty_shoes_blues", "Dirty Shoes Blues"), (CHILL, "06 Vroom", "Vroom Vroom Heart Heart")]),
    ("rock", "Highway Rock", [(ROCK, "03 Sticky", "Sticky and Addictive"), (KEVIN, "Guts and Bourbon", "Guts and Bourbon"), (ROCK, "06 Talentuous", "Talentuous and Shy"), (ROCK, "04 Safe", "Safe and Clear")]),
    ("lounge", "Old Town Lounge", [(KEVIN, "Lobby Time", "Lobby Time"), (KEVIN, "Backbay Lounge", "Backbay Lounge"), (KEVIN, "George Street Shuffle", "George Street Shuffle")]),
]


def ask(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"}), timeout=90)


def work(job):
    folder, station, number, ((item, artist), part, title) = job
    if item == "incompetech":
        url = "https://incompetech.com/music/royalty-free/mp3-royaltyfree/%s.mp3" % urllib.parse.quote(part)
        page = "https://incompetech.com/music/royalty-free/music.html"
    else:
        files = json.load(ask("https://archive.org/metadata/" + item))["files"]
        name = next(f["name"] for f in files if part in f["name"] and f["name"].lower().endswith(".mp3"))
        url = "https://archive.org/download/%s/%s" % (item, urllib.parse.quote(name))
        page = "https://archive.org/details/" + item
    raw = folder / f"{station}_{number}.mp3"
    if not raw.exists():
        raw.write_bytes(ask(url).read())
    out = OUT / f"{station}_{number}.ogg"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(raw), "-map", "a:0", "-map_metadata", "-1", "-af", "loudnorm=I=-18:TP=-2:LRA=9", "-ar", "44100", "-ac", "2", "-c:a", "libvorbis", "-q:a", "1", str(out)], check=True)
    return {"file": out.name, "title": title, "artist": artist, "page": page, "licence": BY if item == "incompetech" else CC0}


folder = Path(sys.argv[1])
folder.mkdir(parents=True, exist_ok=True)
OUT.mkdir(parents=True, exist_ok=True)
jobs = [(folder, s, n + 1, t) for s, _, tracks in STATIONS for n, t in enumerate(tracks)]
with ThreadPoolExecutor(5) as pool:
    done = list(pool.map(work, jobs))
index = 0
stations = []
for station, name, tracks in STATIONS:
    stations.append({"id": station, "name": name, "tracks": done[index:index + len(tracks)]})
    index += len(tracks)
(OUT / "stations.json").write_text(json.dumps(stations, indent="\t", ensure_ascii=False) + "\n")
lines = ["# Radio", "", "Music for the car radio. Levelled to the same loudness and saved smaller by `tools/fetch_music.py`; otherwise unchanged. `stations.json` is the list the game plays from.", "", "| File | Track | Artist | Licence |", "| --- | --- | --- | --- |"]
for entry in done:
    lines.append("| `%s` | [%s](%s) | %s | %s |" % (entry["file"], entry["title"], entry["page"], entry["artist"], entry["licence"]))
lines += ["", "`tuning.ogg`, the hiss between stations: [radio_tuning.wav](https://freesound.org/s/185905/) by Eirikr, CC0. A softened 1.6 seconds of it."]
(OUT / "SOURCE.md").write_text("\n".join(lines) + "\n")
print(len(done), "tracks")
