"""Fetches the recorded voices of RakettiKisut from ElevenLabs (elevenlabs.io).

    python voices/make_voices.py                         fetch the lines that have no recording yet
    python voices/make_voices.py --play                  ...and build the game and start it at the rocket
    python voices/make_voices.py --list                  the voices this account can use
    python voices/make_voices.py --voice Raketti=Bill    another voice for somebody: fetches all their lines again
    python voices/make_voices.py --again Raketti         the same voice, but a new try

Everything that is said is in voices/lines.txt. The key of
the ElevenLabs account is asked for when it is needed. It is never written into
the game or its folder.
"""
import argparse
import concurrent.futures
import getpass
import hashlib
import json
import os
import pathlib
import re
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

HERE = pathlib.Path(__file__).resolve().parent
GAME = HERE.parent
TABLE = HERE / "lines.txt"
CHOICES = HERE / "voices.json"  # the voices picked with --voice
KEY_FILE = pathlib.Path.home() / ".elevenlabs_api_key"
SERVER = "https://api.elevenlabs.io"
MODEL = "eleven_v4"

# Who sounds like what: the first of these names that the account has is used.
# (On a free plan only ElevenLabs' own ready-made voices can be used from a script.
# How high each voice is played is in scripts/voices.gd.)
VOICES = {
    "Kertoja": ["Brian"],  # the narrator: deep and calm
    "Raketti": ["Brian", "Bill", "Adam", "George"],
    "Mirri": ["Jessica", "Laura"],
    "Nöpö": ["Will"],
    "Unikki": ["River"],  # sleepy
    "Nelli": ["Lily"],  # the seal
    "Momo": ["Jessica"],  # the fawn, and its parents
    "Yuki": ["Sarah"],
    "Kaede": ["George"],
    "Kiki": ["Liam"],  # the monkeys
    "Mamma Manka": ["Matilda"],
    "Bipsu": ["Chris"],  # the cats of Mars
    "Verso": ["Alice"],
    "Helmi": ["Bella"],  # the snail
    "Siiri": ["Sarah"],  # the hedgehog mother, and her little one
    "Nappi": ["Jessica"],
    "Tiuku": ["Charlie"],  # the Christmas elf
    "Palikka": ["Will"],  # the cube cat who needs a house
    "Mestari Tassu": ["Daniel", "George"],  # the ninja master
    "Kipa": ["Laura"],  # three cats of the climbing planet
    "Raapa": ["Liam"],
    "Uninen": ["River"],
    "Lumi": ["Laura"],
    "Viima": ["Bill"],  # the old penguin who runs the factory
    "Kippari": ["Callum"],  # the sea captain
    "Kioski": ["Eric"],
    "Yökioski": ["River"],
    "Tavarakauppa": ["Roger"],
    "Sienikioski": ["Bella"],
    "Mars-kioski": ["Will"],
    "Banaanibaari": ["Charlie"],
    "Vaatekauppa": ["Sarah"],
    "Kissa": ["Laura"],  # those who call out: cats on sleds and in boats
    "Marskissa": ["Jessica"],
    "Pikku-Piip": ["Jessica"],
    "Pikku-Uu": ["Jessica"],
    "Apina": ["Liam"],
    # The cats and animals of the big home planet.
    "Kapteeni Kajuutta": ["Bill"],
    "Majakka": ["Eric"],
    "Naava": ["Matilda"],
    "Riuku": ["Harry"],
    "Kattila": ["Roger"],
    "Tuomari Tassula": ["Daniel"],
    "Humppa": ["Callum"],
    "Sivellin": ["Chris"],
    "Luuta": ["George"],
    "Pitsi": ["Lily"],
    "Kumu": ["Adam"],
    "Shakki": ["Bill"],
    "Matti": ["Eric"],
    "Vanttu": ["Liam"],
    "Pisara": ["Alice"],
    "Kuppi": ["Charlie"],
    "Taimi": ["Matilda"],
    "Vaahto": ["Bella"],
    "Surina": ["Sarah"],
    "Omppu": ["Will"],
    "Sammal": ["River"],
    "Ruusunen": ["Jessica"],
    "Tähti": ["Laura"],
    "Kampela": ["George"],
    "Villa-mummi": ["Alice"],
    "Hilla": ["Bella"],
    "Kaura": ["Roger"],
    "Jauho": ["Eric"],
    "Kuiske": ["Laura"],
    "Kirjastokissa": ["Daniel"],
    "Huhu": ["Callum"],
    "Keila": ["Lily"],
    "Harppu": ["Charlie"],
    "Vekkuli": ["Jessica"],
    "Hippu": ["Laura"],
    "Mummo Ruusu": ["Lily"],
    "Pauke": ["Chris"],
    "Töttö": ["Roger"],
    "Kilinä": ["Bella"],
    "Nuppu": ["Sarah"],
    "Tuisku": ["Daniel"],
    "Vaapukka": ["Jessica"],
    "Leija": ["Will"],
    "Huonekalukauppa": ["Matilda"],
    "Kalakauppa": ["Callum"],
    "Villa": ["Alice"],
    # The second-hand shop of the mushroom planet, and those who keep it.
    "Santtu": ["Laura"],
    "Jenni": ["Sarah"],
    "Piilo": ["Sarah"],
    # The cats in the small places of the other planets.
    "Do-Re-Mi": ["Lily"],
    "Pensseli": ["Chris"],
    "Satu": ["Matilda"],
    "Pallero": ["Will"],
    "Makkonen": ["Roger"],
    "Löhö": ["River"],
    "Merri": ["Callum"],
    "Kirsi": ["Sarah"],
    "Lyyti": ["Alice"],
    "Komeetta": ["Laura"],
    "Vipu": ["Liam"],
    "Pompula": ["Bella"],
    "Mango": ["Charlie"],
    "Piirakka": ["Matilda"],
    "Kirjanen": ["George"],
    "Liitu": ["Jessica"],
    "Glögi": ["Eric"],
    "Pakkanen": ["Bill"],
    "Tuikku": ["Bella"],
    "Tuike": ["Alice"],  # the lake planet and the forest planet
    "Koho": ["Bill"],
    "Airo": ["Liam"],
    "Kanerva": ["Matilda"],
    "Kelo": ["George"],
    "Hämy": ["River"],
    "Sointu": ["Jessica"],
    "Torni": ["Daniel"],
    "Lähetti": ["Harry"],
    "Pahvi": ["Will"],
    "Osoitin": ["Lily"],
}

