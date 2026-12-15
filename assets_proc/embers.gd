class_name Embers
extends RefCounted

const SHADER: Shader = preload("res://assets_proc/embers.gdshader")

static func scatter(parent: Node3D, points: Array[Vector3], drift: bool, rng: RandomNumberGenerator) -> void:
	if points.is_empty() or DisplayServer.get_name()=="headless":
		return
	var b: Stonework=Stonework.new()
	b.quad(Vector3.UP*.046,Vector3.RIGHT*.012,Vector3.DOWN*.032,Vector3.LEFT*.012,Color.WHITE)
	var motes: MultiMesh=MultiMesh.new()
	motes.transform_format=MultiMesh.TRANSFORM_3D
	motes.use_custom_data=true
	motes.mesh=b.mesh()
	motes.instance_count=points.size()
	for i: int in points.size():
		motes.set_instance_transform(i,Transform3D(Basis.IDENTITY,points[i]))
		motes.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	var node: MultiMeshInstance3D=MultiMeshInstance3D.new()
	node.name="Ash" if drift else "Sparks"
	node.multimesh=motes
	node.custom_aabb=AABB(Vector3(-14,-3,-14),Vector3(28,12,28))
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat: ShaderMaterial=ShaderMaterial.new()
	mat.shader=SHADER
	mat.set_shader_parameter(&"drifting",drift)
	if drift:
		mat.set_shader_parameter(&"hue",Color("ffad7b"))
	node.material_override=mat
	parent.add_child(node)
