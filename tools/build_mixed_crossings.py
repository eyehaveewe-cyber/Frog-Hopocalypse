"""Author the continuous acts of Mixed Bill. Coordinates are in editor cells."""
import json
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "game/levels/mixed_bill"


class Stage:
    def __init__(self, number, name, theme, size, spawn, gate, flag, hint):
        self.number = number
        self.w, self.h = size
        self.grid = [["wall" if x in (0, self.w - 1) or y in (0, self.h - 1) else "floor"
                      for x in range(self.w)] for y in range(self.h)]
        self.data = dict(version=1, name=name, theme=theme, width=self.w, height=self.h,
                         spawn=spawn, exit=gate, checkpoints=[flag], draw_distance=22,
                         hint=hint, objects=[], tile_colors={}, tiles=self.grid)

    def bar(self, y, *openings, tile="wall"):
        for x in range(1, self.w - 1):
            self.grid[y][x] = "path" if x in openings else tile

    def patch(self, x1, y1, x2, y2, tile, tint=None):
        for y in range(y1, y2 + 1):
            for x in range(x1, x2 + 1):
                self.grid[y][x] = tile
                if tint:
                    self.data["tile_colors"][f"{x},{y}"] = tint

    def obj(self, kind, *points, **info):
        items = self.data["objects"]
        for point in points:
            items.append(dict(id=f"act{self.number}_{kind}_{len(items)}", type=kind,
                              pos=point, **info))

    def prop(self, variant, *points, rotation=0):
        self.obj("city_prop", *points, variant=variant, rotation=rotation,
                 solid=variant not in ("manhole", "traffic_cone"))

    def patrol(self, start, end, speed):
        self.obj("roach" if self.data["theme"] == "nyc" else "critter", start,
                 behavior="patrol", waypoints=[end, start], speed=speed)

    def cup(self, pos, period, phase):
        self.data.setdefault("sideshow", []).append(dict(type="cup", pos=pos, period=period, phase=phase))

    def cart(self, speed, phase, *path):
        self.data.setdefault("sideshow", []).append(dict(type="cart", path=path, speed=speed, phase=phase))

    def road(self, y, direction, speed, spacing, offset, vehicles, **extra):
        self.bar(y, tile="road")
        self.data.setdefault("traffic", []).append(dict(row=y, direction=direction, speed=speed,
                                                       spacing=spacing, offset=offset,
                                                       vehicles=vehicles.split(), **extra))

    def write(self):
        rows = self.data.pop("tiles")
        OUT.mkdir(exist_ok=True, parents=True)
        text = json.dumps(self.data, indent=2, ensure_ascii=False)[:-2]
        text += ',\n  "tiles": [\n' + ",\n".join("    " + json.dumps(row) for row in rows) + "\n  ]\n}\n"
        (OUT / f"{self.number:02d}.json").write_text(text, encoding="utf-8")


def market():
    s = Stage(1, "One Bad Wheel", "nyc", (17, 21), (8, 19), (9, 1), (8, 9),
              "Watch the skid marks. Cut behind the cart as it turns.")
    # The cart hooks north across the middle. Right stays close to its tail,
    # left avoids the first turn but meets the same cart on its return.
    s.patch(5, 17, 11, 18, "path", "f2dcba")
    s.bar(16, 5, 6, 8, 10, 11)
    s.bar(14, 5, 6, 10)
    s.patch(1, 15, 2, 19, "wall")
    s.patch(14, 16, 15, 19, "wall")
    s.cart(3.6, .055, (12, 17), (8, 17), (8, 15), (4, 15))
    s.prop("pizza_cart", (4, 18), (12, 15))
    s.prop("newsstand", (12, 19), (3, 17))
    s.prop("traffic_cone", (7, 18), (9, 18), (4, 13), (11, 13))
    s.prop("manhole", (6, 15), (10, 17), (5, 10))
    s.data["crossings"] = [5, 10]
    s.road(12, 1, 6.8, 11, 4, "taxi sedan")
    s.road(11, -1, 5.8, 12, 8, "truck taxi")
    s.patch(6, 9, 10, 9, "path", "bfece1")
    s.prop("bench", (3, 9), (13, 9))
    s.bar(8, 6, 10, 11)
    s.patch(7, 5, 9, 6, "wall")
    s.patch(1, 3, 3, 7, "wall")
    s.patch(13, 3, 15, 7, "wall")
    s.patch(4, 7, 12, 7, "path", "f2dcba")
    s.cart(4.4, .31, (5, 5), (5, 7), (11, 7), (11, 5))
    s.bar(4, 5, 10, 11)
    s.patrol((4, 3), (12, 3), 4.2)
    s.prop("dumpster", (4, 5), (12, 5))
    s.prop("mailbox", (6, 1), (11, 1))
    s.obj("tree", (2, 2), (14, 2), (2, 10), (14, 10))
    s.write()


