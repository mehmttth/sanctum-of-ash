class_name RelicIcon
extends Node3D

const TINTS: Dictionary = {&"vow":Color("f8bd6c"),&"ash":Color("b396ff"),&"chalice":Color("ff5954"),&"font":Color("70f4c6")}
var icon: Node3D
var t: float = 0.
var id: StringName
var altar: bool

func build(type: StringName, shrine: bool) -> void:
	id = type
	altar = shrine
	icon = Node3D.new()
	add_child(icon)
	var tint: Color = TINTS[id]
	var b: Stonework = Stonework.new()
	if shrine:
		b.rod(Vector3.ZERO,Vector3.UP*.149,.527,Nave.STONE,8,.486)
		b.rod(Vector3.UP*.148,Vector3.UP*.647,.318,Nave.WROUGHT,8,.228)
		b.rod(Vector3.UP*.638,Vector3.UP*.762,.311,Nave.BRASS,8,.419)
		b.rod(Vector3.UP*.753,Vector3.UP*.867,.425,Nave.CHISEL,8,.419)
		b.spawn(self,Art.surface(),"Offering")
		Art.point(self,Vector3.UP*1.28,tint,1.89,3.18)
	var relief: Stonework = Stonework.new()
	match type:
		&"vow":
			for s: int in [-1,1]:
				for j: int in 4:
					relief.rod(Vector3(s*.057,-.234+j*.074,0),Vector3(s*(.222+.069*j),.034+.098*j,0),.059,Color.WHITE,4,.009)
			relief.rod(Vector3.DOWN*.389,Vector3.UP*.117,.023,Color.WHITE,5,.079)
			relief.rod(Vector3.UP*.117,Vector3.UP*.482,.079,Color.WHITE,5,0)
		&"ash":
			for j: int in 3:
				var a: Vector3 = Vector3((j-1)*.168,-.206,0.)
				var b2: Vector3 = a+Vector3((j-1)*.071,.359-abs(j-1)*.11,.061)
				relief.rod(a,b2,.084,Color.WHITE,5,.142)
				relief.rod(b2,b2+Vector3((j-1)*.073,.267,0),.142,Color.WHITE,5,0.)
			relief.rod(Vector3.DOWN*.302,Vector3.DOWN*.223,.203,Color.WHITE,7,.322)
		&"chalice":
			relief.rod(Vector3.DOWN*.365,Vector3.DOWN*.263,.227,Color.WHITE,7,.067)
			relief.rod(Vector3.DOWN*.289,Vector3.ZERO,.052,Color.WHITE,6)
			relief.rod(Vector3.DOWN*.028,Vector3.UP*.176,.116,Color.WHITE,8,.275)
			relief.rod(Vector3.UP*.173,Vector3.UP*.348,.275,Color.WHITE,8,.344)
		&"font":
			relief.rod(Vector3.DOWN*.311,Vector3.DOWN*.08,.034,Color.WHITE,8,.231)
			relief.rod(Vector3.DOWN*.08,Vector3.UP*.466,.231,Color.WHITE,8,.006)
			for j: int in 12:
				var v: Vector3 = Vector3.BACK.rotated(Vector3.UP,j*TAU/12)*.385
				relief.rod(v+Vector3.DOWN*.187,v.rotated(Vector3.UP,TAU/12)+Vector3.DOWN*.187,.024,Color.WHITE,4)
	relief.spawn(icon,Art.glow(tint,2.72),"Promise",false)
	var rim: Stonework = Stonework.new()
	for j: int in 24:
		var v: Vector3 = Vector3.UP.rotated(Vector3.BACK,j*TAU/24)*.567
		rim.rod(v,v.rotated(Vector3.BACK,TAU/24),.019,Nave.BRASS,4)
		if j%6==0:
			rim.rod(v*.924,v*1.282,.067,Nave.BRASS,4,0.)
	rim.spawn(icon,Art.surface(.06,.512,.433),"Filigree")
	Art.halo(icon,Vector3.ZERO,1.985,Color(tint,.358),.44)
	tick(.0)

func tick(dt: float) -> void:
	t += dt
	icon.position.y = (1.646 if altar else .0)+.114*sin(2.5*t)
	icon.rotation.y = .489+.296*sin(1.563*t)
