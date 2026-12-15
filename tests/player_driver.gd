extends GameHarness
## Combat QA observes the arena and issues ordinary InputEvents only.
## No actor state writes, injected damage, direct room transitions or purchases.

var reaction_frames: int=4
const CELL: float=.413
var run_id: int=851
var weapon: int=0
var grid: AStarGrid2D
var stage_index: int=0
var pressing: bool=false
var exit_index: int=-1
var phase: int=0
var step_count: int=0
var wounds: int=0
var spells: int=0
var rolls: int=0
var seen: Dictionary={}
var last_health: int=100
var frame_start: int
var stamp: int
var use_shots: bool=false
var room_clock: int

func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			run_id=arg.get_slice("=",1).to_int()
		elif arg.begins_with("--weapon="):
			weapon=WeaponKit.MODELS.find(arg.get_slice("=",1))
		elif arg.begins_with("--reaction="):
			reaction_frames=clampi(arg.get_slice("=",1).to_int(),3,20)
		elif arg=="--record":
			use_shots=DisplayServer.get_name()!="headless"
	if weapon<0:
		printerr("Unknown weapon. Use vigil, dagger or scythe.")
		get_tree().quit(1)
		return
	stamp=Time.get_ticks_msec()
	start(false,544.)
	SaveManager.path="res://test_shots/pilot_"+WeaponKit.MODELS[weapon]+".json"
	await frames(6)
	await tap(KEY_ENTER)
	await frames(4)
	check(GameManager.mode==GameManager.Mode.HUB and SaveManager.ash==0 and SaveManager.levels==[0,0,0,0,0],"Begin in a new Sanctuary with no upgrades")
	if weapon!=0:
		check(await walk_near(Sanctuary.RACK,1.558),"Walk to the weapon rack")
		await tap(KEY_E)
		await tap(KEY_2 if weapon==1 else KEY_3)
		check(await walk_near(Vector3(0,0,-1.701),.48),"Return to the carpet")
	check(stage.field.hero.kit.model==WeaponKit.MODELS[weapon],"Equip "+WeaponKit.MODELS[weapon])
	if not await leave_hub(run_id):
		check(false,"Start via Sanctuary")
		finish()
		return
	frame_start=Engine.get_physics_frames()
	print("START  ",WeaponKit.MODELS[weapon],"  seed source ",run_id,"  run ",RunManager.run_seed,"  reaction frames ",reaction_frames)
	while GameManager.mode!=GameManager.Mode.SUMMARY and step_count*reaction_frames<29500:
		if stage_index!=RunManager.chamber:
			await _new_room()
		if Engine.get_physics_frames()-room_clock>60*83:
			print("STUCK  ",stage.field.hero.position," foes ",stage.field.foes.size()," cleared ",RunManager.cleared," claimed ",RunManager.collected)
			check(false,"Room completed in time")
			break
		_track()
		if GameManager.mode==GameManager.Mode.VOW:
			_release()
			await _take_vow()
		elif RunManager.cleared:
			_route()
		elif GameManager.mode==GameManager.Mode.BATTLE:
			_fight()
		else:
			check(false,"Unexpected mode while traversing "+str(GameManager.mode))
			break
		step_count+=1
		await frames(reaction_frames)
	_release()
	_track()
	check(stage_index==7 and RunManager.chamber==7,"Traverse six reward gates to the altar")
	check(phase==2 and seen.size()>=6,"Five enemy types and two Malakor phases")
	check(GameManager.mode==GameManager.Mode.SUMMARY and RunManager.won,"Unassisted combat clear with "+WeaponKit.MODELS[weapon])
	check(spells>0 and rolls>0 and RunManager.kills>30,"Use Relics and dodges in combat")
	print("END  chamber %d, %d kills, %d HP, lost %d, %d casts, %d dashes, %d Ash, %.2f simulated seconds, %.2f wall seconds" % [stage_index,RunManager.kills,RunManager.hp,wounds,spells,rolls,RunManager.run_ash,(Engine.get_physics_frames()-frame_start)/60.,(Time.get_ticks_msec()-stamp)*.001])
	if GameManager.mode==GameManager.Mode.SUMMARY:
		if use_shots:
			await shot("pilot_"+WeaponKit.MODELS[weapon]+"_result")
		var earned: int=RunManager.run_ash
		await tap(KEY_ENTER)
		await frames(4)
		check(stage.hub!=null and SaveManager.ash==earned and RunManager.book.owned.is_empty(),"Summary to Sanctuary retains only permanent rewards")
	finish()

func _new_room() -> void:
	_release()
	stage_index=RunManager.chamber
	room_clock=Engine.get_physics_frames()
	last_health=stage.field.hero.health
	exit_index=-1
	_grid_for_room()
	print("ROOM  %d  %s  %d/%d hp  %d slain  %s" % [stage_index,stage.room.room_name,RunManager.hp,RunManager.capacity,RunManager.kills,RunManager.reward])
	print("RECIPE  wait %.2f ms  cumulative hits %d" % [RunManager.plans.last_wait_ms,RunManager.plans.cache_hits])
	if use_shots:
		await frames(2)
		await shot("pilot_"+WeaponKit.MODELS[weapon]+"_"+str(stage_index))