def river():
    s = Stage(3, "Two Logs Short", "honduras", (17, 23), (5, 21), (4, 1), (10, 10),
              "Ride the current sideways. The last two logs run against each other.")
    s.patch(4, 18, 6, 21, "path", "fae5bc")
    s.bar(19, 4, 5, 8, 9, 10)
    s.patrol((10, 18), (3, 18), 4.5)
    # Odd gaps at the wrap are intentional. One bank requires a side transfer.
    for y, velocity, length, starts in [
        (17, 3.5, 3.7, [1, 7, 13]), (13, -3.8, 3.3, [2, 8, 14]),
        (7, 3.3, 3.9, [1, 7, 13]), (6, -3.6, 3.9, [3.5, 10.5, 15.5])]:
        s.bar(y, tile="water")
        s.obj("log", *((x, y) for x in starts), direction=1 if velocity > 0 else -1,
              length=length, speed=abs(velocity))
    s.bar(15, 6, 7, 10, 11, 12)
    s.patch(6, 14, 7, 14, "path", "f5d080")
    s.cup((6, 15), 3.5, .02)
    s.cup((7, 15), 3.5, .48)
    s.bar(11, 5, 9, 10, 11)
    s.patch(9, 9, 11, 10, "path", "a8dfda")
    s.patch(6, 8, 7, 10, "water")
    s.patch(13, 8, 15, 10, "water")
    s.patrol((8, 8), (12, 8), 3.8)
    s.bar(4, 4, 5, 9, 10)
    s.patrol((5, 3), (11, 3), 4.6)
    s.obj("tree", (1, 20), (3, 21), (12, 20), (15, 21), (2, 16), (14, 16),
          (2, 12), (14, 12), (3, 10), (1, 9), (2, 5), (14, 5), (1, 2), (12, 2), (15, 1))
    s.obj("pillar", (2, 1), (6, 1), (3, 9), (12, 9), (8, 20))
    s.obj("decoration", (7, 21), (4, 16), (13, 14), (14, 3), (11, 5))
    s.obj("backdrop", (1, -9), backdrop_kind="moss_tree", backdrop_scale=76, backdrop_distance=460)
    s.obj("backdrop", (15, -11), backdrop_kind="heron", backdrop_scale=61, backdrop_distance=410)
    s.write()


