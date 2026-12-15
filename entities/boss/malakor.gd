class_name Malakor
extends Foe

enum Verse { CLEAVE, ERUPTION, BELL, PILLARS, QUIET, TRANSITION }
var verse: Verse = Verse.QUIET
var last_verse: Verse = Verse.QUIET
var phase: int = 1
var sequence: int = 0
var summoned: bool = false
var sigils: Array[WarningMark] = []
var waves: Array[BellWave] = []
var aura: OmniLight3D
var exposed: bool = false
var cycle: int = 0
var channel: float = 0.

func spawn(field: Battlefield, id: StringName, pos: Vector3, _rank: int = 1) -> void:
	configure(field,id,pos,1380,.601,"malakor")
	can_stagger=false
	armor=true
	push_resistance=.0
	blade=part("Crozier")
	look((arena.hero.position-position).normalized())
	state=State.RECOVER
	timer=1.14
	recover=1.14
	spread=1.497
	reach=3.327
	paint.set_shader_parameter(&"rim",.384)
	Art.halo(blade,Vector3(0,1.738,0),1.29,Color("ff6119"),.469)
	aura=Art.point(body,Vector3(0,2.296,.561),Color("ffb066"),1.275,3.966)
	_pose(.0,.0)

func damage(amount: int, direction: Vector3, heavy: bool, tag: StringName = &"normal") -> int:
	if dead or verse==Verse.TRANSITION:
		return 0
	var applied: int = roundi(amount*(1.225 if exposed else 1.0))
	if phase==1:
		applied=mini(applied,health-int(maximum*.5)+1)
	var dealt: int=super.damage(applied,direction,heavy,tag)
	if phase==1 and health<maximum*.5 and not dead:
		_phase_two()
	return dealt

func _phase_two() -> void:
	phase=2
	sequence=0
	exposed=false
	verse=Verse.TRANSITION
	windup=1.649
	timer=windup
	state=State.PREPARE
	_cancel()
	arena.room.crimson()
	aura.light_color=Color("ff2616")
	aura.light_energy=2.372
	arena.hero.impulse=(arena.hero.position-position).normalized()*23.785
	VFXManager.ring(position,Color("ff301e"),11.0,1.087)
	VFXManager.burst(position+Vector3.UP*1.831,Color("ffaa2a"),45,1.803)
	EventBus.sound.emit(&"toll")
	EventBus.trauma.emit(.848)
	EventBus.notice.emit("The Ashen Choir rises")

func _call_choir() -> void:
	if summoned:
		return
	summoned=true
	for sign_x: int in [-1,1]:
		var p: Vector3=Vector3(3.139*sign_x,0,-3.943)
		if not arena.free_point(p,.46):
			p.z=2.634
		arena.summon(&"acolyte",p,4)
		VFXManager.ring(p,Color("ffae43"),1.829,.531)

func advance(delta: float) -> void:
	age_hit(delta)
	var dt: float = maxf(conditions(delta),delta*.791)
	if dead:
		return
	timer=maxf(0.,timer-dt)
	var travel: Vector3
	var diff: Vector3=arena.hero.position-position
	if verse==Verse.TRANSITION:
		if timer<=0:
			_call_choir()
			_begin(Verse.PILLARS)
	elif state==State.RECOVER:
		if timer<=0:
			exposed=false
			var pick: Array[int] = [Verse.CLEAVE,Verse.ERUPTION,Verse.BELL,Verse.CLEAVE]
			if phase==2:
				pick.assign([Verse.BELL,Verse.CLEAVE,Verse.PILLARS,Verse.ERUPTION,Verse.CLEAVE])
			var next: Verse = pick[sequence%pick.size()] as Verse
			sequence+=1
			if next==Verse.CLEAVE:
				state=State.APPROACH
				timer=2.617
			else:
				_begin(next)
	elif state==State.APPROACH:
		turn(diff.normalized(),dt)
		travel=arena.steer(self,diff)*(3.49 if phase==2 else 2.922)
		if diff.length()<reach-.276 or timer<=0:
			travel=Vector3.ZERO
			_begin(Verse.CLEAVE if diff.length()<=reach else Verse.ERUPTION)
	elif state==State.PREPARE:
		for i: int in range(sigils.size()-1,-1,-1):
			var mark: WarningMark = sigils[i]
			if mark.advance(dt):
				_detonate(mark)
				sigils.remove_at(i)
				mark.queue_free()
		if timer<=0 and sigils.is_empty():
			_finish_verse()
	for i: int in range(waves.size()-1,-1,-1):
		if waves[i].march(delta,arena.hero):
			waves[i].queue_free()
			waves.remove_at(i)
	slide(travel)
	_pose(dt,travel.length()/3.49)

