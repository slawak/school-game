extends Node
## Launch with tests/run-godot-test.sh to isolate the test's preferences and stamps.
const KEYS := {"left": KEY_A, "right": KEY_D, "up": KEY_W, "down": KEY_S, "jump": KEY_SPACE, "throw": KEY_X, "pause": KEY_P}
const PAD := {"left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT, "up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN, "jump": JOY_BUTTON_A, "throw": JOY_BUTTON_X, "pause": JOY_BUTTON_START}
const TOUCH := {"left": Vector2(65,466), "right": Vector2(189,466), "up": Vector2(127,417), "down": Vector2(127,501), "jump": Vector2(887,447), "throw": Vector2(791,466)}
const Art = preload("res://art.gd")
const Sound = preload("res://sound.gd")

var game
var held: Array = []
var profile := ""
var failure := ""
var ticks := 0

func _ready() -> void:
    call_deferred("_run")

func put(action: String, pressed: bool) -> void:
    if profile == "touch":
        var finger := InputEventScreenTouch.new()
        finger.index = TOUCH.keys().find(action)
        finger.position = TOUCH[action]
        finger.pressed = pressed
        get_viewport().push_input(finger, true)
    elif profile == "gamepad":
        var button := InputEventJoypadButton.new()
        button.button_index = PAD[action]
        button.pressed = pressed
        button.pressure = 1.0 if pressed else 0.0
        Input.parse_input_event(button)
    else:
        var key := InputEventKey.new()
        key.physical_keycode = KEYS[action]
        key.pressed = pressed
        Input.parse_input_event(key)

func drive(actions: Array, count := 1) -> void:
    for action in KEYS.keys():
        if actions.has(action) != held.has(action):
            put(action, actions.has(action))
    held = actions.duplicate()
    Input.flush_buffered_events()
    for _i in count:
        await get_tree().physics_frame
        ticks += 1

func walk_to_class(index: int) -> bool:
    for _i in 400:
        var s: Dictionary = game.get_snapshot()
        var delta: Vector2 = s.doors[index] - s.feet
        if delta.length() < 45:
            await drive([],2)
            await drive(["jump"],2)
            await drive([],10)
            var room: Dictionary = game.get_snapshot()
            return room.phase == "room" and room.room == index
        var actions := []
        if absf(delta.x) > 10:
            actions.append("right" if delta.x > 0 else "left")
        if absf(delta.y) > 10:
            actions.append("down" if delta.y > 0 else "up")
        await drive(actions)
    return false

func clear_class(index: int) -> bool:
    if not await walk_to_class(index):
        failure = "door " + str(index)
        return false
    var initial: Vector2 = game.get_snapshot().feet
    await drive(["right", "jump"],8)
    var rising: Vector2 = game.get_snapshot().feet
    await drive(["right"],8)
    var released: Vector2 = game.get_snapshot().feet
    if rising.y >= initial.y or rising.x <= initial.x or released.x <= rising.x:
        failure = "simultaneous movement/jump " + profile
        return false
    await drive([],60)
    var hold_jump := 0
    var seen_patterns := {}
    var arena_ticks := 0
    for _i in 2600:
        var s: Dictionary = game.get_snapshot()
        if s.phase != "room":
            if seen_patterns.size() < 2:
                failure = "Expected two teacher attack patterns, saw " + str(seen_patterns)
                return false
            return s.cleared[index] and ((index < 2 and s.phase == "hall") or (index == 2 and s.phase == "complete"))
        var actions := []
        if s.arena:
            arena_ticks += 1
            if s.feet.x < 1480:
                actions.append("right")
            for shot in s.shots:
                if shot.get("kind", 3) < 3:
                    seen_patterns[shot.kind] = true
            # Give the teacher time to demonstrate distinct attacks before throwing.
            if arena_ticks > 350:
                actions.append("throw")
        else:
            actions.append("right")
            if s.grounded:
                for platform in s.platforms:
                    var edge: float = platform.end.x - s.feet.x
                    if edge > 2 and edge < 45 and absf(s.feet.y-platform.position.y) < 3:
                        hold_jump = 28
            if hold_jump > 0:
                actions.append("jump")
                hold_jump -= 1
        await drive(actions)
    failure = "teacher " + str(index) + " timed out at " + str(game.get_snapshot())
    return false

