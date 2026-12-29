"""Turns a web export into the page that the online server shows at /play.

    python3 tools/make_play_page.py exported_folder icon.png target_folder

Cloudflare takes files of up to 25 MiB, so the engine is zipped and the pack is
cut into parts. They are in a folder named after their contents: browsers may
keep them forever, and a new version gets a new folder.
"""

import gzip
import hashlib
import json
import pathlib
import shutil
import sys

PART = 20 * 1024 * 1024
# Godot reads the microphone as two channels, but its worklet passes on as many as there are. An iPhone's
# has one, so the voice went out twice as high and full of holes. This makes the browser fill both.
WORKLET = b'"godot-processor",{outputChannelCount:[channels]}'
TWO_CHANNELS = b'"godot-processor",{outputChannelCount:[channels],channelCount:2,channelCountMode:"explicit"}'
PAGE = pathlib.Path(__file__).parent.parent / "online_server/play/index.html"


def with_two_channels(engine):
    if engine.count(WORKLET) != 1:
        sys.exit("index.js has changed: look at how Godot takes the microphone, see WORKLET")
    return engine.replace(WORKLET, TWO_CHANNELS)


def main(source, icon, target):
    source, target = pathlib.Path(source), pathlib.Path(target)
    names = ["index.js", "index.wasm", "index.pck", "index.audio.worklet.js", "index.audio.position.worklet.js"]
    # With voice chat, most of the engine is in a second file, and the addon is a third.
    names += [path.name for path in sorted(source.glob("*.wasm")) if path.name != "index.wasm"]
    files = {name: (source / name).read_bytes() for name in names}
    files["index.js"] = with_two_channels(files["index.js"])
    build = hashlib.sha256(b"".join(files.values())).hexdigest()[:12]
    shutil.rmtree(target, ignore_errors=True)
    folder = target / build
    folder.mkdir(parents=True)
    pack, wasm = files.pop("index.pck"), files["index.wasm"]
    extensions = [name for name in files if name.endswith(".wasm") and not name.startswith("index.")]
    for name, data in files.items():
        # The engine looks for extensions next to the page.
        place = target if name in extensions else folder
        if name.endswith(".wasm"):
            (place / (name + ".gz")).write_bytes(gzip.compress(data, 9, mtime=0))
        else:
            (place / name).write_bytes(data)
    parts = [pack[at : at + PART] for at in range(0, len(pack), PART)]
    for i, part in enumerate(parts):
        (folder / f"pack{i}.bin").write_bytes(part)
    page = PAGE.read_text()
    page = page.replace("PACK_PARTS", str([len(part) for part in parts])).replace("PACK_SIZE", str(len(pack)))
    page = page.replace("WASM_SIZE", str(len(wasm))).replace("BUILD", build)
    page = page.replace("EXTENSIONS", json.dumps(extensions)).replace("SIDE_SIZE", str(len(files.get("index.side.wasm", b""))))
    (target / "index.html").write_text(page)
    shutil.copy(icon, target / "icon.png")
    (target / "manifest.json").write_text(json.dumps({
        "name": "Backyard Pet Rumble", "short_name": "Pet Rumble", "start_url": "/play/", "scope": "/play/",
        "display": "fullscreen", "orientation": "landscape", "background_color": "#2b1f33", "theme_color": "#2b1f33",
        "icons": [{"src": "icon.png", "sizes": "512x512", "type": "image/png"}],
    }))
    print(build, len(pack), len(wasm))


if __name__ == "__main__":
    main(*sys.argv[1:])
