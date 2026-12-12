extends SceneTree
## The runner steers through ordinary world collisions at 60 physics ticks/s.
## Integers are idle frames on dry ground. Coordinates are steering targets.
const World = preload("res://scripts/world.gd")
const Data = preload("res://scripts/level_data.gd")
const DT := 1.0/60
const ROUTES := {
	1: [[10,19],[10,13],87,[10,9],[8,9],26,[10,9],[10,3],[9,3],[9,1]],
	3: [[5,16],[6,16],16,[6,12],[10,12],[10,10],28,[10,5],[9,5],[9,2],[4,2],[4,1]],
	5: [[13,19],[12,19],108,[12,16],[9,16],[9,13],[5,13],[5,4],[12,4],[12,1]],
	8: [[12,21],[12,18],[13,18],[13,13],[8,13],[8,11],[6,11],[6,2],[9,2],[9,1],[10,1]]
}
# A retry restores the flag but starts the hazards from phase zero.
const RETRIES := {
	1: [70,[10,9],[10,2],[9,2],[9,1]],
	3: [36,[10,5],[9,5],[9,2],[4,2],[4,1]],
	5: [[5,13],[5,4],[12,4],[12,1]],
	8: [[6,11],[6,2],[9,2],[9,1],[10,1]]
}
var bad := 0

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for number in ROUTES:
		await play(number, ROUTES[number])
		await play(number, RETRIES[number], true)
	quit(1 if bad else 0)

func play(number: int, steps: Array, from_flag: bool = false) -> void:
	var data := Data.load_json("res://levels/mixed_bill/%02d.json" % number)
	if data.is_empty():
		push_error("Invalid stage %d" % number)
		bad += 1
		return
	var world := World.new()
	root.add_child(world)
	world.set_physics_process(false)
	world.load_level(data)
	if from_flag:
		world.restore_checkpoints(data.checkpoints)
		world.player.position = world.cell_position(data.checkpoints[0])
		world.fit_camera()
	await physics_frame
	await physics_frame
	for step in steps:
		var wait := step is int
		var target: Vector3 = world.player.position if wait else world.cell_position(step)
		for frame in range(step if wait else 360):
			var offset: Vector3 = target - world.player.position
			if not wait and offset.length() < 0.045: break
			world.input_vector = Vector2.ZERO if wait else Vector2(offset.x,offset.z).normalized()
			world._physics_process(DT)
			if not world.result.is_empty(): break
		if not world.result.is_empty() or world.player.position.distance_to(target)>0.08: break
	if world.result != "LEVEL COMPLETE!" or world.claimed_checkpoints.size() != 1:
		push_error("Did not clear %s with flag. %s at %s" % [data.name, world.result, world.position_cell(world.player.position)])
		bad += 1
	else:
		print("PASS ", data.name, " retry" if from_flag else "", " ",snapped(world.elapsed,.01)," s")
	world.free()
