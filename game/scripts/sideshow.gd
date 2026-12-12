extends Node3D
## The frog is the pea. One simulation clock drives both the warnings and contacts.
const Art = preload("res://scripts/art.gd")
const WARN := 0.25
const DROP := 0.65
const LIFT := 0.90
const CLEARANCE := 0.65
const INK := Color("202035")
const GOLD := Color("ffc748")
const RED := Color("ea4433")
const STEEL := Color("8dd6db")
const CREAM := Color("fff8d4")
var clock := 0.0
var cups: Array = []
var carts: Array = []
var contact_radius := 0.0

func setup(level: Dictionary, world: Node3D) -> void:
	name = "Sideshow"
	contact_radius = world.CELL * 0.48
	var tracks := Node3D.new()
	add_child(tracks)
	for item in level.sideshow:
		if item.type == "cup":
			var cup := build_cup(world.cell_position(item.pos))
			cup.period = float(item.period)
			cup.phase = float(item.get("phase", 0))
			cups.append(cup)
			pose_cup(cup, cup.phase)
		else:
			var points := PackedVector3Array()
			for cell in item.path: points.append(world.cell_position(cell))
			for i in range(1, points.size() - 1):
				paint_skid(tracks, points[i-1], points[i], points[i+1])
			# Bake the return trip too. Each segment has constant velocity.
			for i in range(points.size()-2, -1, -1): points.append(points[i])
			var ends := PackedFloat64Array([0.0])
			for i in range(1, points.size()):
				ends.append(ends[-1] + points[i].distance_to(points[i-1]))
			var cart := {"node": build_cart(), "points": points, "ends": ends,
				"distance": float(item.get("phase", 0)) * ends[-1], "speed": item.speed * world.CELL}
			carts.append(cart)
			roll(cart, 0.0, Vector3.ZERO, Vector3.ZERO, true)
	Art.batch_static(tracks, [], world.CELL * 6)

# Sweep in the moving obstacle's frame. Clip the contact window to ground height
# so that jumping a cart and descending onto it have different outcomes.
func contact(a: Vector3, b: Vector3) -> bool:
	if a.y > CLEARANCE and b.y > CLEARANCE: return false
	if a.y > CLEARANCE: a = a.lerp(b, (a.y - CLEARANCE) / (a.y - b.y))
	elif b.y > CLEARANCE: b = b.lerp(a, (b.y - CLEARANCE) / (b.y - a.y))
	a.y = 0.0
	b.y = 0.0
	return Geometry3D.get_closest_point_to_segment(Vector3.ZERO, a, b).length() < contact_radius

func advance(delta: float, before: Vector3, after: Vector3, airborne: bool) -> String:
	if delta <= 0.0: return ""
	if delta <= 0: return ""
	var last_time := clock
	clock += delta
	var hit := ""
	for cup in cups:
		var start := float(cup.phase) + last_time / float(cup.period)
		var end := float(cup.phase) + clock / float(cup.period)
		pose_cup(cup, fposmod(end, 1.0))
		if airborne: continue
		# Restrict the sweep to the part of this frame where the lip is down.
		for cycle in range(floori(start), floori(end) + 1):
			var down := cycle + DROP
			var up := cycle + LIFT
			if end < down or start >= up: continue
			var a := before.lerp(after, maxf(0.0, (down-start) / (end-start)))
			var b := before.lerp(after, minf(1.0, (up-start) / (end-start)))
			if contact(a - cup.pos, b - cup.pos): hit = "cup"
	for cart in carts:
		if roll(cart, delta, before, after, airborne): hit = "cart"
	return hit

func roll(cart: Dictionary, delta: float, before: Vector3, after: Vector3, airborne: bool) -> bool:
	var points: PackedVector3Array = cart.points
	var ends: PackedFloat64Array = cart.ends
	var travel: float = cart.speed * delta
	var remaining := travel
	var hit := false
	while true:
		var distance: float = cart.distance
		var i := ends.bsearch(distance, false) - 1
		var direction := (points[i+1] - points[i]).normalized()
		var start := points[i] + direction * (distance - ends[i])
		var segment := minf(remaining, ends[i+1] - distance)
		var finish := start + direction * segment
		if not airborne and travel > 0:
			var a := before.lerp(after, 1.0 - remaining / travel)
			var b := before.lerp(after, 1.0 - (remaining - segment) / travel)
			if contact(a - start, b - finish): hit = true
		remaining -= segment
		cart.distance = fposmod(distance + segment, ends[-1])
		if remaining <= 0:
			# Lean into the bend, then slide the tail back in behind the front wheels.
			var previous := (points[i] - points[i-1 if i > 0 else -2]).normalized()
			var next := (points[(i+2) % (points.size()-1)] - points[i+1]).normalized()
			var enter := previous.signed_angle_to(direction, Vector3.UP) * (1.0 - smoothstep(0.0, 0.85, distance + segment - ends[i]))
			var leave := direction.signed_angle_to(next, Vector3.UP) * (1.0 - smoothstep(0.0, 0.85, ends[i+1] - distance - segment))
			var body: Node3D = cart.node
			body.position = finish
			body.rotation.y = atan2(direction.x, direction.z) + 0.5 * (leave - enter)
			body.rotation.z = clampf(0.14 * (enter + leave), -0.25, 0.25) + 0.036 * sin(cart.distance * 8.0)
			return hit
	return hit