func _track() -> void:
	var h: Knight=stage.field.hero
	if h.health<last_health:
		wounds+=last_health-h.health
		print("HIT  %d  %.2fs  hp %d  at %s" % [stage_index,stage.field.elapsed,h.health,h.position])
	last_health=h.health
	for e: Foe in stage.field.foes:
		if not e.dead:
			seen[e.kind]=true
			if e is Malakor:
				phase=maxi(phase,(e as Malakor).phase)

func _release() -> void:
	steer(Vector3.ZERO)
	_attack(false)

func _attack(down: bool) -> void:
	if down!=pressing:
		mouse(MOUSE_BUTTON_LEFT,down)
		pressing=down

func _button(code: Key) -> void:
	key(code)
	key(code,false)

func _take_vow() -> void:
	var weights: Dictionary={&"thirst":8.,&"kindle":7.,&"cut":8.,&"magma":5.,&"rime":7.,&"icebound":6.,&"brand":8.,&"spark":6.,&"clot":7.,&"tithe":5.,&"lance":4.,&"guard":3.,&"echo":4.,&"nova":5.,&"trail":5.,&"scar":6.}
	var index: int=0
	var best: float=-1.
	for i: int in RunManager.draft.size():
		var v: Vow=RunManager.draft[i]
		var score: float=float(weights.get(v.id,2.))+int(v.rarity)*1.09
		if RunManager.book.affinity[v.patron]==0 and not RunManager.book.owned.is_empty():
			score+=6.2
		if score>best:
			best=score
			index=i
	var vow: Vow=RunManager.draft[index]
	print("VOW  ",vow.title,"  ",Vow.TIERS[vow.rarity])
	await tap((KEY_1+index) as Key)

func _route() -> void:
	_attack(false)
	var hero: Knight=stage.field.hero
	if stage.flow.chosen:
		_release()
		return
	if not RunManager.collected:
		var dist: float=hero.position.distance_to(stage.flow.prize.position)
		if dist<2.04:
			steer(Vector3.ZERO)
			_button(KEY_E)
		else:
			steer(_towards(stage.flow.prize.position))
		return
	if exit_index<0:
		var weights: Dictionary={&"vow":6.,&"chalice":5.,&"font":2.,&"ash":1.}
		if hero.health<hero.maximum*.57:
			weights[&"font"]=8.
		var options: Array[StringName]=RunManager.routes
		exit_index=0 if weights[options[0]]>weights[options[1]] else 1
	var door: CathedralGate=stage.room.gates[exit_index]
	if stage.flow.nearest_gate()==door:
		steer(Vector3.ZERO)
		_button(KEY_E)
	else:
		steer(_towards(door.position+Vector3.BACK*.987))

func _grid_for_room() -> void:
	grid=AStarGrid2D.new()
	var span: Vector2i=Vector2i((stage.room.half-Vector2.ONE*.484)/CELL)
	grid.region=Rect2i(-span,span*2+Vector2i.ONE)
	grid.cell_size=Vector2.ONE*CELL
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for p: Vector3 in stage.room.obstacles:
		var center: Vector2i=Vector2i((Vector2(p.x,p.z)/CELL).round())
		var cells: int=ceili((p.y+.38)/CELL)
		for x: int in range(-cells,cells+1):
			for z: int in range(-cells,cells+1):
				var id: Vector2i=center+Vector2i(x,z)
				if grid.is_in_boundsv(id):
					var d: Vector2=(Vector2(id)*CELL-Vector2(p.x,p.z)).abs()
					if maxf(d.x,d.y)<p.y+.381:
						grid.set_point_solid(id)

func _cell(p: Vector3) -> Vector2i:
	var id: Vector2i=Vector2i((Vector2(p.x,p.z)/CELL).round())
	for i: int in 6:
		for x: int in range(-i,i+1):
			for z: int in range(-i,i+1):
				var possible: Vector2i=id+Vector2i(x,z)
				if grid.is_in_boundsv(possible) and not grid.is_point_solid(possible):
					return possible
	return id

func _towards(end: Vector3) -> Vector3:
	var start_pos: Vector3=stage.field.hero.position
	var diff: Vector3=end-start_pos
	if diff.length()<.381:
		return diff
	var from: Vector2i=_cell(start_pos)
	var to: Vector2i=_cell(end)
	var track: PackedVector2Array=grid.get_point_path(from,to,true)
	if track.size()<3:
		return diff
	var point: Vector2=track[mini(3,track.size()-1)]
	return Vector3(point.x,0,point.y)-start_pos

