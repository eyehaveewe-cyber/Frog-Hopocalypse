extends Node3D
## One coin, two landings. The stamped dots name the order even in a still frame.
## Only a lit impact plate can hit a frog, never the coin on its way overhead.
const Art = preload("res://scripts/art.gd")
const RELEASE := 0.20
const STRIKES := [0.55, 0.79]
const LIFT := [0.62, 0.86]
const RADIUS := 0.51
const FUR := Color("67372c")
const PAW := Color("eea369")
const INK := Color("301d32")
const RED := Color("cf3351")
const GOLD := Color("ffb334")
const CREAM := Color("fff1ae")
const TEAL := Color("126070")
const REST := Vector3(0, 0.18, 0)
var world: Node3D
var acts: Array[Dictionary] = []
var clock := 0.0

func setup(owner_world: Node3D, pitches: Array) -> void:
	name = "PennyPitch"
	world = owner_world
	for spec in pitches:
		var origin: Vector3 = world.cell_position(spec.pos)
		var first: Vector3 = world.cell_position(spec.target)
		var side := signf(first.x - origin.x)
		var second: Vector3 = first + Vector3.RIGHT * side * world.CELL
		# Sit on the wall cap, including a taller side perimeter if present.
		origin.y = 1.5 if spec.pos[0] in [0, world.level.width - 1] else 0.60
		var stand := part(self, "BarrelOrgan", origin)
		stand.scale.x = side
		var act := build_organ(stand)
		act.period = float(spec.get("period", 3.2))
		act.phase = float(spec.get("phase", 0.0))
		act.coin = build_coin()
		act.targets = [first, second]
		act.plates = [build_plate(first, 1), build_plate(second, 2)]
		act.launch = hand_position(act, RELEASE)
		acts.append(act)
		pose(act, act.phase)

func advance(delta: float, previous: Vector3, current: Vector3) -> void:
	clock += delta
	for act in acts:
		var phase := fposmod(act.phase + clock / act.period, 1.0)
		pose(act, phase)
		if act.strike < 0: continue
		# Clip the swept movement to the portion where this plate was lit.
		var elapsed: float = (phase - float(STRIKES[act.strike])) * act.period
		var start := current.lerp(previous, minf(1.0, elapsed / delta)) if delta > 0.0 else current
		var center: Vector3 = act.targets[act.strike]
		var nearest := Geometry3D.get_closest_point_to_segment(center, start, current)
		if nearest.y <= 0.65 and Vector2(nearest.x - center.x, nearest.z - center.z).length() <= RADIUS * world.CELL:
			world.finish("SHORTCHANGED!")
			return

func hand_position(act: Dictionary, phase: float) -> Vector3:
	var windup := smoothstep(0.015, 0.15, phase)
	var throw_motion := smoothstep(0.15, RELEASE, phase)
	var recover := smoothstep(0.22, 0.49, phase)
	act.arm.rotation.z = 0.16 + (0.72 * windup - 0.64 * throw_motion) * (1.0 - recover)
	act.head.rotation.z = 0.12 * (windup - throw_motion) - 0.12 * (throw_motion - recover)
	return to_local(act.hand.global_position)

