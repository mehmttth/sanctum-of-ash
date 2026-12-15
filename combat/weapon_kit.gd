class_name WeaponKit
extends Resource

@export var title: String
@export var model: String
@export var hits: PackedInt32Array
@export var times: PackedFloat32Array
@export var reach: float
@export var half_sweep: float
@export var step: float
@export var dash_damage: int
@export var sound: StringName

const MODELS: Array[String] = ["vigil","dagger","scythe"]

static func get_kit(slot: int) -> WeaponKit:
	return load("res://data/"+MODELS[clampi(slot,0,2)]+".tres") as WeaponKit

func length() -> int:
	return hits.size()

func damage(index: int, dash: bool) -> int:
	return dash_damage if dash else hits[index]

func range_for(index: int, dash: bool) -> float:
	return reach + (.432 if dash else (.19 if index==length()-1 else 0.0))

func angle_for(index: int, dash: bool) -> float:
	return half_sweep + (.38 if dash else (.325 if index==length()-1 else .0))