# How they are asked to speak. Those who are not here speak as the words make them.
# The narrator was much too keen at first: the game is calm, and so is its storyteller.
# (Keep this short: a longer direction is sometimes read aloud. Listen for that in one-word lines.)
CALM = "[calm] "
MOODS = {"Kertoja": CALM, "Raketti": CALM,
         "Naava": CALM, "Hämy": CALM, "Kirjastokissa": CALM, "Kuiske": CALM, "Huhu": CALM}  # (they tell stories, or whisper)


def stop(message):
    print("\n" + message)
    sys.exit(1)


def file_name(words):
    """"Aiotko korjata raketin? Ihanaa!" -> "aiotko_korjata_raketin_ihanaa" (as in scripts/voices.gd)."""
    plain = words.lower().replace("ä", "a").replace("ö", "o").replace("å", "a").replace("#", "x")
    name = re.sub(r"[^a-z0-9]+", "_", plain).strip("_")
    if len(name) > 44:
        name = name[:44].removesuffix("_") + "_" + hashlib.md5(name.encode()).hexdigest()[:4]
    return name


def read_lines():
    """{who: {what is said: file}}, from lines.txt."""
    lines, who = {}, None
    for row in TABLE.read_text(encoding="utf-8").splitlines():
        row = row.strip()
        if not row or row.startswith("# "):
            continue
        if row.startswith("["):
            who = row.strip("[]")
            lines[who] = {}
            continue
        written, _, said = row.partition(" => ")
        lines[who][HERE / file_name(who) / (file_name(written) + ".mp3")] = said or written
    return lines


