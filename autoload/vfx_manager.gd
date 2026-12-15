extends Node

var layer: Node3D
var camera: Camera3D

func attach(parent: Node3D, lens: Camera3D) -> void:
	layer = parent
	camera = lens

const CRESCENT: Shader = preload("res://combat/crescent.gdshader")
const RED: Color = Color("ff2614")
const GOLD: Color = Color("ff9b3e")

var effects: Array[AshEffect] = []
var sparks: ArrayMesh
var spark_mats: Dictionary = {}
var arcs: Dictionary = {}
var last_label: int = 1
var number_face: FontVariation

func _ready() -> void:
	EventBus.hit.connect(_damage)
	number_face=FontVariation.new()
	number_face.base_font=preload("res://assets/fonts/Alegreya.ttf")
	number_face.variation_opentype={0x77676874:720.}
	var shard: Stonework = Stonework.new()
	shard.rod(Vector3.DOWN*.092,Vector3.ZERO,.002,Color.WHITE,4,.027)
	shard.rod(Vector3.ZERO,Vector3.UP*.156,.027,Color.WHITE,4,0)
	sparks = shard.mesh()

func clear() -> void:
	for fx: AshEffect in effects:
		if is_instance_valid(fx):
			fx.queue_free()
	effects.clear()

func advance(delta: float) -> void:
	for i: int in range(effects.size()-1,-1,-1):
		var fx: AshEffect = effects[i]
		if not is_instance_valid(fx) or fx.advance(delta):
			if is_instance_valid(fx):
				fx.queue_free()
			effects.remove_at(i)

func _make(kind: AshEffect.Kind, at: Vector3, span: float) -> AshEffect:
	var fx: AshEffect = AshEffect.new()
	fx.setup(kind,at,span)
	layer.add_child(fx)
	effects.append(fx)
	return fx

func _draw(parent: Node3D, geo: Mesh, mat: Material) -> MeshInstance3D:
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = geo
	inst.set_meta(&"geometry",geo)
	inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(inst)
	return inst

func slash(at: Vector3, dir: Vector3, reach: float, sweep: float, sign_dir: int, tint: Color = RED, heavy: bool = false, hostile: bool = false, slam: bool = false) -> void:
	var duration: float = .312 if heavy else .256
	var key: String = "%.3f%.3f%df%ds%d" % [reach,sweep,sign_dir,int(heavy),int(slam)]
	if not arcs.has(key):
		var path: Stonework = Stonework.new()
		for j: int in 3:
			var last_a: Vector3
			var last_b: Vector3
			for i: int in 43:
				var u: float = i/42.0
				var a: float = sign_dir*((u*2.-1.)*sweep-.04-j*.118)
				var n: Vector3 = Vector3(sin(a),0,cos(a))
				var envelope: float = pow(sin(PI*u) if i<42 else 0.,.518)
				var wide: float = (1.198 if heavy else 1.032) if j==0 else (.223 if j==1 else .129)
				var rim: float = reach*(1.-j*.121) + (.077 if j==2 else 0.)-.061*cos(9.*u+j*1.394)
				var height: float = .379*cos(PI*u)*sign_dir+.211*sin(PI*u*2)+j*.042
				if slam:
					# One bright, steep cut from overhead. The fine low ribbons
					# retain the full horizontal reach of the gameplay cone.
					if j==0:
						var tilt: float=lerpf(-.111,1.932,u)
						n=Vector3(sign_dir*lerpf(-.421,.405,u),.831*cos(tilt),sin(tilt))
						height=.157-.068*u
						wide=.918
					else:
						height=-.437+.186*cos(PI*u)+.074*j
						wide*=1.391
				var outer: Vector3 = n*rim+Vector3.UP*height
				var inner: Vector3 = outer-n*envelope*wide-Vector3.UP*(.066*envelope)
				if i>0:
					var v: float = (i-1)/42.0
					path.tri(last_a,last_b,outer,Color.WHITE,Vector2(v,0),Vector2(v,1),Vector2(u,1))
					path.tri(last_a,outer,inner,Color.WHITE,Vector2(v,0),Vector2(u,1),Vector2(u,0))
				last_a=inner
				last_b=outer
		arcs[key] = path.mesh()
	var fx: AshEffect = _make(AshEffect.Kind.ARC,at+Vector3.UP*(.94 if not heavy else .835),duration)
	fx.rot = atan2(dir.x,dir.z)-sign_dir*(.104 if slam else .42)
	fx.spin = sign_dir*(.141 if slam else .5)
	fx.rotation.y = fx.rot
	fx.ink = ShaderMaterial.new()
	fx.ink.shader = CRESCENT
	fx.ink.set_shader_parameter(&"tint",tint)
	fx.ink.set_shader_parameter(&"ribbon",.52 if hostile else .0)
	_draw(fx,arcs[key] as Mesh,fx.ink)
	if not hostile:
		Art.point(fx,Vector3(0,0,reach*.64),tint,2.24,reach*1.325)

