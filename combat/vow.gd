class_name Vow
extends Resource

enum Patron { IGNIS, VESPERS, CRIMSON }
enum Rarity { COMMON, RARE, EPIC }
const PATRONS: Array[String] = ["Saint Ignis","Saint Vespers","Saint Crimson"]
const DOMAINS: Array[String] = ["Embers","Frost & Bell","Blood & Iron"]
const TIERS: Array[String] = ["Common","Rare","Epic"]
const TINTS: Array[Color] = [Color("ff9b26"),Color("87e1ff"),Color("fa1038")]
const TRIMS: Array[Color] = [Color("c2a984"),Color("72cfff"),Color("dc8bff")]

@export var id: StringName
@export var patron: Patron
@export var title: String
@export_multiline var description: String
@export var values: PackedInt32Array
@export var trigger: StringName
var rarity: Rarity = Rarity.COMMON
var rank: int = 1

func power() -> int:
	return values[rarity]+(rank-1)*maxi(1,roundi(values[rarity]*.31))

func text() -> String:
	return description.replace("{n}",str(power())).replace("{seconds}","%.1f" % (power()*.1))

func copy(tier: Rarity = Rarity.COMMON) -> Vow:
	var v: Vow = duplicate() as Vow
	v.rarity = tier
	return v
