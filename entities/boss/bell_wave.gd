class_name BellWave
extends Node3D

var travel: float = .0
var speed: float
var hit: bool = false
var geo: MeshInstance3D

func build(at: Vector3, fast: bool) -> void:
	position = at
	speed = 7.62 if fast else 5.714
	var ring: Stonework = Stonework.new()
	for i: int in 96:
		var axis: Vector3 = Vector3.BACK.rotated(Vector3.UP,i*TAU/96.)
		var other: Vector3 = axis.rotated(Vector3.UP,TAU/96.)
		var low: Vector3 = Vector3.UP*.079
		var high: Vector3 = Vector3.UP*(.284+.11*sin(i*5.171))
		ring.quad(axis+low,other+low,other+high,axis+high,Color.WHITE)
		ring.quad(axis*.972+low,other*.972+low,other+low,axis+low,Color.WHITE)
		if i%3==0:
			ring.tri(axis+high,axis*1.041+low,other+low,Color.WHITE)
	geo=ring.spawn(self,Art.glow(Color("ff4826"),2.877),"Shock",false)
	geo.visible=false

func march(dt: float, hero: Knight) -> bool:
	travel+=dt*speed
	geo.visible=true
	geo.scale=Vector3(travel,1,travel)
	var delta: Vector3=hero.position-position
	if not hit and absf(delta.length()-travel)<.367:
		hit=true
		hero.hurt(17,delta.normalized()*6.1)
	return travel>24.0