func burst(at: Vector3, tint: Color = GOLD, count: int = 9, force: float = 1.) -> void:
	if not spark_mats.has(tint):
		spark_mats[tint] = Art.glow(tint,3.89)
	for i: int in mini(count,240-effects.size()):
		var fx: AshEffect = _make(AshEffect.Kind.SPARK,at,randf_range(.144,.417))
		fx.motion = Vector3(randf_range(-3.8,3.8),randf_range(.75,4.12),randf_range(-3.82,3.84))*force
		fx.quaternion = Quaternion(Vector3.UP,fx.motion.normalized())
		fx.spin = randf_range(-2.74,2.74)
		_draw(fx,sparks,spark_mats[tint] as Material)

func ring(at: Vector3, color: Color, radius: float, life: float = .38) -> void:
	var fx: AshEffect = _make(AshEffect.Kind.RING,at+Vector3.UP*.087,life)
	fx.ink = Art.glow(color,2.08)
	fx.radius = radius
	var b: Stonework = Stonework.new()
	for i: int in 52:
		var d: Vector3 = Vector3.BACK.rotated(Vector3.UP,TAU*i/52.)
		var e: Vector3 = d.rotated(Vector3.UP,TAU/52.)
		b.quad(d*.958,d,e,e*.958,Color.WHITE)
	b.spawn(fx,fx.ink,"Wave",false)
	fx.scale = Vector3.ONE*.03

func ghost(model: Node3D, color: Color) -> void:
	var fx: AshEffect = _make(AshEffect.Kind.GHOST,model.global_position,.244)
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(color,.31)
	fx.flat = m
	for child: Node in model.find_children("*","MeshInstance3D",true,false):
		var part: MeshInstance3D = child as MeshInstance3D
		if part.mesh and part.visible and not part.mesh is QuadMesh:
			var echo: MeshInstance3D = _draw(fx,part.mesh,m)
			echo.global_transform = part.global_transform

func _damage(at: Vector3, amount: int, effect: StringName) -> void:
	if not is_instance_valid(layer):
		return
	last_label *= -1
	var tangent: Vector3=camera.global_basis.x*last_label
	var is_tick: bool=effect in [&"bleed",&"scorch",&"chill"]
	var base: Vector3=at+Vector3.UP*(2.337 if is_tick else 2.842)
	var fx: AshEffect = _make(AshEffect.Kind.NUMBER,base+tangent*(.691 if is_tick else .404),.59)
	fx.number = Label3D.new()
	fx.number.font=number_face
	fx.add_child(fx.number)
	var crit: bool = effect==&"crit"
	var colors: Dictionary = {&"crit":Color("ffcd62"),&"hurt":Color("ff5a50"),&"scorch":Color("ff9736"),
		&"bleed":Color("fd536b"),&"chill":Color("8addff"),&"heal":Color("9bf3bb")}
	fx.number.modulate = colors.get(effect,Color("ffecd4"))
	fx.number.text = ("+" if effect==&"heal" else "")+str(amount)+("!" if crit else "")
	fx.number.outline_size = 7
	fx.number.outline_modulate = Color("270a11")
	fx.number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	fx.number.no_depth_test = true
	fx.number.font_size = 57 if crit else (34 if is_tick else 42)
	fx.number.pixel_size = .008
	fx.motion = tangent*randf_range(.55,1.13)+Vector3.UP*2.688


func pillar_fire(at: Vector3, radius: float) -> void:
	var fx: AshEffect = _make(AshEffect.Kind.RAY,at,.417)
	fx.ink=Art.glow(Color("ff4719"),2.65,2)
	var b: Stonework=Stonework.new()
	for i: int in 12:
		var a: Vector3=Vector3.BACK.rotated(Vector3.UP,TAU*i/12)*radius*.876
		var c: Vector3=a.rotated(Vector3.UP,TAU/12)
		var h: float=randf_range(2.057,3.072)
		b.quad(a,c,c*.629+Vector3.UP*h,a*.626+Vector3.UP*h,Color.WHITE)
	b.spawn(fx,fx.ink,"Eruption",false)
	Art.point(fx,Vector3.UP*1.25,Color("ff5128"),3.79,4.595)

