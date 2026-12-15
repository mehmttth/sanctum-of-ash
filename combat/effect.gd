class_name AshEffect
extends Node3D

enum Kind { ARC, SPARK, GHOST, RING, NUMBER, PUFF, RAY }
var kind: Kind
var elapsed: float = 0.0
var span: float
var motion: Vector3
var spin: float
var ink: ShaderMaterial
var flat: StandardMaterial3D
var number: Label3D
var radius: float
var rot: float

func setup(type: Kind, at: Vector3, life: float) -> void:
	kind = type
	position = at
	span = life
	name = "AshEffect"

func advance(dt: float) -> bool:
	elapsed += dt
	var f: float = minf(1.0, elapsed/span)
	match kind:
		Kind.ARC:
			ink.set_shader_parameter(&"phase",f)
			scale = Vector3.ONE*(.88+.15*minf(1,f*2.9))
			rotation.y = rot+spin*(1.0-pow(1.0-f,3))
		Kind.SPARK:
			position += motion*dt
			motion.y -= 9.0*dt
			rotation.z += spin*dt
			scale = Vector3.ONE*maxf(.001,1.0-f*f)
		Kind.NUMBER:
			position += motion*dt
			motion.y *= exp(-dt*3.35)
			number.modulate.a = 1.0-smoothstep(.48,1.,f)
			number.outline_modulate.a = number.modulate.a
			scale = Vector3.ONE*(1.0+.33*sin(PI*minf(1.,f*3.0)))
		Kind.GHOST:
			flat.albedo_color.a = .31*(1.-f)
		Kind.RING:
			scale = Vector3.ONE*maxf(.002,radius*(.04+.96*(1.0-pow(1.0-f,2))))
			ink.set_shader_parameter(&"fade",1.-f*f)
		Kind.PUFF:
			position += motion*dt
			scale = Vector3.ONE*(1.0+f*.72)
			flat.albedo_color.a = .7*(1.-f)
		Kind.RAY:
			ink.set_shader_parameter(&"fade",1.-f)
	return f >= 1.0
