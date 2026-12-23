# Backyard Pet Rumble

A one-on-one pet fighting game for PC and phones, grown out of Cats vs Dogs.
Pick one of 12 pets for a single fight, a fight between two people, or the
tournament: a climb of eight fights that ends with Bandit the raccoon.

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

Esc pauses. On a touchscreen, a thumb stick and buttons appear.

Quick beats Heavy, Heavy beats Guard, and Guard beats Quick.
Quick and Toss also work during a hop. Tosses that meet knock each other down.

## Where things are

- `core/` has the rules of a fight. It draws nothing, so matches can run in tests.
  `ladder.gd` holds the tournament: who waits on each post, how hard they fight and what is saved.
- `pets/` has one folder per pet. Edit `biscuit.tres` or `marmalade.tres` in Godot to tune life, speed and attacks.
  `pet_rig.gd` holds the poses for every kind of attack, and `pet_limb.gd` bends a painted leg to reach its paw. Pictures hold two pixels for each drawing unit.
- `fight/` shows a fight: movement, effects and sound.
- `ui/` has the menu, the tournament ladder, life bars and touch buttons.
- `input/controls.gd` lists every key and gamepad button.

## Tests

```
godot --headless -s tests/run_tests.gd
godot --headless -s tests/run_tests.gd -- balance
```

The second one also plays 600 computer matches at each difficulty and prints who wins.

## Art and sound

- The pets are original drawings made for this game.
- The bark, growl, hiss and meow come from Cats vs Dogs. Check that they may be sold before a store release.
- The font is Lilita One, under the SIL Open Font License (`art/lilita_one_license.txt`).
