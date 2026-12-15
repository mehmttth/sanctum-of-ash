extends GameHarness

func _ready() -> void:
	var stamp: int=Time.get_ticks_usec()
	start()
	if "--profile" in OS.get_cmdline_user_args():
		print("BUILD  Title %.1f ms" % ((Time.get_ticks_usec()-stamp)*.001))
		await _benchmark()
		finish()
		return
	if "--gallery" in OS.get_cmdline_user_args() or "--motion" in OS.get_cmdline_user_args():
		await _gallery()
		finish()
		return
	if "--layout" in OS.get_cmdline_user_args():
		await _layout()
		finish()
		return
	await frames(20)
	check(AudioManager.room_tone.playing,"Synthesized ambience is playing")
	await shot("title")
	await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	await tap(KEY_LEFT)
	await shot("settings")
	await tap(KEY_ESCAPE)
	await tap(KEY_DOWN)
	await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	await shot("controls")
	await tap(KEY_ESCAPE)
	await tap(KEY_ENTER)
	await frames(13)
	await shot("hub")
	await tap(KEY_ESCAPE)
	await shot("pause")
	await tap(KEY_ESCAPE)
	check(GameManager.mode==GameManager.Mode.HUB,"Menu back and pause resume")
	if "--menus" in OS.get_cmdline_user_args():
		finish()
		return
	check(await walk_near(Sanctuary.MIRROR,1.636),"Walk to the Mirror")
	await tap(KEY_E)
	check(GameManager.mode==GameManager.Mode.MIRROR,"Mirror interaction")
	await shot("mirror")
	await tap(KEY_ESCAPE)
	check(await walk_near(Sanctuary.RACK,1.663),"Walk to the rack")
	await tap(KEY_E)
	check(GameManager.mode==GameManager.Mode.RACK,"Rack interaction")
	await shot("rack")
	await tap(KEY_ESCAPE)
	check(await walk_near(Vector3(0,0,-1.701),.46),"Return to the runner")
	if not await leave_hub(851):
		check(false,"Sanctuary gate transition")
		finish()
		return
	var hero: Knight = stage.field.hero
	var foe: Foe = stage.field.foes[0]
	aim(foe.position)
	var before: Vector3=hero.position
	key(KEY_D)
	await frames(5)
	key(KEY_D,false)
	check(hero.position.distance_to(before)>.11,"WASD in combat")
	key(KEY_A)
	await frames(5)
	key(KEY_A,false)
	await frames(7)
	await shot("nave")
	for i: int in 96:
		if foe.warning:
			break
		aim(foe.position)
		await frames(1)
	await frames(3)
	check(foe.warning!=null,"Floor rune active")
	await shot("warning")
	aim(hero.position+Vector3(3.8,0,2.124))
	mouse(MOUSE_BUTTON_LEFT,true)
	await _attack_frame(hero,0,.085,"windup")
	mouse(MOUSE_BUTTON_LEFT,false)
	await _attack_frame(hero,0,.462,"slash")
	check(AudioManager.played.has(&"sword") and AudioManager.played.has(&"warn"),"Windup and slash play their sound cues")
	if "--slice" in OS.get_cmdline_user_args():
		finish()
		return
	key(KEY_A)
	await frames(7)
	key(KEY_A,false)
	aim(hero.position+Vector3(3.822,0,2.782))
	mouse(MOUSE_BUTTON_LEFT,true)
	await _attack_frame(hero,1,.415,"second")
	mouse(MOUSE_BUTTON_LEFT,false)
	await frames(4)
	aim(hero.position+Vector3(4.36,0,-1.163))
	mouse(MOUSE_BUTTON_LEFT,true)
	await _attack_frame(hero,2,.091,"overhead")
	await _attack_frame(hero,2,.396,"third")
	mouse(MOUSE_BUTTON_LEFT,false)
	key(KEY_A)
	key(KEY_S)
	await tap(KEY_SPACE)
	for i: int in 17:
		if hero.dash_time>0. and hero.dash_time<=.071:
			break
		await frames(1)
	check(hero.invuln>0 and hero.dash_time>0,"Dash active with immunity")
	await shot("dash")
	key(KEY_A,false)
	key(KEY_S,false)
	check(hero.strike_count==3,"Three blade strokes")
	aim(hero.position+stage.lens.screen_vector(Vector2(3.5,-1.)))
	mouse(MOUSE_BUTTON_LEFT,true)
	await _attack_frame(hero,0,.35,"dash_strike")
	mouse(MOUSE_BUTTON_LEFT,false)
	check(hero.dash_strike and hero.strike_count==4,"Dash links to a heavy strike")
	await frames(23)
	aim(hero.position+stage.lens.screen_vector(Vector2(4.7,-.6)))
	await tap(KEY_Q)
	await frames(3)
	check(hero.cast_charges==1 and not stage.field.projectiles.is_empty(),"Input launched Relic")
	await shot("cast")
	if "--combat" in OS.get_cmdline_user_args():
		finish()
		return
	await clear_waves()
	await frames(8)
	move_to(stage.flow.prize.position+Vector3.BACK*2.857)
	await frames(60)
	await shot("gates")
	move_to(stage.flow.prize.position)
	await frames(5)
	await shot("vows")
	await tap(KEY_1)
	check(RunManager.book.owned.size()==1,"Vow equipped")
	await tap(KEY_TAB)
	await shot("ledger")
	await tap(KEY_TAB)
	for i: int in range(2,6):
		await through_door(0)
		move_to(Vector3(.531,0,1.907))
		await frames(37)
		await shot("room_"+str(stage.room.variant))
		await clear_waves()
		move_to(stage.flow.prize.position)
		await frames(3)
		if GameManager.mode==GameManager.Mode.VOW:
			await tap(KEY_2)
	for index: int in [5,6]:
		await through_door(index%2)
		if index==5:
			await clear_waves()
			move_to(stage.flow.prize.position)
			await frames(4)
		if GameManager.mode==GameManager.Mode.VOW:
			await tap(KEY_2)
	var boss: Malakor=stage.flow.boss
	move_to(Vector3(0,0,1.789))
	for i: int in 200:
		if boss.verse==Malakor.Verse.CLEAVE and boss.timer<=.204:
			break
		await frames(1)
	check(boss.coil>.8 and boss.verse==Malakor.Verse.CLEAVE,"Malakor draws the crozier back during the warning")
	await shot("boss")
	for i: int in 67:
		if boss.state==Foe.State.RECOVER and boss.recovery_age>=.044:
			break
		await frames(1)
	await shot("boss_strike")
	for i: int in 142:
		if boss.verse==Malakor.Verse.ERUPTION and boss.timer<=1.01:
			break
		await frames(1)
	await shot("eruption")
	for i: int in 157:
		if boss.exposed and boss.recovery_age>=.431:
			break
		await frames(1)
	check(boss.exposed and boss.spine.rotation.x>.58,"The boss visibly slumps in the punish window")
	await shot("boss_exposed")
	boss.damage(805,Vector3.ZERO,true)
	await frames(43)
	await shot("transition")
	await frames(105)
	await shot("choir")
	boss.damage(1000,Vector3.ZERO,true)
	await frames(6)
	await shot("victory")
	check(AudioManager.played.has(&"victory") and AudioManager.played.has(&"bell") and AudioManager.played.has(&"toll"),"Bell cues for clear, altar and victory")
	await tap(KEY_ENTER)
	await frames(3)
	if not await leave_hub(16612):
		check(false,"Return to Sanctuary and second start")
		finish()
		return
	stage.field.hero.hurt(1000,Vector3.ZERO)
	await frames(5)
	await shot("death")
	finish()

