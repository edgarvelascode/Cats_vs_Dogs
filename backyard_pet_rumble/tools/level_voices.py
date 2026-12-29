"""Makes every pet's cries equally loud: the loudest moment of each file goes to
-14 LUFS, with peaks no higher than -2 dB. Needs ffmpeg. For new
cries, not for all of them again. Run from backyard_pet_rumble: python3 tools/level_voices.py"""
import glob
import os
import re
import subprocess
import tempfile
from multiprocessing import Pool

LOUDNESS = -14.0
PEAK = -2.0
## Seconds after which a cry fades out.
LONGEST = {"midas_attack": 0.8}


def loudest(path: str) -> float:
	"""The loudest 0.4 seconds, in LUFS."""
	said = subprocess.run(
		["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af", "adelay=400:all=1,apad=pad_dur=0.6,ebur128", "-f", "null", "-"],
		capture_output=True, text=True).stderr
	return max(float(number) for number in re.findall(r"M:\s*(-?[\d.]+)", said))


def level(path: str) -> str:
	name = os.path.basename(path)
	steps = []
	for start, seconds in LONGEST.items():
		if name.startswith(start):
			steps.append(f"atrim=end={seconds},afade=t=out:st={seconds - 0.15}:d=0.15")
	before = now = loudest(path)
	gain = 0.0
	with tempfile.TemporaryDirectory() as folder:
		result = os.path.join(folder, name)
		# The limiter takes some of the loudness away again, so it goes in turns.
		for _ in range(4):
			if abs(LOUDNESS - now) < 0.4 and (gain or not steps):
				break
			gain += LOUDNESS - now
			chain = ",".join(steps + [f"volume={gain}dB", f"alimiter=limit={10 ** (PEAK / 20)}:level=false:attack=1:release=30"])
			subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-af", chain, "-ar", "44100", "-c:a", "pcm_s16le", result], check=True)
			now = loudest(result)
		if gain:
			with open(result, "rb") as new, open(path, "wb") as old:
				old.write(new.read())
	return f"{name}: {before:.1f} -> {now:.1f}"


if __name__ == "__main__":
	files = sorted(glob.glob("sounds/*_attack*.wav") + glob.glob("sounds/*_hurt*.wav"))
	with Pool() as pool:
		for line in pool.imap(level, files):
			print(line)
