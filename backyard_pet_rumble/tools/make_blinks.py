"""Draws head_blink.png and head_scared.png for every pet: head.png with the
eyelids down, and with its eyes wide open.
Run from backyard_pet_rumble: python3 tools/make_blinks.py"""
from collections import Counter, deque
from multiprocessing import Pool

from PIL import Image, ImageDraw, ImageFilter

OUTLINE = (58, 22, 38)
PUPIL = (43, 15, 32)
## How thick the line around an eye is at most.
LINE = 17
## Pets with dark fur around the eyes.
DARK = ("bandit", "petunia", "velvet")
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


def erase(head: Image.Image, spot: tuple[int, int], is_socket: bool, furs: set) -> tuple:
	"""Takes the eye around `spot` away and lets fur grow there. Returns the edges
	of the eye and the color of the fur."""
	pixels = head.load()
	unlike = lambda at, color: max(abs(a - b) for a, b in zip(pixels[at], color))
	near = sorted(((x, y) for x in range(-30, 31) for y in range(-10, 31)), key=lambda at: abs(at[0]) + abs(at[1]))
	spot = next((spot[0] + x, spot[1] + y) for x, y in near if unlike((spot[0] + x, spot[1] + y), PUPIL) < 3)
	ring = [(spot[0] + x, spot[1] + y) for x in range(-62, 63) for y in range(-56, 64) if abs(x) > 50 or abs(y) > 46]
	around = Counter(pixels[at] for at in ring if 0 <= at[0] < head.width and 0 <= at[1] < head.height)
	skin = next(color[:3] for color, count in around.most_common() if color[:3] in furs)
	eye, waiting = {spot}, deque([spot])
	while waiting:
		x, y = waiting.popleft()
		for at in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
			if at in eye or unlike(at, OUTLINE) < 9 or is_socket and unlike(at, skin) < 20:
				continue
			eye.add(at)
			waiting.append(at)
	# The eye goes, and so does the line around it. What is left is one thick curve
	# where the lids meet, as in the other drawings of the face.
	left, right = min(x for x, y in eye), max(x for x, y in eye)
	top, bottom = min(y for x, y in eye), max(y for x, y in eye)
	line = {at for at in (
		(x + a, y + b) for x, y in eye for a in range(-LINE, LINE + 1) for b in range(-LINE, LINE + 1) if a * a + b * b <= LINE * LINE
	) if at not in eye and sum(pixels[at][:3]) < sum(skin) * 0.94 and pixels[at][3] == 255}
	# The fur grows in from the edge, so a patch or a stripe goes on under the eye.
	gone = eye | line
	grown = {}
	waiting = deque()
	for x, y in gone:
		for at in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
			if at not in gone and at not in grown:
				if pixels[at][:3] in furs:
					grown[at] = pixels[at][:3]
					waiting.append(at)
	while waiting:
		x, y = waiting.popleft()
		for at in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
			if at in gone and at not in grown:
				grown[at] = grown[x, y]
				waiting.append(at)
	for at in gone:
		pixels[at] = grown.get(at, skin) + (255,)
	smooth = head.filter(ImageFilter.ModeFilter(9)).load()
	for at in gone:
		pixels[at] = smooth[at]
	return left, top, right, bottom, skin


def close(head: Image.Image, spot: tuple[int, int], is_socket: bool, furs: set) -> None:
	"""Shuts the eye around `spot`."""
	left, top, right, bottom, skin = erase(head, spot, is_socket, furs)
	middle, half = (left + right) / 2, (right - left) / 2 + 3
	deep = min(24, half * 0.42)
	low = top + (bottom - top) * 0.6
	big = Image.new("L", (head.width * 3, head.height * 3))
	pen = ImageDraw.Draw(big)
	for step in range(121):
		t = step / 60 - 1
		x, y = middle + half * t, low + deep * (1 - t * t)
		wide = 3.4 + 3.4 * (1 - t * t)
		pen.ellipse([(x - wide) * 3, (y - wide) * 3, (x + wide) * 3, (y + wide) * 3], fill=255)
	# On dark fur a dark line would be lost.
	ink = OUTLINE if sum(skin) > 300 else tuple(int(c + (255 - c) * 0.45) for c in skin)
	head.paste(Image.new("RGBA", head.size, ink + (255,)), mask=big.resize(head.size, Image.LANCZOS))


def widen(head: Image.Image, spot: tuple[int, int], is_socket: bool, furs: set) -> None:
	"""Opens the eye around `spot` as far as it goes, with a tiny pupil."""
	left, top, right, bottom, skin = erase(head, spot, is_socket, furs)
	x, y = (left + right) / 2, (top + bottom) / 2
	wide = min(62, max(44, (right - left) * 0.56))
	tall = wide * 1.16
	big = Image.new("RGBA", (head.width * 3, head.height * 3))
	pen = ImageDraw.Draw(big)

	def oval(at: tuple, w: float, h: float, color: tuple) -> None:
		pen.ellipse([(at[0] - w) * 3, (at[1] - h) * 3, (at[0] + w) * 3, (at[1] + h) * 3], fill=color + (255,))
	oval((x, y), wide + 9, tall + 9, OUTLINE)
	oval((x, y), wide, tall, (255, 255, 255))
	oval((x + 5, y + 4), wide * 0.3, wide * 0.34, PUPIL)
	oval((x - 1, y - 3), wide * 0.1, wide * 0.1, (255, 255, 255))
	head.alpha_composite(big.resize(head.size, Image.LANCZOS))


def draw(pet: str) -> None:
	head = Image.open(f"pets/{pet}/head.png").convert("RGBA")
	pixels = head.load()
	flat = [color[:3] for color, count in Counter(pixels[x, y] for x in range(head.width) for y in range(head.height)).most_common() if count > 500 and color[3] == 255 and color[:3] not in (OUTLINE, PUPIL)]
	is_dark = pet in DARK
	furs = {color for color in flat if is_dark or sum(color) > 260}
	scared = head.copy()
	for spot in EYES[pet]:
		close(head, spot, pet == "rattles", furs)
		widen(scared, spot, pet == "rattles", furs)
	head.save(f"pets/{pet}/head_blink.png", optimize=True)
	scared.save(f"pets/{pet}/head_scared.png", optimize=True)


if __name__ == "__main__":
	with Pool() as pool:
		pool.map(draw, EYES)
