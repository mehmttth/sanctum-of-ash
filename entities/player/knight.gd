class_name Knight
extends Combatant

const DASH_DURATION: float = .162
const DASH_RELOAD: float = .896
const CAST_RELOAD: float = 2.28
const ACTIVE_POINT: float = .185

var kit: WeaponKit
var dash_charges: int = 1
var max_dashes: int = 1
var dash_cd: float = 0.0
var cast_charges: int = 2
var cast_cd: float = 0.0
var cast_pose: float = 0.0
var invuln: float = 0.0
var dash_time: float = 0.0
var dash_window: float = 0.0
var dash_dir: Vector3
var next_echo: float = 0.0
var attack_buffer: float = 0.0
var dash_buffer: float = 0.0
var cast_buffer: float = 0.0
var attack_clock: float = 0.0
var attack_span: float = 0.0
var attack_dir: Vector3
var hit_sent: bool = false
var dash_strike: bool = false
var combo: int = -1
var combo_reset: float = 0.0
var intent: Vector3
var walk: Vector3
var strike_count: int = 0
var last_damage: int = 0
var cast_reload: float = CAST_RELOAD
var incense: Node3D
var rest_angle: float = -.763

# Presentation only. These springs and pose factors never feed the combat clock.
var mantle_lag: PoseSpring=PoseSpring.new()
var lamp_lag: PoseSpring=PoseSpring.new()
var incense_lag: PoseSpring=PoseSpring.new()
var dive_lag: PoseSpring=PoseSpring.new()
var last_yaw: float=0.
var hook_previous: Vector3
var hook_valid: bool=false
var turn_speed: float=0.
var pose_weight: float=0.
var swing_phase: float=0.
var attack_thrust: float=0.
var lunge: float=0.
var windup: float=0.
var cast_push: float=0.
var cast_pull: float=0.
var slash_side: float=1.
var power_stroke: bool=false
var dive_weight: float=0.

func spawn(field: Battlefield, at: Vector3) -> void:
	configure(field,&"penitent",at,RunManager.capacity,.335,Art.HERO)
	health = RunManager.hp
	sync_upgrades()
	Art.point(lamp,Vector3(0,-.243,.103),Color("ffad38"),1.21,1.973)
	Art.halo(lamp,Vector3(0,-.238,.024),1.277,Color("ff8611"),.586)
	equip(RunManager.weapon)
	look(Vector3.FORWARD)
	last_yaw=rotation.y
	_pose(0,0,0)

func sync_upgrades() -> void:
	max_dashes = 1+SaveManager.levels[1]
	dash_charges = max_dashes
	cast_reload = CAST_RELOAD-SaveManager.levels[3]*.24
	if GameManager.mode in [GameManager.Mode.HUB,GameManager.Mode.MIRROR]:
		maximum = 100+12*SaveManager.levels[0]
		health = maximum
		RunManager.capacity = maximum
		RunManager.hp = maximum

func equip(slot: int) -> void:
	kit = WeaponKit.get_kit(slot)
	if blade:
		blade.free()
	if is_instance_valid(offhand):
		offhand.free()
	offhand = null
	incense = null
	hook_valid=false
	incense_lag.reset()
	blade = Art.model(hand_r,kit.model,paint)
	if kit.model=="dagger":
		offhand = Art.model(hand_l,kit.model,paint)
		_actor_light(offhand)
	if kit.model=="scythe":
		incense = blade.find_child("Thurible",true,false) as Node3D
	_actor_light(blade)
	combo = -1
	attack_clock = 0
	attack_span = 0
	EventBus.equipment_changed.emit()

func queue_actions(event: InputEvent) -> void:
	if event.is_action_pressed(&"attack"):
		attack_buffer = .224
	if event.is_action_pressed(&"dash"):
		dash_buffer = .139
	if event.is_action_pressed(&"cast"):
		cast_buffer = .192

