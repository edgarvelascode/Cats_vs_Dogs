class_name Credits
extends RefCounted
## The words on the credits screen. sounds/credits.md has the links.

## The voices of the hidden pets, the holiday visitors and the undead, who are only
## named once they have joined.
const HIDDEN_VOICES := {
	"Twinkle": "foxen10 (Twinkle)",
	"Cinder": "bevibeldesign (Cinder), NearTheAtmoshphere (Cinder)",
	"Tiny": "Nerdwizard78 (Tiny), Aegersum (Tiny)",
	"Midas": "GrayEpic (Midas), tuxedojeff (Midas)",
	"Sniffles": "JarredGibb, Stillerzzy, ferventtorpor (Sniffles)",
	"Flurry": "celldroid (Flurry), Clagnar (Flurry)",
	"Crumbs": "myswat (Crumbs), jbierfeldt (Crumbs)",
	"Saint Nip": "noisymichael, marissaeschappy (Saint Nip)",
	"Fizz": "fthgurdy (Fizz)",
	"Rattles": "kyles (Rattles), spookymodem (Rattles)",
	"Nine": "freemaster2, Wrenasmir, FreqWincy (Nine)",
	"Bubbles": "OwNathan, scorpion67890, tonsil5, KevinHilt (Bubbles)",
	"Count Nibbles": "LilMati, Breviceps (Count Nibbles)",
	"Patches": "qubodup (Patches), kessir (Patches)",
}
const TEXT := """BACKYARD PET RUMBLE
A game by Edgar

Grown out of Cats vs Dogs

MUSIC
Sideways City by Zane Little Music
Hope Orchestral Battle Music by MintoDog
Children's March Theme, Buy Something! and Battle RPG Theme by CleytonKauffman
Wacky Workings by Fupi
Banana Track by skrjablin
Battle Theme A and Victory Theme by cynicmusic

ANIMAL VOICES
haulaway (Biscuit), ScouseMouseJB (Biscuit)
eZZin (Marmalade), rickismyname (Marmalade)
schreibsel (Monty), xoiziox (Monty)
RICHERlandTV (Peanut), TheKingOfGeeks360 (Peanut, Boulder, Echo and Velvet)
D.jones (Boulder), loganzsound (Echo)
SieuAmThanh (Iggy), iwanPlays (Iggy)
saraonsins (Pocket)
antumdeluge (Matilda)
SilentStrikeZ (Axel), swordofkings128 (Axel)
dinoroki (Petunia), JarredGibb (Petunia)
h_sylvan (Bandit)
%s
Music and voices were given to everyone under CC0,
on OpenGameArt.org and Freesound.org. Thank you!

LETTERING
Lilita One by Juan Montoreano, SIL Open Font License

MADE WITH
Godot Engine, godotengine.org/license"""


static func text() -> String:
	var voices := ""
	for id: String in HIDDEN_VOICES:
		if Ladder.has_joined(id):
			voices += HIDDEN_VOICES[id] + "\n"
	var rows := Array((TEXT % voices).split("\n"))
	return "\n".join(rows.map(func(row: String) -> String: return Style.say(row) if row else ""))
