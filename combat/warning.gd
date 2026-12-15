class_name WarningMark
extends Node3D

enum Shape { CIRCLE, CONE, LANE }
const INK: Shader = preload("res://combat/telegraph.gdshader")
var style: Shape = Shape.CIRCLE
var forward: Vector3 = Vector3.BACK
var reach: float
var half_width: float
var material: ShaderMaterial
var clock: float = 0.0
var duration: float
var power: int = 0
var source: Node3D

static func contains(kind: Shape, delta: Vector3, dir: Vector3, length: float, width: float, margin: float = 0.0) -> bool:
	var distance: float = delta.length()
	match kind:
		Shape.CONE:
			return distance<=length+margin and (distance<margin+.01 or delta.dot(dir)>=cos(width)*distance-margin)
		Shape.LANE:
			var front: float = delta.dot(dir)
			return front>=-margin and front<=length+margin and absf(delta.cross(dir).y)<=width+margin
		_:
			return distance<=length+margin

func build(at: Vector3, kind: Shape, dir: Vector3, length: float, width: float, span: float, color: Color = Color("ff3724")) -> void:
	position = at
	style = kind
	forward = dir.normalized()
	rotation.y = atan2(dir.x,dir.z)
	reach = length
	half_width = width
	duration = span
	var lr: float = width if kind==Shape.LANE else reach
	var back: float = 0 if kind==Shape.LANE else -reach
	var path: Stonework = Stonework.new()
	path.quad(Vector3(-lr,.05,back),Vector3(lr,.05,back),Vector3(lr,.05,reach),Vector3(-lr,.05,reach),Color.WHITE)
	material = ShaderMaterial.new()
	material.shader = INK
	material.set_shader_parameter(&"kind",kind)
	material.set_shader_parameter(&"spread",width)
	material.set_shader_parameter(&"tint",color)
	path.spawn(self,material,"VotiveCircle",false)

func advance(delta: float) -> bool:
	clock += delta
	material.set_shader_parameter(&"fill",minf(1.0,clock/duration))
	return clock >= duration

func covers(point: Vector3, margin: float = 0.0) -> bool:
	return contains(style,point-position,forward,reach,half_width,margin)
