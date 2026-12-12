"""Author the two Mixed Bill city stages using the City's existing map vocabulary."""
import json
from pathlib import Path

from build_city_journey import blank, lane, prop, rect, sign, skater, tree

LEVELS = Path(__file__).resolve().parents[1] / "game" / "levels" / "mixed_bill"


def fixture(level, kind, x, y, rotation=0):
    level["objects"].append(dict(id=f"{kind}-{x}-{y}", type=kind, pos=[x, y],
                                 rotation=rotation, solid=True))


def buildings(level, footprints):
    for x0, y0, x1, y1, height in footprints:
        bounds = [x0, y0, x1, y1]
        rect(level, bounds, "wall")
        level["city_journey"]["buildings"].append(dict(rect=bounds, height=height))


def paint(level, cells, color):
    for x, y in cells:
        level.setdefault("tile_colors", {})[f"{x},{y}"] = color


def salt_the_corners():
    d = blank("Salt the Corners", 25, 31, [6, 27], [8, 3], "walk")
    d["district"] = "SALT THE CORNERS  •  MUNICIPAL RINK"
    d["hint"] = "Brake on the tan patches or carve around the skaters."
    d["description"] = "Take the narrow line under the cups or slip behind the cart. Turn north past the pair, then left to the gate."

    # A broken S made of ice. No walkable perimeter. Dry grit at the inside
    # corners lets the player turn on contact without reversing momentum.
    rect(d, [1, 1, 23, 29], "water")
    for area in [[4, 25, 8, 29], [3, 17, 9, 25], [5, 16, 19, 21],
                 [15, 10, 21, 20], [14, 8, 19, 11], [6, 6, 17, 9],
                 [7, 3, 9, 7], [5, 2, 11, 4]]:
        rect(d, area, "floor")
    rect(d, [10, 17, 14, 18], "water")
    # The southern lane is wide enough to pass the hook of the cart.
    # The northern line skips the flag and rewards committing to all three cups.
    d["sideshow"] = [
        dict(type="cart", path=[[9, 19], [13, 19], [13, 21], [16, 21]], speed=3.25, phase=.24),
        *[dict(type="cup", pos=[x, 16], period=3.2, phase=p)
          for x, p in [(10, .69), (12, .45), (14, .21)]],
        *[dict(type="cup", pos=[x, 5], period=2.8, phase=p)
          for x, p in [(7, .05), (8, .39), (9, .72)]]]
    journey = d["city_journey"]
    journey["ice"] = [dict(rect=[1, 1, 23, 29])]
    journey["islands"] = [dict(rect=r) for r in [
        [4, 26, 8, 29], [4, 18, 6, 19], [17, 18, 19, 20],
        [17, 8, 19, 9], [7, 7, 8, 8], [5, 2, 11, 4]]]
    # Spectator piers lie across a full cell of open water. Their lamps
    # mark the two ends of the speed skaters’ circuit without occupying it.
    for pier in [[1, 18, 1, 26], [11, 23, 14, 24], [23, 12, 23, 18]]:
        rect(d, pier)
        journey["islands"].append(dict(rect=pier))
    for x, y in [(1, 18), (1, 26), (14, 24), (23, 13), (23, 18)]:
        tree(d, [x, y])
    for x, y in [(1, 22), (1, 24), (11, 24), (23, 16)]:
        fixture(d, "pillar", x, y)
    prop(d, "bench", [1, 20], -90)
    prop(d, "bench", [1, 23], -90)
    prop(d, "bench", [23, 15], 90)
    prop(d, "newsstand", [12, 24], 90)
    prop(d, "pizza_cart", [13, 23], 180)
    buildings(d, [[1, 1, 3, 6, 4.6], [13, 1, 17, 3, 3.5], [19, 2, 23, 5, 5.6],
                  [2, 10, 6, 13, 3.7], [9, 11, 12, 13, 2.6], [11, 25, 14, 29, 3.4],
                  [17, 24, 22, 27, 4.8]])
    # Two pairs sweep the entire first and last cuts, with the dance circle
    # between them. Each pair shares a loop and cannot overtake its partner.
    for name, loop, speed in [
            ("south", [[2.75, 24], [9.25, 24], [9.25, 22], [2.75, 22]], 4.5),
            ("west", [[14, 5.75], [14, 9.25], [11, 9.25], [11, 5.75]], 3.7)]:
        for index in (0, 2):
            skater(d, f"{name}-{index}", loop[index:] + loop[:index], speed, index)
            d["objects"][-1]["ice_skater"] = True
    d["park_encounters"] = [dict(id="centre-pair", kind="ice_duet",
                                  pos=[18, 14], radius=4.7, phase=.7)]
    d["checkpoints"] = [[18, 19]]
    for pos in [[4, 29], [8, 29], [4, 18], [19, 20], [19, 8], [5, 2], [11, 2]]:
        tree(d, pos)
    for pos in [[4, 26], [8, 26], [6, 3], [10, 3]]:
        fixture(d, "pillar", *pos)
    prop(d, "pizza_cart", [4, 27], -90)
    prop(d, "bench", [8, 28], 90)
    prop(d, "bench", [18, 20])
    prop(d, "newsstand", [11, 4], 90)
    prop(d, "bench", [5, 4])
    for pos in [[3, 17], [9, 17], [21, 20], [21, 10], [6, 9]]:
        prop(d, "traffic_cone", pos)
    sign(d, d["spawn"], "North, then right. Shift brakes on ice. Tan patches give you grip.")
    sign(d, [6, 18], "Right through the cups or around the cart. Watch where it turns.")
    sign(d, [18, 19], "North past the pair, then left. Let a skater clear the curve before you follow.")
    sign(d, [16, 8], "Turn left. Look for an open cup lane to the north.")
    return d


