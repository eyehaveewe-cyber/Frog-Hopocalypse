extends SceneTree
## godot --headless --path game --script res://tests/penny_pitch.gd
const PennyPitch = preload("res://scripts/penny_pitch.gd")
const Data = preload("res://scripts/level_data.gd")
const World = preload("res://scripts/world.gd")
var failures: Array[String] = []
var checks := 0

class Street:
	extends Node3D
	const CELL := 1.8
	var level := {"width":15}
	var result := ""
	func cell_position(p: Array) -> Vector3:
		return Vector3(p[0] - 7, 0, p[1] - 4) * CELL
	func finish(reason: String) -> void:
		result = reason

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if ok: return
	failures.append(message)
	push_error(message)

func check_stage() -> void:
	var level := Data.blank("Two stamps", "nyc", 11, 11)
	level.tiles[4][3] = "wall"
	var spec := {"pos":[3,4], "target":[6,4], "phase":0.54}
	level.pitches = [spec]
	check(Data.validate(level).is_empty(), "A clear crossing with a raised organ is valid")
	for invalid in [{"target":[6,5]}, {"target":[1,4]}, {"period":0.0}, {"phase":1.0}, {"pos":[4,4]}]:
		level.pitches = [spec.merged(invalid,true)]
		check(not Data.validate(level).is_empty(), "Reject malformed or blocked pitch " + str(invalid))
	level.pitches = [spec]
	level.checkpoints = [[7,4]]
	check(not Data.validate(level).is_empty(), "A flag cannot occupy the bounce landing")
	level.checkpoints = []
	var world := World.new()
	root.add_child(world)
	world.set_physics_process(false)
	world.load_level(level)
	world.player.position = world.cell_position(spec.target)
	world.set_map_view(true)
	world._physics_process(0.25)
	world.set_map_view(false)
	world.halted = true
	world._physics_process(0.25)
	check(world.penny_pitch.clock == 0.0 and world.result.is_empty(), "Map and pause stop the throw")
	world.halted = false
	world._physics_process(0.05)
	check(world.result == "SHORTCHANGED!", "Live contact reaches the level result")
	world.load_level(level)
	check(world.penny_pitch.clock == 0.0 and world.result.is_empty(), "A retry restores the starting phase")
	world.free()

func run() -> void:
	check_stage()
	var street := Street.new()
	root.add_child(street)
	for side in [-1, 1]:
		for fps in [30, 60, 120]:
			var pitch := PennyPitch.new()
			street.add_child(pitch)
			var period := 3.2
			var start := 0.08
			pitch.setup(street, [{"pos":[7 - side * 3, 4], "target":[7, 4], "period":period, "phase":start}])
			var act: Dictionary = pitch.acts[0]
			var bounce: Vector3 = Vector3.RIGHT * side * street.CELL
			check(act.targets[0] == Vector3.ZERO and act.targets[1] == bounce, "The bounce lands one tile farther from the organ")
			check(signf(act.launch.x) == -side, "Coin leaves the correct side of the street")
			var hits := [0, 0]
			var valid := true
			var dt: float = 1.0 / fps
			for frame in range(1, roundi(period * fps) + 1):
				var phase := fposmod(start + frame * dt / period, 1.0)
				var place: Vector3 = Vector3.ZERO if phase < 0.70 else bounce
				street.result = ""
				pitch.advance(dt, place, place)
				var first := phase >= 0.55 and phase < 0.62
				var second := phase >= 0.79 and phase < 0.86
				var hit := street.result == "SHORTCHANGED!"
				if hit != (first or second): valid = false
				if hit:
					var slot := 0 if first else 1
					hits[slot] += 1
					if not act.coin.visible or not act.plates[slot].impact.visible or act.plates[1-slot].impact.visible: valid = false
					if not act.coin.position.is_equal_approx(place + Vector3.UP * 0.18): valid = false
					# The opposite stamp and air over either stamp stay safe.
					street.result = ""
					pitch.advance(0.0, bounce - place, bounce - place)
					pitch.advance(0.0, place + Vector3.UP, place + Vector3.UP)
					if not street.result.is_empty(): valid = false
			check(valid and hits[0] > 0 and hits[1] > 0, "Only visible strikes can hit at %d Hz facing %d" % [fps,side])
			check(act.coin.position.is_equal_approx(pitch.hand_position(act, start)), "Replay returns the coin to the throwing hand")
			pitch.free()
	var instant := PennyPitch.new()
	street.add_child(instant)
	instant.setup(street, [{"pos":[4,4], "target":[7,4], "phase":0.58}])
	var edge := Vector3.RIGHT * street.CELL * 0.52
	street.result = ""
	instant.advance(0, edge, edge)
	check(street.result.is_empty(), "Just outside the painted stamp is safe")
	instant.advance(1.0/60.0, edge, -edge)
	check(street.result == "SHORTCHANGED!", "A sweep through a live plate hits")
	street.free()
	print("Penny pitch checks: %d, failures: %d" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
