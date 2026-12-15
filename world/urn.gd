class_name OfferingUrn
extends Node3D

var broken: bool = false

func build(at: Vector3, variant: int) -> void:
	position = at
	var geo: Stonework = Stonework.new()
	var glaze: Color = [Color("744337"),Color("32616a"),Color("4e384d")][variant%3]
	var old: Vector2 = Vector2(0,.192)
	for v: Vector2 in [Vector2(.075,.237),Vector2(.397,.284),Vector2(.573,.207),Vector2(.644,.123),Vector2(.729,.149),Vector2(.761,.168)]:
		geo.rod(Vector3.UP*old.x,Vector3.UP*v.x,old.y,Nave.BRASS if v.y in [.237,.168] else glaze,8,v.y)
		old=v
	geo.rod(Vector3.UP*.766,Vector3.UP*.771,.119,Nave.SOOT,8)
	for side: int in [-1,1]:
		geo.rod(Vector3(.176*side,.647,0),Vector3(.325*side,.589,0),.026,Nave.BRASS)
		geo.rod(Vector3(.325*side,.589,0),Vector3(.253*side,.371,0),.026,Nave.BRASS)
	geo.spawn(self,Art.surface(.322,.261),"Glaze")
	Art.halo(self,Vector3.UP*.04,1.154,Color(0,0,0,.9),0)

func smash() -> void:
	if broken:
		return
	broken = true
	visible = false
	VFXManager.burst(position+Vector3.UP*.435,Color("dd8e5f"),13,.764)
	EventBus.sound.emit(&"shatter")
	RunManager.earn(1)
	EventBus.notice.emit("+1 Ash")
