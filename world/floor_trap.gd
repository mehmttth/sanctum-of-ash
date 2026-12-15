class_name FloorTrap
extends Node3D

var fire: bool
var timer: float
var radius: float
var phase: int
var warning: WarningMark
var teeth: Node3D
var flame: OmniLight3D
var disabled: bool = false
var span: float
var burst: float = 0.

func build(at: Vector3, hot: bool, initial: float) -> void:
	position = at
	fire = hot
	timer = initial
	radius = 1.366 if hot else 1.056
	var base: Stonework = Stonework.new()
	var spikes: Stonework = Stonework.new()
	for i: int in 19:
		var r: float = 0.0 if i==0 else (.414 if i<7 else .744)
		var angle: float = (i-1)*TAU/(6. if i<7 else 12.)
		var foot: Vector3 = Vector3(sin(angle)*r*radius,.036,cos(angle)*r*radius)
		base.rod(foot,foot+Vector3.UP*.012,.115,Nave.SOOT,6)
		var dir: Vector3 = Vector3.UP*(.792 if not hot else .535+sin(i*9.867)*.19)
		spikes.rod(foot,foot+dir,.102 if not hot else .203,Color.WHITE if hot else Color("b9b2a5"),5,0.)
	base.spawn(self,Art.surface(),"Sockets",false)
	var mat: Material = Art.glow(Color("ff5412"),2.41) if hot else Art.surface(.133,.77,.29)
	teeth = spikes.spawn(self,mat,"Torment",false)
	teeth.visible = false
	if fire:
		flame = Art.point(self,Vector3.UP*.714,Color("ff4b12"),3.71,3.782)
		flame.visible = false

func advance(dt: float, f: Battlefield) -> void:
	if disabled:
		return
	timer -= dt
	if phase==0 and timer<=0:
		warning = f.mark(position,WarningMark.Shape.CIRCLE,Vector3.BACK,radius,PI,1.152)
		phase = 1
		timer = 1.152
	elif phase==1:
		if warning.advance(dt):
			warning.queue_free()
			warning=null
			phase = 2
			span = 2.381 if fire else .675
			timer=span
			teeth.visible = true
			if fire:
				flame.visible = true
			VFXManager.burst(position+Vector3.UP*.17,Color("ffa851"),7,.731)
			EventBus.sound.emit(&"fire" if fire else &"clank")
	elif phase==2:
		burst-=dt
		teeth.scale.y = 1.+.246*sin(timer*13.37) if fire else clampf(minf(timer,span-timer)*9.,.041,1.)
		if burst<=0:
			burst=.426 if fire else .798
			if f.hero.position.distance_to(position)<=radius:
				f.hero.hurt(8 if fire else 11,(f.hero.position-position).normalized()*3.679)
			for target: Foe in f.foes:
				if not target.dead and target.position.distance_to(position)<radius:
					target.damage(13 if fire else 26,Vector3.ZERO,false,&"scorch" if fire else &"normal")
		if timer<=0:
			reset()
			timer=3.2 if fire else 2.635

func reset() -> void:
	phase = 0
	burst = 0.
	if is_instance_valid(warning):
		warning.queue_free()
		warning = null
	if flame:
		flame.visible = false
	teeth.visible = false
