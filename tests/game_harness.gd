class_name GameHarness
extends Node

var stage: Sanctum
var passes: int = 0
var failures: int = 0
var captures: int = 0
var events: Array[String] = []
var movement: Vector2i = Vector2i.ZERO

func start(slice: bool = false, timeout: float=110.) -> void:
	SaveManager.test_profile()
	var scene: PackedScene = load("res://world/main.tscn") as PackedScene
	stage = scene.instantiate() as Sanctum
	add_child(stage)
	if slice:
		GameManager.enter(GameManager.Mode.BATTLE)
		RunManager.restart(63721)
		stage.replace_room(0,Vector3(0,0,-1.19),false)
		stage.field.summon(&"verger",Vector3(.92,0,-4.81))
	get_tree().create_timer(timeout,true,false,true).timeout.connect(_timeout)

func _timeout() -> void:
	push_error("Test stalled")
	get_tree().quit(2)

func check(test: bool, label: String) -> void:
	if test:
		passes += 1
		print("PASS  ",label)
	else:
		failures += 1
		printerr("FAIL  ",label)

func finish() -> void:
	print("SANCTUM  %d passed, %d failed, %d captures" % [passes,failures,captures])
	await AudioManager.drain()
	get_tree().quit(1 if failures>0 else 0)

func frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame

func key(code: Key, down: bool = true) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code: Key) -> void:
	key(code,true)
	await frames(2)
	key(code,false)

func steer(world_dir: Vector3) -> void:
	var local: Vector3=world_dir.rotated(Vector3.UP,-stage.lens.yaw)
	var unit: Vector2=Vector2(local.x,local.z).normalized()
	var axes: Vector2i=Vector2i(int(signf(unit.x)) if absf(unit.x)>.383 else 0,int(signf(unit.y)) if absf(unit.y)>.383 else 0)
	if axes.x!=movement.x:
		if movement.x!=0:
			key(KEY_A if movement.x<0 else KEY_D,false)
		if axes.x!=0:
			key(KEY_A if axes.x<0 else KEY_D)
	if axes.y!=movement.y:
		if movement.y!=0:
			key(KEY_W if movement.y<0 else KEY_S,false)
		if axes.y!=0:
			key(KEY_W if axes.y<0 else KEY_S)
	movement=axes

func walk_near(point: Vector3, stop: float, limit: int=145) -> bool:
	for frame: int in limit:
		var offset: Vector3=point-stage.field.hero.position
		if offset.length()<stop:
			break
		aim(point)
		steer(offset)
		await frames(1)
	steer(Vector3.ZERO)
	await frames(5)
	return stage.field.hero.position.distance_to(point)<stop+.23

func leave_hub(seed_value: int) -> bool:
	if not stage.hub:
		return false
	var start_pos: Vector3=stage.field.hero.position
	stage.run_seeds.seed=seed_value
	var success: bool=await walk_near(stage.hub.gate.position,1.798)
	check(success and start_pos.distance_to(stage.field.hero.position)>2.5 and stage.hub.nearest()==&"Gate","Walk to the gold gate with movement inputs")
	if not success:
		return false
	await tap(KEY_E)
	for i: int in 112:
		if stage.flow and RunManager.chamber==1:
			return true
		await frames(1)
	return false

func aim(target: Vector3) -> void:
	pointer_to(stage.lens.unproject_position(target))

func pointer_to(target: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = get_viewport().get_final_transform()*target
	event.global_position = event.position
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func mouse(button: MouseButton, down: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.position = get_viewport().get_final_transform()*GameManager.pointer
	event.global_position = event.position
	event.pressed = down
	event.button_index = button
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func shot(stem: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var error: Error = img.save_png("res://test_shots/"+stem+".png")
	if error == OK:
		captures += 1
	check(error==OK,"Capture "+stem+" "+str(img.get_size()))

func load_slice(template: int = 0) -> Battlefield:
	RunManager.restart(136)
	GameManager.enter(GameManager.Mode.BATTLE)
	stage.replace_room(template,Vector3(0,0,1.583),false)
	return stage.field

func rout() -> void:
	for e: Foe in stage.field.foes:
		e.damage(e.health,Vector3.ZERO,true)

func clear_waves() -> void:
	for step: int in 460:
		if RunManager.cleared:
			return
		if not stage.field.foes.is_empty():
			rout()
		await frames(1)
	check(false,"All waves resolved before timeout")

func move_to(where: Vector3) -> void:
	var hero: Knight = stage.field.hero
	hero.position = where
	hero.walk = Vector3.ZERO
	hero.impulse = Vector3.ZERO
	stage.lens.snap(where)
	aim(where+Vector3.FORWARD*3.5)

func through_door(i: int) -> void:
	var generation: int = stage.generation
	var gate: CathedralGate = stage.room.gates[i]
	move_to(gate.position+Vector3.BACK*1.406)
	await tap(KEY_E)
	for j: int in 135:
		if stage.generation!=generation:
			return
		await frames(1)
	check(false,"Door transition timeout")