func _attack_frame(actor: Knight, index: int, phase: float, stem: String) -> void:
	for i: int in 64:
		if actor.combo==index and actor.attack_span>0. and actor.attack_clock>=phase*actor.attack_span:
			await shot(stem)
			var hilt: Vector2=stage.lens.unproject_position(actor.blade.global_position)
			var tip: Vector2=stage.lens.unproject_position(actor.blade.to_global(Vector3.UP*1.961))
			print("POSE  %s  %.3f  hilt %s tip %s" % [stem,actor.attack_clock/actor.attack_span,hilt,tip])
			return
		await frames(1)
	check(false,"Reached swing phase for "+stem)

func _layout() -> void:
	SaveManager.stats.attempts=128
	SaveManager.stats.clears=71
	SaveManager.ash=14592
	await frames(24)
	await shot("continue_title")
	await tap(KEY_ENTER)
	await frames(2)
	for id: StringName in [&"Mirror",&"Rack",&"Gate",&"Effigy"]:
		move_to(stage.hub.targets[id]+Vector3.BACK*1.241)
		await frames(18)
		await shot("by_"+String(id).to_lower())
	stage.start_run(133)
	await clear_waves()
	move_to(stage.flow.prize.position)
	await frames(8)
	RunManager.draft.assign([VowBook.make(&"trail",Vow.Rarity.EPIC),VowBook.make(&"icebound"),VowBook.make(&"thirst",Vow.Rarity.RARE)])
	await frames(2)
	await shot("long_vows")
	await tap(KEY_1)
	for id: StringName in [&"icebound",&"lance",&"scar",&"magma",&"brand",&"thirst"]:
		RunManager.book.choose(VowBook.make(id,Vow.Rarity.RARE))
	await tap(KEY_TAB)
	await shot("full_ledger")
	await tap(KEY_TAB)
	for i: int in range(4):
		move_to(Vector3(7.2*(1 if i%2==0 else -1),0,6.8*(1 if i<2 else -1)))
		await frames(20)
		await shot("corner_"+str(i))
	stage.finish_run(true,"The Choir Falls Silent")
	await frames(2)
	await shot("full_summary")

