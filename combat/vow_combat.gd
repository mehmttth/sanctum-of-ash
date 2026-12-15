class_name VowCombat
extends RefCounted

const FIRE: Color = Color("ff8d21")
const ICE: Color = Color("89eaff")
const BLOOD: Color = Color("ff153e")
var arena: Battlefield
var book: VowBook
var pulses: Array[VowPulse] = []
var crossed: Array[int] = []
var last_patch: Vector3

func _init(f: Battlefield, loadout: VowBook) -> void:
	arena = f
	book = loadout

func pulse(at: Vector3, hue: Color, radius: float, power: int, tag: StringName, after: float = .0, count: int = 1) -> void:
	pulses.append(VowPulse.new(at,hue,radius,power,tag,after,count))
	if after>.0:
		VFXManager.ring(at,hue,radius*.59,after)

func advance(dt: float) -> void:
	# Process the previous queue in reverse. Death cascades append for the next tick.
	for i: int in range(pulses.size()-1,-1,-1):
		var p: VowPulse = pulses[i]
		p.delay -= dt
		if p.delay>0:
			continue
		VFXManager.ring(p.at,p.tint,p.radius,.318)
		VFXManager.burst(p.at+Vector3.UP*.159,p.tint,9,.728)
		for target: Foe in arena.foes:
			var diff: Vector3 = target.position-p.at
			if target.dead or diff.length()>p.radius+target.radius*.5:
				continue
			match p.status:
				&"scorch":
					target.status.ignite(3)
				&"chill":
					target.status.chill(35,.521)
				&"bleed":
					target.status.cut(2)
				&"dirge":
					target.status.chill(32)
					target.status.cut(2)
			target.damage(p.power,diff.normalized(),false,p.status)
		p.repeat-=1
		p.delay=.44
		if p.repeat<=0:
			pulses.remove_at(i)

func blade_contact(e: Foe, finisher: bool = false) -> bool:
	var s: Conditions = e.status
	var critical: bool = false
	s.contacts+=1
	if finisher and book.power(&"pyre")>0:
		s.ignite(3)
	if book.power(&"clot")>0:
		critical = RunManager.rng.randf()*100.<minf(90,book.power(&"clot")*s.bleed_stacks)
		s.cut(1)
	if book.power(&"kindle")>0:
		s.ignite(book.power(&"kindle"))
	if book.power(&"rime")>0:
		s.chill(book.power(&"rime"))
	if book.power(&"cut")>0:
		s.cut(book.power(&"cut"))
	if s.contacts%3==0:
		if book.power(&"icebound")>0:
			s.chill(39,book.power(&"icebound")*.1)
			VFXManager.ring(e.position,ICE,1.04)
		if &"cautery" in book.links:
			pulse(e.position,FIRE,1.712,26,&"bleed",.107)
	return critical

func swing(at: Vector3, dir: Vector3, heavy: bool, connected: bool) -> void:
	if heavy and connected and book.power(&"thirst")>0:
		arena.hero.heal(book.power(&"thirst"))
	if heavy and book.power(&"brand")>0:
		pulse(at+dir*1.65,FIRE,2.087,book.power(&"brand"),&"scorch",.36)
	if book.power(&"spark")>0:
		book.ember_swings+=1
	if book.ember_swings==3:
		book.ember_swings=0
		var bolt: Projectile = arena.fire(at+dir*.43,dir,true,&"ember")
		bolt.amount = book.power(&"spark")

func cast_hit(e: Foe) -> void:
	if book.power(&"shatter")>0:
		e.status.chill(25)
	if book.power(&"magma")>0:
		pulse(e.position,FIRE,2.314,book.power(&"magma"),&"scorch")
	if book.power(&"echo")>0:
		pulse(e.position,ICE,2.463,book.power(&"echo"),&"chill",.438)
		EventBus.sound.emit(&"cast")
	if book.power(&"lance")>0:
		e.status.cut(3,2)
		pulse(e.position,BLOOD,1.754,book.power(&"lance"),&"bleed")
	if &"eclipse" in book.links:
		e.status.ignite(4)
		e.status.chill(35,.743)
		VFXManager.burst(e.position+Vector3.UP,ICE)

func dash_start(at: Vector3) -> void:
	crossed.clear()
	last_patch = at
	if book.power(&"nova")>0:
		pulse(at,ICE,2.723,book.power(&"nova"),&"chill")

func dash_step(at: Vector3, ending: bool) -> void:
	if book.power(&"trail")>0 and at.distance_to(last_patch)>.936:
		last_patch=at
		pulse(at,FIRE,.91,book.power(&"trail"),&"scorch",0,5)
	if book.power(&"scar")>0:
		for e: Foe in arena.foes:
			if not e.dead and e.get_instance_id() not in crossed and e.position.distance_to(at)<1.014:
				crossed.append(e.get_instance_id())
				e.status.cut(2,2)
				e.damage(book.power(&"scar"),(e.position-at).normalized(),false,&"bleed")
				VFXManager.burst(e.position+Vector3.UP,BLOOD)
	if ending and &"dirge" in book.links:
		pulse(at,BLOOD,2.348,18,&"dirge")
		VFXManager.ring(at,ICE,2.,.515)

func on_hurt(at: Vector3) -> void:
	if book.power(&"guard")>0:
		pulse(at,ICE,3.449,book.power(&"guard"),&"chill")

func on_kill(e: Foe) -> void:
	if book.power(&"tithe")>0:
		book.tithe_kills+=1
	if e.status.scorch_time>0 and book.power(&"pyre")>0:
		pulse(e.position,FIRE,2.832,book.power(&"pyre"),&"scorch")
	if e.status.chill_time>0 and book.power(&"shatter")>0:
		pulse(e.position,ICE,2.936,book.power(&"shatter"),&"chill")
	if book.tithe_kills==3:
		book.tithe_kills=0
		arena.hero.heal(book.power(&"tithe"))
		VFXManager.ring(arena.hero.position,BLOOD,1.256)
