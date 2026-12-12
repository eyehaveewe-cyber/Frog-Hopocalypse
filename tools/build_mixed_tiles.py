"""Build the four hand-drawn Tile Hop stages for Mixed Bill.

S = spawn, X = gate, + = flag, c = cup, F = fragment, s = seed.
T = tree, P = pillar, m = mushroom, o = pottery. Patrols overlay the grid.
Use tests/mixed_tile_routes.gd after changing the map or its timing.
"""
import json
from pathlib import Path

LEVELS = Path(__file__).resolve().parents[1] / "game" / "levels" / "mixed_bill"
TERRAIN = {"~": "water", "#": "wall", **dict.fromkeys(".PTmo", "floor"),
           **dict.fromkeys("=SX+cFs", "path")}
PROPS = {"T": "tree", "P": "pillar", "m": "mushroom", "o": "decoration",
         "F": "hop_fragment", "s": "hop_seed"}
ACCENTS = {"egypt": "bcebe0", "mexico": "ffcc8b", "swamp": "c2e7f8", "honduras": "ffe195"}


def compact(value):
    return json.dumps(value, ensure_ascii=False, separators=(",", ":"))


def write(index, data):
    # Keep each tile row and object on its own line for map diffs.
    lines = []
    for key, value in data.items():
        raw = compact(value)
        if isinstance(value, list) and len(raw) > 90:
            raw = "[\n    " + ",\n    ".join(map(compact, value)) + "\n  ]"
        lines.append("  " + compact(key) + ": " + raw)
    (LEVELS / f"{index:02d}.json").write_text("{\n" + ",\n".join(lines) + "\n}\n", encoding="utf8")


def board(index, title, theme, rules, layout, hint, *, cups=(), backdrops=(),
          landmarks=(), patrols=(), slams=()):
    rows = layout.strip().splitlines()
    w, h = len(rows[0]), len(rows)
    assert all(len(row) == w for row in rows)
    assert all(layout.count(t) == 1 for t in "SX+")
    data = dict(version=1, name=title, theme=theme, width=w, height=h,
                game_mode="tile", move_with_me=index in (4, 9), draw_distance=22,
                rules=dict(long_hop=rules), checkpoints=[], signs=[], objects=[],
                tiles=[[TERRAIN[t] for t in r] for r in rows], tile_colors={})
    if rules == "charged":
        data["rules"]["charge_hops"] = 3

    def obj(kind, pos, **settings):
        ident = f"bill{index:02d}_{kind}_{len(data['objects']) + 1}"
        data["objects"].append(dict(id=ident, type=kind, pos=pos, **settings))

    for y, row in enumerate(rows):
        for x, t in enumerate(row):
            p = [x, y]
            if t == "S":
                data["spawn"] = p
            elif t == "X":
                data["exit"] = p
            elif t == "+":
                data["checkpoints"].append(p)
            if t in "=F":
                data["tile_colors"][f"{x},{y}"] = ACCENTS[theme] if t == "=" else "74bad1"
            if t in PROPS:
                obj(PROPS[t], p)
    assert layout.count("c") == len(cups)
    if cups:
        data["sideshow"] = []
        for x, y, period, phase in cups:
            assert rows[y][x] == "c", (x, y)
            data["sideshow"].append(dict(type="cup", pos=[x, y], period=period, phase=phase))
    for kind, x, scale, distance in backdrops:
        obj("backdrop", [x, -8], backdrop_kind=kind, backdrop_scale=scale, backdrop_distance=distance)
    for kind, x, y, scale, rot in landmarks:
        obj("landmark", [x, y], landmark_kind=kind, landmark_scale=scale, rotation=rot)
    for path in patrols:
        obj("critter", path[0], behavior="patrol", waypoints=path[1:] + [path[0]], patrol_loop=True)
    for pause, path in slams:
        obj("spike_ball", path[0], behavior="slam_patrol", pause=pause, waypoints=path[1:], patrol_loop=True)
    data["hint"] = hint
    data["signs"] = [dict(pos=data["spawn"], text=hint)]
    write(index, data)


