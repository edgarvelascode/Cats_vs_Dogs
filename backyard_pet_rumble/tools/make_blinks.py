"""Draws head_blink.png for every pet: head.png with the eyelids down.
Run from backyard_pet_rumble: python3 tools/make_blinks.py"""
from collections import Counter, deque

from PIL import Image

OUTLINE = (58, 22, 38)
PUPIL = (43, 15, 32)
## A spot in the dark of each eye that can close.
EYES = {
	"axel": [(235, 236), (430, 210)], "bandit": [(190, 194), (380, 194)], "biscuit": [(190, 254), (375, 250)],
	"boulder": [(145, 148), (320, 146)], "bubbles": [(200, 268)], "cinder": [(212, 211), (392, 208)],
	"crumbs": [(158, 196), (330, 196)], "echo": [(140, 235), (342, 232)], "fizz": [(292, 256), (456, 252)],
	"flurry": [(210, 188), (385, 186)], "iggy": [(190, 206), (365, 206)], "marmalade": [(170, 183), (340, 180)],
	"matilda": [(172, 283), (340, 282)], "midas": [(240, 316), (446, 304)], "monty": [(145, 150), (335, 150)],
	"nibbles": [(210, 270), (375, 268)], "nine": [(185, 262), (355, 260)], "nip": [(180, 254), (335, 252)],
	"patches": [(225, 308)], "peanut": [(250, 172), (410, 170)], "petunia": [(148, 165), (322, 163)],
	"pocket": [(200, 210), (365, 208)], "rattles": [(258, 260), (418, 252)], "sniffles": [(200, 290), (355, 290)],
	"tiny": [(165, 154), (332, 154)], "twinkle": [(240, 308), (410, 304)], "velvet": [(180, 194), (350, 192)],
}


def close(head: Image.Image, spot: tuple[int, int], is_socket: bool) -> int:
	"""Fills the eye around `spot` with the color of the skin next to it."""
	pixels = head.load()
	unlike = lambda at, color: max(abs(a - b) for a, b in zip(pixels[at], color))
	near = sorted(((x, y) for x in range(-30, 31) for y in range(-10, 31)), key=lambda at: abs(at[0]) + abs(at[1]))
	spot = next((spot[0] + x, spot[1] + y) for x, y in near if unlike((spot[0] + x, spot[1] + y), PUPIL) < 3)
	ring = [(spot[0] + x, spot[1] + y) for x in range(-62, 63) for y in range(-56, 64) if abs(x) > 50 or abs(y) > 46]
	around = Counter(pixels[at] for at in ring if 0 <= at[0] < head.width and 0 <= at[1] < head.height)
	skin = next(color[:3] for color, count in around.most_common() if color[3] == 255 and color[:3] not in (OUTLINE, PUPIL))
	eye, waiting = {spot}, deque([spot])
	while waiting:
		x, y = waiting.popleft()
		for at in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
			if at in eye or unlike(at, OUTLINE) < 9 or is_socket and unlike(at, skin) < 20:
				continue
			eye.add(at)
			waiting.append(at)
	top, bottom = min(y for x, y in eye), max(y for x, y in eye)
	eye |= {(x + a, y + b) for x, y in eye for a in (-1, 0, 1) for b in (-1, 0, 1)}
	for x, y in eye:
		# The lashes, and a lid that catches some light lower down.
		color = OUTLINE
		if (x, y + 5) in eye:
			color = tuple(int(c * (0.8 if y < top + (bottom - top) * 0.62 else 0.92)) for c in skin)
		pixels[x, y] = color + (255,)
	return len(eye)


if __name__ == "__main__":
	for pet, spots in EYES.items():
		head = Image.open(f"pets/{pet}/head.png").convert("RGBA")
		print(pet, [close(head, spot, pet == "rattles") for spot in spots])
		head.save(f"pets/{pet}/head_blink.png", optimize=True)
