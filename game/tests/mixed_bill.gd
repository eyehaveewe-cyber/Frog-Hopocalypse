extends SceneTree
## Exercise the menu and mixed campaign state separately from the route replays.
var app: Control
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		push_error(detail)
		failures += 1

func control(label: String) -> BaseButton:
	for node in app.overlay_box.find_children("*", "BaseButton", true, false):
		if node.text == label: return node
	return null

func run() -> void:
	app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.set_process(false)
	app.world.set_physics_process(false)
	app.set_sound_enabled(false)
	app.completed_stages = []
	app.completed_human_stages = []
	app.mixed_clears = []
	app.seen_rule_ids = []
	app.show_levels()
	var menu = app.overlay_box
	var stages = menu.find_child("Stages_mixed", true, false)
	check(stages != null and not stages.visible, "Fresh profiles see a collapsed set")
	menu.find_child("Expand_mixed", true, false).pressed.emit()
	check(stages.visible and stages.get_child_count() == 10, "All ten acts selectable")
	for i in 10:
		check(not stages.get_child(i).disabled, "No hidden stage locks")
	menu.find_child("Set_mixed", true, false).pressed.emit()
	check(app.mode == "play" and app.campaign_set == "mixed", "Launch on first click")
	check(not app.overlay.visible, "No rule interruption on the first cart")
	app.show_level_rules()
	check(app.world.halted and "bad-wheel-v1" in app.pending_rule_ids, "Rules describes the cart on request")
	app.close_level_rules()
	app.toggle_pause()
	var focus := control("Depth of field")
	check(focus != null and focus.button_pressed, "Focus is on by default")
	focus.button_pressed = false
	app.toggle_pause()
	app.retry()
	check(not app.world.background_focus, "Retry keeps focus preference")
	app.world.finish("CARTED!")
	app.world.result_time = 0.54
	app.update_result_presentation()
	check(app.overlay.visible and app.deaths == 1 and app.mixed_clears.is_empty(), "Quick retry without clear")
	control(app.retry_action_text()).pressed.emit()
	for i in 10:
		await physics_frame
		if app.rule_notice_open: app.close_level_rules()
		check(app.builtin_index == i and app.world.active, "Expected act %d" % (i+1))
		check(app.next_campaign_index() == (i+1 if i < 9 else -1), "Next act after %d" % (i+1))
		if i == 4:
			app.show_level_rules()
			check("penny-v1" in app.pending_rule_ids, "Coin rule available")
			app.close_level_rules()
		app.world.finish("LEVEL COMPLETE!")
		app.world.result_time = 0.87
		app.update_result_presentation()
		check(app.overlay.visible and app.mixed_clears.size() == i+1, "Saved act %d" % (i+1))
		if i < 9:
			check(app.set_start_index("mixed") == i+1, "Resume at next uncleared act")
			control("Next level →").pressed.emit()
	check(app.completed_stages.is_empty() and app.completed_human_stages.is_empty() and not app.tile_mode_unlocked(), "No legacy progress changed")
	app.mixed_clears = []
	app.background_focus = true
	app.load_profile()
	check(app.mixed_clears.size() == 10 and app.set_start_index("mixed") == 0, "Ten clears survive a reload")
	check(not app.background_focus, "Profile preserves depth of field")
	control("Replay Mixed Bill").pressed.emit()
	check(app.builtin_index == 0 and app.campaign_set == "mixed", "Replay starts at act one")
	app.play_builtin(0,"baby")
	check(app.world.sideshow == null and app.world.penny_pitch == null, "Clean return to Baby Mode")
	print("MIXED BILL: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
