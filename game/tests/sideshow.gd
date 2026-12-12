extends SceneTree
const Data = preload("res://scripts/level_data.gd")
const World = preload("res://scripts/world.gd")
const CUP = {"type":"cup", "pos":[5,5], "period":1.7, "phase":0.0}
const CART = {"type":"cart", "path":[[2,5],[5,5],[5,2]], "speed":3.0}
var suite = preload("res://tests/integration.gd").new()
var world := World.new()

func _initialize() -> void:
	root.add_child(world)
	world.set_physics_process(false)
	call_deferred("run")

func fresh(item: Dictionary, tile := false, linked := false) -> Dictionary:
	var d := Data.blank("Fairground", "mexico", 11, 11)
	d.spawn = [5,6]
	d.game_mode = "tile" if tile else "hopan"
	d.move_with_me = linked
	d.sideshow = [item.duplicate(true)]
	world.load_level(d)
	return d

func ticks(n: int, hz := 60.0) -> void:
	for i in n: world._physics_process(1.0 / hz)

func run() -> void:
	var d := fresh(CART)
	d.sideshow.append(CUP)
	suite.check(Data.validate(JSON.parse_string(JSON.stringify(d))) == "", "Portable cart and cup data validate")
	for bad in [
		null, [null], [{}], [{"type":"cup", "period":1.36}], [{"type":"cart", "path":[[1,1]]}],
		[{"type":"cup", "period":1, "pos":[3,3]}], [CUP, CUP], [CUP.merged({"phase":1},true)],
		[CUP.merged({"phase":-0.1},true)], [CUP.merged({"period":NAN},true)], [CUP.merged({"pos":[1.5,2]},true)],
		[CART.merged({"path":[[2,5],[5,2]]},true)], [CART.merged({"speed":INF},true)],
		[CART.merged({"path":[[2,5],[2,5]]},true)], [CART.merged({"other":true})]
	]:
		d.sideshow = bad
		suite.check(Data.validate(d) != "", "Reject invalid sideshow " + str(bad))
	d.sideshow = [CART]
	d.game_mode = "tile"
	suite.check(Data.validate(d) != "", "Carts require continuous movement")
	d.game_mode = "hopan"
	d.tiles[5][4] = "water"
	suite.check(Data.validate(d) != "", "Every cart segment needs a dry track")
	d.tiles[5][4] = "floor"
	for key in ["spawn", "exit", "checkpoint", "checkpoints"]:
		var blocked := d.duplicate(true)
		blocked[key] = [[4,5]] if key == "checkpoints" else [4,5]
		suite.check(Data.validate(blocked) != "", "No cart on " + key)
	world.halted = true
	ticks(12)
	world.halted = false
	world.set_map_view(true)
	ticks(12)
	world.set_map_view(false)
	suite.check(world.sideshow.clock == 0, "Pause and map freeze the cart")
	var cart: Node3D = world.sideshow.carts[0].node
	var start := cart.position
	ticks(60)
	suite.check(cart.position.is_equal_approx(world.cell_position([5,5])), "Cart reaches the marked elbow")
	ticks(60)
	suite.check(cart.position.is_equal_approx(world.cell_position([5,2])), "Cart reaches its far end")
	ticks(120)
	suite.check(cart.position.is_equal_approx(start), "Cart retraces both segments")
	world.player.position = world.cell_position([4,5])
	ticks(50)
	suite.check(world.result == "CARTED!" and world.death_cause == "cart", "Cart collision resolves in live play")
	fresh(CART)
	var bend := world.cell_position([5,5])
	suite.check(world.sideshow.advance(1.6, bend, bend, false) == "cart", "Sweep follows the elbow, not a diagonal chord")
	fresh(CART)
	var high := bend + Vector3.UP * 0.7
	suite.check(world.sideshow.advance(1.6, high, high, false) == "", "A high ollie clears the bend")
	fresh(CUP)
	var cup: Dictionary = world.sideshow.cups[0]
	world.player.position = bend
	ticks(28)
	var early: float = cup.ring.scale.x
	ticks(32)
	suite.check(cup.ring.visible and early > cup.ring.scale.x and world.result.is_empty(), "Warning contracts safely before impact")
	ticks(8)
	suite.check(world.result == "CAUGHT!" and world.death_cause == "cup" and cup.node.position.y < 0.1, "The dropped cup catches the frog")
	fresh(CUP)
	ticks(94)
	world.player.position = bend
	ticks(24)
	suite.check(world.result.is_empty(), "Pass while the cup lifts and resets")
	for rate in [30, 60, 120]:
		fresh(CUP, true, true)
		ticks(rate, rate)
		suite.check(world.sideshow.clock == 0, "Linked idle holds at %d Hz" % rate)
		for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.LEFT]:
			world.tile_rules.request(direction, false)
			ticks(ceili(rate * 0.5), rate)
		suite.check(is_equal_approx(world.sideshow.clock, 1.7) and world.result.is_empty(), "Five linked hops produce one cycle at %d Hz" % rate)
	fresh(CUP.merged({"phase":0.65}, true), true, true)
	world.tile_rules.request(Vector2i.UP, false)
	ticks(24)
	suite.check(world.result == "CAUGHT!", "An ordinary hop into the cup fails")
	fresh(CUP.merged({"phase":0.65}, true), true, true)
	world.tile_rules.request(Vector2i.UP, true)
	ticks(24)
	suite.check(world.result.is_empty() and world.position_cell(world.player.position) == Vector2i(5,4), "An airborne long hop clears a closed cup")
	fresh(CUP.merged({"phase":0.55, "pos":[5,4]}, true), true, true)
	world.tile_rules.request(Vector2i.UP, true)
	ticks(24)
	suite.check(world.result == "CAUGHT!", "Landing in a closed cup fails")
	fresh(CUP, true)
	ticks(60)
	suite.check(is_equal_approx(world.sideshow.clock, 1.0), "Real-time Tile Hop cups advance at rest")
	world.load_level(Data.blank())
	suite.check(world.sideshow == null, "Loading a legacy level removes the sideshow")
	print("SIDESHOW: %d checks, %d failures" % [suite.checks, suite.failures.size()])
	quit(0 if suite.failures.is_empty() else 1)
