extends SceneTree

func _initialize() -> void:
	call_deferred("_launch")

func _launch() -> void:
	var target: String="res://tests/motion_checks.gd" if "--motion-checks" in OS.get_cmdline_user_args() else "res://tests/logic_suite.gd"
	var harness: GDScript = load(target) as GDScript
	if not harness or not harness.can_instantiate():
		quit(1)
		return
	var suite: Node = harness.new()
	root.add_child(suite)