def only_the_key(pasted):
    """The key out of what was pasted, also if it was pasted twice in a row."""
    found = re.search(r"sk_[0-9a-f]{20,}", pasted) or re.search(r"sk_[0-9A-Za-z]+", pasted)
    return found.group(0) if found else re.sub(r"[^!-~]", "", pasted)


def get_key():
    key = os.environ.get("ELEVENLABS_API_KEY", "").strip()
    if key:
        return key
    if KEY_FILE.exists():
        return only_the_key(KEY_FILE.read_text(encoding="utf-8"))
    if not sys.stdin.isatty():
        stop("There is no ElevenLabs key yet. Run this in a terminal window, and it asks for one.")
    print("Paste the key of your ElevenLabs account and press Enter. (It does not show while you paste.)")
    key = getpass.getpass("Key: ")
    # (Pasting can bring invisible characters with it.)
    key = only_the_key(key)
    if not key:
        stop("No key was given, so nothing was fetched.")
    print("Keep the key on this computer, so that it is not asked for again?")
    print(f"It would be saved as plain text in {KEY_FILE}, outside the game.")
    if input("y / n: ").strip().lower() in ("y", "yes", "k"):
        KEY_FILE.write_text(key, encoding="utf-8")
    return key


def ask(server, key, path, body=None, tries=6):
    request = urllib.request.Request(server + path, method="POST" if body is not None else "GET")
    request.add_header("xi-api-key", key)
    data = None
    if body is not None:
        request.add_header("Content-Type", "application/json")
        data = json.dumps(body).encode("utf-8")
    try:
        with urllib.request.urlopen(request, data, timeout=90) as answer:
            return answer.read()
    except urllib.error.HTTPError as error:
        if error.code in (429, 500, 502, 503) and tries > 0:  # busy: wait a moment
            time.sleep(4)
            return ask(server, key, path, body, tries - 1)
        said = error.read().decode("utf-8", "replace")
        try:
            detail = json.loads(said).get("detail", said)
            said = detail.get("message", said) if isinstance(detail, dict) else str(detail)
        except (ValueError, AttributeError):
            pass
        hint = ""
        if error.code == 401:
            hint = ("\nCheck that the whole key was copied, and that it may use Text to Speech and read Voices."
                    f"\nA saved key is in {KEY_FILE}: delete that file to be asked again.")
            if "unusual activity" in said.lower():
                hint = "\nFree accounts are often refused when a VPN is on. Turn it off for a moment and try again."
        stop(f"ElevenLabs answered: {said[:400]} ({error.code}){hint}")
    except urllib.error.URLError as error:
        stop(f"ElevenLabs could not be reached: {error.reason}")


def all_voices(server, key):
    voices, page = [], ""
    while True:
        answer = json.loads(ask(server, key, "/v2/voices?page_size=100" + page))
        voices += answer["voices"]
        if not answer.get("has_more") or not answer.get("next_page_token"):
            return voices
        page = "&next_page_token=" + urllib.parse.quote(answer["next_page_token"])


def find_voice(voices, names):
    for name in names:
        for voice in voices:
            # "Brian" is also "Brian - Deep, Resonant and Comforting".
            if re.match(re.escape(name) + r"\b", voice.get("name", ""), re.IGNORECASE):
                return voice
    return None


def fetch(server, key, voice, text, goal, mood=""):
    body = {"text": text, "model_id": MODEL, "language_code": "fi"}
    if mood:
        # Every exclamation mark makes the voice shout a little.
        body["text"] = mood + text.replace("!", ".")
        body["voice_settings"] = {"stability": 1.0, "similarity_boost": 0.75, "style": 0.0}
    sound = ask(server, key, f"/v1/text-to-speech/{urllib.parse.quote(voice['voice_id'])}?output_format=mp3_24000_48", body)
    if len(sound) < 1000 or not (sound[:3] == b"ID3" or (sound[0] == 0xFF and sound[1] & 0xE0 == 0xE0)):
        stop(f"What came for \"{text}\" is not a recording, so it was not saved.")
    goal.parent.mkdir(exist_ok=True)
    part = goal.with_suffix(".part")
    part.write_bytes(sound)
    part.replace(goal)


