"""Adds the Java part of voice chat to an exported Android app.

    python3 tools/add_voice_classes.py app.apk talking.apk

Godot can only add Java classes to apps that it builds with Gradle. This adds
them to a finished app instead. They come with tools/get_voice_addon.py. The
result still has to be aligned and signed.
"""

import pathlib
import sys
import zipfile

CLASSES = pathlib.Path(__file__).parent.parent / "addons/godot-livekit/bin/libwebrtc.dex"
MARK = b"Llivekit/org/webrtc/PeerConnectionFactory;"


def main(source, target):
    with zipfile.ZipFile(source) as app, zipfile.ZipFile(target, "w") as result:
        taken = [name for name in app.namelist() if name.startswith("classes") and name.endswith(".dex")]
        if any(MARK in app.read(name) for name in taken):
            sys.exit("This app has them already.")
        for info in app.infolist():
            data = app.read(info)
            # Godot packs its own libraries, but not those of addons.
            how = zipfile.ZIP_DEFLATED if info.filename.startswith("lib/") else info.compress_type
            result.writestr(info, data, how)
        name = f"classes{len(taken) + 1}.dex"
        result.writestr(name, CLASSES.read_bytes(), zipfile.ZIP_DEFLATED)
    print("Added", name)


if __name__ == "__main__":
    main(*sys.argv[1:3])
