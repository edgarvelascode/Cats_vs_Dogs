"""Turns an exported Android app into the bundle (.aab) that Google Play wants.

    python3 tools/make_play_bundle.py app.apk game.aab bundletool.jar

Godot makes bundles only with Gradle and the whole Android SDK. This needs just
aapt2 (in Ubuntu's "aapt" package), Java and bundletool, which is on
https://github.com/google/bundletool/releases. Export for both armeabi-v7a and
arm64-v8a, and run tools/add_invite_links.py first. The signature of the app is
left out: sign the bundle with the upload key, using jarsigner.
"""

import json
import pathlib
import shutil
import subprocess
import sys
import tempfile
import zipfile

SIGNATURES = (".SF", ".RSA", ".DSA", ".EC", "MANIFEST.MF")
THEMED_ICON = "res/mipmap-anydpi-v26/themed_icon.xml"
CONFIG = {
    "optimizations": {
        # The game brings its own translations, so nothing to split there.
        "splitsConfig": {"splitDimension": [{"value": "LANGUAGE", "negate": True}]},
        # Newer phones have memory pages of 16 KB and need the libraries lined up.
        "uncompressNativeLibraries": {"enabled": True, "alignment": "PAGE_ALIGNMENT_16K"},
    },
}


def place_in_module(name):
    """Where a file of the app goes in the base module, or None to leave it out."""
    if name == "AndroidManifest.xml":
        return "manifest/AndroidManifest.xml"
    if name == "resources.pb" or name.startswith(("res/", "lib/", "assets/")):
        return name
    if name.endswith(".dex") and "/" not in name:
        return "dex/" + name
    if name.startswith("META-INF/") and name.endswith(SIGNATURES):
        return None
    return "root/" + name


def main(app, target, bundletool):
    with tempfile.TemporaryDirectory() as folder:
        folder = pathlib.Path(folder)
        proto, module, config = folder / "proto.apk", folder / "base.zip", folder / "config.json"
        whole = folder / "whole.apk"
        shutil.copy(app, whole)
        with zipfile.ZipFile(whole, "a") as package:
            # Godot saves this one as icon.xml, but leaves its old name in the list.
            if THEMED_ICON not in package.namelist():
                package.writestr(THEMED_ICON, package.read(THEMED_ICON.replace("themed_", "")))
        subprocess.run(["aapt2", "convert", "--output-format", "proto", "-o", proto, whole], check=True)
        with zipfile.ZipFile(proto) as source, zipfile.ZipFile(module, "w", zipfile.ZIP_DEFLATED) as base:
            # What the app keeps unpacked, such as music, stays that way.
            loose = sorted({i.filename for i in source.infolist() if i.filename.startswith("assets/") and i.compress_type == zipfile.ZIP_STORED})
            for info in source.infolist():
                place = place_in_module(info.filename)
                if place and not info.is_dir():
                    base.writestr(place, source.read(info))
        endings = sorted({"assets/**" + pathlib.PurePath(name).suffix for name in loose if pathlib.PurePath(name).suffix})
        config.write_text(json.dumps({**CONFIG, "compression": {"uncompressedGlob": endings}}))
        pathlib.Path(target).unlink(missing_ok=True)
        subprocess.run(["java", "-jar", bundletool, "build-bundle", f"--modules={module}", f"--output={target}", f"--config={config}"], check=True)
        subprocess.run(["java", "-jar", bundletool, "validate", f"--bundle={target}"], check=True, stdout=subprocess.DEVNULL)


if __name__ == "__main__":
    main(*sys.argv[1:4])
