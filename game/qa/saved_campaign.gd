extends SceneTree
## Separate native process to exercise the production startup path, including real file I/O.
const Game = preload("res://main.gd")
const Prefs = preload("res://data/preferences.gd")
const SAVE := "user://after_class.cfg"
var failures := PackedStringArray()

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)

func _run() -> void:
	if not "--isolated-save-fixture" in OS.get_cmdline_user_args() or FileAccess.file_exists(SAVE):
		push_error("Use tests/run-godot-test.sh with a fresh, isolated data directory.")
		quit(1)
		return
	var legacy := ConfigFile.new()
	for subject: String in ["Math", "Music", "Literature", "French"]:
		legacy.set_value("stamps", subject, true)
	legacy.set_value("audio", "enabled", false)
	legacy.set_value("input", "touch_overlay", false)
	if legacy.save(SAVE) != OK:
		push_error("Could not initialize the legacy save fixture")
		quit(1)
		return
	var scene := load("res://main.tscn") as PackedScene
	var game := scene.instantiate() as Game
	root.add_child(game)
	await process_frame
	check(game.cleared.count(true) == 4, "Legacy subject stamps did not survive")
	check(game.corridor.floor_index == 1, "Legacy floor must be first unfinished floor")
	check(not game.sound_on and not game.input_router.controls.touch_enabled, "Legacy audio/touch preferences")
	check(game.corridor.can_enter(3) and not game.corridor.can_enter(5), "Legacy out-of-order stamps must preserve next-door gating")
	root.remove_child(game)
	game.free()

	var prefs := Prefs.new(true)
	var preview_path := Prefs.save_path_for_page("/school-game/pr/17/godot/")
	check(preview_path != SAVE and preview_path == Prefs.save_path_for_page("/school-game/pr/17/godot/index.html"), "Preview URL variants must use one distinct save")
	check(preview_path != Prefs.save_path_for_page("/school-game/pr/18/godot/"), "Each PR needs its own campaign")
	check(Prefs.save_path_for_page("/school-game/godot/") == SAVE, "Published game must retain existing saves")
	var preview := Prefs.new(true, preview_path)
	preview.earn_stamp("Test")
	preview.reset_campaign()
	check(Prefs.new(true).has_stamp("Math"), "Resetting the preview affected the live game")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(preview_path))
	prefs.set_floor(99)
	prefs.set_equipped(99)
	prefs.record_event("pupils_cured")
	game = scene.instantiate()
	root.add_child(game)
	await process_frame
	check(game.corridor.floor_index <= 1, "Out-of-range saved floor must not unlock an unearned floor")
	check(game.equipped >= -1 and game.equipped < 3, "Invalid stored special must be repaired")
	root.remove_child(game)
	game.free()
	prefs = Prefs.new(true)
	check(prefs.stat("pupils_cured") == 1, "Persisted stat lost after startup")
	prefs.reset_campaign()
	prefs = Prefs.new(true)
	check(not prefs.has_stamp("Math") and not prefs.has_stamp("French"), "Reset left legacy stamps")
	check(prefs.stat("pupils_cured") == 0 and prefs.floor_index() == -1 and prefs.equipped() == -1, "Reset left campaign values")
	check(not prefs.sound_enabled() and not prefs.touch_enabled(), "Reset changed sound/touch preferences")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	if failures.is_empty():
		print("PASS isolated legacy saves, gated restore, invalid values and persisted reset")
	quit(0 if failures.is_empty() else 1)
