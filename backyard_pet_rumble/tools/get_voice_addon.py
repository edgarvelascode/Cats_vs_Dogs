"""Fetches the addon for voice chat, which is too big for this repository.

    python3 tools/get_voice_addon.py [voice-android.zip]

It is godot-livekit (MIT, https://github.com/NodotProject/godot-livekit) and
goes to addons/godot-livekit. Without it, the game runs but has no voice. The
libraries for Macs and iPhones are left out: the iPhone app has no voice yet.

Google Play doesn't take the Android libraries of that release. The file from
.github/workflows/voice.yml has ones that it takes, and tools/add_voice_classes.py
needs it too.
"""

import hashlib
import io
import pathlib
import shutil
import sys
import urllib.request
import zipfile

ADDRESS = "https://github.com/NodotProject/godot-livekit/releases/download/v0.4.0/godot-livekit-release.zip"
SHA256 = "8e4bb075f151b4930444baaaa4f25fe8fad8a51cbcec50c4d8692a935e589bed"
PROJECT = pathlib.Path(__file__).parent.parent
SKIP = ("macos", ".ios.", "android-x86_64", "android.x86_64", ".lib", ".exp")


def main(android=None):
    data = urllib.request.urlopen(ADDRESS).read()
    if hashlib.sha256(data).hexdigest() != SHA256:
        sys.exit("This isn't the file that was tested. Nothing was installed.")
    addon = PROJECT / "addons/godot-livekit"
    shutil.rmtree(addon, ignore_errors=True)
    with zipfile.ZipFile(io.BytesIO(data)) as archive:
        for name in archive.namelist():
            if not any(part in name for part in SKIP):
                archive.extract(name, PROJECT)
    # Godot minds libraries that are named here but missing.
    listing = addon / "godot-livekit.gdextension"
    lines = [line for line in listing.read_text().splitlines() if not line.startswith(("macos", "ios", "android.x86_64"))]
    listing.write_text("\n".join(lines) + "\n")
    if android:
        with zipfile.ZipFile(android) as archive:
            archive.extractall(addon)
    else:
        print("The Android libraries are the ones that Google Play doesn't take.")
    print("Voice is in", addon)


if __name__ == "__main__":
    main(*sys.argv[1:])
