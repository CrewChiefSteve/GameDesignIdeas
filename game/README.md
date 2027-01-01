# Monster Garden greybox

A playable Godot 4 greybox of the MVP loop in [../docs/GDD.md](../docs/GDD.md): hatch, train in Garden Days, risk a monster in a cup, then advance, retire or lose it to the Heap. Placeholder art, no server, and sound only in the Daily Fair minigames.

## Run it

Needs Godot 4.4 or newer (built and tested on 4.7.2; `brew install --cask godot`).

```bash
godot --path game
```

This opens the interactive garden (`play/`). Everything happens on one live screen:

- **Tap** one of the three starter eggs, and tap eggs in the nest three times to crack them.
- **Drag a monster onto a station** to train it (3 actions a day): heavy bag, long haul, puzzle box, hop course, sprint track. The nap spot rests it and the bush forages.
- **Drag food or the ball** from the tray onto a monster to feed it or play.
- **Drag a monster to the cup gate** to see its odds and enter a cup. In a match, tap the track or the Cheer button; in a Brawl you can switch stance mid-fight.
- **Drag two monsters into the fusion bin** to see the fusion odds. Tap the bin to let one back out.
- **Drag a monster to the Daily Fair tent** once a day to play that day's fair game (Heap Dig, Jelly Catch, Egg Wobble, Boulder Shove or Kazoo Choir, in rotation) for a prize. It costs no actions.
- **Drag a monster to the Sanctuary** to retire it. Retirees wear a medal; drop one on a trainee to coach it.
- **Tap** a monster to poke it, its card to rename it, and the market, grove or sanctuary to open them.

- **Tap the AA button** at the top right for display settings: Light, Dark or Same as device, holiday looks on or off, and a slider that makes everything bigger. The slider goes as far as the screen has room for: about 175% on a square handheld, and nothing on a tall narrow phone, where the game already fits edge to edge. Each device keeps its own setting. To try one on a computer: `godot --path game --resolution 720x720 -- --size=1.5`.

The first, menu-driven build is still there:

```bash
godot --path game res://ui/main.tscn
```

The save lives in Godot's user data folder. Market → "Start over" wipes it.

## What's in

| GDD area | In this build |
| --- | --- |
| Monsters | 3 MVP families, 5 stats with grades E–S and levels 0–99, 6 temperaments, 23 traits, hidden Bond |
| Garden Day | 3 AP per monster; train (5 drills), feed, play, rest, forage, spar; Fatigue, Mood, injuries, Prime |
| Evolution | Hatchling → Adult on day 10; the dominant stat reshapes the placeholder body |
| Cups | Bronze (safe), Silver and Gold (lethal); 3 heats; win chance shown before entry |
| Events | Sprint Race and Brawl, both head-to-head, with cheers, a strategy call and one consumable |
| Endings | Death with gravestone and Soul Ember, chosen retirement, end of Prime, Deathless Lineage, Echo traits |
| Onboarding | Bronze never kills; the first monster can't die until you own 3 |
| Fusion v1 | Grade and trait inheritance, family roll with odds shown, Stability, Flawed traits, lineage |
| Renown | Hidden number, titles, breeder's whispers, bad-luck protection every 10 eggs |
| Retirees | Sanctuary, coaching |
| Daily Fair (not in the GDD) | One play per Garden Day, rotating five games. Heap Dig: 3 digs in 9 mounds, duds hint at neighbours, Wits can sniff out a mound. Jelly Catch: 25 seconds of dragging the monster under falling jellies and away from rotten ones; Speed makes it run faster. Egg Wobble: hold and drag to keep an egg balanced on the monster's head through gusts, three eggs, scored on total seconds; Agility calms the wobble. Boulder Shove: tap on a quickening beat to shove a boulder up a ramp while it rolls back, scored on the highest point reached; Power lengthens each shove. Kazoo Choir: hold to hum higher and let go to hum lower, following the choir's note as the song speeds up, until the breath runs out; scored on seconds in tune, and Stamina gives more breath. Prizes: coins, food, Energy Jelly, Pep (+10% to a stat for 3 days or one cup), Spark (permanent +1, 5 per monster), and runt, mystery or prize eggs |

## What's out

Platinum and Legend cups, Apex evolution, Essences and habitat parts, hybrid bodies, Fusion Codex recipes, the Habitat Totem, Ranked and Habitat Showdowns, the server, monetization, sound outside the fair minigames, music, real art. The GDD lists about 30 traits for the MVP; this build has 23.

## Layout

