class_name VowPulse
extends RefCounted

var at: Vector3
var tint: Color
var radius: float
var power: int
var status: StringName
var delay: float
var repeat: int

func _init(point: Vector3, hue: Color, size: float, damage: int, tag: StringName, after: float, count: int) -> void:
	at = point
	tint = hue
	radius = size
	power = damage
	status = tag
	delay = after
	repeat = count