func pose_cup(cup: Dictionary, phase: float) -> void:
	var body: Node3D = cup.node
	var warning: Node3D = cup.ring
	var charge := clampf((phase - WARN) / (DROP - WARN), 0.0, 1.0)
	warning.visible = phase >= WARN and phase < DROP
	warning.scale = Vector3.ONE * lerpf(1.0, 0.12, charge)
	var raised := 1.0 - smoothstep(0.55, DROP, phase) + smoothstep(LIFT, 1.0, phase)
	body.position.y = 0.06 + 1.75 * raised
	body.rotation.z = raised * 0.22 * (1.0 - charge)
	body.scale = Vector3.ONE * lerpf(1.0, 0.56 + 0.24 * charge, raised)
	# Link each raised cup to its footprint even when the camera lines up a row.
	cup.guide.visible = raised > 0.1
	cup.guide.position.y = 0.08 + 0.875 * raised
	cup.guide.scale.y = raised

func build_cup(p: Vector3) -> Dictionary:
	var body := Node3D.new()
	add_child(body)
	body.position = p
	Art.cylinder(body, 0.74, 0.46, 0.76, Vector3(0,0.42,0), RED, 12)
	Art.cylinder(body, 0.76, 0.72, 0.12, Vector3(0,0.08,0), INK, 12)
	Art.cylinder(body, 0.81, 0.81, 0.085, Vector3(0,0.13,0), GOLD, 12)
	Art.cylinder(body, 0.65, 0.61, 0.10, Vector3(0,0.38,0), CREAM, 12)
	Art.cylinder(body, 0.50, 0.50, 0.09, Vector3(0,0.79,0), GOLD, 12)
	Art.cylinder(body, 0.35, 0.33, 0.055, Vector3(0,0.86,0), INK)
	Art.orb(body, Vector3(0.35,0.32,0.35), Vector3(0,0.96,0), GOLD)
	# A permanent outline gives the footprint. A second ring closes to a point.
	var hoop := TorusMesh.new()
	hoop.outer_radius = contact_radius
	hoop.inner_radius = contact_radius - 0.13
	hoop.rings = 16
	hoop.ring_segments = 4
	Art.piece(self, hoop, p + Vector3.UP * 0.065, INK)
	var warning := Art.piece(self, hoop, p + Vector3.UP * 0.115, GOLD)
	warning.material_override = Art.mat(GOLD, 0.6)
	var guide := Art.cylinder(self, 0.02, 0.04, 1.75, p, CREAM, 5)
	guide.material_override = Art.mat(CREAM, 0.55)
	return {"node": body, "ring": warning, "guide": guide, "pos": p}

func paint_skid(tracks: Node3D, a: Vector3, p: Vector3, b: Vector3) -> void:
	var u := (a-p).normalized()
	var v := (b-p).normalized()
	if not is_zero_approx(u.dot(v)): return
	# Paired dark tyre tracks in the crook of the turn, with a bright worn centre.
	for lane in [-1, 0, 1]:
		var radius: float = 1.2 + 0.29 * lane
		for j in range(6):
			var angle := (j + 0.5) * PI / 12
			var radial := u * cos(angle) + v * sin(angle)
			var pos := p + (u + v) * 1.2 - radial * radius + Vector3.UP * 0.05
			var strip := Art.box(tracks, Vector3(radius * 0.27,0.018,0.115), pos, GOLD if lane == 0 else INK)
			strip.rotation.y = atan2(radial.x, radial.z)

func build_cart() -> Node3D:
	var body := Node3D.new()
	add_child(body)
	Art.box(body, Vector3(0.8,0.08,1.08), Vector3(0,0.44,0), INK)
	for side in [-1, 1]:
		var x: float = 0.39 * side
		Art.box(body, Vector3(0.08,0.08,1.08), Vector3(x,0.25,0), STEEL)
		Art.box(body, Vector3(0.06,0.88,0.06), Vector3(x,0.65,-0.56), STEEL).rotation.x = -0.22
		for z in [-0.42, 0.42]:
			var bad_wheel: bool = side > 0 and z > 0
			var wheel := Art.cylinder(body,0.16,0.16,0.12,Vector3(x,0.16,z), GOLD if bad_wheel else INK)
			wheel.rotation.z = PI * 0.5
			if bad_wheel: wheel.rotation.y = 0.48
		for z in range(-2, 3):
			Art.box(body,Vector3(0.045,0.44,0.045),Vector3(x,0.64,z*0.26),STEEL)
		for y in [0.57,0.86]:
			var color := RED if y > 0.8 else STEEL
			Art.box(body,Vector3(0.07,0.07,1.12),Vector3(x,y,0),color)
			Art.box(body,Vector3(0.82,0.07,0.07),Vector3(0,y,side*0.53),color)
	Art.box(body,Vector3(1.04,0.12,0.12),Vector3(0,1.08,-0.66),RED)
	Art.box(body,Vector3(0.46,0.55,0.56),Vector3(-0.11,0.75,-0.14),GOLD)
	Art.orb(body, Vector3(0.25,0.96,0.25),Vector3(0.23,0.95,-0.2),CREAM).rotation.z = -0.41
	Art.orb(body, Vector3.ONE*0.46,Vector3(0.02,0.72,0.3),Color("70b83d"))
	Art.batch_static(body, [])
	return body
