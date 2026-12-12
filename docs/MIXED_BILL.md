# Mixed Bill

Open **Levels → Mixed Bill**. The main button starts the first uncleared act. The **+** opens all ten stages for practice from a fresh profile. The previous 36 levels retain their order within their sets, save indices and unlock requirements. Each act has a flag. Reach it to change where a retry starts. Press **R** to retry immediately, or use the retry button after a miss. **F1** or **Rules** explains the current clock and obstacles.

## The route

| Act | What changes | Scripted clear |
| --- | --- | ---: |
| 01 · One Bad Wheel | Cut behind the cart as it hooks out of the market. The two crosswalks offer different traffic gaps. | 12.43 s |
| 02 · Under Which? | You’re the pea. Choose which cup will be raised when you land. Long hops are free. | 8.58 s |
| 03 · Two Logs Short | Let the current carry you across the bank. The last two rows move in opposite directions. | 14.27 s |
| 04 · Three for the Ferry | Both fragment routes cost moves. Each accepted hop advances the patrols. | 52 hops |
| 05 · Keep the Change | Step past the coin’s second landing, cross the signal and cut across the skater’s loop. | 17.50 s |
| 06 · One, Two, Mud | Take three short hops to earn the next long one. Spike balls keep moving while you think. | 15.52 s |
| 07 · Salt the Corners | Brake near the flag or carve past the upper cups. | 20.55 / 23.48 s |
| 08 · After You | Walking advances the whole maze. Stepping into an alcove changes the timing of the next dart and cup. | 14.38 s in motion |
| 09 · The Pea Returns | Every seed buys one leap. Waiting no longer opens a cup. | 52 hops |
| 10 · Fare Beater | Grind above the road or jump the cart and time four lanes. Take the final ramp at speed. | 16.10 / 15.63 s |

Times describe specific automated inputs at 60 physics ticks per second. They exclude menus and do not predict a new player’s pace. The two linked tile routes each took 52 accepted moves on their first test line. An idle interval left hazard time unchanged. The board’s lower line was faster in this run and exposed the rider to traffic. The rail avoided that crossing.

## Reading the obstacles

* Paired skid marks show where the cart turns. It travels out and back. The hazard follows every traversed segment, even across a corner in a single physics step.
* A raised red cup hangs above a dark footprint. Its gold ring shrinks for 40% of the cycle before the cup shuts. The closed interval runs from 65% up to 90% of the cycle. On linked tile stages each accepted hop advances the cup by exactly 0.34 seconds, including a two-cell leap. A blocked attempt advances nothing.
* The organ grinder’s monkey throws a coin at the one-dot plate. It bounces one cell farther onto the two-dot plate. Only the lit impacts count. The first impact starts at 55% of the cycle and the second at 79%. Both last 7%.

The three obstacles use map data. The builders under `tools/build_mixed_*.py` reproduce the ten JSON files. Edit the builder for a permanent change. The editor can load and play these maps but has no placement tools for the new hazards. The fields below are optional and keep the level format at version 1.

```json
{
  "sideshow": [
    {"type":"cart","path":[[12,17],[8,17],[8,15],[4,15]],"speed":3.6,"phase":0.055},
    {"type":"cup","pos":[6,15],"period":3.5,"phase":0.02}
  ],
  "pitches": [
    {"pos":[9,20],"target":[12,20],"period":3.1,"phase":0.21}
  ]
}
```

These are independent examples. For a cart use 2–10 cardinal points on clear terrain and speed in tiles per second. Cups use one dry cell. Seat the organ on an interior wall and leave two adjacent landing cells free. The first is two to five cells across the row from the organ. Avoid the spawn, exit and checkpoints. Periods are in seconds. Phase is a fraction in [0, 1). Cart and organ paths require continuous movement. The organ requires flat terrain.

## Camera and tests

**Depth of field** is saved in the main menu and Pause. The perspective shader reconstructs camera depth from the current frame, leaves the near field untouched and gradually softens more distant surfaces. The raised city camera has a separate focus distance. The overhead map, editor and shader-free compatibility mode bypass the pass. Android web starts in compatibility mode. There is no motion history.

Run `godot --headless --editor --path game --import` on a clean checkout with Godot 4.7.2, then `bash tools/test_mixed_bill.sh`. The tests use temporary profiles. The mixed campaign test checks menus, progress, focus settings and retry state with simulated finish events. The three route suites separately drive movement and collisions through every gate, including alternate paths and flag starts. For the before/after pixel test run `godot --path game --script res://tests/background_focus.gd` with a graphics display. A native OpenGL run found the frog and near tiles pixel-identical and the distant pyramid changed. The headless renderer can only check state.

A human playtest should compare the first cup crossing to the seed crossing. If players repeatedly wait for a frozen cup, make the movement cue more obvious. On ice and board, compare the same approach with the filter on and off. Move the focus boundary farther out if the next landing becomes harder to read.
