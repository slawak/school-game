extends RefCounted
## Preserves the existing save keys so stamps and settings survive upgrades.

const SAVE_PATH := "user://after_class.cfg"

var _config := ConfigFile.new()
var _enabled: bool


func _init(enabled: bool) -> void:
	_enabled = enabled
	if _enabled:
		var result := _config.load(SAVE_PATH)
		if result != OK and result != ERR_FILE_NOT_FOUND:
			push_warning("Could not read After Class settings: " + error_string(result))


func has_stamp(key: String) -> bool:
	return _config.get_value("stamps", key, false) == true


func sound_enabled() -> bool:
	return _config.get_value("audio", "enabled", true) == true


func touch_enabled() -> bool:
	return _config.get_value("input", "touch_overlay", true) == true


func earn_stamp(key: String) -> void:
	_config.set_value("stamps", key, true)
	_save()


func set_sound(enabled: bool) -> void:
	_config.set_value("audio", "enabled", enabled)
	_save()


func set_touch(enabled: bool) -> void:
	_config.set_value("input", "touch_overlay", enabled)
	_save()


func _save() -> void:
	if _enabled:
		var result := _config.save(SAVE_PATH)
		if result != OK:
			push_warning("Could not save After Class settings: " + error_string(result))