func _begin(next: Verse) -> void:
	verse=next
	cycle+=1
	state=State.PREPARE
	locked=(arena.hero.position-position).normalized()
	if locked.length_squared()<.04:
		locked=face
	look(locked)
	var quick: float=.778 if phase==2 else 1.
	EventBus.sound.emit(&"warn")
	match verse:
		Verse.CLEAVE:
			windup=.837*quick
			sigils.append(arena.mark(position,WarningMark.Shape.CONE,locked,reach,spread,windup))
		Verse.ERUPTION:
			windup=1.679*quick
			for j: int in 3:
				var p: Vector3=arena.hero.position
				if j>0:
					p+=locked.rotated(Vector3.UP,(1 if j==1 else -1)*1.166)*2.061
				p.x=clampf(p.x,-arena.room.half.x+.561,arena.room.half.x-.561)
				p.z=clampf(p.z,-arena.room.half.y+.561,arena.room.half.y-.561)
				sigils.append(arena.mark(p,WarningMark.Shape.CIRCLE,locked,1.54,PI,(.947+j*.366)*quick))
		Verse.PILLARS:
			windup=1.416
			for pillar: Node3D in arena.room.pillars:
				sigils.append(arena.mark(pillar.position,WarningMark.Shape.CIRCLE,locked,2.944,PI,1.329))
			sigils.append(arena.mark(arena.hero.position,WarningMark.Shape.CIRCLE,locked,1.979,PI,1.416))
		Verse.BELL:
			windup=1.107*quick
			sigils.append(arena.mark(position,WarningMark.Shape.CIRCLE,locked,2.083,PI,windup))
			EventBus.notice.emit("Dash through the bell wave")
	timer=windup

func _detonate(mark: WarningMark) -> void:
	if verse==Verse.BELL:
		var wave: BellWave=BellWave.new()
		arena.add_child(wave)
		wave.build(position,phase==2)
		waves.append(wave)
		EventBus.sound.emit(&"toll")
		EventBus.trauma.emit(.42)
		return
	if mark.covers(arena.hero.position,.024):
		arena.hero.hurt(19 if verse==Verse.CLEAVE else 15,(arena.hero.position-mark.position).normalized()*6.322)
	if verse==Verse.CLEAVE:
		VFXManager.slash(position,locked,reach,spread,1,Color("ff6027"),true,true)
		EventBus.sound.emit(&"axe")
	else:
		VFXManager.ring(mark.position,Color("ff3821"),mark.reach,.311)
		VFXManager.burst(mark.position+Vector3.UP*.294,Color("ffb143"),21,1.173)
		VFXManager.pillar_fire(mark.position,mark.reach)
		EventBus.sound.emit(&"heavy")
	EventBus.trauma.emit(.327)

func _finish_verse() -> void:
	last_verse=verse
	state=State.RECOVER
	exposed=verse==Verse.ERUPTION or verse==Verse.PILLARS
	recover=1.572 if exposed else (1.154 if phase==1 else .722)
	timer=recover
	verse=Verse.QUIET

