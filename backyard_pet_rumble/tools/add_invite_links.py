"""Lets an exported Android app open invitations to online rooms.

    python3 tools/add_invite_links.py app.apk linked.apk play.example.com

Godot can only add to the manifest of apps that it builds with Gradle. This adds
two intent filters to a finished app instead: one for https://<host>/i/<code> and
one for petrumble://join/<code>. The result still has to be aligned and signed.
"""

import struct
import sys
import zipfile

ANDROID = "http://schemas.android.com/apk/res/android"
IDS = {"name": 0x01010003, "scheme": 0x01010027, "host": 0x01010028, "pathPrefix": 0x0101002B, "autoVerify": 0x010104EE}
LAUNCHER = "android.intent.category.LAUNCHER"
STRINGS, IDS_OF_NAMES, START, END = 0x0001, 0x0180, 0x0102, 0x0103
AS_STRING, AS_BOOLEAN = 0x03, 0x12
NOTHING = 0xFFFFFFFF


def read_strings(chunk):
    count, _, flags, start, _ = struct.unpack_from("<5I", chunk, 8)
    result = []
    for i in range(count):
        at = start + struct.unpack_from("<I", chunk, 28 + 4 * i)[0]
        if flags & 0x100:
            at += 2 if chunk[at] & 0x80 else 1  # Length in letters.
            size = chunk[at]
            at += 1
            if size & 0x80:
                size = (size & 0x7F) << 8 | chunk[at]
                at += 1
            result.append(chunk[at : at + size].decode("utf-8"))
        else:
            size = struct.unpack_from("<H", chunk, at)[0]
            at += 2
            if size & 0x8000:
                size = (size & 0x7FFF) << 16 | struct.unpack_from("<H", chunk, at)[0]
                at += 2
            result.append(chunk[at : at + 2 * size].decode("utf-16-le"))
    return result


def write_strings(strings):
    offsets, data = b"", b""
    for text in strings:
        offsets += struct.pack("<I", len(data))
        letters = text.encode("utf-16-le")
        assert len(letters) // 2 < 0x8000
        data += struct.pack("<H", len(letters) // 2) + letters + b"\0\0"
    data += b"\0" * (-len(data) % 4)
    start = 28 + len(offsets)
    return struct.pack("<HHI5I", STRINGS, 28, start + len(data), len(strings), 0, 0, start, 0) + offsets + data


class Manifest:
    def __init__(self, data):
        self.kind, self.head = struct.unpack_from("<HH", data)
        self.strings, self.ids, self.nodes = [], [], []
        at = self.head
        while at < len(data):
            kind, _, size = struct.unpack_from("<HHI", data, at)
            chunk = bytearray(data[at : at + size])
            if kind == STRINGS:
                assert struct.unpack_from("<I", chunk, 12)[0] == 0, "styled text is not expected here"
                self.strings = read_strings(chunk)
            elif kind == IDS_OF_NAMES:
                self.ids = list(struct.unpack_from("<%dI" % ((size - 8) // 4), chunk, 8))
            else:
                self.nodes.append(chunk)
            at += size

    def spots(self, node):
        """Where a node keeps the numbers of its strings."""
        kind = struct.unpack_from("<H", node)[0]
        result = [12, 16, 20]  # The comment, and then a namespace or a tag.
        if kind == START:
            start, size, count = struct.unpack_from("<3H", node, 24)
            for i in range(count):
                at = 16 + start + i * size
                result += [at, at + 4, at + 8]
                if node[at + 15] == AS_STRING:
                    result.append(at + 16)
        elif kind == 0x0104:
            result = [12, 16]
        return result

    def add_names(self):
        """Names of attributes come first, in step with their ids."""
        new = [name for name, number in IDS.items() if number not in self.ids]
        first = len(self.ids)
        for node in self.nodes:
            for at in self.spots(node):
                number = struct.unpack_from("<I", node, at)[0]
                if number != NOTHING and number >= first:
                    struct.pack_into("<I", node, at, number + len(new))
        self.strings[first:first] = new
        self.ids += [IDS[name] for name in new]

    def string(self, text):
        if text not in self.strings[len(self.ids) :]:
            self.strings.append(text)
        return self.strings.index(text, len(self.ids))

    def open_tag(self, tag, **attributes):
        result = b""
        for name, value in sorted(attributes.items(), key=lambda pair: IDS[pair[0]]):
            if value is True:
                raw, kind, number = NOTHING, AS_BOOLEAN, NOTHING
            else:
                raw = number = self.string(value)
                kind = AS_STRING
            result += struct.pack("<3IHBBI", self.string(ANDROID), self.ids.index(IDS[name]), raw, 8, 0, kind, number)
        head = struct.pack("<2I6H", NOTHING, self.string(tag), 20, 20, len(attributes), 0, 0, 0)
        return bytearray(struct.pack("<HHI2I", START, 16, 16 + len(head) + len(result), 0, NOTHING) + head + result)

    def close_tag(self, tag):
        return bytearray(struct.pack("<HHI4I", END, 16, 24, 0, NOTHING, NOTHING, self.string(tag)))

    def link_filter(self, verify, **data):
        tag = "intent-filter"
        result = [self.open_tag(tag, autoVerify=True) if verify else self.open_tag(tag)]
        for inner, attributes in [
            ("action", {"name": "android.intent.action.VIEW"}),
            ("category", {"name": "android.intent.category.DEFAULT"}),
            ("category", {"name": "android.intent.category.BROWSABLE"}),
            ("data", data),
        ]:
            result += [self.open_tag(inner, **attributes), self.close_tag(inner)]
        return result + [self.close_tag(tag)]

    def add_links(self, host):
        self.add_names()
        launcher = self.string(LAUNCHER)
        end = self.string("intent-filter")
        is_launcher = False
        for i, node in enumerate(self.nodes):
            kind = struct.unpack_from("<H", node)[0]
            if kind == START and any(struct.unpack_from("<I", node, at)[0] == launcher for at in self.spots(node)):
                is_launcher = True
            if is_launcher and kind == END and struct.unpack_from("<I", node, 20)[0] == end:
                self.nodes[i + 1 : i + 1] = self.link_filter(True, scheme="https", host=host, pathPrefix="/i/") + self.link_filter(
                    False, scheme="petrumble", host="join"
                )
                return
        raise SystemExit("This app has no launcher.")

    def bytes(self):
        body = write_strings(self.strings)
        body += struct.pack("<HHI", IDS_OF_NAMES, 8, 8 + 4 * len(self.ids)) + struct.pack("<%dI" % len(self.ids), *self.ids)
        body += b"".join(self.nodes)
        return struct.pack("<HHI", self.kind, self.head, self.head + len(body)) + body


def main(source, target, host):
    with zipfile.ZipFile(source) as old, zipfile.ZipFile(target, "w") as new:
        for entry in old.infolist():
            if entry.filename.startswith("META-INF/") and entry.filename.endswith((".SF", ".RSA", ".MF")):
                continue  # The old signature.
            data = old.read(entry)
            if entry.filename == "AndroidManifest.xml":
                manifest = Manifest(data)
                manifest.add_links(host)
                data = manifest.bytes()
            fresh = zipfile.ZipInfo(entry.filename, entry.date_time)
            fresh.compress_type = entry.compress_type
            fresh.external_attr = entry.external_attr
            new.writestr(fresh, data)


if __name__ == "__main__":
    main(*sys.argv[1:])
