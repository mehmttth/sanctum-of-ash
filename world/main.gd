class_name Sanctum
extends Node3D

var room: Nave
var lens: AshCamera
var field: Battlefield
var flow: ChamberFlow
var hub: Sanctuary
var ui: Interface
var overlay: CanvasLayer
var generation: int = 0
var front: bool = true
var orbit_time: float = .0
var retro: ColorRect
var paused_from: GameManager.Mode = GameManager.Mode.HUB
var quitting: bool = false
var run_seeds: RandomNumberGenerator=RandomNumberGenerator.new()

func _ready() -> void:
	get_tree().auto_accept_quit=false
	run_seeds.randomize()
	lens = AshCamera.new()
	add_child(lens)
	var grade: CanvasLayer = CanvasLayer.new()
	grade.layer=1
	add_child(grade)
	retro=ColorRect.new()
	retro.mouse_filter=Control.MOUSE_FILTER_IGNORE
	grade.add_child(retro)
	retro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shader: ShaderMaterial=ShaderMaterial.new()
	shader.shader=preload("res://assets_proc/retro.gdshader")
	retro.material=shader
	apply_video()
	EventBus.settings_changed.connect(apply_video)
	overlay = CanvasLayer.new()
	overlay.layer = 3
	add_child(overlay)
	ui = Interface.new()
	overlay.add_child(ui)
	ui.bind(self)
	EventBus.enemy_slain.connect(_on_enemy_slain)
	EventBus.hero_fell.connect(_fallen)
	EventBus.boss_defeated.connect(_victory)
	title_screen()

func apply_video() -> void:
	retro.visible = SaveManager.settings.retro

func title_screen() -> void:
	GameManager.enter(GameManager.Mode.TITLE)
	RunManager.restart(NaveLoader.TITLE)
	RunManager.chamber=0
	replace_room(0,Vector3(0,0,.334),false)
	RunManager.plans.prepare(NaveLoader.HOME,6,false)
	front=true
	field.hero.rest_angle=-1.167
	field.hero.look(Vector3(-.292,0,-.954))
	field.hero._pose(.0,.0,.0)
	_orbit(0)

func _orbit(dt: float) -> void:
	orbit_time+=dt
	lens.fov=43.0
	lens.focus=Vector3(-3.079,1.144,-3.694)
	lens.yaw=.34+sin(orbit_time*.113)*.098
	lens.pitch=.207+.027*sin(orbit_time*.178)
	lens.span=10.941+.262*cos(orbit_time*.148)
	lens.place()
	field.hero.age+=dt
	field.hero._pose(dt,.0,.0)

func replace_room(template: int, start_pos: Vector3, doors: bool) -> void:
	front=false
	lens.yaw=deg_to_rad(31.)
	lens.pitch=deg_to_rad(40.5)
	lens.fov=36.5
	generation+=1
	flow=null
	hub=null
	VFXManager.clear()
	if is_instance_valid(field):
		field.free()
	if is_instance_valid(room):
		room.free()
	room = Nave.new()
	add_child(room)
	var plan: NavePlan=RunManager.plans.take(RunManager.run_seed+RunManager.chamber*163,template,doors)
	room.install(plan)
	field = Battlefield.new()
	add_child(field)
	field.build(room,lens,start_pos)

func go_home() -> void:
	GameManager.enter(GameManager.Mode.HUB)
	RunManager.restart(NaveLoader.HOME)
	RunManager.chamber=0
	replace_room(6,Vector3(0,0,-.441),false)
	hub=Sanctuary.new(self)
	EventBus.chamber_changed.emit(0,"The Nave")
	EventBus.notice.emit("Sanctuary    •    The Nave")

func start_run(seed_value: int) -> void:
	RunManager.restart(seed_value)
	SaveManager.stats.attempts+=1
	begin_chamber()

func begin_chamber() -> void:
	GameManager.enter(GameManager.Mode.BATTLE)
	var index: int = RunManager.chamber-1
	var at: Vector3 = Vector3(-.948,0,-.663) if index==0 else Vector3(0,0,4.476)
	SaveManager.stats.best_chamber = maxi(SaveManager.stats.best_chamber,RunManager.chamber)
	SaveManager.write_save()
	replace_room(RunManager.rooms[index],at,index<6)
	flow = ChamberFlow.new(self)
	flow.start()
	if index<6:
		RunManager.plans.prepare(RunManager.run_seed+(index+2)*163,RunManager.rooms[index+1],index+1<6)

func advance_chamber(reward: StringName) -> void:
	if RunManager.chamber>=7:
		return
	RunManager.chamber += 1
	RunManager.chamber_start(reward)
	begin_chamber()

func _on_enemy_slain(_kind: StringName, _pos: Vector3) -> void:
	if GameManager.mode==GameManager.Mode.BATTLE:
		RunManager.kills += 1
		SaveManager.stats.total_kills+=1
		RunManager.earn(2)

func _fallen() -> void:
	finish_run(false,"Fallen in the Ash")

func _victory() -> void:
	if not field.hero.dead:
		RunManager.earn(65)
		finish_run(true,"The Choir Falls Silent")

func finish_run(victory: bool, label: String) -> void:
	if RunManager.counted:
		return
	RunManager.counted=true
	RunManager.won=victory
	RunManager.end_reason=label
	if victory:
		SaveManager.stats.clears+=1
	SaveManager.write_save()
	GameManager.enter(GameManager.Mode.SUMMARY)
	EventBus.sound.emit(&"victory" if victory else &"death")

func leave_for_home() -> void:
	if RunManager.chamber>0 and not RunManager.counted:
		SaveManager.write_save()
	go_home()

func _unhandled_input(event: InputEvent) -> void:
	if GameManager.playing():
		if event.is_action_pressed(&"ledger") and flow and not flow.chosen:
			paused_from=GameManager.mode
			GameManager.enter(GameManager.Mode.LEDGER)
			EventBus.sound.emit(&"select")
			return
		if event.is_action_pressed(&"pause_game"):
			pause_game()
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed(&"interact"):
			if flow:
				flow.interact()
			elif hub:
				hub.interact()
		elif is_instance_valid(field):
			field.hero.queue_actions(event)

func _physics_process(dt: float) -> void:
	if not quitting and GameManager.tick(dt) and field:
		field.advance(dt)
		if flow and GameManager.playing():
			flow.tick(dt)
		elif hub:
			hub.advance()

func _process(dt: float) -> void:
	if is_instance_valid(field):
		if front:
			_orbit(dt)
		elif GameManager.playing():
			lens.follow(field.hero.position,dt)
		if GameManager.playing() or front:
			room.tick(dt,lens,field.hero.position,field.foes)

func pause_game() -> void:
	if not GameManager.playing() or (flow and flow.chosen) or (hub and hub.entering):
		return
	paused_from=GameManager.mode
	GameManager.enter(GameManager.Mode.PAUSE)
	EventBus.sound.emit(&"select")

func resume() -> void:
	GameManager.enter(paused_from)
	_reset_input()

func _reset_input() -> void:
	GameManager.block_primary=true
	field.hero.cast_buffer=0.
	field.hero.attack_buffer=0.
	field.hero.dash_buffer=0.

func quit_game() -> void:
	if quitting:
		return
	quitting=true
	SaveManager.write_save()
	await AudioManager.drain()
	get_tree().quit()

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		quit_game()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and SaveManager.path==SaveManager.SAVE_PATH and GameManager.mode==GameManager.Mode.BATTLE:
		pause_game()

