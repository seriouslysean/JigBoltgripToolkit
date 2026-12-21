#!/usr/bin/env python3
# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow"]
# ///
"""Find other players' names in page images, and cover them with --cover.

    uv run tools/media/names.py [--cover] IMAGE...

Runs on a Mac, on this machine only: Apple's Vision (tools/media/ocr.swift) reads every line of text, and a local
vision model, given the image and the numbered lines, says which hold a player's name. JBT_MODEL_URL is the local
OpenAI-style server (default splash's, http://127.0.0.1:52078/v1), and must be on this machine, so no image leaves
it. The first model there that takes images answers.
The owner's own characters stay: list them one a line in ~/.config/jig-boltgrip-toolkit/names.txt (or the file
JBT_NAMES names), outside every repository; # starts a comment. A name matches one there when it is the same, one
of its words, or a cut-off start of it at least 5 letters long.
Each name found prints with its box. --cover replaces each box with the texture beside it (cover.py). The model
sometimes takes an NPC for a player, so a few NPC names get covered too; look at every image after.
Exit: 0 clean or all covered, 1 names found and not covered, 2 an image could not be read, asked about or covered.
"""
import base64
import json
import os
import re
import subprocess
import sys
import urllib.parse
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cover import cover

HERE = os.path.dirname(os.path.abspath(__file__))
URL = os.environ.get("JBT_MODEL_URL", "http://127.0.0.1:52078/v1")
KEEP = os.environ.get("JBT_NAMES", os.path.expanduser("~/.config/jig-boltgrip-toolkit/names.txt"))
PAD = 2
PROMPT = """This is a World of Warcraft screenshot. Below are the lines of text read from it, numbered.
Which lines hold a player character's name: in chat (a [Name] after a channel, "Name says:" from a player), on a
player, party or target frame, a nameplate, a loot roll or a trade window? Not NPCs, creatures, items, quests, zones
or UI labels. Answer only JSON: {"names": [{"line": N, "name": "the name as written in that line"}]}

"""


class Failed(Exception):
    pass


def post(path, body=None):
    request = urllib.request.Request(URL + path, data=body and json.dumps(body).encode(),
                                     headers={"Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(request, timeout=600) as response:
            return json.load(response)
    except (OSError, ValueError) as error:
        raise Failed(f"the model server at {URL}: {error}") from error


def model():
    for entry in post("/models").get("data", []):
        if entry.get("vision") or "image" in entry.get("input_modalities", []):
            return entry["id"]
    raise Failed(f"no model at {URL} takes images")


KINDS = {".png": "png", ".webp": "webp", ".jpg": "jpeg", ".jpeg": "jpeg"}


def ask(name, image, lines):
    numbered = "\n".join(f"{i}: {line['text']}" for i, line in enumerate(lines))
    with open(image, "rb") as f:
        data = base64.b64encode(f.read()).decode()
    kind = KINDS.get(os.path.splitext(image)[1].lower(), "png")
    reply = post("/chat/completions", {
        "model": name, "max_tokens": 4000, "reasoning_effort": "low",
        "messages": [{"role": "user", "content": [
            {"type": "image_url", "image_url": {"url": f"data:image/{kind};base64,{data}"}},
            {"type": "text", "text": PROMPT + numbered}]}]})
    try:
        text = reply["choices"][0]["message"]["content"] or ""
        names = json.loads(text[text.index("{"):text.rindex("}") + 1])["names"]
    except (KeyError, IndexError, TypeError, ValueError) as error:
        raise Failed(f"the model's answer is not the JSON asked for: {error}") from error
    if not isinstance(names, list):
        raise Failed("the model's answer has no list of names")
    return [hit for hit in names if isinstance(hit, dict)]


def words(text):
    """Lowercase words, a realm suffix (Name-Realm) and punctuation dropped."""
    return [w for w in (re.sub(r"[^\w']", "", part.split("-")[0]) for part in text.lower().split()) if w]


def kept(who, keep):
    parts = words(who)
    if not parts:
        return False
    joined = " ".join(parts)
    for name in keep:
        own = words(name)
        if joined == " ".join(own) or (len(parts) == 1 and parts[0] in own):
            return True
        if len(joined) >= 5 and " ".join(own).startswith(joined):
            return True
    return False


def name_box(line, name):
    """The box around the run of words in the line that spells the name, or None when it isn't there."""
    parts = words(name)
    found = [words(w["text"]) for w in line["words"]]
    found = [f[0] if f else "" for f in found]
    for start in range(len(found) - len(parts) + 1):
        if found[start:start + len(parts)] == parts:
            run = [w["box"] for w in line["words"][start:start + len(parts)]]
            return [min(b[0] for b in run) - PAD, min(b[1] for b in run) - PAD,
                    max(b[2] for b in run) + PAD, max(b[3] for b in run) + PAD]
    if " ".join(found).strip() == " ".join(parts):  # a frame or plate whose line is the name alone
        b = line["box"]
        return [b[0] - PAD, b[1] - PAD, b[2] + PAD, b[3] + PAD]
    return None


def names_in(name, image, keep):
    run = subprocess.run(["swift", os.path.join(HERE, "ocr.swift"), image], capture_output=True, text=True, check=False)
    if run.returncode:
        raise Failed(run.stderr.strip() or f"ocr.swift exited {run.returncode}")
    try:
        read = json.loads(run.stdout)
        lines = read["lines"]
    except (ValueError, KeyError) as error:
        raise Failed(f"ocr.swift's output: {error}") from error
    if not lines:
        return [], []
    boxes, unplaced = [], []
    for hit in ask(name, image, lines):
        line, who = hit.get("line"), str(hit.get("name", "")).strip("[]: ")
        if not isinstance(line, int) or not 0 <= line < len(lines) or not words(who) or kept(who, keep):
            continue
        box = name_box(lines[line], who)
        if box is None:
            unplaced.append(f"{who} (line {line}: {lines[line]['text']})")
            continue
        boxes.append((who, [max(0, box[0]), max(0, box[1]), min(read["width"], box[2]), min(read["height"], box[3])]))
    return boxes, unplaced


def main(args):
    do_cover = "--cover" in args
    images = [a for a in args if a != "--cover"]
    if not images:
        sys.exit(__doc__)
    if urllib.parse.urlparse(URL).hostname not in ("127.0.0.1", "localhost", "::1"):
        sys.exit(f"names: {URL} is not on this machine; page images stay here")
    keep = []
    if os.path.exists(KEEP):
        with open(KEEP) as f:
            keep = [n.strip() for n in f if n.strip() and not n.lstrip().startswith("#")]
    failed = uncovered = False
    try:
        name = model()
    except Failed as error:
        print(f"names: {error}", file=sys.stderr)
        sys.exit(2)
    for image in images:
        try:
            boxes, unplaced = names_in(name, image, keep)
        except Failed as error:
            print(f"names: {image}: {error}", file=sys.stderr)
            failed = True
            continue
        for who, box in boxes:
            print(f"{image}: {who} at {' '.join(map(str, box))}")
        for who in unplaced:
            print(f"{image}: {who}, not placed in its line; cover it by hand", file=sys.stderr)
            failed = True
        if not boxes:
            continue
        if not do_cover:
            uncovered = True
            continue
        stuck = cover(image, [box for _, box in boxes])
        if stuck:
            print(f"names: {image}: no clear patch beside {stuck}; nothing covered", file=sys.stderr)
            failed = True
    sys.exit(2 if failed else 1 if uncovered else 0)


if __name__ == "__main__":
    main(sys.argv[1:])
