# Backyard Pet Rumble

A one-on-one pet fighting game for PC and phones, grown out of Cats vs Dogs.
The start screen has a tile for each way to play: a tournament, a single fight, a
fight between two people, an online fight and a cup for 4 or 8, and training is under Extras. Then you pick from 12
pets, and a map unless it is a tournament, which goes to each rival's home.

There are two tournaments. The Backyard Cup has six fights. The first three
times, a hidden pet waits behind Bandit the raccoon: Twinkle the unicorn, Cinder the
dragon, then Tiny the T. rex. Whoever is beaten there joins the game, and Bandit joins
with Twinkle. After that, Bandit is the last fight. The Grand Rumble is a climb of 12 fights: everyone in the yard, then Midas
the golden phoenix, who is unlocked by winning. Until then the game shows nothing of
a hidden pet. Each one steps out of the dark in a scene at its own home before the fight,
and has a talk about joining after it (`ui/unlock_screen.gd`).

From December 1 to January 6 there is a third tournament, 'Tis the Season to Be Brawly. It has
five holiday visitors: Crumbs, Sniffles, Flurry, Saint Nip and Fizz. Each one that is beaten can
be played until the season is over. The menus are decorated for Christmas, and for New Year's from
December 26. The hats, suits and frames that players earn meanwhile stay with them.

Five undead pets, Rattles, Nine, Bubbles, Count Nibbles and Patches, are never announced. They
wait in an unseen row under Midas on the character screen, where only the picture on the side
shows who is there. `core/crypt.gd` says who they are and which card leads to them.

Whoever wins a Backyard Cup may try the Boss Rush: five tough rivals, one round each, on
one life bar. The daily challenge is two pets and one odd rule, the same for everybody on
that date. Wins open colors and things to wear, and the collar from a tournament can be worn by
the pet that won it. They change nothing but looks.

Extras on the start screen holds Training, the daily challenge, the Scenes page and everyone's wardrobe side by side (`ui/closet_screen.gd`).

**Tag team** (Friends cup, on one device or online): teams of two pets, one long round, swap with E, M, the left trigger or the Swap button. The computer plays empty spots.

**Achievements** live under Extras (`core/badges.gd`); some of them unlock hats and champion belts.

Every tournament, the Boss Rush and the friends cup on one device are saved after each fight. Coming
back to one asks whether to go on (`ui/continue_screen.gd`).

Open this folder in Godot 4.8 or newer and press F5.

## Controls

| | Player 1 | Player 2 | Gamepad (Xbox / PlayStation) |
| --- | --- | --- | --- |
| Move | A, D | Left, Right | Left stick or D-pad |
| Dash | tap A or D twice | tap Left or Right twice | tap twice |
| Hop | W | Up | A / Cross |
| Guard (hold) | S | Down | RB / R1 |
| Toss (3, reloads) | T | K | LB / L1 |
| Quick | F | , | X / Square |
| Heavy | G | . | Y / Triangle |
| Special 1 | H | / | B / Circle |
| Special 2 | toward the rival + H | toward the rival + / | toward the rival + B / Circle |
| Big Move (full meter) | R | L | RT / R2 |

Esc pauses. On a touchscreen, a thumb stick and buttons appear. Settings > Phone buttons
moves them, resizes them, fades them and swaps the hands. In online fights, 1 to 6 say
something. On a gamepad, press the right stick, push it left or right, and press it again.

Quick beats Heavy, Heavy beats Guard, and Guard beats Quick.
Four Quicks in a row leave a pet out of breath for a moment.
After the last round, Quick, Heavy and Special each play a finisher of their own.
Quick and Toss also work during a hop. Tosses that meet knock each other down.

## Where things are

- `core/` has the rules of a fight. It draws nothing, so matches can run in tests.
  `ladder.gd` holds both tournaments: who waits on each post, how hard they fight, which wins unlock whom and what is saved.
  `bracket.gd` holds the friends cup, `rush.gd` the Boss Rush and `daily.gd` the daily challenge with its rules in `twist.gd`.
  `surprise.gd` is what the yard does during a fight, and `combos.gd` lists the combo challenges in Training.
