class_name Foe
extends Combatant

enum State { APPROACH, PREPARE, RECOVER, STAGGER, CHARGE, REST }
var state: State = State.APPROACH
var timer: float = 0
var windup: float = .81
var recover: float = 1.02
var power: int = 12
var reach: float = 2.623
var spread: float = .994
var movement: float = 2.03
var warning: WarningMark
var locked: Vector3
var push_dir: Vector3
var attack_total: int = 0
var stagger_lock: float = 0
var status: Conditions = Conditions.new()
var chain: Node3D
var wing_r: Node3D
var wing_l: Node3D
var tail: Node3D
var shot_hit: bool
var reset_space: float = 0.0
var push_resistance: float = 1.0
var charge_lane: WarningMark
var armor: bool = false
var marker: WarningMark.Shape = WarningMark.Shape.CONE
var preferred: float = 1.05
var debut: float = .0
var ailment_cd: float = 0.0
var can_stagger: bool = true
var reward_kill: bool = true

# Signed poses come from the existing warning and recovery timers. The poses
# never extend a tell, cancel a move or schedule an extra attack.
var coil: float=0.
var strike: float=0.
var slump: float=0.
var stagger: float=0.
var recovery_age: float=0.

func spawn(field: Battlefield, id: StringName, pos: Vector3, rank: int = 1) -> void:
	var base: int = 60
	var size: float = .348
	match id:
		&"zealot":
			base = 105
			size = .499
			movement = 1.757
			reach = 2.623
			power = 17
			windup = 1.057
			recover = 1.363
			push_resistance = .42
			armor = true
			marker = WarningMark.Shape.CIRCLE
		&"acolyte":
			base = 46
			reach = 8.552
			power = 10
			movement = 1.814
			windup = .791
			recover = 1.487
			marker = WarningMark.Shape.LANE
			spread = .198
			preferred = 3.36
		&"wraith":
			base = 58
			reach = 7.861
			power = 9
			movement = 2.139
			windup = .91
			recover = 1.549
			spread = .359
			preferred = 2.228
		&"gargoyle":
			base = 78
			movement = 2.383
			windup = .997
			recover = 1.173
			reach = 7.431
			power = 15
			spread = .639
			size = .445
			marker = WarningMark.Shape.LANE
			push_resistance = .736
	configure(field,id,pos,base+(rank-1)*6,size,String(id))
	power += rank-1
	movement += (rank-1)*.06
	reset_space = preferred
	match id:
		&"verger":
			blade = Art.model(hand_r,"halberd",paint)
			_actor_light(blade)
		&"zealot":
			chain = part("Chain")
			Art.point(part("Censer"),Vector3.ZERO,Color("ff7919"),.566,1.376)
			Art.halo(part("Censer"),Vector3.ZERO,.937,Color("ff7514"),.266)
		&"acolyte":
			blade = part("Staff")
			Art.point(part("Beacon"),Vector3.DOWN*.298,Color("ffa535"),.844,1.87)
			Art.halo(part("Beacon"),Vector3.DOWN*.298,1.074,Color("ffc154"),.452)
		&"gargoyle":
			wing_r = part("WingR")
			wing_l = part("WingL")
			tail = part("Tail")
		&"wraith":
			chain = part("Chain")
			Art.halo(part("Oracle"),Vector3.ZERO,1.172,Color("fa2155"),.427)
			Art.point(part("Oracle"),Vector3.ZERO,Color("ff5238"),.622,1.412)
	timer = .25
	look(field.hero.position-pos)
	_pose(0,0)

func conditions(delta: float) -> float:
	var damage_due: Vector2i = status.advance(delta)
	if damage_due.x>0:
		damage(damage_due.x,Vector3.ZERO,false,&"scorch")
	if damage_due.y>0 and not dead:
		damage(damage_due.y,Vector3.ZERO,false,&"bleed")
	var hue: Color = Color.WHITE
	if status.scorch_time>0:
		hue = Color("ff9651")
	if status.bleed_time>0:
		hue = hue.lerp(Color("ff6570"),.62)
	if status.chill_time>0:
		hue = Color("78bfff")
	paint.set_shader_parameter(&"stain",hue)
	ailment_cd -= delta
	if hue!=Color.WHITE and ailment_cd<=0:
		VFXManager.burst(position+Vector3.UP*.894,hue,2,.494)
		ailment_cd = .299
	return delta*status.tempo()

