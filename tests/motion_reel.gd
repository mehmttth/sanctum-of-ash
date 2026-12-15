extends GameHarness
## Optional 60 fps capture route. Set up short encounters, then drive the
## actual combat controller with keyboard and cursor events at normal speed.

func _ready() -> void:
	start()
	seed(304724)
	await _sword()
	await _knives()
	await _harvest()
	await _prelate()
	finish()

func _scene(slot: int, number: int, room: int, start_pos: Vector3, vow: StringName=&"") -> Battlefield:
	steer(Vector3.ZERO)
	mouse(MOUSE_BUTTON_LEFT,false)
	SaveManager.weapon=slot
	RunManager.restart(48173+slot)
	RunManager.chamber=number
	RunManager.chamber_start(&"font")
	if vow!=&"":
		RunManager.book.choose(VowBook.make(vow))
	GameManager.enter(GameManager.Mode.BATTLE)
	stage.replace_room(room,start_pos,room!=5)
	EventBus.chamber_changed.emit(number,stage.room.room_name)
	EventBus.notice.emit(stage.field.hero.kit.title)
	print("REEL  ",stage.field.hero.kit.title,"  ",stage.room.room_name,"  ",Engine.get_physics_frames())
	return stage.field

func _swing(direction: Vector3, hold: int) -> void:
	aim(stage.field.hero.position+direction.normalized()*4.45)
	mouse(MOUSE_BUTTON_LEFT,true)
	await frames(hold)
	mouse(MOUSE_BUTTON_LEFT,false)

func _dash(direction: Vector2) -> void:
	steer(stage.lens.screen_vector(direction))
	await tap(KEY_SPACE)
	await frames(7)
	steer(Vector3.ZERO)

func _sword() -> void:
	var f: Battlefield=_scene(0,1,0,Vector3(-.948,0,-.663))
	var foe: Foe=f.summon(&"verger",Vector3(-.141,0,-4.671))
	f.summon(&"zealot",Vector3(2.968,0,-2.268))
	aim(foe.position)
	await frames(12)
	key(KEY_D)
	await frames(6)
	key(KEY_D,false)
	key(KEY_A)
	await frames(6)
	key(KEY_A,false)
	for i: int in 106:
		if foe.warning:
			break
		aim(foe.position)
		await frames(1)
	await frames(3)
	await _swing(Vector3(3.8,0,2.124),10)
	key(KEY_A)
	await frames(7)
	key(KEY_A,false)
	await _swing(Vector3(3.822,0,2.782),17)
	await _swing(Vector3(4.36,0,-1.163),25)
	check(f.hero.strike_count==3,"Recorded Vigil combination")
	await _dash(Vector2(-1,1))
	await _swing(Vector3(3.45,0,-2.43),26)
	aim(f.foes[-1].position if not f.foes.is_empty() else f.hero.position+Vector3.RIGHT*4.)
	await tap(KEY_Q)
	await frames(34)

func _knives() -> void:
	var f: Battlefield=_scene(1,2,1,Vector3(-2.643,0,-.614),&"rime")
	f.summon(&"verger",Vector3(.392,0,-2.236),2)
	f.summon(&"zealot",Vector3(1.968,0,-.793),2)
	f.summon(&"acolyte",Vector3(2.195,0,-4.432),2)
	aim(Vector3(.691,0,-1.758))
	key(KEY_D)
	await frames(18)
	key(KEY_D,false)
	await _swing(Vector3(1,0,-.296),46)
	check(f.hero.strike_count>=4,"Recorded four dagger strikes")
	await frames(12)
	await _dash(Vector2(.0,-1.))
	await _swing(Vector3(1.,0,.056),28)
	aim(f.foes[-1].position if not f.foes.is_empty() else Vector3.RIGHT*3.)
	await tap(KEY_Q)
	await frames(17)
	await _swing(Vector3(1.,0,.797),31)
	await frames(22)

func _harvest() -> void:
	var f: Battlefield=_scene(2,4,3,Vector3(-1.106,0,1.367),&"kindle")
	f.summon(&"gargoyle",Vector3(.922,0,-3.574),4)
	f.summon(&"zealot",Vector3(2.74,0,1.61),4)
	f.summon(&"verger",Vector3(1.419,0,-1.346),4)
	aim(f.foes[0].position)
	await frames(52)
	await _dash(Vector2(-1.,.0))
	await frames(13)
	await _swing(Vector3(1.,0,-.201),29)
	await _swing(Vector3(.813,0,.473),27)
	await _swing(Vector3(1.,0,.0),37)
	check(f.hero.strike_count>=3,"Recorded scythe combination")
	if not f.foes.is_empty():
		aim(f.foes[0].position)
	await tap(KEY_Q)
	await frames(28)
	await _dash(Vector2(1.,-.63))
	await _swing(Vector3(.686,0,.482),29)
	await frames(13)

func _prelate() -> void:
	var f: Battlefield=_scene(0,7,5,Vector3(0,0,1.789))
	stage.flow=ChamberFlow.new(stage)
	stage.flow.start()
	var boss: Malakor=stage.flow.boss
	EventBus.notice.emit("The Ashen Choir")
	aim(boss.position)
	await frames(23)
	await tap(KEY_Q)
	for i: int in 184:
		if boss.verse==Malakor.Verse.CLEAVE and boss.timer<.118:
			break
		await frames(1)
	await _dash(Vector2(.61,-1.))
	await _swing(boss.position-f.hero.position,25)
	await _swing(boss.position-f.hero.position,41)
	for i: int in 85:
		if boss.verse==Malakor.Verse.ERUPTION and boss.timer<1.116:
			break
		aim(boss.position)
		await frames(1)
	await _dash(Vector2(-1.,1.))
	await frames(18)
	aim(boss.position)
	await tap(KEY_Q)
	for i: int in 93:
		if boss.exposed:
			break
		await frames(1)
	check(boss.exposed,"Recorded Malakor's punish window")
	await frames(26)
	steer(boss.position-f.hero.position)
	await frames(12)
	steer(Vector3.ZERO)
	await _swing(boss.position-f.hero.position,24)
	await _swing(boss.position-f.hero.position,18)
	await _swing(boss.position-f.hero.position,29)
	# Cut to the threshold so the last shot shows the choir's entrance.
	boss.damage(710,Vector3.ZERO,true)
	await frames(77)
	check(boss.phase==2 and boss.verse==Malakor.Verse.TRANSITION,"Recorded the phase change")
	await frames(62)