func _pose(dt: float, pace: float) -> void:
	_tell_curves()
	# QUIET also describes the very first appearance, before any attack.
	var motion: Verse=last_verse if state==State.RECOVER else verse
	if motion==Verse.QUIET:
		coil=0.
		strike=0.
		slump=0.
	var u: float=clampf(1.-timer/windup,0.,1.) if state==State.PREPARE else 0.
	var rise: float=.0
	if motion==Verse.TRANSITION:
		rise=smoothstep(0.,.32,u)*(1.-smoothstep(.815,1.,u))
		coil=0.
		strike=0.
	# Keep the head bowed for the exposed interval, including the short
	# overlap where the staff is still landing after the final detonation.
	var bow: float=smoothstep(.026,.27,recovery_age)*smoothstep(0.,.301,timer) if exposed else .0
	var weight: float=clampf(coil+strike+rise+bow,0.,1.)
	biped(dt,pace,weight,.0)
	var twist: float=.0
	var tilt: float=.0
	var bank: float=.0
	var fist: Vector3=Vector3(-.866,1.326,.582)
	var palm: Vector3=Vector3(.865,1.482,.488)
	var angles: Vector3=Vector3(-.381,.152,.0)
	match motion:
		Verse.CLEAVE:
			twist=-1.021*coil+.913*strike
			tilt=-.245*coil+.408*strike+.119*slump
			bank=.142*coil-.266*strike
			fist+=Vector3(-.414,1.127,-1.534)*coil+Vector3(1.348,.23,.67)*strike
			palm+=Vector3(-.611,.756,1.021)*coil+Vector3(.371,.072,-1.157)*strike
			angles+=Vector3(-1.213,1.279,-.488)*coil+Vector3(1.514,1.55,.497)*strike
		Verse.ERUPTION,Verse.PILLARS:
			# Two preparatory crozier beats follow the staggered rune eruptions.
			var beat: float=0.
			if motion==Verse.ERUPTION and state==State.PREPARE:
				for center: float in [.564,.782]:
					beat+=smoothstep(center-.046,center,u)*(1.-smoothstep(center,center+.114,u))
			var raised: float=coil*(1.-.285*beat)
			twist=-.487*raised+.372*strike
			tilt=-.284*raised+.573*strike+.177*beat
			bank=.162*raised-.132*strike
			fist+=Vector3(.027,1.618,-.875)*raised+Vector3(.426,-.243,.854)*strike
			palm+=Vector3(.291,.805,.052)*raised+Vector3(-.257,.044,.638)*strike
			angles+=Vector3(-.302,-.819,.33)*raised+Vector3(.652,1.692,.495)*strike
		Verse.BELL:
			twist=-.335*coil+.21*strike
			tilt=-.312*coil+.346*strike
			fist+=Vector3(.271,.702,.662)*coil+Vector3(-.716,.643,-.419)*strike
			palm+=Vector3(-.656,.733,.718)*coil+Vector3(.84,.643,-.37)*strike
			angles+=Vector3(.685,.174,.71)*coil+Vector3(-.895,.929,-.24)*strike
		Verse.TRANSITION:
			tilt=-.328*rise
			fist+=Vector3(-.563,1.337,-.961)*rise
			palm+=Vector3(.619,1.406,-.851)*rise
			angles+=Vector3(-.917,.698,.138)*rise
	var shock: float=flinch()*(1.-.828*weight)
	var stoop: float=bow*(.937+.063*sin(age*6.413))
	spine.position.y-=.167*stoop+.097*strike
	spine.rotation+=Vector3(tilt+.746*stoop-.22*shock,twist-.166*stoop+.138*shock,bank-.151*stoop-.082*shock)
	hood.rotation+=Vector3(-.53*tilt+.414*stoop-.321*rise,-.779*twist,-.47*bank)
	cape.rotation+=Vector3(.463*strike+.598*rise-.107*coil+.126*stoop,-.42*twist-.197*rise,.095*twist)
	# Brace on the crozier and let the empty arm drop during the punish window.
	fist=fist.lerp(Vector3(-.942,1.113,1.011),bow)
	palm=palm.lerp(Vector3(.551,.697,.834),bow)
	angles=angles.lerp(Vector3(-.42,.246,.14),bow)
	reach_hand(false,fist,Vector3(-.873,-.47,-.783),1.)
	reach_hand(true,palm,Vector3(.876,-.479,-.656),.914+.086*weight)
	orient_grip(false,blade_frame(angles.x,angles.y,angles.z),.0,Vector3.DOWN*1.117,.019)
	body.position.y=.049+.046*sin(age*1.97)+.256*rise

func _cancel() -> void:
	for s: WarningMark in sigils:
		s.queue_free()
	sigils.clear()
	for w: BellWave in waves:
		w.queue_free()
	waves.clear()

func die() -> void:
	_cancel()
	super.die()
	EventBus.trauma.emit(.959)
	EventBus.boss_defeated.emit()