func _check_media() -> bool:
    for name in ["hall"] + Art.ROOM_IMAGES:
        var image := Art.texture(name)
        if image == null or image.get_size() != Vector2(1920,1080):
            failure = "Missing HD background: " + name
            return false
    for name in ["student"] + Art.TEACHERS:
        var image := Art.texture(name)
        if image == null or image.get_size() != Vector2(384,160):
            failure = "Missing HD sprite sheet: " + name
            return false
    for name in Sound.TRACKS + Sound.CUES:
        var stream := Sound.read_clip(name)
        if stream == null or stream.get_length() <= 0.05:
            failure = "Cannot decode audio: " + name
            return false
    return true

func _tap(position: Vector2, touch: bool = false) -> void:
    for pressed in [true, false]:
        if touch:
            var finger := InputEventScreenTouch.new()
            finger.position = position
            finger.pressed = pressed
            get_viewport().push_input(finger, true)
        else:
            var mouse := InputEventMouseButton.new()
            mouse.position = position
            mouse.button_index = MOUSE_BUTTON_LEFT
            mouse.pressed = pressed
            get_viewport().push_input(mouse, true)

func _check_options() -> bool:
    var before: Dictionary = game.get_snapshot()
    if not before.sound or before.touch_controls or before.touch_mode != "Auto": return false
    var resume: Vector2 = game._pause_rect(0).get_center()
    var sound: Vector2 = game._pause_rect(1).get_center()
    var touch: Vector2 = game._pause_rect(2).get_center()
    _tap(Vector2(921,40))
    if not game.get_snapshot().paused or game.get_snapshot().touch_mode != "Auto": return false
    _tap(touch)
    if game.get_snapshot().touch_mode != "Off": return false
    _tap(touch)
    if game.get_snapshot().touch_mode != "Auto": return false
    _tap(sound)
    if game.get_snapshot().sound: return false
    _tap(sound)
    if not game.get_snapshot().sound: return false
    _tap(resume)
    _tap(Vector2(30,90), true)
    if not game.get_snapshot().touch_controls: return false
    _tap(Vector2(921,40))
    if not game.get_snapshot().paused or game.get_snapshot().touch_mode != "On": return false
    _tap(touch)
    _tap(Vector2(30,90), true)
    if game.get_snapshot().touch_controls or game.get_snapshot().touch_mode != "Off": return false
    _tap(touch)
    _tap(resume)
    return game.get_snapshot().touch_controls and not game.get_snapshot().paused

func _press_pad(action: String) -> void:
    await drive([action],2)
    await drive([],2)

func _check_gamepad_options() -> bool:
    profile = "gamepad"
    await _press_pad("pause")
    if not game.get_snapshot().paused: return false
    await _press_pad("down")
    await _press_pad("jump")
    if game.get_snapshot().sound: return false
    await _press_pad("jump")
    if not game.get_snapshot().sound: return false
    await _press_pad("down")
    await _press_pad("jump")
    if game.get_snapshot().touch_mode != "Off": return false
    await _press_pad("jump")
    if game.get_snapshot().touch_mode != "On": return false
    await _press_pad("down")
    if game._pause_items()[game.pause_selection] != "fullscreen": return false
    await _press_pad("up")
    await _press_pad("up")
    await _press_pad("up")
    await _press_pad("jump")
    return not game.get_snapshot().paused

func _run() -> void:
    game = get_parent()
    print("Agent playthrough started")
    await drive([],3)
    if game.get_snapshot().cleared.has(true):
        push_error("Run tests/run-godot-test.sh with an isolated user data directory")
        get_tree().quit(1)
        return
    if not _check_media():
        push_error("FAIL media: " + failure)
        get_tree().quit(1)
        return
    print("PASS HD artwork and Vorbis audio")
    if not _check_options():
        push_error("FAIL default sound or touch controls in Pause")
        get_tree().quit(1)
        return
    print("PASS default sound, pause settings, and touch visibility")
    if not await _check_gamepad_options():
        push_error("FAIL gamepad navigation or pause options")
        get_tree().quit(1)
        return
    print("PASS gamepad pause navigation")
    for index in 3:
        profile = ["keyboard","touch","gamepad"][index]
        if not await clear_class(index):
            push_error("FAIL %s: %s" % [profile, failure])
            get_tree().quit(1)
            return
        await drive([],2)
        print("PASS %s classroom %d at physics tick %d" % [profile,index+1,ticks])
    print("PASS all")
    if OS.has_feature("web"):
        get_tree().quit(0)
        return
    await _press_pad("jump")
    await _press_pad("pause")
    await _press_pad("up")
    if game.get_snapshot().paused and game._pause_items()[game.pause_selection] == "quit":
        print("Selecting native Quit with the gamepad")
        await _press_pad("jump")
    push_error("FAIL gamepad Quit did not close the native game")
    get_tree().quit(1)
