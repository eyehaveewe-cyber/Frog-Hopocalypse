extends SceneTree
## Real movement and hazards, with ordinary held directions, brake, jump and grind.
const World = preload("res://scripts/world.gd")
const Data = preload("res://scripts/level_data.gd")
const DT := 1.0 / 60
const DIRECTION := {
	"wait": Vector2.ZERO, "brake": Vector2.ZERO, "up": Vector2.UP,
	"left": Vector2.LEFT, "right": Vector2.RIGHT,
}
var world: Node3D
var failures := 0
var ice_frames := 0
var peak_height := 0.0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1
	else:
		print("PASS ", message)

func play(level: String, route: String, actions: Array) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://levels/mixed_bill/" + level + ".json"))
	var invalid := Data.validate(data)
	if not invalid.is_empty() or not Data.reachable(data):
		push_error("Invalid stage " + level + " " + invalid)
		failures += 1
		return
	world = World.new()
	root.add_child(world)
	world.set_physics_process(false)
	world.load_level(Data.normalize(data))
	await physics_frame
	await physics_frame
	ice_frames = 0
	peak_height = 0
	var grind := route == "elevated"
	world.grind_input = grind
	for command in actions:
		world.input_vector = DIRECTION[command[0]]
		world.brake_input = command[0] == "brake"
		for frame in range(command[1]):
			world.long_hop_input = command.size() > 2 and frame == command[2]
			world._physics_process(DT)
			if world.journey.on_ice: ice_frames += 1
			peak_height = maxf(peak_height, world.player.position.y)
			if not world.result.is_empty(): break
		if not world.result.is_empty(): break
	var label := "%s via %s" % [data.name, route]
	check(world.result == "LEVEL COMPLETE!", "%s reaches gate (%s at %s)" % [
		label, world.result, world.journey.grid_point(world.player.position)])
	check(world.claimed_checkpoints.size() == (0 if route == "upper cups" else 1),
		label + " takes the expected flag line")
	if level == "07":
		check(ice_frames > 600, label + " has over ten seconds of ice")
	else:
		check(world.journey.rails_used == int(grind), label + " uses intended crossing")
		check(world.journey.ramps_used == 1 and peak_height > 2.5, label + " clears the wall")
	print(label, " ", world.elapsed, "s, ice=", ice_frames, ", peak=", peak_height)
	world.free()

func run() -> void:
	# Commands are [control, held frames, optional frame of jump press].
	# Corners with grit allow direct turns. On bare ice the frog needs to brake before turning.
	await play("07", "cart and flag", [
		["wait", 32], ["up", 206], ["right", 309], ["wait", 27],
		["up", 277], ["left", 257], ["up", 130]])
	await play("07", "upper cups", [
		["wait", 69], ["up", 277], ["brake", 16], ["right", 350], ["brake", 16],
		["up", 247], ["wait", 51], ["left", 257], ["up", 130]])
	# The rail takes longer but ignores traffic. At street level, time all
	# four lanes and jump the cart as it cuts across the approach to the ramp.
	await play("10", "elevated", [
		["left", 53], ["brake", 28], ["up", 318], ["brake", 28],
		["right", 183], ["brake", 28], ["up", 182], ["brake", 28], ["left", 123, 72]])
	await play("10", "street", [
		["wait", 66], ["right", 53], ["brake", 28], ["up", 284], ["brake", 28],
		["right", 96, 72], ["brake", 28], ["up", 182], ["brake", 28],
		["wait", 27], ["left", 123]])
	print("MIXED CITY ROUTES: %d failures" % failures)
	quit(1 if failures else 0)