func advance(delta: float) -> void:
	age_hit(delta)
	var dt: float = conditions(delta)
	if dead or dt<=0:
		return
	stagger_lock = maxf(0,stagger_lock-dt)
	timer = maxf(.0,timer-dt)
	var diff: Vector3 = arena.hero.position-position
	var distance: float = diff.length()
	var travel: Vector3
	match state:
		State.APPROACH:
			turn(diff.normalized(),dt,9.)
			if distance <= reach-.31 and timer<=0:
				prepare(diff.normalized())
			elif distance<preferred and preferred>2.:
				travel = -diff.normalized()*movement*.633
			elif distance>preferred:
				travel = arena.steer(self,diff)*movement*status.tempo()
		State.PREPARE:
			if warning.advance(dt):
				resolve()
		State.CHARGE:
			travel = locked*14.37*status.tempo()
			if distance<spread+.109 and not shot_hit:
				arena.hero.hurt(power,locked*8.31)
				shot_hit = true
			if timer<=0 or (is_on_wall() and get_slide_collision_count()>0):
				travel = Vector3.ZERO
				state = State.RECOVER
				timer = recover
				VFXManager.ring(position,Color("ff7232"),.92)
				EventBus.trauma.emit(.258)
		State.RECOVER,State.STAGGER:
			if timer<=0:
				if kind==&"wraith" and state==State.RECOVER:
					_blink()
				state = State.APPROACH
	if state not in [State.PREPARE,State.CHARGE,State.REST]:
		travel += arena.separate(self)
	slide(travel)
	_pose(dt,travel.length()/movement)

func prepare(direction: Vector3) -> void:
	state = State.PREPARE
	timer = windup
	locked = direction if direction.length_squared() > .1 else face
	look(locked)
	warning = arena.mark(position,marker,locked,reach,spread,windup)
	impulse = Vector3.ZERO
	EventBus.sound.emit(&"warn")

func resolve() -> void:
	attack_total += 1
	state = State.RECOVER
	timer = recover
	match kind:
		&"verger",&"zealot":
			if warning.covers(arena.hero.position,.049):
				arena.hero.hurt(power,(arena.hero.position-position).normalized()*4.29)
			VFXManager.slash(position,locked,reach,PI if armor else spread,1,Color("ff6b32"),armor,true)
			if armor:
				VFXManager.ring(position,Color("ff4521"),reach,.273)
				EventBus.trauma.emit(.292)
			EventBus.sound.emit(&"clank" if armor else &"axe")
		&"gargoyle":
			state = State.CHARGE
			shot_hit = false
			timer = reach/14.37
			EventBus.sound.emit(&"dash")
			VFXManager.burst(position+Vector3.UP*.241,Color("ff6930"))
		&"acolyte":
			var orb: Projectile = arena.fire(position+locked*.52,locked,false,&"spirit")
			orb.amount = power
			EventBus.sound.emit(&"cast")
		&"wraith":
			for i: int in [-1,0,1]:
				var d: Vector3 = locked.rotated(Vector3.UP,i*.312)
				var bolt: Projectile = arena.fire(position+d*.494,d,false,&"crescent")
				bolt.amount = power
			EventBus.sound.emit(&"cast")
	clear_mark()

func _blink() -> void:
	VFXManager.burst(position+Vector3.UP,Color("c7648f"),14)
	VFXManager.ghost(body,Color("ff798c"))
	for i: int in 9:
		var dest: Vector3 = arena.hero.position+Vector3.BACK.rotated(Vector3.UP,RunManager.rng.randf()*TAU)*4.656
		if arena.free_point(dest,.8):
			position = dest
			break
	VFXManager.ring(position,Color("ac546e"),1.321)
	VFXManager.burst(position+Vector3.UP,Color("c7648f"))
	timer = .363

func clear_mark() -> void:
	if is_instance_valid(warning):
		warning.queue_free()
	warning = null

func damage(amount: int, direction: Vector3, heavy: bool, tag: StringName = &"normal") -> int:
	if dead:
		return 0
	var dealt: int = mini(amount,health)
	health = maxi(0,health-amount)
	if tag not in [&"bleed",&"scorch",&"chill"] or health==0:
		flash_hit(Color("fff3d8"))
	EventBus.hit.emit(position,amount,tag)
	var lethal: bool = health<=0
	var impact: bool = heavy or lethal or tag==&"crit"
	if tag in [&"normal",&"cast",&"crit"] or lethal:
		if state!=State.CHARGE and (state!=State.PREPARE or (impact and can_stagger and stagger_lock<=0)):
			impulse = direction*(6.4 if impact else 2.57)*push_resistance
		VFXManager.burst(position+Vector3.UP*1.116,VFXManager.GOLD,15 if impact else 7)
		EventBus.sound.emit(&"crit" if tag==&"crit" else (&"heavy" if impact else (&"clank" if armor else &"impact")))
		EventBus.trauma.emit(.401 if impact else .188)
	if impact:
		GameManager.hitstop(.049 if lethal else .039)
	if lethal:
		die()
	elif impact and can_stagger and stagger_lock<=0 and state!=State.CHARGE:
		state = State.STAGGER
		stagger_lock = 1.02
		timer = .28
		clear_mark()
	return dealt

