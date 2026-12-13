# Behind the Garden | Hopán level debrief
December 13, 2026. Private version-1 editor file. No campaign, build, published site, or save was replaced.

## What I tried
The original Hopán brief emphasized small lethal critters moving independently. The New York study found plenty of traffic but little need to change direction. Behind the Garden makes a single block into a deliberate choice: take a wide U-shaped detour south and around the community garden, or take a much shorter cut through fourteen freely wandering roaches. No traffic, keys, moves, or new hazard behavior. The garden is contiguous but has irregular interior islands so the critters bounce in different directions. The detour mostly has two lanes of path width.

I kept the comparison on a 25 × 23 grid. A larger ladder of streets would have tested size again, and the recent Missed the Ferry study already tried multiple traffic and market routes. I used a split-and-rejoin layout (Levelwright 05-01), rather than those. I did not verify how early the exit can be seen from the starting camera; “visible from the stoop” is not a claim of this build.

## Construction and evidence
Version-1 JSON uses the existing NYC theme, floor, wall, path, spawn at (5,6), exit at (13,6), and roach wander mode. The roach speed range is 0.95–1.72 world units/second. Coordinates are zero-based x,z. Static four-neighbor BFS excluding walls finds 18 steps through the whole map and 48 if the garden interior (x7–17, z9–17) is excluded. These are static distances, not predicted human times.

Native engine: Godot 4.7.2, [Frog-Hopocalypse source](https://github.com/eyehaveewe-cyber/Frog-Hopocalypse/tree/4fdc9b6e5e74f22e1d6f1da26706638dd8ca07eb). The scene loaded this exact JSON through the editor’s Import function, then Playtest. The test supplied only directional movement to reach ordered tile centers; it did not teleport, stop, or move the hazards. At a 60 Hz simulation it tried eight pre-departure waits: 0, 45, 90, 135, 180, 240, 300, 360 frames. Retry returned to the original start. No input was written to existing save data.

| Route | Waypoints including goal | Result |
| --- | --- | --- |
| Around the block | (5,20) → (20,20) → (20,6) → (13,6) | 8/8 clears, 1,274 active movement frames per clear (~21.2 simulation seconds). |
| Garden cut | (5,11) → (11,11) → (12,11) → (12,6) → (13,6) | 5/8 clears, 452 active frames (~7.5 seconds); the other three attempts died on real wanderer contact at (8,11) or (12,11). |

These are one route strategy at a few starting phases, not human difficulty odds, mobile performance, or proof the long route can never meet a roach. No rendered walkthrough or physical iPhone check. The first native import emitted an editor settings-cache warning; editor JSON import and playtest completed. The next check, if the map is used, is visual legibility of the split at touch size, not more timed repetitions.

Open Level editor → Import → Open JSON file → Playtest. It imports as an unsaved copy, leaving your authored levels alone.