func pose(act: Dictionary, phase: float) -> void:
	var hand := hand_position(act, phase)
	act.crank.rotation.z = -TAU * phase * 2.0
	act.strike = -1
	for i in range(2):
		var plate: Dictionary = act.plates[i]
		var warning := 0.05 if i == 0 else 0.43
		var lit: bool = phase >= STRIKES[i] and phase < LIFT[i]
		plate.impact.visible = lit
		if lit: act.strike = i
		plate.target.visible = not lit
		plate.pulse.visible = phase >= warning and phase < STRIKES[i]
		var scale_up := smoothstep(warning, STRIKES[i], phase)
		plate.pulse.scale = Vector3(1, 1, 1) * lerpf(0.3, 1.0, scale_up)
	var coin: Node3D = act.coin
	coin.visible = phase < LIFT[1]
	var first: Vector3 = act.targets[0] + REST
	var second: Vector3 = act.targets[1] + REST
	if phase < RELEASE:
		coin.position = hand
		coin.rotation.x = 1.15
		coin.scale = Vector3.ONE * (0.50 + 0.13 * smoothstep(0.03, 0.15, phase))
	elif phase < STRIKES[0]:
		var flight := inverse_lerp(RELEASE, STRIKES[0], phase)
		coin.position = act.launch.lerp(first, flight) + Vector3.UP * (5.6 * flight * (1.0 - flight))
		coin.rotation.x = lerpf(1.15, TAU * 2.0, flight)
		coin.scale = Vector3.ONE * lerpf(0.63, 1.0, smoothstep(0.0, 0.25, flight))
	elif phase >= LIFT[0] and phase < STRIKES[1]:
		var bounce := inverse_lerp(LIFT[0], STRIKES[1], phase)
		coin.position = first.lerp(second, bounce) + Vector3.UP * (4.4 * bounce * (1.0 - bounce))
		coin.rotation.x = TAU * bounce
		coin.scale = Vector3.ONE
	else:
		coin.position = first if phase < LIFT[0] else second
		coin.rotation.x = 0.0
		coin.scale = Vector3.ONE

