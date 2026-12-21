#!/usr/bin/env python3
# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow"]
# ///
"""Find other players' names in page images, and cover them with --cover.

    uv run tools/media/names.py [--cover] IMAGE...

Runs on a Mac, on this machine only: Apple's Vision (tools/media/ocr.swift) reads every line of text, and a local
vision model, given the image and the numbered lines, says which hold a player's name. No image leaves the machine.
The owner's own characters stay: list them one a line in ~/.config/jig-boltgrip-toolkit/names.txt (or the file
JBT_NAMES names), outside every repository. JBT_MODEL_URL is the local OpenAI-style server (default splash's,
http://127.0.0.1:52078/v1); the first model there that takes images answers.
Each name found prints with its box. --cover replaces each box with the texture beside it (cover.py). The model
leans to covering an NPC's name too, which is harmless; look at every image after.
"""
import base64
import json
import os
import subprocess
import sys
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


def post(path, body=None):
    request = urllib.request.Request(URL + path, data=body and json.dumps(body).encode(),
                                     headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(request, timeout=600) as response:
        return json.load(response)


def model():
    for entry in post("/models")["data"]:
        if entry.get("vision") or "image" in entry.get("input_modalities", []):
            return entry["id"]
    sys.exit(f"names: no model at {URL} takes images")


def ask(name, image, lines):
    numbered = "\n".join(f"{i}: {line['text']}" for i, line in enumerate(lines))
    with open(image, "rb") as f:
        data = base64.b64encode(f.read()).decode()
    kind = "webp" if image.endswith(".webp") else "png"
    reply = post("/chat/completions", {
        "model": name, "max_tokens": 4000, "reasoning_effort": "low",
        "messages": [{"role": "user", "content": [
            {"type": "image_url", "image_url": {"url": f"data:image/{kind};base64,{data}"}},
            {"type": "text", "text": PROMPT + numbered}]}]})
    text = reply["choices"][0]["message"]["content"]
    return json.loads(text[text.index("{"):text.rindex("}") + 1])["names"]


def name_box(line, name):
    """The union of the words in the line that make up the name, or the whole line when they can't be matched."""
    parts = name.lower().split()
    words = [w for w in line["words"] if any(p.strip("[]:.") and (p.strip("[]:.") in w["text"].lower()
                                                                  or w["text"].lower() in p) for p in parts)]
    boxes = [w["box"] for w in words] or [line["box"]]
    return [min(b[0] for b in boxes) - PAD, min(b[1] for b in boxes) - PAD,
            max(b[2] for b in boxes) + PAD, max(b[3] for b in boxes) + PAD]


def main(args):
    do_cover = "--cover" in args
    images = [a for a in args if a != "--cover"]
    if not images:
        sys.exit(__doc__)
    keep = set()
    if os.path.exists(KEEP):
        with open(KEEP) as f:
            keep = {n.strip().lower() for n in f if n.strip()}
    name = model()
    found = 0
    for image in images:
        read = json.loads(subprocess.run(["swift", os.path.join(HERE, "ocr.swift"), image],
                                         check=True, capture_output=True, text=True).stdout)
        lines = read["lines"]
        if not lines:
            continue
        boxes = []
        for hit in ask(name, image, lines):
            if not isinstance(hit.get("line"), int) or not 0 <= hit["line"] < len(lines):
                continue
            who = str(hit.get("name", "")).strip("[]: ")
            if not who or any(k in who.lower() or who.lower().rstrip(".") in k for k in keep):
                continue
            box = name_box(lines[hit["line"]], who)
            box = [max(0, box[0]), max(0, box[1]), min(read["width"], box[2]), min(read["height"], box[3])]
            print(f"{image}: {who} at {' '.join(map(str, box))}")
            boxes.append(box)
        found += len(boxes)
        if do_cover and boxes:
            cover(image, boxes)
    if found and not do_cover:
        sys.exit(1)


if __name__ == "__main__":
    main(sys.argv[1:])
