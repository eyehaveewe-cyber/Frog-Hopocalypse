extends SceneTree
## Real Tile Hop inputs at 60 Hz. Capitals hold Long hop, "." waits one input interval.
## Fresh runs visit each checkpoint. Retry paths account for the restarted hazard phase.
const Data = preload("res://scripts/level_data.gd")
const DIR = {"u":Vector2.UP, "d":Vector2.DOWN, "l":Vector2.LEFT, "r":Vector2.RIGHT, ".":Vector2.ZERO}
## Two entrances to the first water crossing, then the checkpoint retry.
const ROUTES = {
	2: {
		"first": "UruUULLUuUuRruUrUUul",
		"alternative": "ULRluUULUuUuRruUrUUul",
		"retry": "UrUUul"
	},
	4: {
		"first": "uuuuurdrrurrruuuUuulllllluulluuulrrrrdurrurUuullluul",
		"alternative": "uuuulllluulluuUuurlrrrrrruulluuulrrrrdurrurUuullluul",
		"retry": "uulluuulrrrrdurrurUulluluul"
	},
	6: {
		"first": "LruuRrruUuulUlrrdRruruUuulLuuuUuulUl",
		"alternative": "LluuLu...duUuuuRuruUuuuRrrdRuuuUuulUl",
		"retry": "UuduUuulUl"
	},
	9: {
		"first": "uuuuuududrrrRrrrduuurrRruluUuluuuuullllllLuulludulul",
		"alternative": "uuuuurrrdRruurrdduuurrRruluUuluuuuullllllLuulludulul",
		"retry": "uuuuullllllLuulludulul"
	}
}
var app: Control
var failed := false

func _initialize() -> void:
	app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	call_deferred("run")

func check(condition: bool, label: String) -> bool:
	if not condition:
		failed = true
		push_error(label)
	return condition

func replay(route: String, label: String) -> bool:
	var world = app.world
	var rules = world.tile_rules
	var linked: bool = app.level.move_with_me
	for index in route.length():
		var action := route[index]
		var begin: Vector2i = world.position_cell(world.player.position)
		var count: int = rules.hop_count
		if linked and index == 4:
			var before: float = world.elapsed
			for tick in 90: world._physics_process(1.0 / 60.0)
			if not check(world.elapsed == before, label + " advanced while idle"): return false
		world.input_vector = DIR[action.to_lower()]
		world.long_hop_input = action != action.to_lower()
		for tick in 26:
			world._physics_process(1.0 / 60.0)
			world.input_vector = Vector2.ZERO
			world.long_hop_input = false
		var accepted: bool = rules.hop_count == count + int(action != ".")
		var message := "%s input %d %s from %s ended %s %s" % [label, index, action, begin, world.result, rules.last_block]
		if not check(accepted and world.result in ["", "LEVEL COMPLETE!"], message): return false
	print("%s   %d hops / %d long / %d pickups / %.2f simulated s" % [label, rules.hop_count, rules.long_hops_used, rules.pickups_collected, world.elapsed])
	return check(world.result == "LEVEL COMPLETE!" and (not linked or rules.beat_count == rules.hop_count), label + " did not finish on the expected clock")

func run() -> void:
	await process_frame
	app.set_process(false)
	app.world.set_physics_process(false)
	app.rule_notices_enabled = false
	app.exit_preview = false
	app.voice.set_enabled(false)
	app.hop_audio.set_enabled(false)
	for number in ROUTES:
		var path := "res://levels/mixed_bill/%02d.json" % number
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		var error: String = Data.validate(data)
		if not check(error.is_empty(), path + " " + error): continue
		var level: Dictionary = Data.normalize(data)
		if not check(Data.reachable(level) and not Data.reachable(level, false), path + " needs a genuine long-hop crossing"): continue
		app.level = level
		app.enter_editor()
		app.playtest()
		await physics_frame
		if not replay(ROUTES[number].first, level.name): continue
		if not check(app.checkpoint_spawn == level.checkpoints[0], level.name + " missed the flag"): continue
		app.retry()
		await physics_frame
		var expected: Vector3 = app.world.cell_position(level.checkpoints[0])
		if check(app.world.player.position.is_equal_approx(expected), level.name + " retry missed flag"):
			replay(ROUTES[number].retry, level.name + " retry")
		app.playtest()
		await physics_frame
		replay(ROUTES[number].alternative, level.name + " alternate")
	quit(1 if failed else 0)
