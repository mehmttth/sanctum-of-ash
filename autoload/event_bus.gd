extends Node

signal mode_changed(mode: int)
signal chamber_changed(index: int, room_name: String)
signal vitality_changed(hp: int, capacity: int)
signal enemy_slain(kind: StringName, at: Vector3)
signal hit(at: Vector3, amount: int, effect: StringName)
signal trauma(strength: float)
signal sound(cue: StringName)
signal notice(message: String)
signal settings_changed
signal equipment_changed
signal interact_requested
signal room_cleared
signal hero_fell
signal boss_defeated
