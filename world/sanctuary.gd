class_name Sanctuary
extends RefCounted

const MIRROR: Vector3 = Vector3(-3.285,0,-2.81)
const RACK: Vector3 = Vector3(2.714,0,-2.616)
const DUMMY: Vector3 = Vector3(2.706,0,1.688)
const MIRROR_SHADER: Shader = preload("res://assets_proc/mirror.gdshader")

var scene: Sanctum
var sanctuary: Nave
var targets: Dictionary = {}
var training: Effigy
var entering: bool = false
var loaded: bool = false
var gate: CathedralGate
var attempt_seed: int

func _init(parent: Sanctum) -> void:
	scene=parent
	sanctuary=parent.room
	gate=sanctuary.gates[0]
	gate.unlock()
	targets={&"Mirror":MIRROR,&"Rack":RACK,&"Effigy":DUMMY,&"Gate":gate.position}
	_mirror()
	_rack()
	training=Effigy.new()
	scene.field.add_child(training)
	training.spawn(scene.field,&"effigy",DUMMY)
	scene.field.foes.append(training)
	sanctuary.solid(DUMMY,.437)
	var detail: Stonework=Stonework.new()
	detail.medallion(DUMMY,1.101,Nave.BRASS,8)
	detail.spawn(sanctuary,sanctuary.kit_mat,"TrainingRing",false)
	VFXManager.ring(scene.field.hero.position,Color("ffc96b"),1.318,.631)

func nearest() -> StringName:
	var dist: float = 2.297
	var choice: StringName = &""
	for k: StringName in targets:
		var where: Vector3 = targets[k]
		var d: float = where.distance_to(scene.field.hero.position)
		if d<dist:
			choice=k
			dist=d
	return choice

func interact() -> void:
	if entering:
		return
	match nearest():
		&"Mirror":
			GameManager.enter(GameManager.Mode.MIRROR)
			EventBus.sound.emit(&"select")
		&"Rack":
			GameManager.enter(GameManager.Mode.RACK)
			EventBus.sound.emit(&"select")
		&"Gate":
			attempt_seed=scene.run_seeds.randi()
			RunManager.plans.prepare(attempt_seed+163,0,true)
			gate.opening=true
			entering=true
			EventBus.sound.emit(&"gate")
		&"Effigy":
			EventBus.notice.emit("Strike the effigy to test your weapon")
		_:
			EventBus.notice.emit("Approach the gold seal to begin a run")

func advance() -> void:
	if entering and gate.swing>=1.0 and not loaded:
		loaded=true
		scene.start_run.call_deferred(attempt_seed)

func _mirror() -> void:
	var parent: Node3D=Node3D.new()
	sanctuary.add_child(parent)
	parent.position=MIRROR
	parent.rotation.y=.735
	var b: Stonework = Stonework.new()
	b.rod(Vector3.ZERO,Vector3.UP*.223,.693,Nave.STONE,8,.612)
	b.rod(Vector3.UP*.223,Vector3.UP*.331,.652,Nave.BRASS,8,.538)
	var center: Vector3=Vector3.UP*1.672
	var glass: Stonework = Stonework.new()
	for i: int in 32:
		var ang: float=i*TAU/32
		var a: Vector2=Vector2(sin(ang),cos(ang))
		var c: Vector2=a.rotated(-TAU/32)
		var u: Vector3=Vector3(a.x*.677,a.y*1.221,0)
		var v: Vector3=Vector3(c.x*.677,c.y*1.221,0)
		b.rod(center+u,center+v,.094,Nave.BRASS,6)
		b.rod(center+u*1.099,center+v*1.099,.079,Nave.WROUGHT,6)
		if i%4==0:
			b.rod(center+u,center+u*1.292,.087,Color("d49844"),4,0.)
		glass.tri(center,center+u,center+v,Color.WHITE,Vector2(.5,.5),(a+Vector2.ONE)*.5,(c+Vector2.ONE)*.5)
	for s: int in [-1,1]:
		var x: float = s*.621
		b.rod(Vector3(x,.046,0),Vector3(x,2.598,0),.112,Nave.STONE,7,.076)
		b.rod(Vector3(x,2.596,0),Vector3(x,3.038,0),.142,Nave.BRASS,6,.0)
		b.rod(Vector3(x,.142,.097),Vector3(x,.325,.097),.227,Nave.CHISEL,6,.163)
		for i: int in 3:
			var p: Vector3=Vector3(x-.153*s*i,.227,.32+i*.086)
			var h: Vector3=Vector3.UP*(.256+.133*(i%2))
			b.rod(p,p+h,.053,Color("ffe2a4"))
			b.rod(p+h,p+h+Vector3.UP*.167,.049,Color("ffa319"),5,0)
	b.spawn(parent,sanctuary.kit_mat,"ReliquaryMirror")
	var m: ShaderMaterial=ShaderMaterial.new()
	m.shader=MIRROR_SHADER
	glass.spawn(parent,m,"Mercury",false)
	Art.point(parent,center+Vector3.BACK*.497,Color("67aaff"),2.957,3.64)
	sanctuary.solid(MIRROR,.679)

func _rack() -> void:
	var parent: Node3D=Node3D.new()
	sanctuary.add_child(parent)
	parent.position=RACK
	parent.rotation.y=.084
	var b: Stonework = Stonework.new()
	for s: int in [-1,1]:
		b.tile(Vector3(.986*s,.138,0),Vector3(.197,.138,.39),Nave.STONE)
		b.rod(Vector3(.981*s,.234,0),Vector3(.981*s,1.879,0),.114,Color("613e30"),6)
		b.rod(Vector3(.981*s,1.832,0),Vector3(.981*s,2.168,0),.131,Nave.BRASS,6,0)
	for y: float in [.423,1.159,1.453]:
		b.tile(Vector3(0,y,0),Vector3(1.087,.091,.088),Color("704331"))
		for s: int in [-1,1]:
			b.rod(Vector3(.983*s,y,.081),Vector3(.983*s,y,.123),.058,Nave.BRASS,5)
	for i: int in 4:
		var stem: String = ["vigil","dagger","dagger","scythe"][i]
		var y: float = [.462,.603,.603,.932][i]
		var x: float = [-.661,-.201,.168,.537][i]
		var weapon: Node3D = Art.model(parent,stem,sanctuary.kit_mat,Vector3(x,y,.192))
		weapon.rotation.z = [-.142,.187,-.212,-.166][i]
	b.spawn(parent,sanctuary.kit_mat,"Fittings")
	Art.point(parent,Vector3(0,1.666,.758),Color("ffb477"),1.525,3.361)
	sanctuary.solid(RACK,.668)
