extends Node

enum Mode { TITLE, HUB, BATTLE, VOW, MIRROR, RACK, PAUSE, SETTINGS, CONTROLS, SUMMARY, LEDGER }
var mode: Mode = Mode.BATTLE
var freeze: float = 0.0
var using_pad: bool = false
var pointer: Vector2 = Vector2.ZERO
var has_pointer: bool = false
var block_primary: bool = false

func _ready() -> void:
	_bind(&"walk_left", [KEY_A, KEY_LEFT])
	_bind(&"walk_right", [KEY_D, KEY_RIGHT])
	_bind(&"walk_up", [KEY_W, KEY_UP])
	_bind(&"walk_down", [KEY_S, KEY_DOWN])
	_bind(&"attack", [], MOUSE_BUTTON_LEFT, JOY_BUTTON_X)
	_bind(&"dash", [KEY_SPACE, KEY_SHIFT], 0, JOY_BUTTON_A)
	_bind(&"cast", [KEY_Q], MOUSE_BUTTON_RIGHT, JOY_BUTTON_Y)
	_bind(&"interact", [KEY_E], 0, JOY_BUTTON_B)
	_bind(&"ledger", [KEY_TAB], 0, JOY_BUTTON_BACK)
	_bind(&"pause_game", [KEY_ESCAPE, KEY_P], 0, JOY_BUTTON_START)
	for i in range(4):
		var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
		event.axis = JOY_AXIS_LEFT_X if i < 2 else JOY_AXIS_LEFT_Y
		event.axis_value = -1.0 if i % 2 == 0 else 1.0
		InputMap.action_add_event([&"walk_left", &"walk_right", &"walk_up", &"walk_down"][i], event)

func _bind(action: StringName, keys: Array, mouse: int = 0, pad: int = -1) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.22)
	for code: int in keys:
		var key: InputEventKey = InputEventKey.new()
		key.physical_keycode = code as Key
		InputMap.action_add_event(action, key)
	if mouse > 0:
		var button: InputEventMouseButton = InputEventMouseButton.new()
		button.button_index = mouse as MouseButton
		InputMap.action_add_event(action, button)
	if pad >= 0:
		var joy: InputEventJoypadButton = InputEventJoypadButton.new()
		joy.button_index = pad as JoyButton
		InputMap.action_add_event(action, joy)

func _input(event: InputEvent) -> void:
	if event.is_action_released(&"attack") or event.is_action_pressed(&"attack"):
		block_primary=false
	if event is InputEventMouse:
		pointer = event.position
		has_pointer = true
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.28):
		using_pad = true
	elif event is InputEventMouseMotion or event is InputEventKey:
		using_pad = false

func enter(next: Mode) -> void:
	mode = next
	freeze = 0.0
	EventBus.mode_changed.emit(mode)

func playing() -> bool:
	return mode == Mode.HUB or mode == Mode.BATTLE

func hitstop(seconds: float) -> void:
	freeze = maxf(freeze, seconds)

func tick(delta: float) -> bool:
	if not playing():
		return false
	if freeze > 0.0:
		freeze = maxf(freeze - delta, 0.0)
		return false
	return true