func read_aim() -> Vector3:
	if GameManager.using_pad:
		var stick: Vector2 = Vector2(Input.get_joy_axis(0,JOY_AXIS_RIGHT_X),Input.get_joy_axis(0,JOY_AXIS_RIGHT_Y))
		if stick.length()>.238:
			return arena.lens.screen_vector(stick.normalized())
	return intent.normalized() if intent.length_squared()>.04 else face

func advance(dt: float) -> void:
	age_hit(dt)
	_cooldowns(dt)
	intent = arena.lens.screen_vector(Input.get_vector(&"walk_left",&"walk_right",&"walk_up",&"walk_down"))
	var aim: Vector3 = read_aim()
	if dash_buffer>0 and dash_charges>0 and dash_time<=0 and dash_window<.1:
		_dash(aim)
	var motion: Vector3
	var dashing: bool = dash_time>0
	if dash_time>0:
		motion = dash_dir*19.7
		dash_time = maxf(0,dash_time-dt)
		next_echo -= dt
		if next_echo <= 0:
			VFXManager.ghost(body,RunManager.book.color(&"dash"))
			next_echo = .034
		if dash_time<=0:
			dash_window = .188
	else:
		if attack_span<=0:
			if cast_buffer>0 and cast_charges>0:
				_cast(aim)
			if attack_buffer>0 or (Input.is_action_pressed(&"attack") and not GameManager.block_primary):
				_attack(aim)
		var restricted: bool = attack_span>0 and attack_clock/attack_span<.62
		walk = walk.move_toward(intent*5.86*(.4 if restricted else 1.),dt*(59. if intent.length()>.1 else 72.))
		motion = walk
		if attack_span>0:
			attack_clock += dt
			var u: float = attack_clock/attack_span
			if u<.432:
				motion += attack_dir*(1.06 if dash_strike else kit.step)/(.432*attack_span)
			if not hit_sent and u>=ACTIVE_POINT:
				_strike()
			if u>=1.0:
				attack_span = 0.0
				attack_clock = 0.0
		elif cast_pose<=0 and intent.length_squared()>.04:
			turn(intent.normalized(),dt,24.0)
	slide(motion)
	if dashing:
		arena.vows.dash_step(position,dash_time<=0)
	_pose(dt,walk.length()/5.86,1.0 if dash_time>0 else 0.0)
	attack_buffer = maxf(0,attack_buffer-dt)
	dash_buffer = maxf(0,dash_buffer-dt)
	cast_buffer = maxf(0,cast_buffer-dt)

func _cooldowns(dt: float) -> void:
	invuln = maxf(0,invuln-dt)
	dash_window = maxf(0,dash_window-dt)
	combo_reset = maxf(0,combo_reset-dt)
	cast_pose = maxf(0,cast_pose-dt)
	if dash_charges < max_dashes:
		dash_cd = maxf(.0,dash_cd-dt)
		if dash_cd<=0:
			dash_charges+=1
			if dash_charges < max_dashes:
				dash_cd = DASH_RELOAD
	if cast_charges < 2:
		cast_cd = maxf(0,cast_cd-dt)
		if cast_cd<=0:
			cast_charges+=1
			if cast_charges<2:
				cast_cd = cast_reload
			EventBus.sound.emit(&"ready")

func _dash(aim: Vector3) -> void:
	dash_buffer = 0
	dash_dir = intent.normalized() if intent.length_squared()>.12 else aim
	look(dash_dir)
	if dash_charges==max_dashes:
		dash_cd = DASH_RELOAD
	dash_charges -= 1
	attack_span = 0
	attack_clock = 0
	dash_time = DASH_DURATION
	next_echo = 0
	invuln = maxf(invuln,.243)
	impulse = Vector3.ZERO
	walk = Vector3.ZERO
	EventBus.sound.emit(&"dash")
	arena.vows.dash_start(position)
	VFXManager.burst(position+Vector3.UP*.197,RunManager.book.color(&"dash"),7,.87)