def fare_beater():
    d = blank("Fare Beater", 29, 39, [13, 35], [15, 4], "skate")
    d["district"] = "FARE BEATER  •  LAST TRAIN"
    d["hint"] = "Hold Grind on the blue approach or cross at street level. Take the gold ramp at speed."
    d["description"] = "Choose the elevated rail or the street. Bank right, launch north over the wall and catch the last train."
    # The rail heads away from the launch. A timed ground crossing can beat
    # the detour. A central tollbooth separates the two approach lanes.
    for area in [[9, 31, 18, 37], [7, 26, 11, 32], [15, 26, 19, 32],
                 [7, 20, 19, 26], [7, 14, 11, 19], [15, 14, 19, 19],
                 [9, 14, 25, 17], [20, 10, 24, 18], [14, 2, 25, 6]]:
        rect(d, area)
    for area in [[1, 12, 6, 19], [1, 26, 6, 32], [20, 19, 27, 20],
                 [21, 26, 27, 30], [7, 9, 16, 13], [16, 1, 20, 1]]:
        rect(d, area, "water")
    buildings(d, [[2, 2, 6, 6, 6.1], [8, 2, 12, 4, 4.5], [2, 7, 5, 10, 3.8],
                  [12, 18, 14, 19, 1.8], [12, 27, 14, 29, 2.4],
                  [23, 32, 26, 36, 5.1], [2, 34, 6, 36, 4.8],
                  [25, 10, 27, 12, 3.4]])
    for row, direction, speed, spacing, offset, vehicles in [
            (25, 1, 6.5, 13, 2.5, ["taxi", "sedan"]),
            (24, -1, 5.2, 14, 8, ["truck", "sedan"]),
            (22, 1, 7.2, 12, 5.5, ["bus", "taxi"]),
            (21, -1, 6.6, 14, 3.0, ["taxi", "truck"])]:
        lane(d, row, [1, 27], direction, speed, spacing, offset, vehicles)
    d["crossings"] = [16, 18]
    d["city_journey"]["rails"] = [
        {"entry": [10, 30], "from": [10, 27], "to": [10, 19], "exit": [10, 16], "height": 2.6}]
    d["city_journey"]["ramps"] = [
        {"from": [22, 12], "to": [22, 10], "rise": .9, "landing": [22, 6]}]
    # The pavement marks two genuinely different fare lines and the two
    # ends of the jump. Matching amber caps distinguish the clearance wall.
    paint(d, [(10, y) for y in range(27, 33)] + [(10, y) for y in range(15, 20)], "70b5ff")
    paint(d, [(16, y) for y in range(26, 33)] + [(16, y) for y in range(15, 21)], "ffab79")
    paint(d, [(x, 23) for x in range(7, 20, 2)], "efdb9e")
    paint(d, [(22, y) for y in range(4, 17)], "ffcb61")
    paint(d, [(x, 8) for x in [20, 21, 23, 24]], "ffc161")
    for x, y in [(11, 37), (15, 37), (8, 29), (19, 29), (8, 17), (19, 18), (14, 3), (24, 3)]:
        fixture(d, "pillar", x, y)
    for x, y in [(12, 36), (14, 36), (14, 4), (14, 5)]:
        fixture(d, "decoration", x, y)
    for pos in [[9, 37], [18, 37], [7, 27], [19, 27], [7, 14], [25, 14], [15, 2], [25, 6]]:
        tree(d, pos)
    for pos in [[11, 30], [15, 30], [11, 26], [15, 26], [21, 11], [23, 11], [21, 6], [23, 6]]:
        prop(d, "traffic_cone", pos)
    prop(d, "bench", [9, 35], -90)
    prop(d, "newsstand", [17, 35], 90)
    prop(d, "trash_can", [18, 34])
    prop(d, "pizza_cart", [24, 17], 90)
    prop(d, "bench", [25, 15], 90)
    prop(d, "newsstand", [24, 2])
    prop(d, "bench", [21, 2])
    prop(d, "mailbox", [16, 6])
    d["sideshow"] = [
        dict(type="cart", path=[[9, 32], [16, 32], [16, 34], [17, 34]], speed=4.6, phase=.14),
        dict(type="cart", path=[[17, 14], [17, 17], [21, 17], [21, 15]], speed=4.3, phase=.38),
        *[dict(type="cup", pos=[17, y], period=3.0, phase=p)
          for y, p in [(3, .10), (4, .43), (5, .76)]]]
    # Cut off the two outer edges of the last passage. The cups are the
    # final beat, with a safe brake strip after landing and before the gate.
    rect(d, [17, 2, 17, 2], "water")
    rect(d, [17, 6, 17, 6], "water")
    skater(d, "closing-lap", [[19, 5.8], [19, 2.2], [20, 2.2], [20, 5.8]], 4.4, 1)
    d["checkpoints"] = [[16, 16]]
    sign(d, d["spawn"], "Left for the blue rail. Right for the street. Jump the cart or cross behind it.")
    sign(d, [10, 30], "Hold G or Grind along the blue approach. Stay on the rail above traffic.")
    sign(d, [16, 28], "Cross two lanes at a time. Brake on the yellow median or ride a clear gap.")
    sign(d, [16, 16], "Right to the gold strip. Turn north and build speed for the ramp.")
    sign(d, [22, 13], "Keep pushing north. Let the ramp launch you, then brake and turn left.")
    sign(d, [22, 4], "Left for the last train. Pick a cup or jump it.")
    return d


if __name__ == "__main__":
    LEVELS.mkdir(parents=True, exist_ok=True)
    for filename, level in (("07.json", salt_the_corners()), ("10.json", fare_beater())):
        # Keep terrain legible in reviews and edits, one line per row.
        terrain = level.pop("tiles")
        header = json.dumps(level, ensure_ascii=False, indent=2)[:-2]
        rows = ",\n".join("    " + json.dumps(row, separators=(",", ":")) for row in terrain)
        (LEVELS / filename).write_text(header + ',\n  "tiles": [\n' + rows + "\n  ]\n}\n", encoding="utf-8")
