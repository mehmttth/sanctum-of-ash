extends GameHarness

func _ready() -> void:
	if "--type" in OS.get_cmdline_user_args():
		start()
		await _pointer_and_type_checks(true)
		finish()
		return
	start(true)
	var f: Battlefield = stage.field
	var hero: Knight = f.hero
	var foe: Foe = f.foes[0]
	var kit: WeaponKit = hero.kit
	check(kit.length()==3 and kit.damage(2,false)>kit.damage(0,false),"Vigil combo data")
	check(WarningMark.contains(WarningMark.Shape.CONE,Vector3.FORWARD*2.,Vector3.FORWARD,2.5,1.),"Cone includes forward target")
	check(not WarningMark.contains(WarningMark.Shape.CONE,Vector3.BACK,Vector3.FORWARD,2.5,1.),"Cone excludes behind")
	check(WarningMark.contains(WarningMark.Shape.LANE,Vector3(.5,0,-2),Vector3.FORWARD,3.,.6),"Lane width")
	aim(foe.position)
	await frames(56)
	check(foe.warning!=null,"Verger commits to a telegraph")
	var hp: int = hero.health
	while foe.timer>.13 and foe.state==Foe.State.PREPARE:
		await frames(1)
	key(KEY_D)
	await tap(KEY_SPACE)
	check(hero.invuln>0 and not hero.hurt(99,Vector3.ZERO),"Dash protects against damage")
	await frames(11)
	key(KEY_D,false)
	check(hero.health==hp and foe.attack_total>0,"Windup resolves and dash escapes")
	aim(foe.position)
	mouse(MOUSE_BUTTON_LEFT,true)
	await frames(3)
	mouse(MOUSE_BUTTON_LEFT,false)
	check(hero.dash_strike,"Buffered dash strike")
	await frames(60)
	check(hero.dash_charges==hero.max_dashes,"Dash recharges")
	for e: Foe in f.foes:
		e.state = Foe.State.REST
	hero.position = Vector3.ZERO
	stage.lens.snap(hero.position)
	var dummy: Foe = f.summon(&"verger",Vector3.FORWARD*2.)
	dummy.state = Foe.State.REST
	dummy.health = 300
	aim(dummy.position)
	mouse(MOUSE_BUTTON_LEFT,true)
	await frames(51)
	mouse(MOUSE_BUTTON_LEFT,false)
	check(hero.combo==2 and hero.strike_count==4,"Three-hit chain after lunge")
	check(dummy.health==201,"Combo deals 24 + 29 + 46")
	await frames(28)
	var line_a: Foe = f.summon(&"verger",Vector3(-2,0,2))
	var line_b: Foe = f.summon(&"verger",Vector3(-2,0,-.4))
	line_a.state = Foe.State.REST
	line_b.state = Foe.State.REST
	hero.position = Vector3(-2,0,4.5)
	stage.lens.snap(hero.position)
	aim(line_a.position)
	await tap(KEY_Q)
	await frames(24)
	check(line_a.health==27 and line_b.health==27,"Relic lance pierces once per target")
	check(hero.cast_charges==1,"Cast charge spent")
	await frames(154)
	check(hero.cast_charges==2,"Cast regains charge")
	check(VFXManager.effects.is_empty(),"Transient effects expire")
	await _vow_tests()
	await _enemy_tests()
	await _rooms()
	await _meta_loop()
	await _finale()
	_profile_checks()
	_backup_checks()
	_status_checks()
	await _room_counters()
	_audio_checks()
	await _presentation_checks()
	await _pointer_and_type_checks()
	finish()