func _attack(aim: Vector3) -> void:
	attack_buffer = 0
	attack_dir = aim
	look(aim)
	dash_strike = dash_window>0
	dash_window = 0
	combo = 0 if dash_strike or combo_reset<=0 else (combo+1)%kit.length()
	attack_span = .368 if dash_strike else kit.times[combo]
	combo_reset = attack_span+.554
	attack_clock = 0
	hit_sent = false
	EventBus.sound.emit(kit.sound)

func _strike() -> void:
	hit_sent = true
	strike_count += 1
	var reach: float = kit.range_for(combo,dash_strike)
	var angle: float = kit.angle_for(combo,dash_strike)
	var heavy: bool = combo==kit.length()-1 or dash_strike
	VFXManager.slash(position,attack_dir,reach,angle,1 if combo%2==0 else -1,RunManager.book.color(&"attack"),heavy,false,heavy and kit.model!="scythe")
	arena.cleave(position,attack_dir,reach,angle,kit.damage(combo,dash_strike)+3*SaveManager.levels[2],heavy)

func _cast(aim: Vector3) -> void:
	cast_buffer = 0
	cast_pose = .274
	if cast_charges == 2:
		cast_cd = cast_reload
	cast_charges -= 1
	look(aim)
	arena.fire(position+aim*.427,aim,true)
	EventBus.sound.emit(&"cast")
	EventBus.trauma.emit(.187)

func heal(amount: int) -> void:
	var gain: int = mini(maximum-health,amount)
	if gain<=0 or dead:
		return
	health += gain
	RunManager.hp = health
	EventBus.hit.emit(position,gain,&"heal")
	EventBus.vitality_changed.emit(health,maximum)
	VFXManager.burst(position+Vector3.UP,Color("82ffc2"),8,.54)

func hurt(amount: int, force: Vector3) -> bool:
	if invuln>0 or dead or GameManager.mode!=GameManager.Mode.BATTLE:
		return false
	health = maxi(0,health-amount)
	last_damage = amount
	arena.vows.on_hurt(position)
	RunManager.hp = health
	invuln = .62
	impulse = force
	flash_hit(Color("ff4739"))
	EventBus.hit.emit(position,amount,&"hurt")
	EventBus.sound.emit(&"hurt")
	EventBus.vitality_changed.emit(health,maximum)
	EventBus.trauma.emit(.49)
	VFXManager.burst(position+Vector3.UP,Color("ff2118"),12)
	if health==0 and RunManager.defiance:
		RunManager.defiance = false
		heal(ceili(maximum*.4))
		invuln = 1.961
		VFXManager.ring(position,Color("ffda85"),3.6,.74)
		EventBus.notice.emit("Last Vow   •   Rise again")
		EventBus.sound.emit(&"bell")
	elif health==0:
		dead = true
		EventBus.hero_fell.emit()
	return true

func _pose(dt: float, pace: float, dive: float) -> void:
	var u: float=clampf(attack_clock/attack_span,0.,1.) if attack_span>0. else 0.
	_phase_curves(u)
	dive_weight=clampf(dive_lag.step(Vector3(dive,0,0),dt,44. if dive>0 else 26.,.805).x,0.,1.)
	biped(dt,pace,pose_weight,.0,dive_weight)
	_stance()
	_torso()
	match kit.model:
		"dagger": _knives()
		"scythe": _reap(dt)
		_: _vigil()
	_secondary(dt)