def block_party():
    s = Stage(5, "Keep the Change", "nyc", (19, 25), (13, 23), (12, 1), (9, 13),
              "One dot marks the first landing. Two mark the bounce.")
    s.patch(11, 21, 15, 23, "path", "f4dbbb")
    s.patch(1, 20, 7, 23, "wall")
    s.bar(20, 12, 13, 15)
    s.patrol((15, 22), (15, 19), 4.9)
    s.prop("newsstand", (9, 22), (16, 23), (16, 19))
    s.prop("pizza_cart", (10, 23), (4, 14))
    s.prop("traffic_cone", (11, 21), (14, 19), (4, 16), (13, 16))
    s.data["pitches"] = [
        dict(pos=[9, 20], target=[12, 20], period=3.1, phase=.21),
        dict(pos=[10, 5], target=[6, 5], period=2.75, phase=.48)]
    s.data["crossings"] = [5, 9, 12]
    s.road(18, -1, 7.2, 10.8, 4, "taxi sedan", jam=dict(stopped=1.2, moving=3.2, phase=.2))
    s.road(17, 1, 6.4, 11.6, 6, "sedan truck")
    s.bar(15, 5, 9, 10)
    s.patch(5, 13, 10, 14, "path", "b6e3da")
    s.patch(1, 9, 2, 14, "wall")
    s.patch(16, 9, 17, 14, "wall")
    s.obj("skater", (4, 12), variant=1, speed=5.4,
          route=[dict(pos=p, trick=t) for p, t in
                 [((4, 12), "push"), ((14, 12), "cruise"), ((14, 10), "push"), ((4, 10), "cruise")]])
    s.prop("bench", (6, 11), (12, 11))
    s.prop("manhole", (9, 11), (12, 19), (5, 7))
    s.bar(9, 5, 6, 13)
    s.patch(8, 5, 10, 7, "wall")
    s.cart(5.3, .36, (4, 8), (13, 8), (13, 5), (11, 5))
    s.bar(5, 5, 6, 11, 12, 13)
    s.patch(6, 3, 12, 3, "path", "f4dbbb")
    s.patrol((13, 3), (4, 3), 4.8)
    s.prop("mailbox", (10, 1), (14, 1))
    s.prop("dumpster", (1, 7), (16, 6))
    s.obj("tree", (2, 2), (4, 1), (16, 2), (2, 19), (14, 14), (15, 7))
    s.write()


def temple():
    s = Stage(8, "After You", "egypt", (21, 23), (10, 21), (10, 1), (8, 11),
              "Stop to freeze everything. Spend a few steps in a side alcove to change the timing.")
    s.data["move_with_me"] = True
    # One continuous clock. A longer turn changes both the cup phase and dart arrival.
    s.patch(8, 18, 12, 21, "path", "f5d39a")
    s.bar(19, 8, 12, tile="cheese_wall")
    s.patch(1, 14, 4, 18, "water")
    s.patch(16, 14, 19, 18, "water")
    s.patch(8, 15, 12, 17, "water")
    s.patrol((5, 18), (15, 18), 4.7)
    s.bar(14, 6, 7, 13, 14)
    s.obj("emitter", (5, 15), rotation=270, interval=1.65)
    s.obj("emitter", (15, 16), rotation=90, interval=1.8)
    s.cup((8, 19), 3.2, .13)
    s.cup((12, 19), 3.2, .65)
    s.patch(3, 11, 17, 11, "path", "a6e4d8")
    s.bar(12, 8, 9, 15)
    s.patch(10, 10, 13, 11, "wall")
    s.patrol((4, 10), (9, 10), 4.8)
    s.bar(9, 5, 6, 14, 15, tile="cheese_wall")
    s.patch(8, 5, 12, 8, "wall")
    s.patch(1, 5, 3, 8, "water")
    s.patch(17, 5, 19, 8, "water")
    s.patch(5, 5, 6, 8, "path", "f6c896")
    s.patch(14, 5, 15, 8, "path", "f6c896")
    s.cup((5, 7), 2.75, .11)
    s.cup((6, 7), 2.75, .6)
    s.cup((14, 6), 2.75, .32)
    s.cup((15, 6), 2.75, .81)
    s.obj("emitter", (4, 5), rotation=270, interval=1.6)
    s.obj("emitter", (16, 7), rotation=90, interval=1.5)
    s.bar(4, 6, 14)
    s.patrol((5, 3), (15, 3), 5)
    s.cup((10, 2), 2.6, .25)
    s.obj("pillar", (4, 1), (8, 1), (12, 1), (16, 1), (7, 6), (13, 6),
          (3, 11), (17, 11), (4, 13), (16, 13), (6, 20), (14, 20))
    s.obj("tree", (2, 2), (18, 2), (2, 10), (18, 10), (3, 21), (17, 21))
    s.obj("decoration", (6, 2), (14, 2), (5, 13), (11, 13), (7, 21), (13, 21))
    s.obj("backdrop", (9, -9), backdrop_kind="pyramid", backdrop_scale=94, backdrop_distance=420)
    s.obj("landmark", (1, 5), landmark_kind="osiris", landmark_scale=.72)
    s.obj("landmark", (19, 5), landmark_kind="osiris", landmark_scale=.72)
    s.write()


if __name__ == "__main__":
    for build in (market, river, block_party, temple):
        build()
