class_name CathedralGate
extends Node3D

var locked: bool = true
var reward: StringName = &""
var seal: ShaderMaterial
var lamp: OmniLight3D
var halo: MeshInstance3D
var left: Node3D
var right: Node3D
var emblem: Node3D
var icon: RelicIcon
var clock: float = 0.0
var swing: float = 0.0
var opening: bool = false
const LOCK: Color = Color("ff3925")
const OPEN: Color = Color("ffb435")

func build(mat: Material) -> void:
	var arch: Node3D = Art.model(self, "gate",mat)
	left = arch.find_child("LeafL",true,false) as Node3D
	right = arch.find_child("LeafR",true,false) as Node3D
	emblem = arch.find_child("Seal",true,false) as Node3D
	var sigil: Stonework = Stonework.new()
	var glyph: Array[Vector2] = [Vector2(0,.452),Vector2(.27,.161),Vector2(0,-.105),Vector2(-.27,.161),Vector2(0,.452),Vector2(0,.032)]
	for i: int in range(glyph.size()-1):
		var a: Vector2 = glyph[i]
		var b: Vector2 = glyph[i+1]
		sigil.line(Vector3(a.x,a.y,.083),Vector3(b.x,b.y,.083),.042,Color.WHITE,Vector3.BACK)
	for side: int in [-1,1]:
		sigil.line(Vector3(.227*side,-.037,.083),Vector3(0,-.281,.083),.035,Color.WHITE,Vector3.BACK)
		sigil.line(Vector3(.227*side,-.037,.083),Vector3(.143*side,-.368,.083),.02,Color.WHITE,Vector3.BACK)
	sigil.line(Vector3(0,.059,.083),Vector3(0,-.582,.083),.034,Color.WHITE,Vector3.BACK)
	seal = Art.glow(LOCK,4.0)
	sigil.spawn(emblem,seal,"Oath",false)
	lamp = Art.point(self,Vector3(0,2.467,.6),LOCK,1.55,3.3)
	halo = Art.halo(emblem,Vector3(0,0,.15),2.22,LOCK,.56)
	Art.obstacle(self,Vector3(0,1,-.021),Vector3(1.94,1,.327))

func unlock(prize: StringName = &"") -> void:
	reward = prize
	if prize!=&"":
		icon = RelicIcon.new()
		add_child(icon)
		icon.position = Vector3(0,1.364,1.086)
		icon.build(prize,false)
	locked = false
	seal.set_shader_parameter(&"tint",OPEN)
	lamp.light_color = OPEN
	var m: StandardMaterial3D = halo.material_override as StandardMaterial3D
	m.albedo_color = OPEN
	m.emission = OPEN

func tick(dt: float) -> void:
	clock += dt
	if icon:
		icon.tick(dt)
		icon.visible = not opening
	lamp.light_energy = 1.2 + sin(clock*3.3)*.29
	if opening:
		swing = minf(1.0, swing + dt*1.7)
		left.rotation.y = swing*1.27
		right.rotation.y = -swing*1.27
		emblem.visible = false