func _phase_curves(u: float) -> void:
	# Anticipate to .16. The shoulder passes the target on the active frame,
	# then the blade continues across the body to .36 before settling.
	var load_up: float=smoothstep(.0,.16,u)
	var snap: float
	if u<ACTIVE_POINT:
		snap=.39*smoothstep(.16,ACTIVE_POINT,u)
	else:
		var through: float=clampf((u-ACTIVE_POINT)/(.36-ACTIVE_POINT),0.,1.)
		snap=1.-.61*pow(1.-through,2.61)
	var release: float=clampf((u-.36)/.64,0.,1.)
	var settle: float=(1.-smoothstep(.06,1.,release))*(1.+.107*sin(13.*release)*exp(-3.6*release))
	pose_weight=load_up*(1.-smoothstep(.06,1.,release))
	swing_phase=(2.*snap-1.)*load_up*settle
	attack_thrust=load_up*snap*settle
	lunge=load_up*smoothstep(.151,.254,u)*(1.-smoothstep(.398,.962,u))
	windup=load_up*(1.-snap)
	slash_side=1. if combo%2==0 else -1.
	power_stroke=dash_strike or combo==kit.length()-1
	var cast_u: float=clampf(1.-cast_pose/.274,0.,1.)
	cast_push=smoothstep(.015,.26,cast_u)*(1.-smoothstep(.34,1.,cast_u))
	cast_pull=sin(PI*clampf(cast_u/.194,0.,1.))+.42*sin(PI*clampf((cast_u-.342)/.658,0.,1.))

func _stance() -> void:
	var knife: bool=kit.model=="dagger"
	var low: float=pose_weight*(.058 if knife else .027)+(.067 if power_stroke else .017)*lunge
	low+=.028*cast_push+.031*flinch()+.164*dive_weight
	spine.position.y-=low
	leg_r.position.y=hip_y-low*.898
	leg_l.position.y=hip_y-low*.898
	var lead_left: bool=slash_side>0. if not power_stroke else false
	var front: Node3D=leg_l if lead_left else leg_r
	var rear: Node3D=leg_r if lead_left else leg_l
	var knee: Node3D=shin_l if lead_left else shin_r
	var ankle: Node3D=shin_r if lead_left else shin_l
	var plant: float=maxf(pose_weight,.66*cast_push)
	var deep: float=maxf(lunge if power_stroke else .0,.668*pose_weight if knife else .0)
	front.rotation.x=lerpf(front.rotation.x,-.409-.354*deep,plant)
	knee.rotation.x=lerpf(knee.rotation.x,.476+.372*deep,plant)
	rear.rotation.x=lerpf(rear.rotation.x,-.102-.13*deep,plant)
	ankle.rotation.x=lerpf(ankle.rotation.x,.493+.317*deep,plant)
	leg_l.rotation.x=lerpf(leg_l.rotation.x,-.812,dive_weight)
	leg_r.rotation.x=lerpf(leg_r.rotation.x,.207,dive_weight)
	shin_l.rotation.x=lerpf(shin_l.rotation.x,1.305,dive_weight)
	shin_r.rotation.x=lerpf(shin_r.rotation.x,.721,dive_weight)

func _torso() -> void:
	var shock: float=flinch()
	var twist: float=.687*swing_phase*slash_side
	var lean_in: float=-.166*windup+.287*attack_thrust
	var bank: float=-.114*slash_side*swing_phase
	if kit.model=="scythe":
		twist=.183*pose_weight+.904*swing_phase*slash_side
		lean_in=-.095*windup+.329*attack_thrust
		bank=-.191*slash_side*swing_phase
	elif kit.model=="dagger":
		twist=.769*swing_phase*slash_side
		lean_in=.189*pose_weight+.163*attack_thrust
		bank=-.167*slash_side*swing_phase
	if power_stroke:
		twist*=.546 if kit.model!="scythe" else .85
		lean_in+=-.089*windup+.286*lunge
		bank*=.597
	var cast_blend: float=1.-.51*pose_weight
	lean_in+=(.226*cast_push-.218*cast_pull)*cast_blend
	twist+=(.159*cast_pull-.563*cast_push)*cast_blend
	var tilt: Vector3=Vector3(lean_in,twist,bank)+Vector3(.983,-.136,.054)*dive_weight
	tilt+=Vector3(-.351,.185,-.127)*shock
	spine.rotation+=tilt
	hood.rotation+=Vector3(-tilt.x*.586-.104*windup+.144*shock,-tilt.y*.754,-tilt.z*.61)
	arm_l.rotation.x-=.411*shock
	arm_r.rotation.x-=.192*shock

