extends SceneTree
## Loaded by absolute path, outside the exported pack. Does not require a source tree.

var evidence: String
var stage: Node
var faults: int=0

func _initialize() -> void:
	call_deferred("_run")

func _check(result: bool, label: String) -> void:
	if not result:
		faults+=1
	print(("PASS  " if result else "FAIL  ")+label)

func _input_key(code: Key, down: bool) -> void:
	var event: InputEventKey=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _steps(count: int) -> void:
	for i: int in count:
		await physics_frame

func _attack_at(target: Vector2, down: bool) -> void:
	var input: InputEventMouseButton=InputEventMouseButton.new()
	input.button_index=MOUSE_BUTTON_LEFT
	input.pressed=down
	input.position=root.get_final_transform()*target
	input.global_position=input.position
	Input.parse_input_event(input)
	Input.flush_buffered_events()

func _verify_stroke() -> void:
	var hero: CharacterBody3D=stage.get("field").get("hero") as CharacterBody3D
	var hand: Node3D=hero.get("hand_r") as Node3D
	var blade: Node3D=hero.get("blade") as Node3D
	var shoulder: Node3D=hero.get("arm_r") as Node3D
	var lens: Camera3D=stage.get("lens") as Camera3D
	var aim: Vector2=lens.unproject_position(hero.position+Vector3(3.6,.0,2.184))
	_attack_at(aim,true)
	await _steps(3)
	var start: Quaternion=shoulder.quaternion
	var first: Vector3=hand.global_position
	var loaded: bool=float(hero.get("windup"))>.685
	_attack_at(aim,false)
	await _steps(7)
	_check(loaded and hero.get("strike_count")==1 and float(hero.get("lunge"))>.819,"Release contains the three-phase swing")
	_check(shoulder.quaternion.angle_to(start)>.43 and first.distance_to(hand.global_position)>.818,"Arm drives the strike")
	_check(blade.global_position.distance_to(hand.global_position)<.001,"Release grip remains attached")
	await _frame("slash")
	_input_key(KEY_A,true)
	_input_key(KEY_SPACE,true)
	await _steps(6)
	_input_key(KEY_A,false)
	_input_key(KEY_SPACE,false)
	_check(float(hero.get("dive_weight"))>.752 and float(hero.get("dash_time"))>0.,"Release dash dives")
	await _frame("dash")

func _frame(stem: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	var viewport_image: Image=root.get_texture().get_image()
	_check(viewport_image.save_png(evidence.path_join("pack_"+stem+".png"))==OK,"Rendered "+stem)

func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--evidence="):
			evidence=arg.trim_prefix("--evidence=")
	if not evidence.is_absolute_path() or not "--ash-qa" in OS.get_cmdline_user_args():
		quit(2)
		return
	var profile: Node=root.get_node("SaveManager")
	profile.set("path",evidence.path_join("pack_profile.json"))
	var main: PackedScene=load("res://world/main.tscn") as PackedScene
	print("PROCESS  ",OS.get_executable_path().get_file(),"  release ",OS.has_feature("release")," template ",OS.has_feature("template")," editor ",OS.has_feature("editor"))
	_check(main!=null and OS.has_feature("release") and not OS.has_feature("editor"),"Running exported game")
	var models: Array[String]=["acolyte","brazier","dagger","effigy","gargoyle","gate","halberd","malakor","penitent","pillar","scythe","verger","vigil","wraith","zealot"]
	var assets: bool=true
	for stem: String in models:
		assets=assets and load("res://assets/models/"+stem+".glb") is PackedScene
	_check(assets,"All 15 packed models")
	_check(load("res://assets/fonts/Alegreya.ttf") is Font and load("res://assets/fonts/Cinzel.ttf") is Font,"Both packed fonts")
	var names: Array[String]=["kindle","trail","pyre","magma","brand","spark","rime","shatter","nova","echo","icebound","guard","cut","thirst","lance","clot","tithe","scar"]
	for stem: String in names:
		assets=assets and load("res://data/vows/"+stem+".tres")!=null
	_check(assets,"All 18 packed Vows")
	stage=main.instantiate()
	root.add_child(stage)
	await _steps(16)
	await _frame("title")
	_input_key(KEY_ENTER,true)
	await _steps(2)
	_input_key(KEY_ENTER,false)
	await _steps(12)
	_check(stage.get("hub")!=null,"Enter exported Sanctuary")
	await _frame("hub")
	_input_key(KEY_W,true)
	await _steps(21)
	_input_key(KEY_D,true)
	await _steps(39)
	_input_key(KEY_W,false)
	_input_key(KEY_D,false)
	await _steps(7)
	_input_key(KEY_E,true)
	await _steps(2)
	_input_key(KEY_E,false)
	await _steps(50)
	_check(stage.get("flow")!=null and root.get_node("RunManager").get("chamber")==1,"Walk through the gate in the release")
	await _frame("combat")
	if stage.get("flow")!=null:
		await _verify_stroke()
	await root.get_node("AudioManager").call("drain")
	print("PACKAGED GAME  ",faults," failures")
	quit(0 if faults==0 else 1)