func _vow_tests() -> void:
	var f: Battlefield = load_slice()
	var b: VowBook = f.vows.book
	var distinct: bool = true
	for id: StringName in VowBook.KEYS:
		var common: Vow = VowBook.make(id)
		var rare: Vow = VowBook.make(id,Vow.Rarity.RARE)
		var epic: Vow = VowBook.make(id,Vow.Rarity.EPIC)
		distinct = distinct and common.id==id and epic.power()>rare.power() and rare.power()>common.power() and not common.text().contains("{n}")
		b.choose(common)
	check(distinct and b.owned.size()==18,"All 18 resource definitions with increasing rarity")
	check(b.links.size()==3,"Three patron duos unlocked")
	b.choose(VowBook.make(&"rime",Vow.Rarity.EPIC))
	check(b.power(&"rime")>46 and VowBook.make(&"rime").power()==26,"Stacked ranks keep template resources immutable")
	var e: Foe = f.summon(&"verger",Vector3.ZERO)
	e.state = Foe.State.REST
	e.maximum=900
	e.health=900
	for i: int in 3:
		f.vows.blade_contact(e)
	check(e.status.bleed_stacks==5 and e.status.chill_time>0 and e.status.burn_power==3,"Melee stacks Bleed, Scorch and Chill")
	check(e.status.tempo()==0. and f.vows.pulses.size()==1,"Third strike applies root and Cautery")
	var damage: Vector2i = e.status.advance(.501)
	check(damage==Vector2i(3,10),"Half-second elemental tick math")
	f.hero.health=35
	f.vows.swing(f.hero.position,Vector3.FORWARD,false,false)
	f.vows.swing(f.hero.position,Vector3.FORWARD,false,false)
	f.vows.swing(f.hero.position,Vector3.FORWARD,true,true)
	check(f.hero.health==37 and f.projectiles.size()==1 and f.vows.pulses.size()==2,"Thirst, Firebrand and Crown on qualifying swing")
	f.vows.cast_hit(e)
	check(f.vows.pulses.size()==5 and e.status.root_time>0 and e.status.scorch_time>0,"Molten, echo and blood casts with Tempered Glass")
	f.vows.dash_start(e.position)
	f.vows.dash_step(e.position+Vector3.RIGHT*.31,false)
	f.vows.dash_step(e.position+Vector3.RIGHT*1.396,true)
	check(f.vows.pulses.size()==8 and e.health==883,"Trail, frost nova, Thorn Passage and Crimson Dirge")
	f.vows.on_hurt(Vector3.ZERO)
	check(f.vows.pulses.size()==9,"Glass Aegis schedules frozen retaliation")
	await frames(24)
	check(e.health<801,"Area damage resolves in simulation")
	var kill_base: int = f.vows.pulses.size()
	f.vows.on_kill(e)
	f.vows.on_kill(e)
	f.vows.on_kill(e)
	check(f.hero.health==41 and f.vows.pulses.size()==kill_base+6,"Pyre and Shatter stack, third kill heals")
	await frames(220)
	check(e.status.bleed_stacks==0 and e.status.root_time==0,"Transient statuses expire")
	check(WarningMark.contains(WarningMark.Shape.CIRCLE,Vector3.RIGHT*1.9,Vector3.BACK,2.,PI),"Circular area containment")
	check(not WarningMark.contains(WarningMark.Shape.LANE,Vector3(1.1,0,0),Vector3.BACK,7.,.662),"Lane excludes lateral dodge")

func _enemy_tests() -> void:
	for id: StringName in [&"zealot",&"acolyte",&"gargoyle",&"wraith"]:
		var f: Battlefield = load_slice()
		var enemy: Foe = f.summon(id,Vector3(0,0,-.58))
		enemy.prepare(Vector3.BACK)
		var from: Vector3 = enemy.position
		var area: WarningMark.Shape = enemy.warning.style
		await frames(ceili(enemy.windup*60)+3)
		check(enemy.attack_total==1,"Attack cycle  "+str(id))
		match id:
			&"zealot":
				check(area==WarningMark.Shape.CIRCLE and f.hero.health==83 and enemy.chain!=null,"Armoured circular impact")
			&"acolyte":
				check(f.projectiles.size()==1 and f.projectiles[0].variant==&"spirit","Acolyte launches spirit")
			&"gargoyle":
				await frames(42)
				check(area==WarningMark.Shape.LANE and enemy.position.z>4. and f.hero.health==85,"Gargoyle hits once and stops")
			&"wraith":
				check(f.projectiles.size()==3,"Three crescents")
				await frames(103)
				check(enemy.position.distance_to(from)>1.,"Wraith leaves its firing position")

