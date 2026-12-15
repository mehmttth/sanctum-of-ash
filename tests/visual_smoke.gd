extends SceneTree

func _initialize() -> void:
	call_deferred("_launch")

func _launch() -> void:
	var script_path: String="res://tests/motion_reel.gd" if "--reel" in OS.get_cmdline_user_args() else "res://tests/visual_driver.gd"
	var harness: GDScript = load(script_path) as GDScript
	if "--reel" in OS.get_cmdline_user_args() and DisplayServer.get_name()=="headless":
		quit(2)
		return
	if not harness or not harness.can_instantiate():
		quit(1)
		return
	var suite: Node = harness.new()
	root.add_child(suite)