func _benchmark() -> void:
	for screen: int in 4:
		var stamp: int=Time.get_ticks_usec()
		if screen>0:
			var existing: int=RunManager.plans.cache_hits
			if screen==1:
				stage.go_home()
			elif screen==2:
				stage.start_run(611)
			else:
				RunManager.chamber=7
				RunManager.chamber_start(&"chalice")
				stage.begin_chamber()
			print("BUILD  %s %.1f ms  recipe wait %.2f ms  prepared %s" % [stage.room.room_name,(Time.get_ticks_usec()-stamp)*.001,RunManager.plans.last_wait_ms,existing<RunManager.plans.cache_hits])
			if screen==1:
				RunManager.plans.prepare(611+163,0,true)
		await frames(18)
		var costs: Array[float]=[]
		var calls: int=0
		var triangles: int=0
		stamp=Time.get_ticks_usec()
		if screen>1:
			aim(stage.field.foes[0].position)
			mouse(MOUSE_BUTTON_LEFT,true)
		for i: int in 173:
			# This diagnostic jumps straight to seven. Prime the recipe normally
			# scheduled at the beginning of chamber six.
			if screen==2 and i==85:
				RunManager.plans.prepare(611+7*163,5,false)
			await RenderingServer.frame_post_draw
			var now: int=Time.get_ticks_usec()
			costs.append((now-stamp)*.001)
			stamp=now
			calls=maxi(calls,get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
			triangles=maxi(triangles,get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
		mouse(MOUSE_BUTTON_LEFT,false)
		costs.sort()
		print("PROFILE  %s  median %.2f ms, p95 %.2f ms, peak %.2f ms, %d calls, %d primitives, %.1f MiB static" % [stage.room.room_name,costs[86],costs[164],costs[-1],calls,triangles,Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.])
		check(costs[86]>0. and calls>0,"Viewport reports frame cost and draw calls")

func _gallery() -> void:
	stage.set_process(false)
	stage.set_physics_process(false)
	stage.ui.visible=false
	stage.retro.visible=false
	stage.room.visible=false
	stage.room.glow.fog_enabled=false
	stage.room.glow.background_color=Color("2c3040")
	stage.room.glow.ambient_light_energy=.694
	stage.room.glow.tonemap_exposure=.95
	var field: Battlefield=stage.field
	var lamp: DirectionalLight3D=DirectionalLight3D.new()
	lamp.rotation_degrees=Vector3(-46,34,0)
	lamp.light_color=Color("fff0d9")
	lamp.light_energy=1.064
	stage.add_child(lamp)
	var rim: DirectionalLight3D=DirectionalLight3D.new()
	rim.rotation_degrees=Vector3(-31,-161,0)
	rim.light_color=Color("b9d6ff")
	rim.light_energy=1.238
	stage.add_child(rim)
	stage.lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	stage.lens.keep_aspect=Camera3D.KEEP_WIDTH
	stage.lens.size=10.478
	stage.lens.position=Vector3(0,2.192,15)
	stage.lens.look_at(Vector3(0,1.086,0))
	if "--motion" in OS.get_cmdline_user_args():
		await _motion_studies()
		return
	_place_model(field.hero,Vector3(-3.894,0,0),.29)
	var back: Knight=Knight.new()
	field.add_child(back)
	back.spawn(field,Vector3.ZERO)
	_place_model(back,Vector3(-1.351,0,0),PI+.253)
	var v: Foe=field.summon(&"verger",Vector3(1.11,0,0))
	_place_model(v,v.position,-.168)
	var z: Foe=field.summon(&"zealot",Vector3(3.477,0,0))
	_place_model(z,z.position,-.331)
	await frames(6)
	await shot("characters")
	for actor: Combatant in [back,v,z]:
		actor.visible=false
	field.hero.equip(1)
	_place_model(field.hero,Vector3(-4.087,0,0),.167)
	var a: Foe=field.summon(&"acolyte",Vector3(-1.833,0,0))
	_place_model(a,a.position,.198)
	var w: Foe=field.summon(&"wraith",Vector3(0,0,0))
	_place_model(w,w.position,-.102)
	var g: Foe=field.summon(&"gargoyle",Vector3(3.149,0,0))
	_place_model(g,g.position,-.676)
	await frames(5)
	await shot("choir_models")
	for actor: Combatant in [a,w,g]:
		actor.visible=false
	field.hero.equip(2)
	_place_model(field.hero,Vector3(-3.302,0,0),.329)
	var boss: Malakor=Malakor.new()
	field.add_child(boss)
	boss.spawn(field,&"malakor",Vector3(0.,0,0))
	_place_model(boss,boss.position,-.387)
	var dummy: Effigy=Effigy.new()
	field.add_child(dummy)
	dummy.spawn(field,&"effigy",Vector3(3.496,0,0))
	await frames(6)
	await shot("altar_models")

func _place_model(actor: Combatant, at: Vector3, yaw: float) -> void:
	actor.position=at
	actor.look(Vector3.BACK.rotated(Vector3.UP,yaw))
	if actor is Knight:
		(actor as Knight).rest_angle=.984 if yaw<2. else -1.1
		(actor as Knight)._pose(.0,.0,.0)
	elif actor is Foe:
		(actor as Foe)._pose(.0,.0)

func _motion_studies() -> void:
	var field: Battlefield=stage.field
	field.hero.visible=false
	stage.lens.size=22.88
	stage.lens.position=Vector3(0,5.551,18.)
	stage.lens.look_at(Vector3(0,1.735,0))
	var beats: Array[float]=[.158,.212,.384,.756]
	for slot: int in 3:
		var group: Array[Knight]=[]
		for row: int in 3:
			for col: int in 4:
				var actor: Knight=Knight.new()
				field.add_child(actor)
				actor.spawn(field,Vector3((col-1.5)*5.641,(1.-row)*4.206,0))
				actor.equip(slot)
				actor.look(Vector3.BACK.rotated(Vector3.UP,.394))
				actor.last_yaw=actor.rotation.y
				actor.combo=(actor.kit.length()-1) if row==2 else row
				actor.attack_span=actor.kit.times[actor.combo]
				for j: int in 19:
					actor.attack_clock=actor.attack_span*beats[col]*j/18.
					actor._pose(actor.attack_span*beats[col]/18.,.0,.0)
				group.append(actor)
		await frames(3)
		await shot("motion_"+WeaponKit.MODELS[slot])
		for actor: Knight in group:
			actor.queue_free()
	await frames(2)
	await _locomotion_studies()
	await frames(2)
	await _monster_studies()

func _locomotion_studies() -> void:
	var field: Battlefield=stage.field
	var group: Array[Knight]=[]
	stage.lens.size=19.62
	stage.lens.look_at(Vector3(0,1.266,0))
	for row: int in 3:
		for col: int in 4:
			var actor: Knight=Knight.new()
			field.add_child(actor)
			actor.spawn(field,Vector3((col-1.5)*4.745,(1.-row)*3.516,0))
			actor.look(Vector3.BACK.rotated(Vector3.UP,1.144 if row!=2 else 2.138))
			actor.last_yaw=actor.rotation.y
			group.append(actor)
			for j: int in (8+col*5 if row==0 else 3+col*4):
				if row==0:
					actor.walk=actor.face*5.86
				elif row==1:
					actor.cast_pose=maxf(.0,.274-j/60.)
				actor._pose(1./60.,1. if row==0 else .0,1. if row==2 and j<10 else .0)
	await frames(2)
	await shot("motion_steps")
	for actor: Knight in group:
		actor.queue_free()


func _monster_studies() -> void:
	var field: Battlefield=stage.field
	var group: Array[Foe]=[]
	stage.lens.size=21.446
	stage.lens.position=Vector3(0,4.64,21.)
	stage.lens.look_at(Vector3(0,1.52,0))
	for row: int in 3:
		for col: int in 4:
			var subject: Foe=field.summon([&"verger",&"zealot",&"gargoyle"][row],Vector3((col-1.5)*5.216,(1.-row)*3.942,.0))
			subject.look(Vector3.BACK.rotated(Vector3.UP,.551 if row!=2 else 1.052))
			group.append(subject)
			match col:
				1:
					subject.state=Foe.State.PREPARE
					subject.timer=.096
				2:
					subject.state=Foe.State.RECOVER if row!=2 else Foe.State.CHARGE
					subject.timer=subject.recover-.081
				3:
					subject.state=Foe.State.STAGGER
					subject.timer=.181
			subject._pose(1./60.,.0)
	await frames(2)
	await shot("motion_foes")
	for subject: Foe in group:
		subject.queue_free()
	await frames(2)
	stage.lens.size=27.429
	stage.lens.position=Vector3(0,6.536,21.)
	stage.lens.look_at(Vector3(0,2.307,0))
	for row: int in 2:
		for col: int in 4:
			var prelate: Malakor=Malakor.new()
			field.add_child(prelate)
			prelate.spawn(field,&"malakor",Vector3((col-1.5)*6.83,(.5-row)*6.844,0))
			prelate.look(Vector3.BACK.rotated(Vector3.UP,.584))
			var verse: Malakor.Verse=Malakor.Verse.CLEAVE if row==0 else Malakor.Verse.ERUPTION
			if col==1:
				prelate.state=Foe.State.PREPARE
				prelate.verse=verse
				prelate.timer=.102
			elif col>1:
				prelate.last_verse=verse
				prelate.exposed=row==1
				prelate.timer=prelate.recover-(.07 if col==2 else .561)
			elif row==1:
				prelate.state=Foe.State.PREPARE
				prelate.verse=Malakor.Verse.TRANSITION
				prelate.timer=prelate.windup*.523
			prelate._pose(1./60.,0.)
	await frames(3)
	await shot("motion_malakor")