func _rooms() -> void:
	stage.start_run(851)
	var templates: Dictionary = {}
	for index: int in range(1,7):
		var f: Battlefield = stage.field
		var template: int = stage.room.variant
		templates[template] = true
		check(RunManager.chamber==index and f.room.gates.size()==2 and f.room.gates[0].locked and f.room.gates[1].locked,"Chamber %d locked, %s" % [index,f.room.room_name])
		check(not f.urns.is_empty() and f.foes.size()>=2,"Urns and initial wave")
		if index==1:
			var urn: OfferingUrn = f.urns[0]
			var ash: int = SaveManager.ash
			f.cleave(urn.position+Vector3.BACK,Vector3.FORWARD,1.817,.84,36,false)
			check(urn.broken and SaveManager.ash==ash+1,"Cleave breaks ceramic and grants Ash")
		if template in [2,4]:
			var hazard: FloorTrap = f.traps[0]
			hazard.timer=.001
			hazard.advance(.01,f)
			check(hazard.phase==1 and hazard.warning!=null,"Timed floor warning")
			move_to(hazard.position)
			hazard.advance(1.19,f)
			hazard.advance(.09,f)
			check(f.hero.health<f.hero.maximum and hazard.phase==2,"Trap damage after windup")
			move_to(Vector3(0,0,4.583))
		await clear_waves()
		check(RunManager.current_wave==RunManager.wave_count and RunManager.cleared,"All staged waves cleared")
		check(not f.room.gates[0].locked and not f.room.gates[1].locked and f.room.gates[0].reward!=f.room.gates[1].reward,"Two distinct open reward gates")
		move_to(stage.flow.prize.position)
		await frames(3)
		if GameManager.mode==GameManager.Mode.VOW:
			check(RunManager.draft.size()==3,"Saints' Vows offer three choices")
			var count: int = RunManager.book.owned.size()
			await tap(KEY_2)
			check(GameManager.mode==GameManager.Mode.BATTLE and RunManager.book.owned.size()==count+1,"Number key chooses a Vow")
		check(RunManager.collected,"Collected chamber reward")
		if index<6:
			var choice: int = index%2
			var expected: StringName = f.room.gates[choice].reward
			await through_door(choice)
			check(RunManager.reward==expected,"Chosen door carries reward forward")
	check(templates.size()==5,"All five templates visited before the altar")


func _meta_loop() -> void:
	var earned: int=SaveManager.ash
	var attempts: int=SaveManager.stats.attempts
	stage.field.hero.invuln=0
	stage.field.hero.hurt(999,Vector3.ZERO)
	await frames(2)
	check(GameManager.mode==GameManager.Mode.SUMMARY and not RunManager.won,"Death summary")
	await tap(KEY_ENTER)
	await frames(3)
	check(GameManager.mode==GameManager.Mode.HUB and SaveManager.ash==earned,"Death returns to safe Sanctuary with Ash")
	check(not stage.field.hero.hurt(500,Vector3.ZERO),"Hub blocks damage")
	move_to(Sanctuary.MIRROR+Vector3.BACK*1.23)
	await tap(KEY_E)
	check(GameManager.mode==GameManager.Mode.MIRROR,"Interact with Mirror")
	await tap(KEY_1)
	check(SaveManager.levels[0]==1 and stage.field.hero.health==112 and SaveManager.ash==earned-8,"Vitality purchase costs Ash and updates hero")
	await tap(KEY_ESCAPE)
	move_to(Sanctuary.RACK+Vector3.BACK*1.2)
	await tap(KEY_E)
	check(GameManager.mode==GameManager.Mode.RACK,"Interact with rack")
	await tap(KEY_2)
	var fighter: Knight=stage.field.hero
	check(fighter.kit.length()==4 and is_instance_valid(fighter.offhand),"Dagger pair equipped")
	move_to(Sanctuary.DUMMY+Vector3.BACK*1.569)
	aim(Sanctuary.DUMMY)
	mouse(MOUSE_BUTTON_LEFT,true)
	await frames(43)
	mouse(MOUSE_BUTTON_LEFT,false)
	check(stage.hub.training.total>=80 and fighter.combo==3,"Four quick cuts on the effigy")
	await frames(19)
	move_to(Sanctuary.RACK+Vector3.BACK*1.248)
	await tap(KEY_E)
	await tap(KEY_3)
	check(fighter.kit.model=="scythe" and is_instance_valid(fighter.incense) and not is_instance_valid(fighter.offhand),"Scythe and hanging incense replace both blades")
	check(WeaponKit.get_kit(1).reach<WeaponKit.get_kit(0).reach and WeaponKit.get_kit(0).reach<WeaponKit.get_kit(2).reach,"Weapon reach order")
	move_to(stage.hub.gate.position+Vector3.BACK*1.3)
	await tap(KEY_E)
	await frames(48)
	check(GameManager.mode==GameManager.Mode.BATTLE and RunManager.chamber==1 and SaveManager.stats.attempts==attempts+1,"Gate starts a fresh run")
	check(stage.field.hero.maximum==112 and stage.field.hero.kit.model=="scythe" and RunManager.book.owned.is_empty(),"Fresh run preserves Mirror and weapon only")