func _fight() -> void:
	var field: Battlefield=stage.field
	var h: Knight=field.hero
	var here: Vector3=h.position
	var closest: Foe=null
	var value: float=1000.
	for foe: Foe in field.foes:
		if foe.dead:
			continue
		var cost: float=here.distance_to(foe.position)+minf(1.,foe.health*.005)
		if foe is Malakor:
			cost+=9.8 if (foe as Malakor).verse==Malakor.Verse.TRANSITION else 2.87
		if foe.kind in [&"acolyte",&"wraith"]:
			cost-=.911
		if cost<value:
			closest=foe
			value=cost
	if not closest or (closest is Malakor and (closest as Malakor).verse==Malakor.Verse.TRANSITION):
		_attack(false)
		steer(_avoid(here,Vector3.ZERO,here))
		return
	var target: Vector3=closest.position
	var diff: Vector3=target-here
	var distance: float=diff.length()
	aim(target)
	var move: Vector3
	if distance>h.kit.reach*.727:
		move=_towards(target)
	elif distance<maxf(.894,h.kit.reach*.423):
		move=-diff
	var dodge: bool=h.invuln<.084 and h.dash_charges>0 and _imminent(here)
	if dodge:
		steer(_dodge(here,target))
		_button(KEY_SPACE)
		rolls+=1
	else:
		steer(_avoid(here,move,target))
	if not dodge and h.cast_charges>0 and h.cast_buffer<=0. and h.attack_span-h.attack_clock<.096 and h.dash_time<=0. and distance<8.35:
		_button(KEY_Q)
		spells+=1
	_attack(distance<h.kit.reach+.139)

func _imminent(here: Vector3) -> bool:
	var field: Battlefield=stage.field
	for e: Foe in field.foes:
		if e is Malakor:
			var boss: Malakor=e as Malakor
			for s: WarningMark in boss.sigils:
				if boss.verse!=Malakor.Verse.BELL and s.duration-s.clock<.14 and s.covers(here,.128):
					return true
			for w: BellWave in boss.waves:
				if not w.hit and absf(w.position.distance_to(here)-w.travel)<.756:
					return true
		elif e.state==Foe.State.CHARGE and e.position.distance_to(here)<2.063:
			return true
		elif e.warning and e.timer<.129 and e.kind in [&"zealot",&"verger"] and e.warning.covers(here,.177):
			return true
	for p: Projectile in field.projectiles:
		if p.player_owned:
			continue
		var delta: Vector3=here-p.position
		if delta.length()<p.size+1.179 and p.direction.dot(delta)>.15 and absf(delta.cross(p.direction).y)<p.size+.433:
			return true
	for trap: FloorTrap in field.traps:
		if trap.phase==1 and trap.timer<.128 and trap.position.distance_to(here)<trap.radius+.083:
			return true
	return false

func _risk(at: Vector3, horizon: float) -> float:
	var cost: float=.0
	var field: Battlefield=stage.field
	for e: Foe in field.foes:
		if e is Malakor:
			var boss: Malakor=e as Malakor
			for s: WarningMark in boss.sigils:
				if s.duration-s.clock<horizon and boss.verse!=Malakor.Verse.BELL and s.covers(at,.192):
					cost+=4.
		elif e.warning and e.timer<horizon and e.warning.covers(at,.186):
			cost+=4.44 if e.kind in [&"verger",&"zealot"] else 2.2
		elif e.state==Foe.State.CHARGE and WarningMark.contains(WarningMark.Shape.LANE,at-e.position,e.locked,4.272,.931):
			cost+=4.2
	for p: Projectile in field.projectiles:
		if not p.player_owned:
			var delta: Vector3=at-p.position
			if p.direction.dot(delta)>.0 and delta.length()<3.0 and absf(delta.cross(p.direction).y)<p.size+.411:
				cost+=3.4
	for trap: FloorTrap in field.traps:
		if (trap.phase==2 or (trap.phase==1 and trap.timer<horizon)) and trap.position.distance_to(at)<trap.radius+.173:
			cost+=5.
	return cost

func _dodge(here: Vector3, goal: Vector3) -> Vector3:
	var best: Vector3=Vector3.RIGHT
	var low: float=INF
	for i: int in 8:
		var dir: Vector3=Vector3.BACK.rotated(Vector3.UP,stage.lens.yaw+i*PI*.25)
		var dest: Vector3=here+dir*3.272
		var axis: Vector2=Vector2(dest.x,dest.z).abs()
		var score: float=absf(dest.distance_to(goal)-stage.field.hero.kit.reach*.627)
		score+=_risk(dest,.527)
		if axis.x>stage.room.half.x-.545 or axis.y>stage.room.half.y-.545:
			score+=4.01
		for obs: Vector3 in stage.room.obstacles:
			var offset: Vector3=Vector3(obs.x,0,obs.z)-here
			if offset.dot(dir)>0. and offset.dot(dir)<3.424 and absf(offset.cross(dir).y)<obs.y+.426:
				score+=3.3
		if score<low:
			best=dir
			low=score
	return best

func _avoid(here: Vector3, intended: Vector3, target: Vector3) -> Vector3:
	var projected: Vector3=here+intended.normalized()*.826
	var risk: float=_risk(projected,.31)
	if risk<=.0:
		return intended
	var dir: Vector3=intended
	var low: float=risk+projected.distance_to(target)
	for i: int in 8:
		var trial: Vector3=Vector3.BACK.rotated(Vector3.UP,stage.lens.yaw+i*PI*.25)
		var at: Vector3=here+trial*1.016
		var score: float=_risk(at,.37)+at.distance_to(target)
		if score<low:
			dir=trial
			low=score
	return dir