func _cast_arm() -> void:
	if cast_push+cast_pull<.001:
		return
	var power: float=clampf(cast_push+cast_pull,.0,1.)
	var target: Vector3=Vector3(.498,1.392,.327).lerp(Vector3(.112,1.481,.987),cast_push)
	reach_hand(true,target,Vector3(.61,-.8,-.111),power)
	fore_r.rotation.z-=.122*cast_push

func _vigil() -> void:
	var s: float=swing_phase*slash_side
	var to: Vector3
	var wrist: Basis
	var rest: Basis=blade_frame(rest_angle+.058*sin(cadence)*gait,1.896+.101*sin(cadence)*gait,.389)
	if power_stroke:
		# Lift above the pauldron, drive down across the runner, then check the weight.
		to=Vector3(-.319+.252*swing_phase,1.655-.569*swing_phase,.356+.479*attack_thrust)
		wrist=blade_frame(-.183+.509*swing_phase,1.014+1.006*swing_phase-.288*windup,.411+.409*swing_phase)
		reach_hand(false,to,Vector3(-.937,-.179,-.828),pose_weight)
		reach_hand(true,Vector3(.482+.157*attack_thrust,1.258+.294*windup,.488*windup-.293*attack_thrust),Vector3(.892,-.401,-.369),pose_weight)
	else:
		var extension: float=1.-minf(1.,absf(s))
		to=Vector3(-.311+.612*s,1.383-.128*s+.123*windup,.422+.491*extension+.163*s)
		wrist=blade_frame(1.287*s,1.526+.274*s*slash_side,.398-.397*s)
		reach_hand(false,to,Vector3(-.804,-.659,-.451),pose_weight)
		reach_hand(true,Vector3(.531+.201*s,1.181+.227*windup,.222-.582*s),Vector3(.794,-.642,-.661),pose_weight)
	if dive_weight>.0:
		reach_hand(false,Vector3(-.625,.767,-.482),Vector3(-.893,-.124,-.639),dive_weight)
		reach_hand(true,Vector3(.487,.863,.884),Vector3(.681,-.945,-.41),dive_weight)
		rest=rest.slerp(blade_frame(-2.648,1.437,.433),dive_weight)
	_cast_arm()
	orient_grip(false,rest.slerp(wrist,pose_weight),.185*pose_weight,Vector3.UP*1.961)

func _knives() -> void:
	var crossing: float=1.-minf(1.,absf(swing_phase))
	for left: bool in [false,true]:
		var side: float=1. if left else -1.
		var cutting: bool=(left and slash_side<0) or (not left and slash_side>0)
		var wrist: Basis
		var to: Vector3
		if cutting:
			to=Vector3(side*(.243-.505*swing_phase),1.252-.284*swing_phase+.198*windup,.451+.392*crossing+.133*swing_phase)
			wrist=blade_frame(-side*1.163*swing_phase,1.536+.37*swing_phase,.324*side)
			if power_stroke:
				to+=Vector3(side*.104,.442*windup,.15*attack_thrust)
				wrist=blade_frame(-side*.674*swing_phase,1.096+.914*swing_phase,side*.533)
		else:
			to=Vector3(.673*side,1.114+.097*swing_phase,.111-.476*swing_phase)
			wrist=blade_frame(side*(1.406+.738*swing_phase),1.514+.294*windup,-side*.477)
			if power_stroke:
				to=Vector3(side*.27,1.38+.313*windup,.262+.475*attack_thrust)
				wrist=blade_frame(side*(.468-.537*swing_phase),1.672-.436*windup,side*.217)
		reach_hand(left,to,Vector3(side,-.756,-.612),pose_weight)
		var rest: Basis=blade_frame(side*(.833+1.519*dive_weight),1.788-.357*dive_weight+.106*gait,PI if left else .29)
		orient_grip(left,rest.slerp(wrist,pose_weight),.144*pose_weight)
	_cast_arm()

