extends GameHarness
## Extra rig regression checks. Run separately to keep the gameplay suite unchanged.

func _ready() -> void:
	start(true)
	stage.set_physics_process(false)
	var field: Battlefield=stage.field
	for slot: int in 3:
		_swing_checks(field.hero,slot)
	_locomotion(field.hero)
	_tells(field)
	_altar(field)
	_visibility()
	finish()

func _visibility() -> void:
	var field: Battlefield=load_slice(1)
	var pillar: Node3D=stage.room.pillars[-1]
	var approach: Vector3=(pillar.position-stage.lens.position).normalized()
	approach.y=.0
	var location: Vector3=pillar.position+approach.normalized()*2.256
	var enemy: Foe=field.summon(&"zealot",location)
	var colliders: Array[Vector3]=stage.room.obstacles.duplicate()
	var height: float=stage.room._sightline(pillar,stage.lens,enemy.position,1.2)
	check(height<.53,"Cut the courtyard pier when it hides a winding-up enemy")
	var behind: float=stage.room._sightline(pillar,stage.lens,pillar.position-approach.normalized()*2.18,1.2)
	check(behind>6. and stage.room.obstacles==colliders,"Keep the distant capital and all collision unchanged")

func _swing_checks(hero: Knight, slot: int) -> void:
	hero.equip(slot)
	hero.look(Vector3(.61,.0,-.83))
	var root_pose: Transform3D=hero.transform
	var collider: CollisionShape3D=hero.get_child(0) as CollisionShape3D
	var hit_shape: Transform3D=collider.transform
	var kit: WeaponKit=hero.kit
	var longest: float=.0
	var contact: float=.0
	var brace_gap: float=.0
	var min_height: float=INF
	var hand_travel: float=.0
	var prev_torso: float=.0
	var actor_still: bool=true
	var rotations: bool=true
	var mirrored: bool=true
	var crosses: bool=true
	var shoulders: bool=true
	var last_step: bool=true
	var pendant_angle: float=0.
	for index: int in kit.length()+1:
		hero.dash_strike=index==kit.length()
		hero.combo=0 if hero.dash_strike else index
		hero.attack_span=.368 if hero.dash_strike else kit.times[index]
		var early: Vector3
		var early_yaw: float=.0
		var upper: Quaternion
		var lead: Node3D=hero.hand_l if slot==1 and hero.combo%2 else hero.hand_r
		var shoulder: Node3D=hero.arm_l if lead==hero.hand_l else hero.arm_r
		for sample: int in 201:
			var phase: float=sample/200.
			var clock: float=phase*hero.attack_span
			hero.attack_clock=clock
			hero._pose(hero.attack_span/200.,0.,0.)
			actor_still=actor_still and hero.transform==root_pose and collider.transform==hit_shape and hero.attack_clock==clock
			for joint: Node3D in [hero.spine,hero.hood,hero.arm_r,hero.arm_l,hero.hand_l,hero.hand_r,hero.cape,hero.lamp]:
				rotations=rotations and joint.basis.is_finite() and absf(joint.basis.determinant()-1.)<.0002
			contact=maxf(contact,hero.hand_r.global_position.distance_to(hero.blade.global_position))
			if hero.offhand:
				contact=maxf(contact,hero.hand_l.global_position.distance_to(hero.offhand.global_position))
			if slot==0:
				min_height=minf(min_height,hero.blade.to_global(Vector3.UP*1.961).y)
			elif slot==1:
				var tip: Vector3=Vector3(-.202,.991,0.)
				min_height=minf(min_height,minf(hero.blade.to_global(tip).y,hero.offhand.to_global(tip).y))
			elif slot==2:
				min_height=minf(min_height,hero.incense.to_global(Vector3.DOWN*.925).y)
				pendant_angle=maxf(pendant_angle,hero.incense.global_basis.y.angle_to(Vector3.UP))
				if phase>=.16 and phase<=.38:
					var brace: Vector3=hero.blade.to_global(Vector3(-.018,-.409,0.))
					brace_gap=maxf(brace_gap,hero.hand_l.global_position.distance_to(brace))
			var right: Vector3=hero.shin_r.to_global(Vector3.DOWN*.451)
			var left: Vector3=hero.shin_l.to_global(Vector3.DOWN*.451)
			longest=maxf(longest,right.distance_to(left))
			if sample==32:
				early=lead.global_position
				upper=shoulder.quaternion
				early_yaw=hero.spine.rotation.y
			elif sample==37:
				crosses=crosses and absf(hero.swing_phase+.22)<.005 and absf(hero.spine.rotation.y-early_yaw)>.19
			elif sample==72:
				hand_travel=maxf(hand_travel,lead.global_position.distance_to(early))
				shoulders=shoulders and shoulder.quaternion.angle_to(upper)>.39
				if index==1:
					mirrored=hero.spine.rotation.y*prev_torso<0.
				prev_torso=hero.spine.rotation.y
				if hero.dash_strike or index==kit.length()-1:
					last_step=last_step and hero.spine.rotation.x>.51
			elif sample==200:
				rotations=rotations and absf(hero.spine.rotation.y)<.001 and absf(hero.pose_weight)<.001
	var title: String=kit.model.capitalize()+" · "
	print("RIG  ",title," wrist gap ",contact,"  travel ",hand_travel,"  stance ",longest,"  low point ",min_height,"  brace gap ",brace_gap)
	check(actor_still,title+"root, collision and attack clocks untouched across every sample")
	check(rotations and contact<.001,title+"rigid transforms and prop pivots remain in both palms through recovery")
	check(shoulders and hand_travel>.72 and mirrored,title+"alternating torso twists, shoulder rotation and wrist travel")
	check(crosses,title+"snap crosses the unchanged active point")
	check(last_step and longest<1.27,title+"finisher and dash strike lean over a planted stance")
	if slot!=2:
		check(min_height>.035,title+"blade clears the floor")
	if slot==2:
		check(brace_gap<.001,title+"support hand stays on the shaft through the swing")
		check(min_height>.015 and pendant_angle>.16,title+"incense swings without crossing the floor")
	hero.dash_strike=false
	hero.attack_span=.0
	hero.attack_clock=.0

