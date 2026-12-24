# Monster Garden Roguelite (working title TBD)

Design documents and a greybox prototype for a mobile creature-collector roguelite: raise monsters in a safe garden, train them for competitions they play out themselves, and decide which ones to risk. In lethal cups, losers "go to the Heap".

## Contents

| File | What it is |
| --- | --- |
| [docs/GDD.md](docs/GDD.md) | Main game design document: vision, core loops, monsters, competitions, fusion, Renown, online, economy, tech, roadmap, risks |
| [docs/Monster-Bible.md](docs/Monster-Bible.md) | Monster families, art style, parts, balance matrix, evolution forms and the design process |
| [docs/images/](docs/images/) | Snapshots of the doc's diagrams (core loop, roadmap, monster anatomy) |
| [game/](game/) | Playable Godot 4 greybox of the MVP loop, plus a headless balance report. See [game/README.md](game/README.md) |

## Source of truth

The files in `docs/` are Markdown exports of the live, editable Claude Doc:
https://claude.ai/code/artifact/fd62f03d-a152-4187-b97a-3f281c91c8ec

Edit the live doc, then re-export to update this repo. The diagrams are live drawings in the doc; the PNGs here are snapshots taken at export time.
