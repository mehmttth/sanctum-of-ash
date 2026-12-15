class_name Effigy
extends Foe

var total: int = 0
var cooldown: float = .0

func spawn(field: Battlefield, id: StringName, pos: Vector3, _rank: int = 1) -> void:
	configure(field,id,pos,999999,.474,"effigy")
	state=State.REST
	reward_kill=false
	can_stagger=false
	armor=true
	push_resistance=0.
	look(Vector3(-.43,0,.93))

func advance(dt: float) -> void:
	age_hit(dt)
	conditions(dt)
	cooldown=maxf(0,cooldown-dt)
	if cooldown<=0:
		total=0
	body.rotation.x=flash*-.176
	health=maximum

func damage(amount: int, direction: Vector3, heavy: bool, tag: StringName = &"normal") -> int:
	health=maximum
	var hit: int = super.damage(amount,direction,heavy,tag)
	health=maximum
	total+=hit
	cooldown=2.434
	return hit
