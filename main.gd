extends Node2D
## Baile Maluco: jogo separado. Aqui ficam so os botoes, o palco (screens/baile.gd) e a saida.

const Baile = preload("res://screens/baile.gd")

var baile: Baile


func _ready() -> void:
	_setup_input()
	baile = Baile.new()
	add_child(baile)
	var args := OS.get_cmdline_user_args()
	baile.auto = "--auto" in args
	baile.closed.connect(func() -> void: get_tree().quit())
	baile.open(0)
	if not args.is_empty():      # testes: --danca=imitar|estatua|calma|tudo --quem=01 --bt=segundos --premio --modo
		baile.test(args)


func _process(delta: float) -> void:
	baile.update(delta)
	if Input.is_action_just_pressed("cancel") and baile.st > Baile.St.MODE:
		baile.back()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and baile != null:
		baile.back()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_BACK]:
		baile.back()


func _act(action: String, keys: Array, buttons: Array, axes: Array = []) -> void:
	InputMap.add_action(action)
	for k in keys:
		var e := InputEventKey.new()
		e.keycode = k as Key
		InputMap.action_add_event(action, e)
	for b in buttons:
		var j := InputEventJoypadButton.new()
		j.button_index = b as JoyButton
		InputMap.action_add_event(action, j)
	for a in axes:
		var m := InputEventJoypadMotion.new()
		m.axis = a[0] as JoyAxis
		m.axis_value = a[1]
		InputMap.action_add_event(action, m)


func _setup_input() -> void:
	_act("jump", [KEY_UP], [JOY_BUTTON_DPAD_UP], [[JOY_AXIS_LEFT_Y, -1.0]])
	_act("left", [KEY_LEFT, KEY_A], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]])
	_act("right", [KEY_RIGHT, KEY_D], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]])
	_act("ok", [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE], [JOY_BUTTON_A, JOY_BUTTON_X])
	_act("cancel", [KEY_BACKSPACE], [JOY_BUTTON_B, JOY_BUTTON_Y])
	_act("nav_up", [KEY_UP, KEY_W], [JOY_BUTTON_DPAD_UP], [[JOY_AXIS_LEFT_Y, -1.0]])
	_act("nav_down", [KEY_DOWN, KEY_S], [JOY_BUTTON_DPAD_DOWN], [[JOY_AXIS_LEFT_Y, 1.0]])
