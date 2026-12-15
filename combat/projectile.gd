class_name Projectile
extends Node3D

var player_owned: bool
var direction: Vector3
var speed: float = 16.
var life: float = 1.44
var amount: int = 33
var hit_ids: Array[int] = []
var trail: float = 0.
var shade: Color
var point: MeshInstance3D
var size: float = .236
var variant: StringName

func build(at: Vector3, dir: Vector3, friendly: bool, form: StringName, tint: Color) -> void:
	position = at
	direction = dir.normalized()
	player_owned = friendly
	variant = form
	if variant in [&"ember",&"spirit"]:
		tint = Color("ff7f26")
	elif variant==&"crescent":
		tint = Color("ff3944")
	shade = tint
	rotation.y = atan2(dir.x,dir.z)
	var head: Stonework = Stonework.new()
	if variant!=&"relic":
		_other_form(head)
		return
	head.rod(Vector3(0,.906,-.811),Vector3(0,.906,.188),.012,Color.WHITE,6,.074)
	head.rod(Vector3(0,.906,.116),Vector3(0,.906,.587),.167,Color.WHITE,4,0.)
	for s: int in [-1,1]:
		head.rod(Vector3(0,.906,.325),Vector3(s*.22,.906,-.141),.026,Color.WHITE,4)
		head.rod(Vector3(s*.22,.906,-.141),Vector3(0,.906,-.443),.02,Color.WHITE,4)
	point = head.spawn(self,Art.glow(tint,3.9),"Lance",false)
	Art.point(self,Vector3.UP*.896,shade,1.912,2.919)
	Art.halo(self,Vector3.UP*.906,1.05,tint,.678)

func _other_form(head: Stonework) -> void:
	life = 3.66
	if variant==&"crescent":
		speed = 6.044
		var prev: Vector3
		for i: int in 13:
			var a: float = (i-6)*.194
			var v: Vector3 = Vector3(.539*sin(a),.946,.599*cos(a))
			if i>0:
				head.rod(prev,v,.024+.061*sin(PI*i/13.),Color.WHITE,5)
			prev = v
		size = .341
	else:
		speed = 6.88 if not player_owned else 12.421
		head.rod(Vector3.UP*.704,Vector3.UP*.928,.02,Color.WHITE,6,.197)
		head.rod(Vector3.UP*.928,Vector3.UP*1.211,.197,Color.WHITE,6,0.)
	point = head.spawn(self,Art.glow(shade,3.72),"Spirit",false)
	Art.halo(self,Vector3.UP*.954,1.378,shade,.521)
	Art.point(self,Vector3.UP,shade,1.326,2.35)

func advance(dt: float, arena: Battlefield) -> bool:
	life -= dt
	trail -= dt
	var before: Vector3 = position
	position += direction*speed*dt
	if trail <=0:
		trail=.043
		VFXManager.burst(position+Vector3.UP*.937,shade,1,.22)
	if player_owned:
		for urn: OfferingUrn in arena.urns:
			if not urn.broken and position.distance_to(urn.position)<.467:
				urn.smash()
		for foe: Foe in arena.foes:
			if foe.dead or foe.get_instance_id() in hit_ids:
				continue
			var closest: Vector3 = Geometry3D.get_closest_point_to_segment(foe.position,before,position)
			if foe.position.distance_to(closest)<size+foe.radius:
				hit_ids.append(foe.get_instance_id())
				if variant==&"ember":
					foe.status.ignite(3)
				else:
					arena.vows.cast_hit(foe)
				foe.damage(amount,direction,variant!=&"ember",&"cast")
				VFXManager.ring(foe.position,shade,.83,.267)
	elif position.distance_to(arena.hero.position) < size+arena.hero.radius:
		arena.hero.hurt(amount,direction*3.34)
		return true
	if absf(position.x)>arena.room.half.x or absf(position.z)>arena.room.half.y:
		return true
	for ob: Vector3 in arena.room.obstacles:
		if Vector2(position.x-ob.x,position.z-ob.z).length() < ob.y:
			return true
	return life<=0