- `pets/` has one folder per pet. Edit a pet's `.tres` file in Godot to tune its life, speed and attacks, or to change what it says.
  `pet_rig.gd` holds the poses for every kind of attack, and `pet_limb.gd` bends a painted leg to reach its paw. Pictures hold two pixels for each drawing unit.
  `manner.gd` has the ways of standing, walking, dashing and hopping (`manner` in a pet's `_rig.tscn`). `tools/make_blinks.py` draws the `head_blink.png` of every pet.
- `fight/` shows a fight: movement, effects and sound, plus the introductions, entrances, finishers and practice lessons.
  `location.gd` lists the places to fight in: a home for every pet (`art/homes/`), where its ladder fight takes place, and four shared ones. `haze.gdshader` pales a place behind the pets.
  `last_blow.gd` is the slow motion of a knockout, `big_title.gd` the name of a Big Move, `round_wipe.gd` what goes across between rounds, and `hit_sounds.gd` picks the sound of a hit.
- `core/finisher_data.gd` lists the kinds of finishers, three for each pet, and `fight/finisher_show.gd` plays them. `core/scenes.gd` knows which scenes and finishers the player has seen, for the Scenes page.
- `core/season.gd` knows the dates and counts what the player did in each season. `KEEP_PETS_AFTERWARDS` lets the visitors stay. For a new year, add rows with that year to the lists in `ui/wardrobe.gd`. `ui/festive.gd` draws the decorations and `ui/frames.gd` the frames. Start the game with `-- date=2026-12-31` to try out a day.
- `ui/` has the start screen, picking pets (`pet_select.gd`) and maps (`place_select.gd`), the tournament ladder, the friends cup, settings, life bars and touch buttons.
  `sound.gd` plays all music and sounds, shakes the phone and remembers the settings.
  `wardrobe.gd` lists the colors and things to wear (`art/wear/`), what opens them and where they go on each head. `dress_screen.gd` is where they are picked. `pet_collar.gd` draws the collars.
  `story_screen.gd` tells the short stories from the pets' `.tres` files.
  `cup_story.gd` plays the opening of each tournament, the first time it is chosen or from the Story buttons.
- `online/online_link.gd` is the line to a player on another device, and `core/lockstep.gd` keeps the two fights the same: only button presses travel. A room with a code stays open for an hour: whoever opened it comes back to the same one, even after the phone closed the game (`user://room.cfg`).
  `rivals.gd` keeps the player's name and the wins and losses against others, on the device only. `invite.gd` shares a link to a room and reads the one that opened the game.
  `cup_link.gd` is the line to an online Friends cup, which `ui/cup_screen.gd` shows. The server keeps the bracket, and each fight gets a room of its own.
  There is one fight at a time. The others in the cup watch it live: `show_watcher.gd` gets the buttons of both players from the server and plays the same fight from them. `show_sender.gd` does the same for a fight against the computer, which takes place on one device.
  `backup.gd` keeps a copy of the progress (`core/progress.gd`) on the server, behind a code that only the player has. `words.gd` lists what a username may not contain.
- `locale/es.po` has the Spanish texts. The English text in the code is the key: `tr("...")` in nodes, `Style.say("...")` elsewhere, and labels translate fixed texts by themselves. A test fails when a text has no translation.
- `tools/add_invite_links.py` runs on the exported Android app, before it is signed, so that the phone opens those links in the game. If the app gets another key, change `SIGNED_WITH` in the server too.
  `online_server/` is the small Cloudflare Worker that introduces two players. Its address, starting with `wss://`, goes in `online/server` in `project.godot` only while the Windows and Android versions are exported. Don't commit it, because this repository is public.
  `cup.js` runs the online cups, `backup.js` the backup codes, and `reports.js` collects reported players on a page at `/reports#KEY`, where they can be banned. The key isn't in this repository.
  When a connection breaks, the server keeps the place free for 25 seconds. The game gets back in by itself, and `lockstep.gd` sends again what got lost.
  Without an address, the Online tile stays hidden. Only players with the same game version can meet.
  The server also shows the game itself at `/play/`, where it can go online as well. `online_server/play/index.html` is that page.
  Export the Web preset, and `tools/make_play_page.py` turns the files into a folder for the server's `public/`. Do that for every version,
  or players in the browser can't meet the others. In any other page, such as a plain web export, the Online tile stays hidden.
  `privacy.js` has the privacy policy (`/privacy`), the page on deleting data (`/delete`) and what Settings > Privacy asks for (`/forget`).
  Set the variable `CONTACT` on the server to the address people can write to. When the server stores something new, change the policy
  and the Data safety form in the Play Console too.
  To try it at home, run `npx wrangler dev` in that folder and start the game twice with `-- server=ws://127.0.0.1:8787`.
- `store/` has the big app icon. It stays out of the game itself.
- `input/controls.gd` lists every key and gamepad button.
- `ui/touch_controls.gd` draws the buttons on a phone. Two people on one phone each get a set on their own half.
  Whoever presses a gamepad button leaves the whole screen to the other.

## Tests

```
godot --headless -s tests/run_tests.gd
godot --headless -s tests/run_tests.gd -- balance
```

The second one also plays 600 computer matches at each difficulty and prints who wins.

`godot --headless res://tests/online_cup.tscn` tests who watches whom in an online Friends cup.
`godot --headless res://tests/ways_in.tscn` presses the buttons from the main screen into every kind of fight, and `ways_out.tscn` goes back out of them: Back, the end of a fight and the end of a cup. Run both before every release.
`tests/same_fights.tscn` plays 56 matches and prints a number that has to be the same in the browser, on a PC and on a phone.
Online, every device works out the fight by itself.

## Making a build

Google Play takes a bundle instead of an app. Export the Android preset for both kinds of phones,
run `tools/add_invite_links.py`, then `tools/make_play_bundle.py`, and sign the result with the upload key
(`jarsigner`). The upload key isn't in this repository. Google signs what players get with a key of its own, so add
that one's fingerprint (Play Console > App integrity) to `VOUCH` in the server, or invitations open the browser first.

Project > Export has presets for the web, Windows, Android and iPhone. Android
needs a keystore of your own for the store. iPhone needs a Mac with Xcode and
an Apple developer team ID in the preset. `.github/workflows/iphone.yml` builds the
iPhone version on one of GitHub's Macs, without a signature, and takes pictures of it in a simulator
(`tests/phone_tour.gd`). `ui/safe_area.gd` keeps buttons away from the camera cutout.

### Voice chat

Friends can talk during a match in a room with a code or in a Friends cup. Voice is off until both turn it on, and
rivals from Find a rival never have it. `online/voice_chat.gd` does the talking, with the addon
[godot-livekit](https://github.com/NodotProject/godot-livekit). It is too big for this repository, and the game runs
without it, but then has no voice:

1. Run the workflow `voice.yml` and download `voice-android.zip` from its run. It has the addon's Android libraries in the form that
   Google Play takes.
2. `python3 tools/get_voice_addon.py voice-android.zip`, before you export.
3. Android: `python3 tools/add_voice_classes.py app.apk talking.apk`, before the app is aligned and signed. Godot's
   complaint that this needs a Gradle build is what this step answers. Phones with 32 bits have no voice.
4. Windows: the three `.dll` files belong next to the game.
5. iPhone: no voice yet. In a browser, there is.

The sound goes through a [LiveKit](https://livekit.io) server. The online server hands out the passes and has to know it:
`LIVEKIT_URL`, `LIVEKIT_KEY` and `LIVEKIT_SECRET`, all three as secrets (`npx wrangler secret put LIVEKIT_SECRET`), never in
this repository. Without them, nobody sees anything of voice. To try it out on one computer, run `livekit-server --dev`
and see `tests/online_voice.gd`.

## Art and sound

- The pets and places are original drawings made for this game.
- Voices and music are CC0. `sounds/credits.md` lists every source.
- The font is Lilita One, under the SIL Open Font License (`art/lilita_one_license.txt`).
