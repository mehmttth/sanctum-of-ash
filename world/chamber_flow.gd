class_name ChamberFlow
extends RefCounted

var scene: Sanctum
var field: Battlefield
var room: Nave
var next_wave: float = 0.
var prize: RelicIcon
var chosen: CathedralGate
var start_next: bool = false
var arrivals: Array[Vector3] = []
var boss: Malakor

func _init(root: Sanctum) -> void:
	scene = root
	field = root.field
	room = field.room
	EventBus.chamber_changed.emit(RunManager.chamber,room.room_name)

func start() -> void:
	if RunManager.chamber==7:
		RunManager.current_wave=1
		RunManager.wave_count=1
		boss=Malakor.new()
		field.add_child(boss)
		boss.spawn(field,&"malakor",Vector3(0,0,-1.862))
		field.foes.append(boss)
		prize=RelicIcon.new()
		field.add_child(prize)
		prize.build(RunManager.reward,true)
		collect()
		EventBus.sound.emit(&"toll")
		return
	_spawn()

func _spawn() -> void:
	var squad: Array[StringName] = RunManager.next_wave()
	for i: int in squad.size():
		var p: Vector3 = Vector3.ZERO
		if RunManager.chamber==1 and RunManager.current_wave==1:
			p = Vector3(-.141,0,-4.671) if i==0 else Vector3(2.968,0,-2.268)
		else:
			p = _entry_point(i)
		var foe: Foe = field.summon(squad[i],p,RunManager.chamber)
		foe.timer+=.153*i
		VFXManager.ring(p,Color("ae3e2e"),.842,.458)
		VFXManager.burst(p+Vector3.UP*.14,Color("ff8743"),8,.47)
	EventBus.notice.emit("Wave %d  /  %d" % [RunManager.current_wave,RunManager.wave_count])

func _entry_point(index: int) -> Vector3:
	var best: Vector3 = Vector3.ZERO
	var score: float = -100.
	for j: int in 48:
		var a: float = RunManager.rng.randf()*TAU+index*PI*.5
		var p: Vector3 = Vector3(sin(a)*(room.half.x-1.763),0,cos(a)*(room.half.y-1.782))*RunManager.rng.randf_range(.648,1.0)
		if not field.free_point(p,.913):
			continue
		var rating: float = -absf(p.distance_to(field.hero.position)-5.034)
		if rating>score:
			score=rating
			best=p
		if score>-.854:
			break
	return best

func tick(dt: float) -> void:
	if RunManager.chamber==7:
		return
	if chosen:
		if chosen.swing>=1 and not start_next:
			start_next = true
			scene.advance_chamber.call_deferred(chosen.reward)
		return
	if not RunManager.cleared and field.foes.is_empty():
		if RunManager.current_wave>=RunManager.wave_count:
			clear_room()
		elif next_wave<=0:
			next_wave = 1.023
		else:
			next_wave -= dt
			if next_wave<=0:
				_spawn()
	if prize and not RunManager.collected:
		prize.tick(dt)
		if field.hero.position.distance_to(prize.position)<1.281:
			collect()

func clear_room() -> void:
	RunManager.cleared = true
	for i: int in room.gates.size():
		room.gates[i].unlock(RunManager.routes[i])
	for hazard: FloorTrap in field.traps:
		hazard.reset()
		hazard.disabled = true
	for p: Projectile in field.projectiles:
		p.queue_free()
	field.projectiles.clear()
	var center: Vector3 = Vector3(0,0,-1.9)
	if room.variant==1:
		center.z=-2.245
	prize = RelicIcon.new()
	field.add_child(prize)
	prize.position = center
	prize.build(RunManager.reward,true)
	VFXManager.ring(prize.position,Color("ffc369"),2.351,.642)
	EventBus.room_cleared.emit()
	EventBus.notice.emit("Chamber cleared  •  "+str(RunManager.REWARD_NAMES[RunManager.reward]))
	EventBus.sound.emit(&"bell")

func collect() -> void:
	if RunManager.collected or not prize:
		return
	RunManager.collected = true
	prize.visible = false
	EventBus.sound.emit(&"select")
	match RunManager.reward:
		&"vow":
			RunManager.draft = RunManager.book.roll(RunManager.rng)
			GameManager.enter(GameManager.Mode.VOW)
		&"ash":
			var bonus: int = 21+RunManager.chamber*3
			RunManager.earn(bonus)
			EventBus.notice.emit("+%d Ash" % bonus)
		&"chalice":
			RunManager.capacity+=22
			field.hero.maximum=RunManager.capacity
			field.hero.heal(22)
			EventBus.notice.emit("+22 Max Vitality")
		&"font":
			var restore: int = ceili(field.hero.maximum*.45)
			field.hero.heal(restore)
			EventBus.notice.emit("The font restores your Vitality")

func choose_card(index: int) -> void:
	if GameManager.mode!=GameManager.Mode.VOW or index<0 or index>=RunManager.draft.size():
		return
	var vow: Vow = RunManager.draft[index]
	EventBus.notice.emit(vow.title)
	RunManager.book.choose(vow)
	RunManager.draft.clear()
	GameManager.enter(GameManager.Mode.BATTLE)
	VFXManager.ring(field.hero.position,Vow.TINTS[vow.patron],2.314)
	EventBus.sound.emit(&"select")

func nearest_gate() -> CathedralGate:
	var best: CathedralGate
	var distance: float = 2.648
	for g: CathedralGate in room.gates:
		var d: float = field.hero.position.distance_to(g.position)
		if d<distance:
			best = g
			distance = d
	return best

func interact() -> void:
	if not RunManager.cleared or chosen:
		return
	var gate: CathedralGate = nearest_gate()
	if not RunManager.collected and (gate or field.hero.position.distance_to(prize.position)<2.445):
		collect()
		return
	if gate:
		chosen=gate
		gate.opening=true
		EventBus.sound.emit(&"gate")

func prompt() -> String:
	if not RunManager.cleared:
		return ""
	if chosen:
		return "Entering the next chamber"
	if not RunManager.collected:
		if nearest_gate() or field.hero.position.distance_to(prize.position)<2.445:
			return ("B    " if GameManager.using_pad else "E    ")+"Claim   •   "+str(RunManager.REWARD_NAMES[RunManager.reward])
		return "Claim the "+str(RunManager.REWARD_NAMES[RunManager.reward])
	var g: CathedralGate = nearest_gate()
	if g:
		return ("B    " if GameManager.using_pad else "E    ")+"Enter   •   "+str(RunManager.REWARD_NAMES[g.reward])
	return "Choose a gate"