if __name__ == "__main__":
    LEVELS.mkdir(parents=True, exist_ok=True)

    # The central pair saves distance but forces a turn before the next crossing.
    board(2, 'Under Which?', 'egypt', 'free', '''
~~~~~~~~~~~~~~~~~
~~~~~P.=X=.P~~~~~
~~~~~.=...=.~~~~~
~~~~~~==.==~~~~~~
~~~~~~~c~c~~~~~~~
~~~~~~~~~~~~~~~~~
~~~T~P==.==P~T~~~
~~o.=========.o~~
~~.===##+##===.~~
~~~.P=.===.=P.~~~
~~~~~c~~~~~c~~~~~
~~~~~~~~~~~~~~~~~
~~~~~=~~~~~=~~~~~
~~~P==.o~o.==P~~~
~~.===##~##===.~~
~~T.=c=====c=.T~~
~~.==~P...P~==.~~
~~~=~~~=.=~~~=~~~
~~~~~~~~~~~~~~~~~
~~~c~~~c~c~~~c~~~
~~T=.P.=.=.P.=T~~
~~~===========~~~
~~~~~.o.S.o.~~~~~
~~~~~~~~~~~~~~~~~
''',
        'The frog is the pea. A shrinking ring means the cup is coming down.',
        cups=[(3, 19, 3.6, 0.13), (7, 19, 3.6, 0.46), (9, 19, 3.6, 0.81), (13, 19, 3.6, 0.42),
              (5, 15, 3.4, 0.36), (11, 15, 3.4, 0.86), (5, 10, 3.2, 0.05), (11, 10, 3.2, 0.55),
              (7, 4, 3.1, 0.28), (9, 4, 3.1, 0.78)],
        backdrops=[('pyramid', 3, 87, 425), ('osiris', 14, 80, 395)],
        landmarks=[('sphinx', 1, 3, 0.72, -20), ('sphinx', 15, 3, 0.72, 20)],
        patrols=[[(4, 7), (12, 7)]])

    # Both ferries merge at the flag before the next collection court.
    board(4, 'Three for the Ferry', 'mexico', 'fragments', '''
###################
#T.o###P.X.P###o.T#
##..=###.=.###=..##
#T..============.T#
#.#..#...##...#..o#
#..#.=~~~~~~~=.#..#
#####~#######~#####
#T.o.=.~#o#~.=.PoT#
##.===F==.===.==.##
#o.=.##.==F.##.F..#
##.F.#P..#..P#.==.#
#T.=...F.....F.=.T#
#o.#####P=P#####.o#
###======+======###
###===##.=.##===###
###=~~~~~#~~~~~=###
~~~~~~~~~#~~~~~~~~~
~~~=~~~~~#~~~~~=~~~
###=~~~~~#~~~~~=###
#o.F..##...###.=.T#
#T.==.P#o..P..=F..#
##..===F==.=F==..##
#o.##..##F##..##.o#
##.F==.P#.#P.==F.##
#T..#==..=..==#..T#
####..===S===..####
###################
''',
        'Each triangle costs a beat. Collect three per crossing.',
        patrols=[[(3, 23), (6, 23)], [(15, 23), (12, 23)], [(10, 21), (3, 21)], [(11, 21), (14, 21)],
                 [(7, 8), (2, 8)], [(3, 9), (3, 11)], [(15, 11), (15, 8)], [(13, 11), (10, 11)], [(5, 3), (13, 3)]],
        slams=[(2, [(5, 13), (5, 14)]), (3, [(13, 13), (13, 14)])])

    # Spend the opening charge on a spike dodge or carry it to the bank.
    board(6, 'One, Two, Mud', 'swamp', 'charged', '''
~~~~~~~~~~~~~~~~~~~
~~~~~~~T..X.m~~~~~~
~~~~~..===.==m~~~~~
~~..==..~~T.=.~~~~~
~~T.=.#.~~~~=~~~~~~
~~~m=~~~~~~~=~~~~~~
~~~~~~~~~~~~~~~~~~~
~~~~=~~~~~~~=~~m~~~
~~..===.~~~.=..=.~~
~~T...===.=.=.#=T~~
~~~~m#.=====+===.~~
~~~~~.==~~#.m~#=.~~
~~~~~~=~~~~~~~.=m~~
~~~~~~~~~~~~~~~~~~~
~~~~~~=~~~~~~~~=~~~
~~~T..=~~m..~~.=.~~
~~m.===.===..===T~~
~~~==#...#==..#m~~~
~~~=.m~~T..=..~~~~~
~~~=~~~~~~~=~~~~~~~
~~~~~~~~~~~~~~~~~~~
~~~=~~~~T~~=~~~~~~~
~~.=..==.===..m~~~~
~~T.===.##..=.T~~~~
~~~~m.==S===.~~~~~~
~~~~~~~~~~~~~~~~~~~
''',
        'Take three short hops to refill. Watch the spike tracks.',
        slams=[(1, [(3, 22), (6, 22)]), (2, [(11, 22), (11, 24)]),
               (2, [(3, 16), (6, 16)]), (1, [(11, 17), (13, 17)]),
               (2, [(4, 8), (4, 9)]), (1, [(13, 8), (15, 8)]),
               (1, [(4, 3), (7, 3)]), (2, [(12, 5), (12, 2)])],
        patrols=[[(5, 23), (7, 23)], [(8, 16), (13, 16)], [(6, 10), (10, 10)], [(9, 2), (11, 2)]],
        backdrops=[('moss_tree', 1, 90, 415), ('heron', 14, 65, 350)],
        landmarks=[('heron', 1, 12, 0.62, -12), ('moss_tree', 17, 4, 1.0, 38)])

    # Each cup advances a fifth or sixth of its cycle per accepted hop.
    board(9, 'The Pea Returns', 'honduras', 'powerup', '''
~~~~~~~~~~~~~~~~~~~~~~~
~~P..X.P~~~~~~~~~~~~~~~
~~.====.T~~~~~~~~o..P~~
~~==#..==.~~~~~~~..T~~~
~~.====##.~~~~T..~~~~~~
~~.#P.==..~c.=.==..T~~~
~~...#...c~c.##=#s..~~~
~~T.===.=.~~.=.P..o~~~~
~~~~~~P.T~~~T.====..T~~
~~~~~~~~~~~~~#P##=##.~~
~~~~P..T~~~~~.=..+.#.~~
~~~~~o.~~~~~~#c#P#c#.~~
~~~~~~~~~~~~~~~~~~~~~~~
~~~~~~~~~~~~~~=~~~=~~~~
~~~~~~~~~~~~~.=P.T==.~~
~~~~~~~~~~~~..====.sT~~
~~~~~T.P~~~~=..##==..~~
~~P.....s=~c==.##.#=.~~
~~~~=====c~c..s===.=.~~
~~T.##.#..~~...o.#.T~~~
~~.=s..#=.~~~P...T~~~~~
~~o.#===.T~~~~~~~~~~~~~
~~~.==S..~~~~~~~~~~~~~~
~~~~~~~~~~~~~~~~~~~~~~~
''',
        'A seed buys one leap. The cups move with you.',
        cups=[(9, 18, 1.7, 0.24), (11, 17, 1.7, 0.78), (11, 18, 1.7, 0.38),
              (14, 11, 2.04, 0.22), (18, 11, 2.04, 0.72),
              (11, 5, 1.7, 0.09), (11, 6, 1.7, 0.59), (9, 6, 1.7, 0.32)],
        patrols=[[(4, 18), (8, 18)], [(12, 18), (15, 18)], [(17, 15), (13, 15)],
                 [(17, 8), (14, 8)], [(13, 5), (18, 5)], [(6, 4), (3, 4)], [(6, 2), (3, 2)]],
        slams=[(2, [(17, 17), (17, 15)]), (3, [(15, 8), (18, 8)]), (2, [(7, 6), (7, 5)])],
        landmarks=[('heron', 4, 11, 0.7, 28), ('moss_tree', 0, 8, 0.8, 0), ('heron', 18, 22, 0.8, -20)])
