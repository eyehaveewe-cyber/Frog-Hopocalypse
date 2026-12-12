extends SceneTree
## Run with a GL display to exercise the pixel checks as well as camera state.
const World = preload("res://scripts/world.gd")
const Data = preload("res://scripts/level_data.gd")
var suite = preload("res://tests/integration.gd").new()
var world := World.new()
var view := SubViewport.new()

func _initialize() -> void:
	view.size = Vector2i(426, 232)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(world)
	world.set_physics_process(false)
	call_deferred("run")

func check_pixels() -> void:
	# Freeze water as well as actors. The two exposures must differ only in focus.
	World.Art.set_simulation_time(0.0, true)
	world.ocean_material.set_shader_parameter("movement_time", true)
	world.background_focus = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var before := view.get_texture().get_image()
	world.background_focus = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var after := view.get_texture().get_image()
	var near := Rect2i(0, 165, 426, 67)
	var far := Rect2i(95, 20, 235, 55)
	suite.check(before.get_region(near).get_data() == after.get_region(near).get_data(), "Frog and near tiles remain pixel-identical")
	suite.check(before.get_region(far).get_data() != after.get_region(far).get_data(), "The distant pyramid and statue are filtered")

func run() -> void:
	var stage := Data.load_json("res://levels/mixed_bill/02.json")
	world.load_level(stage)
	var quad := world.focus_quad
	suite.check(quad.visible, "Perspective play enables background focus")
	if DisplayServer.get_name() != "headless":
		await check_pixels()
	world.set_map_view(true)
	suite.check(not quad.visible, "Map stays sharp")
	world.set_map_view(false)
	suite.check(quad.visible, "Returning to play restores focus")
	world.background_focus = false
	world.load_level(stage)
	suite.check(not quad.visible, "Turning off focus survives a level reload")
	world.load_level(stage, true)
	world.background_focus = true
	suite.check(not quad.visible, "Editor remains sharp even after enabling focus")
	world.load_level(Data.load_json("res://levels/mixed_bill/07.json"))
	var depth: float = quad.material_override.get_shader_parameter("sharp_until")
	var target := world.player.position + Vector3.FORWARD * world.CELL * 5
	suite.check(quad.visible and world.focus_quad == quad and -world.camera.to_local(target).z < depth, "High camera keeps the next five cells clear and reuses a single pass")
	World.Art.compatibility_mode = true
	var fallback := World.new()
	view.add_child(fallback)
	fallback.load_level(stage)
	suite.check(fallback.focus_quad == null, "Android compatibility fallback creates no focus pass")
	print("BACKGROUND FOCUS: %d checks, %d failures" % [suite.checks, suite.failures.size()])
	quit(0 if suite.failures.is_empty() else 1)