func _locomotion(hero: Knight) -> void:
	hero.equip(0)
	var start_height: float=hero.spine.position.y
	for i: int in 22:
		hero.age_hit(1./60.)
		hero._pose(1./60.,0.,0.)
	check(absf(hero.spine.position.y-start_height)>.002,"Idle breathing moves the shoulders")
	hero.walk=hero.face*5.86
	hero._pose(1./60.,1.,0.)
	var early: float=hero.spine.rotation.x
	for i: int in 21:
		hero._pose(1./60.,1.,0.)
	check(early<.056 and hero.spine.rotation.x>.18,"Run builds forward lean over several poses")
	hero.walk=Vector3.ZERO
	hero.look(-hero.face)
	for i: int in 8:
		hero._pose(1./60.,0.,1.)
	check(hero.spine.rotation.x>.89 and hero.cape.rotation.x>.43,"Dash dives and streams the cape")
	print("TURN  ",hero.cape.rotation, " lantern ",hero.lamp.rotation, " offset ",hero.lamp_lag.value," wind ",hero.mantle_lag.value)
	check(absf(hero.cape.rotation.y)>.082 and absf(hero.lamp.rotation.z)>.123,"Turning imparts inertia to the mantle and lantern")
	for i: int in 39:
		hero._pose(1./60.,0.,0.)
	hero.cast_pose=.2
	hero._pose(1./60.,0.,0.)
	check(hero.to_local(hero.hand_l.global_position).z>.789 and hero.spine.rotation.y<-.3,"Cast reaches with the left arm and rolls the shoulder")
	hero.cast_pose=.0
	hero.flash_hit(Color.RED)
	hero.age_hit(.037)
	hero._pose(.037,0.,0.)
	check(hero.spine.rotation.x<-.23,"Impact recoil moves the chest back")
	hero.age_hit(.24)
	hero._pose(.24,.0,.0)
	check(absf(hero.spine.rotation.x)<.051,"Recoil releases without leaving a bent rest pose")
	var a: PoseSpring=PoseSpring.new()
	var b: PoseSpring=PoseSpring.new()
	a.step(Vector3.ONE,.15,17.3,.397)
	for i: int in 9:
		b.step(Vector3.ONE,1./60.,17.3,.397)
	check(a.value.distance_to(b.value)<.0001,"Spring response agrees over subdivided time steps")

func _tells(field: Battlefield) -> void:
	for id: StringName in [&"verger",&"zealot",&"gargoyle",&"acolyte",&"wraith"]:
		var foe: Foe=field.summon(id,Vector3(3.,0.,1.))
		var root_pose: Transform3D=foe.transform
		foe.state=Foe.State.PREPARE
		foe.timer=.121
		foe._pose(.016,0.)
		var start_arm: Vector3=foe.arm_r.global_basis.y
		var early: float=foe.coil
		foe.state=Foe.State.RECOVER if id!=&"gargoyle" else Foe.State.CHARGE
		foe.timer=foe.recover-.082
		foe._pose(.016,0.)
		var travel: float=start_arm.angle_to(foe.arm_r.global_basis.y)
		foe.state=Foe.State.STAGGER
		foe.timer=.148
		foe._pose(.016,0.)
		print("FOE  ",id, " ready ",early," travel ",travel," stagger ",foe.stagger)
		check(early>.881 and travel>.379 and foe.stagger>.86 and foe.transform==root_pose,String(id)+" · windup, snap and stagger stay inside presentation")
		if id==&"zealot":
			check(foe.chain.global_position.distance_to(foe.hand_r.global_position)<.001 and foe.part("Censer").global_position.y>.35,"Censer hangs from the fist above the floor")

func _altar(field: Battlefield) -> void:
	var boss: Malakor=Malakor.new()
	field.add_child(boss)
	boss.spawn(field,&"malakor",Vector3(0.,0.,.5))
	for verse: Malakor.Verse in [Malakor.Verse.CLEAVE,Malakor.Verse.ERUPTION,Malakor.Verse.PILLARS,Malakor.Verse.BELL]:
		boss._begin(verse)
		boss.timer=.112
		boss._pose(.016,0.)
		var tip: Vector3=boss.blade.to_global(Vector3.UP*2.216)
		boss._finish_verse()
		boss.timer=boss.recover-.075
		boss._pose(.016,0.)
		var dist: float=tip.distance_to(boss.blade.to_global(Vector3.UP*2.216))
		boss.timer=boss.recover-.572
		boss._pose(.016,0.)
		var tipped: bool=boss.spine.rotation.x>.59 and boss.hood.rotation.x>.28
		var attached: bool=boss.blade.global_position.distance_to(boss.hand_r.global_position)<.001
		check(dist>1.4 and tipped==boss.exposed and attached,"Malakor · "+str(Malakor.Verse.keys()[verse])+" stroke, grip and vulnerability")
		boss._cancel()
