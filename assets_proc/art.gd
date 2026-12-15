class_name Art
extends RefCounted

const PATINA: Shader = preload("res://assets_proc/patina.gdshader")
const GLOW: Shader = preload("res://assets_proc/glow.gdshader")
const GLASS: Shader = preload("res://assets_proc/glass.gdshader")
const HERO: String = "penitent"

static var noise: ImageTexture
static var library: Dictionary = {}
static var shade_texture: GradientTexture2D
static var soft_disc: QuadMesh

static func surface(wear: float = 0.21, metallic: float = 0.29, rim: float = 0.0) -> ShaderMaterial:
	if not noise:
		var grain: FastNoiseLite = FastNoiseLite.new()
		grain.frequency = 0.055
		grain.fractal_octaves = 4
		grain.seed = 1123
		noise = ImageTexture.create_from_image(grain.get_seamless_image(128,128,true))
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = PATINA
	mat.set_shader_parameter(&"grain",noise)
	mat.set_shader_parameter(&"worn",wear)
	mat.set_shader_parameter(&"gloss",metallic)
	mat.set_shader_parameter(&"rim",rim)
	return mat

static func model(parent: Node3D, stem: String, mat: Material, at: Vector3 = Vector3.ZERO, yaw: float = 0.0) -> Node3D:
	if not library.has(stem):
		library[stem] = load("res://assets/models/"+stem+".glb") as PackedScene
	var scene: PackedScene = library[stem]
	var obj: Node3D = scene.instantiate() as Node3D
	obj.position = at
	obj.rotation.y = yaw
	parent.add_child(obj)
	paint(obj,mat)
	return obj

static func paint(obj: Node3D, mat: Material) -> void:
	if obj is MeshInstance3D:
		(obj as MeshInstance3D).material_override = mat
	for child: Node in obj.get_children():
		if child is Node3D:
			paint(child as Node3D, mat)

static func glow(tint: Color, energy: float = 1.0, kind: int = 0) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = GLOW
	m.set_shader_parameter(&"tint", tint)
	m.set_shader_parameter(&"energy", energy)
	m.set_shader_parameter(&"kind", kind)
	return m

static func point(parent: Node3D, at: Vector3, tint: Color, strength: float, radius: float) -> OmniLight3D:
	var light: OmniLight3D = OmniLight3D.new()
	light.position = at
	light.light_color = tint
	light.light_energy = strength
	light.omni_range = radius
	light.omni_attenuation = 1.25
	light.light_specular = 0.6
	parent.add_child(light)
	return light

static func halo(parent: Node3D, pos: Vector3, size: float, tint: Color, boost: float) -> MeshInstance3D:
	var result: MeshInstance3D = MeshInstance3D.new()
	if not shade_texture:
		shade_texture = GradientTexture2D.new()
		shade_texture.fill = GradientTexture2D.FILL_RADIAL
		shade_texture.fill_from = Vector2(0.5,0.5)
		shade_texture.fill_to = Vector2(1.0,0.5)
		shade_texture.width = 64
		shade_texture.height = 64
		shade_texture.gradient = Gradient.new()
		shade_texture.gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.59, 1.0])
		shade_texture.gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0.55),Color(1,1,1,0.124),Color(1,1,1,0)])
		soft_disc = QuadMesh.new()
		soft_disc.size = Vector2.ONE
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = tint
	m.albedo_texture = shade_texture
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	if boost > 0.0:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.emission_enabled = true
		m.emission = tint
		m.emission_energy_multiplier = boost
		m.emission_texture = shade_texture
	else:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		result.rotation.x = -PI*0.5
	result.mesh = soft_disc
	result.scale = Vector3.ONE * size
	result.material_override = m
	result.position = pos
	result.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(result)
	return result

static func obstacle(parent: Node3D, center: Vector3, half: Vector3, yaw: float = 0.0) -> StaticBody3D:
	var wall: StaticBody3D = StaticBody3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = half*2.0
	var col: CollisionShape3D = CollisionShape3D.new()
	col.shape = shape
	wall.position = center
	wall.rotation.y = yaw
	wall.add_child(col)
	parent.add_child(wall)
	return wall