func _finale() -> void:
	for i: int in range(1,7):
		await clear_waves()
		move_to(stage.flow.prize.position)
		await frames(3)
		if GameManager.mode==GameManager.Mode.VOW:
			await tap(KEY_3)
		await through_door((i+1)%2)
	if GameManager.mode==GameManager.Mode.VOW:
		await tap(KEY_1)
	check(RunManager.chamber==7 and stage.room.variant==5 and is_instance_valid(stage.flow.boss),"Sixth gate reaches High Altar")
	var f: Battlefield=stage.field
	var boss: Malakor=stage.flow.boss
	var hero: Knight=f.hero
	boss._begin(Malakor.Verse.ERUPTION)
	check(boss.sigils.size()==3,"Three delayed eruptions")
	await frames(112)
	check(boss.exposed and boss.sigils.is_empty(),"Slam leaves the boss exposed")
	var hp: int = boss.health
	boss.damage(40,Vector3.ZERO,false)
	check(hp-boss.health==49,"Punish window multiplies damage")
	hero.invuln=0
	move_to(boss.position+Vector3.BACK*3.48)
	boss._begin(Malakor.Verse.BELL)
	await frames(71)
	check(boss.waves.size()==1,"Bell produces a traveling ring")
	var before: int=hero.health
	await frames(17)
	aim(boss.position)
	await tap(KEY_SPACE)
	await frames(22)
	check(hero.health==before,"Dash crosses expanding bell unharmed")
	boss.damage(9999,Vector3.ZERO,true)
	check(boss.phase==2 and not boss.dead and boss.health==689,"Threshold cannot skip phase two")
	check(boss.damage(300,Vector3.ZERO,true)==0,"Transition is protected")
	check(stage.room.window_mat.get_shader_parameter(&"crimson")==1.,"Crimson windows in phase two")
	await frames(111)
	check(f.foes.size()==3 and boss.summoned and boss.verse==Malakor.Verse.PILLARS,"Two Acolytes and pillar salvo")
	boss._call_choir()
	check(f.foes.size()==3,"Choir summon is one-time")
	await frames(94)
	check(boss.exposed and boss.sigils.is_empty(),"Pillar slam resolves and opens a window")
	for e: Foe in f.foes:
		if e!=boss:
			e.damage(e.health,Vector3.FORWARD,true)
	boss.damage(9999,Vector3.ZERO,true)
	await frames(2)
	check(GameManager.mode==GameManager.Mode.SUMMARY and RunManager.won and SaveManager.stats.clears==1,"Boss clear records victory once")
	await tap(KEY_ENTER)
	await frames(3)
	check(GameManager.mode==GameManager.Mode.HUB and SaveManager.stats.best_chamber==7,"Victory returns to Sanctuary with best chamber")