func die() -> void:
	dead = true
	clear_mark()
	VFXManager.ghost(body,Color("ffa03d"))
	VFXManager.burst(position+Vector3.UP*1.33,Color("ff5031"),22,1.36)
	EventBus.sound.emit(&"shatter")
	if reward_kill:
		arena.vows.on_kill(self)
		EventBus.enemy_slain.emit(kind,position)
	visible = false

func _tell_curves() -> void:
	# The release crosses the end of the warning. Locked, chilled enemies
	# therefore keep their windup until the underlying warning actually resolves.
	coil=0.
	strike=0.
	slump=0.
	stagger=0.
	recovery_age=0.
	if state==State.PREPARE:
		var u: float=clampf(1.-timer/windup,0.,1.)
		var ready: float=smoothstep(0.,.626,u)*(.938+.062*smoothstep(.625,.937,u))
		strike=smoothstep(-.081,.057,-timer)
		coil=ready*(1.-strike)
	elif state==State.RECOVER:
		recovery_age=clampf(recover-timer,0.,recover)
		var snap: float=smoothstep(-.081,.057,recovery_age)
		coil=1.-snap
		strike=snap*(1.-smoothstep(.091,.431,recovery_age))
		slump=smoothstep(.091,.329,recovery_age)*(1.-smoothstep(.407,1.,recovery_age/recover))
	elif state==State.STAGGER:
		stagger=(.56+.44*smoothstep(0.,.058,.28-timer))*smoothstep(.0,.132,timer)

func _pose(dt: float, pace: float) -> void:
	_tell_curves()
	var weight: float=clampf(coil+strike+stagger+.549*slump,0.,1.)
	biped(dt,pace,weight,.0)
	if kind==&"gargoyle":
		_stone_beast()
		return
	var hurt: float=flinch()*(1.-.74*coil)
	var droop: float=.46*slump+stagger
	var height: float=.087*strike+.116*droop
	spine.position.y-=height
	leg_r.position.y-=height
	leg_l.position.y-=height
	leg_l.rotation.x-=.29*coil+.403*strike+.338*droop
	shin_l.rotation.x+=.316*coil+.444*strike+.577*droop
	shin_r.rotation.x+=.271*strike+.39*droop
	spine.rotation+=Vector3(.109+.539*droop-.334*hurt,-.176*droop+.154*hurt,.173*droop-.129*hurt)
	hood.rotation+=Vector3(-.078+.331*droop+.177*hurt,.122*droop,.073*hurt)
	match kind:
		&"verger": _hooked_axe(droop)
		&"zealot": _incense_sweep(droop)
		&"acolyte",&"wraith": _conjure(droop)

func _hooked_axe(droop: float) -> void:
	# The elbow leads the hook. The opposite arm reaches forward to balance
	# the weight of the pole, then pulls away from the passing blade.
	var twist: float=-.873*coil+.723*strike
	spine.rotation+=Vector3(.104-.394*coil+.393*strike,twist,.187*coil-.18*strike)
	hood.rotation+=Vector3(.117*coil-.239*strike,-twist*.787,.09*strike)
	var hand: Vector3=Vector3(-.599,1.158,.48)
	hand+=Vector3(-.274,.801,-.807)*coil+Vector3(.862,.048,.457)*strike
	hand+=Vector3(.099,-.185,.116)*droop
	reach_hand(false,hand,Vector3(-.776,-.488,-.901),1.)
	var frame: Basis=blade_frame(-.335-1.412*coil+1.368*strike,.344+.931*coil+1.418*strike+.579*droop,.174+.592*strike)
	orient_grip(false,frame,.072,Vector3.DOWN*1.078)
	var claw: Vector3=Vector3(.535,1.149,.447)+Vector3(-.396,.357,.557)*coil+Vector3(.32,-.148,-.953)*strike
	reach_hand(true,claw,Vector3(.814,-.54,-.423),1.-droop*.647)