| Path | What it is |
| --- | --- |
| `sim/` | All game rules as pure logic: no nodes, no rendering. Runs headless |
| `sim/data.gd` | Every tuning number. Values the GDD doesn't give are marked `TUNE` |
| `sim/race_sim.gd`, `sim/brawl_sim.gd` | Seeded match sims: `step()` for playback, `run()` for a result |
| `play/screen_size.gd` | Autoload `ScreenSize`: the size setting and how far each screen can go |
| `state.gd` | Autoload `Game`: save file and gameplay RNG |
| `play/` | The interactive garden: live scene, drag and drop, animated matches, all drawn from primitives |
| `ui/` | The first, menu-driven front end over the same rules |
| `sim/fair.gd`, `sim/catch_sim.gd`, `sim/wobble_sim.gd`, `sim/shove_sim.gd`, `sim/hum_sim.gd` | Daily Fair rules: Heap Dig, the reward roll, and the Jelly Catch, Egg Wobble, Boulder Shove and Kazoo Choir sims. Odds are in `sim/data.gd` |
| `play/sfx.gd` | Autoload `Sfx`: minigame sounds, synthesised at startup (no audio files), and the mute button |
| `play/themes.gd` | Every themeable value, and the themes |
| `play/flare.gd` | Themed particles: the shapes, the motions and the caps |
| `play/theme_switcher.gd` | Autoload `ThemeSwitcher`: the A/B chip and picker, in debug builds |
| `tools/balance.gd` | Headless balance report |

## Themes

A theme changes how the game looks, never how it plays. Four scopes each pick their own theme:

| Scope | What it repaints |
| --- | --- |
| `monsters` | Body colours, outlines, rarity glow, and a flare circling rare monsters. Shapes, eyes and mouths stay, because they show family, stats, temperament and mood |
| `overworld` | The garden, its stations, the Great Heap, and a flare drifting over it all |
| `events` | Sprint Race, Brawl and the Daily Fair games, with confetti and hit flares |
| `menus` | Panels, buttons, the top bar, the monster card, messages, and the headers of matches and fair games |

**Dark mode.** Players choose Light, Dark or Same as device (the default) in the Display panel. Light shows the themes the build ships with. Dark swaps in the Dark theme wherever a scope would show Classic, and leaves any other theme alone. That includes looks A and B below, so set Light, and turn holiday looks off, when comparing anything with Classic.

**Holidays.** A holiday theme switches itself on and off by the device's date, both days included:

| Theme | Days | The Heap becomes |
| --- | --- | --- |
| Christmas | 12 December to 2 January | A tree with twinkling lights |
| Halloween | 20 to 31 October | A lit pumpkin |
| Easter | Palm Sunday to Easter Monday (Western Easter) | A painted egg |

Dates are in `play/holidays.gd`. The date is checked at startup and when the player returns to the game. Like Dark, a holiday only replaces Classic, and it goes before Dark. Holiday themes leave the menus out, so those stay Light or Dark. Players can turn off "Holiday looks" in the Display panel.

To preview a holiday, pick its theme behind the dots on the A/B chip or use `--theme=` (both below). To check the dates themselves, pretend it is another day, for that run only (debug builds):

```bash
godot --path game -- --date=2027-03-28
```

The other themes are **Classic**; **Dark**, which covers all four scopes; and **Dusk**, which leaves the menus as they are in Classic.

**Comparing two looks.** Debug builds show an A/B chip on the right edge of every screen. Tap it to flip between look A and look B mid-game. The dots under it choose each look's theme per scope; "Copy the other look here" makes both sides match, so you can then change one scope and test only that. Choices are remembered between runs. Release builds hide the chip and show `Themes.picks`. This compares looks on one device: it doesn't split players into groups or record results.

To start in a given look, for that run only:

```bash
godot --path game -- --theme=dusk
```

```bash
godot --path game -- --theme=monsters:dusk,events:dusk
```

**Adding a theme.** Add an entry to `THEMES` in `play/themes.gd` with only the values it changes; `BASE` lists them all with their Classic look, and a scope the theme leaves out stays Classic. The heap and the flares take a few fixed options:

- **Heap:** `shape` (`mound` or `cone`), `fill`, `layers`, `scraps` and `eyes` colours, a pulsing `glow`, and `twinkle`.
- **Flares** (`heap_flare`, `ambient`, `aura`, `confetti`, `impact`): `shape` (`none`, `puff`, `spark`, `flake`, `leaf`, `heart`, `paper`, `line`), `colors`, `count` (up to 80) and `size` (up to 14). `ambient` also has `drift` and `sway`.

A misspelt setting or an out-of-range value is reported as an error at startup and fails the smoke test. So is menu text with too little contrast against its background (below 4.5 to 1). The older `ui/` build isn't themed.

## Balance report

```bash
godot --headless --path game --script tools/balance.gd
```

Part 1 checks the GDD's target that a 20% stat edge wins about 75% of matches. It then reports Heap Dig results for a random and a careful player at three Wits levels, and Jelly Catch, Egg Wobble, Boulder Shove and Kazoo Choir results for perfect, decent and sloppy bots at three stat levels. Part 2 plays whole careers with a simple bot and reports deaths, champions and cups per career. Add `-- --edge-only` to skip part 2, which takes a few minutes.

## Smoke test

Plays through the main screens on a throwaway save and writes a PNG of each:

```bash
godot --path game -- --smoke --shots=/tmp/shots
```

## Where this build departs from the GDD

- **Matches are head-to-head.** A Sprint Race is two monsters, not a field.
- **Matches are short.** About 20 seconds, not 60–90.
- **The client runs everything.** Quitting mid-heat replays that heat. The server-owned roster belongs to the vertical slice.
- **Crowd Favorite** gives an extra cheer charge, since cheers here are charges with no recharge timer.
- **Opponents don't cheer.** Cheers are the player's edge: about +4 points of win chance per match.