static func part(parent: Node3D, tag: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = tag
	node.position = at
	parent.add_child(node)
	return node

func build_coin() -> Node3D:
	var coin := part(self, "LuckyPenny", Vector3.ZERO)
	Art.cylinder(coin, 0.43, 0.43, 0.14, Vector3.ZERO, GOLD, 12).material_override = Art.mat(GOLD, 0.45)
	for side in [-1, 1]:
		Art.cylinder(coin, 0.33, 0.33, 0.02, Vector3(0, side * 0.075, 0), Color("bd532d"), 12)
		Art.box(coin, Vector3(0.11, 0.02, 0.43), Vector3(0, side * 0.091, 0), CREAM)
		Art.box(coin, Vector3(0.27, 0.02, 0.08), Vector3(0, side * 0.091, 0.18), CREAM)
	return coin

func build_plate(center: Vector3, dots: int) -> Dictionary:
	var plate := part(self, "Stamp" + str(dots), center)
	var radius: float = RADIUS * world.CELL
	Art.cylinder(plate, radius, radius, 0.025, Vector3.UP * 0.045, INK, 16)
	var target := part(plate, "Ready", Vector3.ZERO)
	Art.cylinder(target, 0.80, 0.80, 0.012, Vector3.UP * 0.061, GOLD, 16)
	Art.cylinder(target, 0.66, 0.66, 0.012, Vector3.UP * 0.069, TEAL, 16)
	var pulse := part(plate, "Warning", Vector3.UP * 0.078)
	Art.cylinder(pulse, 0.66, 0.66, 0.007, Vector3.ZERO, RED, 16)
	for dot in range(dots):
		var x := 0.45 * (dot - 0.5 * (dots - 1))
		Art.cylinder(target, 0.16, 0.16, 0.01, Vector3(x, 0.089, 0), CREAM)
	var impact := part(plate, "Impact", Vector3.UP * 0.065)
	Art.cylinder(impact, radius, radius, 0.02, Vector3.ZERO, RED, 16).material_override = Art.mat(RED, 0.85)
	for i in range(6):
		var ray := part(impact, "Flash", Vector3.ZERO)
		ray.rotation.y = i * TAU / 6
		Art.box(ray, Vector3(0.33, 0.09, 0.10), Vector3(0.69, 0.11, 0), CREAM).rotation.z = 0.52
	Art.batch_static(impact, [])
	return {"target":target, "pulse":pulse, "impact":impact}

static func build_organ(stand: Node3D) -> Dictionary:
	Art.box(stand, Vector3(1.38, 0.72, 0.85), Vector3(0, 0.4, 0), RED)
	Art.box(stand, Vector3(1.22, 0.59, 0.06), Vector3(0, 0.4, 0.43), TEAL)
	for y in [0.08, 0.76]:
		Art.box(stand, Vector3(1.53, 0.10, 0.97), Vector3(0, y, 0), GOLD)
	for i in range(-3, 4):
		var height := 0.48 - absf(i) * 0.07
		Art.cylinder(stand, 0.06, 0.075, height, Vector3(i * 0.15, 0.19 + height * 0.5, 0.48), CREAM)
		Art.cylinder(stand, 0.075, 0.075, 0.055, Vector3(i * 0.15, 0.17 + height, 0.48), GOLD)
	var crank := part(stand, "Crank", Vector3(-0.71, 0.5, 0.45))
	Art.box(crank, Vector3(0.07, 0.29, 0.07), Vector3(0, 0.125, 0), INK)
	Art.orb(crank, Vector3.ONE * 0.14, Vector3(0, 0.265, 0.08), CREAM)
	# The organ player leans toward its throwing hand. The whole stand
	# mirrors for the return lane so the face still looks toward the camera.
	var body := part(stand, "Monkey", Vector3(0, 0.82, 0))
	Art.cylinder(body, 0.31, 0.23, 0.54, Vector3(0, 0.28, 0), TEAL)
	Art.cylinder(body, 0.31, 0.32, 0.08, Vector3(0, 0.48, 0), RED)
	for side in [-1, 1]:
		Art.orb(body, Vector3(0.24, 0.26, 0.38), Vector3(side * 0.23, 0.12, 0.18), FUR)
		Art.orb(body, Vector3(0.20, 0.14, 0.22), Vector3(side * 0.23, 0.04, 0.39), PAW)
	Art.orb(body, Vector3(0.16, 0.48, 0.17), Vector3(-0.32, 0.29, 0.02), FUR).rotation.z = -0.42
	Art.orb(body, Vector3.ONE * 0.18, Vector3(-0.42, 0.10, 0.08), PAW)
	for i in range(8):
		var angle := i * 0.49 - 1.45
		var curl := Art.box(body, Vector3(0.11, 0.17, 0.11), Vector3(-0.57 - 0.30 * cos(angle), 0.35 + 0.30 * sin(angle), -0.24), FUR)
		curl.rotation.z = -angle
	var arm := part(body, "Pitch", Vector3(0.21, 0.44, 0.04))
	Art.orb(arm, Vector3(0.55, 0.18, 0.17), Vector3(0.25, 0, 0), FUR)
	Art.orb(arm, Vector3.ONE * 0.21, Vector3(0.54, 0, 0), PAW)
	var hand := part(arm, "CoinGrip", Vector3(0.63, 0.065, 0.14))
	var head := part(body, "Face", Vector3(0, 0.76, 0.03))
	head.rotation.y = 0.34
	Art.orb(head, Vector3(0.83, 0.71, 0.67), Vector3.ZERO, FUR)
	for side in [-1, 1]:
		Art.orb(head, Vector3(0.34, 0.35, 0.18), Vector3(side * 0.41, -0.01, -0.01), FUR)
		Art.orb(head, Vector3(0.21, 0.23, 0.10), Vector3(side * 0.42, -0.01, 0.075), PAW)
		Art.orb(head, Vector3(0.32, 0.38, 0.13), Vector3(side * 0.14, 0.01, 0.28), PAW)
		Art.orb(head, Vector3(0.115, 0.15, 0.09), Vector3(side * 0.14 + 0.024, 0.055, 0.34), INK)
		Art.orb(head, Vector3.ONE * 0.045, Vector3(side * 0.14 + 0.044, 0.09, 0.38), CREAM)
	Art.orb(head, Vector3(0.49, 0.24, 0.21), Vector3(0, -0.13, 0.33), PAW)
	Art.orb(head, Vector3(0.15, 0.08, 0.08), Vector3(0, -0.08, 0.42), INK)
	Art.cylinder(head, 0.25, 0.19, 0.23, Vector3(0, 0.37, 0), RED)
	Art.cylinder(head, 0.26, 0.26, 0.05, Vector3(0, 0.28, 0), GOLD)
	Art.batch_static(stand, [arm, head, crank])
	Art.batch_static(head, [])
	return {"arm":arm, "hand":hand, "head":head, "crank":crank}