func _reap(dt: float) -> void:
	var sweep: float=swing_phase*slash_side
	var rest: Basis=blade_frame(-.765,.505+.146*gait+.646*dive_weight,.29)
	var pitch: float=1.368+.256*attack_thrust-.427*windup
	if power_stroke:
		pitch+=.112*attack_thrust-.472*windup
	var shaft: Basis=spine.basis*blade_frame(-.531+.763*sweep,pitch,.126-.404*sweep)
	var grip: Vector3=spine.transform*Vector3(-.119+.132*sweep,.369+.131*windup,.527-.061*absf(sweep))
	var point: Vector3=reach_hand(false,grip,Vector3(-1.,-.617,-.266),pose_weight)
	var actual: Basis=orient_grip(false,rest.slerp(shaft,pose_weight),.0,incense.position,.968)
	# The second palm braces the lower curve of the wooden shaft.
	var offset: Vector3=Vector3(-.018,-.409,0)
	var brace: Vector3=point+actual*offset
	var reach: float=fore_l.position.length()+hand_l.position.length()-.004
	var delta: Vector3=brace-spine.transform*arm_l.position
	if pose_weight>.91 and delta.length()>reach:
		# Bring the primary hand back inside the support arm's reach.
		var correction: Vector3=(delta.limit_length(reach)-delta)*smoothstep(.91,1.,pose_weight)
		point=reach_hand(false,point+correction,Vector3(-1.,-.617,-.266),1.)
		actual=orient_grip(false,actual,.0,incense.position,.968)
		brace=point+actual*offset
	reach_hand(true,brace,Vector3(.94,-.412,-.589),pose_weight)
	_cast_arm()
	if not incense:
		return
	var hook: Vector3=incense.global_position
	var pull: Vector3=Vector3.ZERO
	if dt>0. and hook_valid:
		pull=-(hook-hook_previous)/dt
		pull.y=0.
		pull=(pull*.126).limit_length(1.51)
	hook_previous=hook
	hook_valid=true
	var bob: Vector3=incense_lag.step(pull,dt,17.3,.397)
	var axis: Vector3=Vector3(bob.x,-.89,bob.z+.076*sin(age*3.12)).normalized()
	var hanger: Basis=Basis(Quaternion(Vector3.DOWN,axis))*Basis(Vector3.UP,rotation.y)
	var heel: Node3D=incense.get_parent_node_3d()
	incense.basis=heel.global_basis.orthonormalized().transposed()*hanger

func _secondary(dt: float) -> void:
	var yaw_delta: float=angle_difference(last_yaw,rotation.y)
	last_yaw=rotation.y
	if dt>.0:
		var angular: float=clampf(yaw_delta/dt,-15.,15.)
		# Dash and strike can change heading in a single tick. Preserve the
		# impulse so cloth and hanging metal still carry it into the next pose.
		turn_speed=angular if absf(yaw_delta)>.33 else lerpf(turn_speed,angular,1.-exp(-dt*13.6))
	var torsion: float=spine.rotation.y
	var turn: float=turn_speed*.036
	var speed: float=clampf(walk.length()/5.86,0.,1.)
	var side: float=(basis.transposed()*walk).x/5.86
	var loose: float=sin(age*3.139)*.024+sin(cadence)*gait*.081
	var wind: float=.429*speed+.513*dive_weight+.338*attack_thrust+.067*cast_push
	var flowing: Vector3=mantle_lag.step(Vector3(wind,-turn-.52*torsion,-side*.283-turn*.453+.29*torsion),dt,15.7,.646)
	cape.rotation=Vector3(.133+loose+flowing.x-.457*spine.rotation.x+.46*dive_weight,flowing.y,flowing.z)
	# Counter-rotate the belt pivot so the lantern hangs down in world space.
	var pull: Vector3=Vector3(speed*.285+dive_weight*.998+.483*attack_thrust+.21*cast_push,-.41*torsion,-.69*turn+.403*torsion-side*.321)
	var sway: Vector3=lamp_lag.step(pull,dt,19.6,.489)
	lamp.rotation=Vector3(-.071+loose*1.622,.0,.126)-spine.rotation+sway

