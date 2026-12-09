extends RefCounted
## Stable stamp keys let older, unordered saves keep their earned room clears.

const SAVE_PATH := "user://after_class.cfg"
const COUNTERS := ["pupils_cured", "retries", "specials_used"]

var _config := ConfigFile.new()
var _enabled: bool
var _path: String

func _init(enabled: bool, path: String = SAVE_PATH) -> void:
	_enabled = enabled
	_path = path
	if enabled and path == SAVE_PATH and OS.has_feature("web"):
		var location: JavaScriptObject = JavaScriptBridge.get_interface("location")
		if location != null:
			_path = save_path_for_page(str(location.pathname))
	if _enabled:
		var result := _config.load(_path)
		if result != OK and result != ERR_FILE_NOT_FOUND:
			push_warning("Could not read After Class settings: " + error_string(result))

# GitHub Pages serves the live game and every PR game on the same origin.
static func save_path_for_page(pathname: String) -> String:
	var parts := pathname.trim_suffix("/index.html").split("/", false)
	if parts.size() >= 3 and parts[-3] == "pr" and parts[-1] == "godot":
		var number := parts[-2].to_int()
		if number > 0 and str(number) == parts[-2]:
			return "user://after_class_pr_%d.cfg" % number
	return SAVE_PATH

func has_stamp(key: String) -> bool:
	return _config.get_value("stamps", key, false) == true

func sound_enabled() -> bool:
	return _config.get_value("audio", "enabled", true) == true

func touch_enabled() -> bool:
	return _config.get_value("input", "touch_overlay", true) == true

func floor_index() -> int:
	return _number("campaign", "floor", -1)

func equipped() -> int:
	return _number("campaign", "equipped", -1)

func stat(key: String) -> int:
	return maxi(0, _number("stats", key, 0))

func _number(section: String, key: String, fallback: int) -> int:
	var value: Variant = _config.get_value(section, key, fallback)
	return value if value is int else fallback

func earn_stamp(key: String) -> void:
	_set_value("stamps", key, true)

func set_floor(value: int) -> void:
	_set_value("campaign", "floor", value)

func set_equipped(value: int) -> void:
	_set_value("campaign", "equipped", value)

func record_event(key: String) -> void:
	if key in COUNTERS:
		_set_value("stats", key, stat(key) + 1)

func intro_seen() -> bool:
	return _config.get_value("campaign", "intro_seen", false) == true

func mark_intro_seen() -> void:
	_set_value("campaign", "intro_seen", true)

func reset_campaign() -> void:
	for section: String in ["campaign", "stats", "stamps"]:
		if _config.has_section(section):
			_config.erase_section(section)
	_save()

func set_sound(enabled: bool) -> void:
	_set_value("audio", "enabled", enabled)

func set_touch(enabled: bool) -> void:
	_set_value("input", "touch_overlay", enabled)

func _set_value(section: String, key: String, value: Variant) -> void:
	if _config.has_section_key(section, key) and _config.get_value(section, key) == value:
		return
	_config.set_value(section, key, value)
	_save()

func _save() -> void:
	if _enabled:
		# Keep the previous save intact if writing fails before the replacement.
		var temp := _path + ".tmp"
		var result := _config.save(temp)
		if result == OK:
			result = DirAccess.rename_absolute(temp, _path)
		if result != OK:
			push_warning("Could not save After Class settings: " + error_string(result))