func _profile_checks() -> void:
	check(SaveManager.path==SaveManager.TEST_PATH,"QA profile isolated")
	var earned: int=SaveManager.ash
	SaveManager.settings.shake=.32
	SaveManager.settings.retro=false
	var stored: bool=SaveManager.write_save()
	SaveManager.defaults()
	check(stored and SaveManager.read_save() and SaveManager.ash==earned and SaveManager.weapon==2 and SaveManager.levels[0]==1,"JSON round trip for equipment and upgrades")
	check(SaveManager.stats.clears==1 and SaveManager.stats.best_chamber==7 and SaveManager.stats.total_kills>30 and SaveManager.stats.attempts>=2,"Lifetime counters persisted")
	check(is_equal_approx(SaveManager.settings.shake,.32) and not SaveManager.settings.retro,"Settings round trip")
	var original: Dictionary=SaveManager.snapshot()
	SaveManager.ash=0
	check(not SaveManager.purchase(1),"Insufficient Ash is rejected")
	SaveManager.ash=500
	check(SaveManager.purchase(1) and not SaveManager.purchase(1) and SaveManager.purchase(2) and SaveManager.purchase(3) and SaveManager.purchase(4),"Mirror caps and all five upgrade types")
	stage.start_run(2836)
	var hero: Knight=stage.field.hero
	check(hero.dash_charges==2 and hero.cast_reload<2.28,"Dash and cast upgrades apply")
	hero.hurt(9999,Vector3.ZERO)
	check(hero.health==45 and not hero.dead and not RunManager.defiance,"Last Vow restores 40 percent once")
	hero.invuln=0
	hero.hurt(9999,Vector3.ZERO)
	check(hero.dead and GameManager.mode==GameManager.Mode.SUMMARY,"Next defeat ends the run")
	SaveManager.unpack(original)
	SaveManager.write_save()


func _audio_checks() -> void:
	check(AudioManager.clips.size()==24,"Complete generated sound catalogue")
	var pcm_ok: bool=true
	var healthy: bool=true
	var hashes: Dictionary={}
	for id: StringName in AudioManager.clips:
		var clip: AudioStreamWAV=AudioManager.clips[id]
		var raw: PackedByteArray=clip.data
		pcm_ok=pcm_ok and raw.size()%2==0 and raw.size()>512 and clip.format==AudioStreamWAV.FORMAT_16_BITS and not clip.stereo
		var peak: int=0
		var sum: float=0.
		var energy: float=0.
		for i: int in range(0,raw.size(),2):
			var sample: int=raw.decode_s16(i)
			sum+=sample
			energy+=sample*sample
			peak=maxi(peak,absi(sample))
		healthy=healthy and peak>900 and peak<32765 and absf(sum*2./raw.size())<800. and sqrt(energy*2./raw.size())>110.
		hashes[hash(raw)]=true
		if id==&"drone":
			check(clip.loop_mode==AudioStreamWAV.LOOP_FORWARD and clip.loop_end*2==raw.size() and absi(raw.decode_s16(0)-raw.decode_s16(raw.size()-2))<650,"Ambient loop closes continuously")
	check(pcm_ok and hashes.size()==24,"Distinct PCM16 buffers")
	check(healthy,"Audible sample energy, low DC bias and peak headroom")
	AudioManager.play(&"knives")
	AudioManager.play(&"reap")
	AudioManager.play(&"sword")
	var a: int=AudioServer.get_bus_index(AudioManager.AMBIENCE)
	var b: int=AudioServer.get_bus_index(AudioManager.MIXER)
	SaveManager.settings.ambience=.0
	SaveManager.settings.sfx=.74
	EventBus.settings_changed.emit()
	check(AudioServer.is_bus_mute(a) and not AudioServer.is_bus_mute(b) and is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(b)),.74),"Separate ambience and SFX bus controls")

