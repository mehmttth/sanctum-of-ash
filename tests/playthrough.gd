extends SceneTree
## Optional input-only combat and traversal regression. See README for arguments.

func _initialize() -> void:
	call_deferred("_launch")

func _launch() -> void:
	var script: GDScript=load("res://tests/player_driver.gd") as GDScript
	if not script or not script.can_instantiate():
		quit(1)
		return
	var driver: Node=script.new()
	root.add_child(driver)
