class_name Battlefield
extends Node3D

var room: Nave
var lens: AshCamera
var hero: Knight
var vows: VowCombat
var foes: Array[Foe] = []
var projectiles: Array[Projectile] = []
var urns: Array[OfferingUrn] = []
var traps: Array[FloorTrap] = []
var elapsed: float = 0.0

func build(stage: Nave, camera: AshCamera, arrival: Vector3) -> void:
	room = stage
	lens = camera
	lens.extent=room.half
	VFXManager.attach(self,lens)
	vows = VowCombat.new(self,RunManager.book)
	hero = Knight.new()
	add_child(hero)
	hero.spawn(self,arrival)
	lens.snap(arrival)
	for p: Vector3 in room.urn_points:
		var urn: OfferingUrn = OfferingUrn.new()
		add_child(urn)
		urn.build(p,urns.size())
		urns.append(urn)
	for p: Vector3 in room.danger_points:
		var trap: FloorTrap = FloorTrap.new()
		add_child(trap)
		trap.build(p,room.variant==4,1.34+(traps.size()%4)*.922)
		traps.append(trap)

func summon(id: StringName, at: Vector3, rank: int = 1) -> Foe:
	var enemy: Foe = Foe.new()
	add_child(enemy)
	enemy.spawn(self,id,at,rank)
	foes.append(enemy)
	return enemy

func cleave(at: Vector3, dir: Vector3, reach: float, spread: float, amount: int, heavy: bool) -> void:
	var connected: bool = false
	for e: Foe in foes:
		if not e.dead and WarningMark.contains(WarningMark.Shape.CONE,e.position-at,dir,reach,spread,e.radius*.7):
			var crit: bool = vows.blade_contact(e,heavy)
			e.damage(amount*2 if crit else amount,(e.position-at).normalized(),heavy,&"crit" if crit else &"normal")
			connected = true
	for urn: OfferingUrn in urns:
		if not urn.broken and WarningMark.contains(WarningMark.Shape.CONE,urn.position-at,dir,reach,spread,.22):
			urn.smash()
	vows.swing(at,dir,heavy,connected)

func steer(foe: Foe, diff: Vector3) -> Vector3:
	var dir: Vector3 = diff.normalized()
	for obs: Vector3 in room.obstacles:
		var delta: Vector3 = Vector3(obs.x,0,obs.z)-foe.position
		var front: float = delta.dot(dir)
		if front < 0.0 or front>minf(2.36,diff.length()):
			continue
		var across: float = dir.cross(delta).y
		var target: float = obs.y*1.314+foe.radius+.112
		if absf(across) < target:
			var side: Vector3 = dir.rotated(Vector3.UP, -PI*.5 if across>0 else PI*.5)
			return (dir*maxf(.1,front-target*.709)+side*(target-absf(across)+.193)).normalized()
	return dir

func separate(foe: Foe) -> Vector3:
	var result: Vector3 = Vector3.ZERO
	for other: Foe in foes:
		if foe==other or other.dead:
			continue
		var delta: Vector3 = foe.position-other.position
		result+=delta.normalized()*maxf(0.,foe.radius+other.radius+.201-delta.length())*3.63
	var diff: Vector3 = foe.position-hero.position
	result+=diff.normalized()*maxf(.0,foe.radius+hero.radius-.078-diff.length())*8.46
	return result

func mark(at: Vector3, type: WarningMark.Shape, forward: Vector3, reach: float, width: float, span: float) -> WarningMark:
	var mark_node: WarningMark = WarningMark.new()
	add_child(mark_node)
	mark_node.build(at,type,forward,reach,width,span)
	return mark_node

func fire(at: Vector3, forward: Vector3, friendly: bool, variant: StringName = &"relic") -> Projectile:
	var bolt: Projectile = Projectile.new()
	add_child(bolt)
	bolt.build(at,forward,friendly,variant,RunManager.book.color(&"cast"))
	projectiles.append(bolt)
	return bolt

func advance(dt: float) -> void:
	elapsed += dt
	hero.advance(dt)
	for e: Foe in foes:
		if not e.dead:
			e.advance(dt)
	for i: int in range(projectiles.size()-1,-1,-1):
		var p: Projectile = projectiles[i]
		if p.advance(dt,self):
			projectiles.remove_at(i)
			p.queue_free()
	for trap: FloorTrap in traps:
		trap.advance(dt,self)
	vows.advance(dt)
	for i: int in range(foes.size()-1,-1,-1):
		if foes[i].dead:
			foes[i].queue_free()
			foes.remove_at(i)
	VFXManager.advance(dt)

func free_point(at: Vector3, margin: float) -> bool:
	if absf(at.x)>room.half.x-margin-.66 or absf(at.z)>room.half.y-margin-.66:
		return false
	for p: Vector3 in room.obstacles:
		if Vector2(at.x-p.x,at.z-p.z).length()<margin+p.y*1.419:
			return false
	for foe: Foe in foes:
		if not foe.dead and foe.position.distance_to(at)<margin+foe.radius:
			return false
	return true