func _presentation_checks() -> void:
	SaveManager.defaults()
	EventBus.settings_changed.emit()
	stage.title_screen()
	await frames(3)
	var yaw: float=stage.lens.yaw
	await frames(25)
	check(stage.lens.yaw!=yaw and GameManager.mode==GameManager.Mode.TITLE,"Live title camera")
	await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	check(GameManager.mode==GameManager.Mode.SETTINGS,"Open settings")
	await tap(KEY_LEFT)
	check(is_equal_approx(SaveManager.settings.master,.77),"Volume keys")
	for i: int in 4:
		await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	check(not SaveManager.settings.retro and not stage.retro.visible,"Retro post-process toggled")
	await tap(KEY_ESCAPE)
	await tap(KEY_DOWN)
	await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	check(GameManager.mode==GameManager.Mode.CONTROLS,"Open controls")
	await tap(KEY_ESCAPE)
	await tap(KEY_ENTER)
	await frames(3)
	check(GameManager.mode==GameManager.Mode.HUB,"Play opens Sanctuary")
	stage.start_run(212)
	await tap(KEY_ESCAPE)
	var elapsed: float=stage.field.elapsed
	await frames(12)
	check(GameManager.mode==GameManager.Mode.PAUSE and stage.field.elapsed==elapsed,"Pause freezes simulation")
	await tap(KEY_ESCAPE)
	await frames(4)
	check(GameManager.playing() and stage.field.elapsed>elapsed,"Resume restarts simulation")
	await tap(KEY_ESCAPE)
	for i: int in 3:
		await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	await frames(3)
	check(GameManager.mode==GameManager.Mode.HUB,"Leave run for Sanctuary")