def build():
    """The recordings into the finished game. True if it worked."""
    found = sorted((GAME / "tools" / "godot").glob("Godot_*_console.exe"))
    if not found:
        stop("The recordings are ready, but Godot was not found in tools/godot, so the game was not built.")
    game = GAME / "build" / "RakettiKisut.exe"
    if game.exists():
        try:
            with open(game, "r+b"):
                pass
        except OSError:
            stop("The recordings are ready. Close the game and run this again with --play to build them in.")
    print("Building the game (about half a minute)...")
    for step in (["--import"], ["--export-release", "Windows", str(game)]):
        done = subprocess.run([str(found[-1]), "--headless", "--path", str(GAME)] + step, capture_output=True)
    return done.returncode == 0 and game.exists()


def main():
    for stream in (sys.stdout, sys.stderr):
        stream.reconfigure(encoding="utf-8", errors="replace")
    words = argparse.ArgumentParser(description="Fetches the recorded voices of RakettiKisut from ElevenLabs.")
    words.add_argument("--play", action="store_true", help="build the game and start it at the rocket")
    words.add_argument("--list", action="store_true", help="show the voices this account can use")
    words.add_argument("--voice", action="append", default=[], metavar="WHO=VOICE", help="another voice for somebody")
    words.add_argument("--again", action="append", default=[], metavar="WHO", help="fetch all their lines again")
    words.add_argument("--test-server", type=int, metavar="PORT", help=argparse.SUPPRESS)  # on this computer only
    given = words.parse_args()
    server = f"http://127.0.0.1:{given.test_server}" if given.test_server else SERVER

    lines = read_lines()
    picked = json.loads(CHOICES.read_text(encoding="utf-8")) if CHOICES.exists() else {}
    again = set(given.again)
    for pair in given.voice:
        who, _, voice = pair.partition("=")
        if not voice:
            stop("Write it like this: --voice Raketti=Bill")
        picked[who] = voice
        again.add(who)
    for who in again:
        if who not in lines:
            stop(f"Nobody called {who} has lines. There are: {', '.join(lines)}")

    wanted = [(who, text, goal) for who in lines for goal, text in lines[who].items()
              if who in again or not goal.exists()]
    if given.list or wanted:
        key = get_key()
        voices = all_voices(server, key)
        if given.list:
            for voice in voices:
                print(f"{voice.get('name', '')}   ({voice.get('category', '')})")
            return
        used = {}
        for who in {who for who, _, _ in wanted}:
            used[who] = find_voice(voices, [picked[who]] if who in picked else VOICES.get(who, []))
            if used[who] is None:
                stop(f"None of the voices for {who} is in this account. See what there is with --list,"
                     f"\nand choose one with --voice {who}=NAME")
        print(f"{len(wanted)} lines, {sum(len(text) for _, text, _ in wanted)} characters.")
        for who in used:
            print(f"  {who}: {used[who]['name']}")
        done = 0
        with concurrent.futures.ThreadPoolExecutor(2) as helpers:
            jobs = [helpers.submit(fetch, server, key, used[who], text, goal, MOODS.get(who, "")) for who, text, goal in wanted]
            try:
                for job in concurrent.futures.as_completed(jobs):
                    job.result()
                    done += 1
                    if done % 25 == 0:
                        print(f"  {done} / {len(wanted)}", flush=True)
            except SystemExit:
                print(f"{done} of {len(wanted)} were recorded. Run this again to go on from there.")
                helpers.shutdown(cancel_futures=True)
                raise
        if given.voice:
            CHOICES.write_text(json.dumps(picked, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        print("The recordings are in the folder voices.")
    else:
        print("Every line has its recording already.")

    if given.play:
        if not build():
            stop("The recordings are ready, but building the game did not work.")
        print("Starting the game at the rocket. Saved games are not touched.")
        subprocess.Popen([str(GAME / "build" / "RakettiKisut.exe"), "--", "--nosave", "--use=rakettia"], cwd=GAME)


if __name__ == "__main__":
    main()