func _incense_sweep(droop: float) -> void:
	# Spool the chain behind the shoulder, whip it across the red circle and
	# let the weight swing past the decelerating fist before it hangs again.
	var twist: float=-.866*coil+.921*strike
	spine.rotation+=Vector3(-.281*coil+.249*strike,twist,.192*coil-.211*strike)
	hood.rotation+=Vector3(.078*coil-.103*strike,-twist*.812,-.087*coil)
	var fist: Vector3=Vector3(-.769,1.269,.442)
	fist+=Vector3(-.177,.816,-.933)*coil+Vector3(1.067,.072,.456)*strike
	fist+=Vector3(.052,-.076,.134)*droop
	reach_hand(false,fist,Vector3(-.889,-.592,-.46),1.)
	var travel: float=smoothstep(.0,.177,recovery_age)
	var slack: float=sin(recovery_age*14.6)*exp(-recovery_age*3.93)*smoothstep(0.,.157,recovery_age)
	var arc: float=-.261-2.292*coil+(.964+1.183*travel)*strike+.922*slack
	var lift: float=.205+.136*sin(age*3.816)+1.423*coil+1.074*strike+.197*droop+.613*slack
	orient_grip(false,blade_frame(arc,-lift,.126*sin(age*4.236)),.0,Vector3(0,-.842,.198),.376)
	var guard: Vector3=Vector3(.693,1.342,.473)+Vector3(-.444,.411,.547)*coil+Vector3(.127,-.29,-.817)*strike
	reach_hand(true,guard,Vector3(.904,-.8,-.312),1.-.872*droop)

func _conjure(droop: float) -> void:
	spine.rotation+=Vector3(-.283*coil+.248*strike,-.408*coil+.334*strike,0.)
	hood.rotation.y+=.311*coil-.247*strike
	var focus: Vector3=Vector3(-.577,1.122,.351)+Vector3(-.237,.699,-.324)*coil+Vector3(.496,.266,.646)*strike
	reach_hand(false,focus,Vector3(-.853,-.531,-.47),1.)
	arm_l.rotation+=Vector3(-.553-.876*strike+.19*droop,.0,.173+.579*coil)
	if kind==&"wraith":
		body.position.y=.336+sin(age*2.938)*.115+.196*coil-.14*strike
		orient_grip(false,blade_frame(.0,-.287*sin(age*4.91)-.606*coil-1.313*strike,.0))
		arm_l.rotation.z+=.412
	else:
		orient_grip(false,blade_frame(-.143-.618*coil,.071-.519*coil+.712*strike,.0),.0,Vector3.DOWN*.903)

func _stone_beast() -> void:
	# This rig has foreclaws rather than wrist pivots. Compress all four
	# limbs into the crouch, flare the wings, then tuck them to charge.
	var dart: float=1. if state==State.CHARGE else (.64*strike if state==State.PREPARE else .0)
	var crouch: float=coil+.931*stagger+.612*slump+.773*strike*(1.-dart)
	var phase: float=sin(cadence)*gait*(1.-dart)
	var impact: float=flinch()
	spine.position.y=base_y-.146*crouch+.047*absf(phase)+.042*dart
	spine.rotation=Vector3(-.216*coil+.142*dart+.125*stagger-.143*impact,.082*phase,.162*stagger)
	hood.rotation=Vector3(.301*coil-.167*dart+.292*stagger+.102*slump,.0,-.062*phase)
	for side: float in [-1.,1.]:
		var stride: float=phase*side
		var lift: float=cos(cadence)*side*gait*(1.-dart)
		var paw: Vector3=Vector3((.451+.137*crouch)*side,.038+.119*maxf(.0,lift)+.073*dart,.676+.287*stride+.424*dart)
		var heel: Vector3=Vector3((.451+.118*crouch)*side,.037+.114*maxf(.0,-lift)+.19*dart,-.431-.273*stride-.452*dart)
		place_chain(arm_l if side>0 else arm_r,fore_l if side>0 else fore_r,Vector3(-side*.04,-.412,.395),paw,Vector3(.142*side,-.319,-1.),1.)
		place_chain(leg_l if side>0 else leg_r,shin_l if side>0 else shin_r,Vector3(-side*.04,-.412,-.211),heel,Vector3(.252*side,-.27,1.),1.)
	var flare: float=.081*sin(age*6.637)+.963*coil-.324*dart-.456*stagger-.241*slump
	var fold: float=-.165*coil+.852*dart+.403*stagger
	wing_l.rotation=Vector3(.093*phase,fold,flare)
	wing_r.rotation=Vector3(-.093*phase,-fold,-flare)
	tail.rotation=Vector3(.235*crouch-.136*dart,.274*sin(age*4.438)+.421*coil,.0)