func _pointer_and_type_checks(only_type: bool=false) -> void:
	var ui: Interface=stage.ui
	var fits: bool=true
	for id: StringName in VowBook.KEYS:
		for tier: Vow.Rarity in [Vow.Rarity.COMMON,Vow.Rarity.RARE,Vow.Rarity.EPIC]:
			var vow: Vow=VowBook.make(id,tier)
			var body: String=vow.text()
			var pixels: int=ui.card_type_size(body)
			var card: Vector2=Illumination.BOOK.get_multiline_string_size(body,HORIZONTAL_ALIGNMENT_CENTER,272,pixels)
			var ledger: Vector2=Illumination.BOOK.get_multiline_string_size(body,HORIZONTAL_ALIGNMENT_LEFT,412,17)
			var title_width: float=Illumination.HEAD.get_string_size(vow.title,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x
			var on_card: float=Illumination.BOOK.get_multiline_string_size("Ag",HORIZONTAL_ALIGNMENT_CENTER,272,pixels).y
			var in_book: float=Illumination.BOOK.get_multiline_string_size("Ag",HORIZONTAL_ALIGNMENT_LEFT,412,17).y
			if card.y>on_card*3. or ledger.y>in_book*2. or title_width>=289:
				print("Overflow in ",vow.id," ",tier," card ",card," ledger ",ledger," title ",title_width)
				fits=false
	check(fits,"All 54 Vow and rarity combinations fit the card and ledger")
	if only_type:
		return
	await tap(KEY_ESCAPE)
	pointer_to(ui.menu_rect(1).get_center())
	mouse(MOUSE_BUTTON_LEFT,true)
	mouse(MOUSE_BUTTON_LEFT,false)
	await frames(2)
	check(GameManager.mode==GameManager.Mode.SETTINGS,"Mouse opens pause settings")
	var left: Vector2=ui.menu_rect(2).position+Vector2(284,26)
	pointer_to(left)
	mouse(MOUSE_BUTTON_LEFT,true)
	pointer_to(left+Vector2(128,0))
	mouse(MOUSE_BUTTON_LEFT,false)
	await frames(1)
	check(is_equal_approx(SaveManager.settings.ambience,.5) and ui.drag_index==-1,"Slider tracks pointer and releases")
	await tap(KEY_ESCAPE)
	await tap(KEY_ESCAPE)
	stage.start_run(133)
	await clear_waves()
	move_to(stage.flow.prize.position)
	await frames(3)
	var target: Vow=RunManager.draft[2]
	pointer_to(ui.card_rect(2).get_center())
	mouse(MOUSE_BUTTON_LEFT,true)
	await frames(5)
	check(RunManager.book.owned.has(target) and stage.field.hero.strike_count==0,"Mouse chooses one Vow without triggering a slash")
	mouse(MOUSE_BUTTON_LEFT,false)
	await tap(KEY_TAB)
	check(GameManager.mode==GameManager.Mode.LEDGER,"Tab opens Vow ledger")
	await tap(KEY_TAB)
	check(GameManager.mode==GameManager.Mode.BATTLE,"Ledger closes with Tab")


func _backup_checks() -> void:
	var original: Dictionary=SaveManager.snapshot()
	var previous: String=SaveManager.path
	SaveManager.path="res://test_shots/recovery.json"
	SaveManager.ash=134
	check(SaveManager.write_save(),"Initial recovery profile")
	SaveManager.ash=135
	check(SaveManager.write_save(),"Previous profile rotated")
	var broken: FileAccess=FileAccess.open(SaveManager.path,FileAccess.WRITE)
	broken.store_string("{\"ash\": 1")
	broken.close()
	SaveManager.defaults()
	check(SaveManager.read_save() and SaveManager.corrupt and SaveManager.ash==134,"Truncated JSON falls back to last valid backup")
	SaveManager.ash=140
	var repaired: bool=SaveManager.write_save()
	SaveManager.defaults()
	check(repaired and SaveManager.read_save() and not SaveManager.corrupt and SaveManager.ash==140 and FileAccess.file_exists(SaveManager.path+".bad"),"Repair preserves rejected file and becomes readable")
	check(not SaveManager.unpack({"version":1,"ash":"invalid"}) and SaveManager.ash==140,"Reject a nonnumeric profile without mutating the active one")
	check(SaveManager.unpack({"version":1,"ash":-4,"weapon":6,"stats":{"best_chamber":88},"settings":{"shake":2.,"retro":0},"mirror":[-9,52,66,-64,11,50]}) and SaveManager.weapon==2 and SaveManager.stats.best_chamber==7 and SaveManager.levels==[0,1,5,0,1] and SaveManager.settings.shake==1. and SaveManager.settings.retro and SaveManager.ash==0,"Save values clamp to gameplay ranges")
	SaveManager.path=previous
	SaveManager.unpack(original)

func _status_checks() -> void:
	var s: Conditions=Conditions.new()
	s.advance(1.491)
	s.ignite(3)
	check(s.advance(.211)==Vector2i.ZERO,"Scorch timer starts at application")
	s.cut(2,2)
	check(s.advance(.294)==Vector2i(3,0) and s.advance(.212)==Vector2i(0,4),"Independent Bleed and Scorch clocks")
	check(s.advance(4.)==Vector2i(15,20) and s.advance(1.)==Vector2i.ZERO,"Only six ticks per three-second status")
	s.cut(1)
	s.advance(.443)
	s.cut(2,8)
	check(s.advance(.063)==Vector2i(0,10) and s.bleed_stacks==5,"Refresh and stack without resetting the next pulse")
	s.chill(40,.4)
	check(s.tempo()==0.,"Root halts windup")
	s.advance(.43)
	check(is_equal_approx(s.tempo(),.6),"Chill remains after root")
	s.advance(3.)
	check(s.tempo()==1. and s.bleed_stacks==0,"Chill and stacks expire")
	var stop: int=0
	GameManager.enter(GameManager.Mode.BATTLE)
	GameManager.hitstop(.049)
	while not GameManager.tick(1./60.) and stop<8:
		stop+=1
	check(stop==3,"Kill hitstop lasts 50 ms at 60 Hz")

func _room_counters() -> void:
	SaveManager.defaults()
	var f: Battlefield=load_slice()
	var book: VowBook=RunManager.book
	book.choose(VowBook.make(&"spark"))
	book.choose(VowBook.make(&"tithe"))
	var victim: Foe=f.summon(&"verger",Vector3.FORWARD*2.)
	for i: int in 2:
		f.vows.on_kill(victim)
		f.vows.swing(Vector3.ZERO,Vector3.BACK,false,false)
	check(book.ember_swings==2 and book.tithe_kills==2,"Vows remember qualifying strikes and kills")
	stage.replace_room(1,Vector3.BACK*2.7,false)
	f=stage.field
	f.hero.health=51
	victim=f.summon(&"verger",Vector3.FORWARD*2.)
	f.vows.on_kill(victim)
	f.vows.swing(f.hero.position,Vector3.RIGHT,false,false)
	check(f.projectiles.size()==1 and f.hero.health==55 and book.tithe_kills==0 and book.ember_swings==0,"Firebrand and Tithe can trigger across a door")
	await frames(1)
	RunManager.restart(512)
	check(RunManager.book.owned.is_empty() and RunManager.book.ember_swings==0 and RunManager.book.tithe_kills==0,"New run clears all Vow counters")

