class_name VowBook
extends RefCounted

const KEYS: Array[StringName] = [
	&"kindle", &"trail", &"pyre", &"magma", &"brand", &"spark",
	&"rime", &"shatter", &"nova", &"echo", &"icebound", &"guard",
	&"cut", &"thirst", &"lance", &"clot", &"tithe", &"scar",
]
const DUOS: Dictionary = {
	&"eclipse": ["Tempered Glass","Your casts both Scorch and freeze on impact."],
	&"cautery": ["Cautery","Every third melee hit cauterizes a foe for 26 area damage and Bleed."],
	&"dirge": ["Crimson Dirge","End each dash with a burst of blood and frost."],
}

var owned: Array[Vow] = []
var ranks: Dictionary = {}
var links: Array[StringName] = []
var affinity: Array[int] = [0,0,0]
var tithe_kills: int = 0
var ember_swings: int = 0

static func make(id: StringName, tier: Vow.Rarity = Vow.Rarity.COMMON) -> Vow:
	var definition: Vow = load("res://data/vows/"+String(id)+".tres") as Vow
	return definition.copy(tier)

func choose(v: Vow) -> void:
	if ranks.has(v.id):
		var current: Vow = ranks[v.id] as Vow
		current.rank+=1
		if current.rarity<v.rarity:
			current.rarity=v.rarity
		return
	owned.append(v)
	ranks[v.id]=v
	affinity[v.patron]+=1
	for pair: Array in [[0,1,&"eclipse"],[0,2,&"cautery"],[1,2,&"dirge"]]:
		if affinity[pair[0]]>0 and affinity[pair[1]]>0 and pair[2] not in links:
			links.append(pair[2])
			EventBus.notice.emit("Duo  •  "+str(DUOS[pair[2]][0]))

func roll(rng: RandomNumberGenerator) -> Array[Vow]:
	var choices: Array[Vow] = []
	for patron: int in 3:
		var pool: Array[StringName] = []
		for i: int in 6:
			var key: StringName = KEYS[patron*6+i]
			if not ranks.has(key):
				pool.append(key)
		if pool.is_empty():
			pool.append(KEYS[patron*6+rng.randi_range(0,5)])
		var r: float = rng.randf()
		var tier: Vow.Rarity = Vow.Rarity.EPIC if r<.124 else (Vow.Rarity.RARE if r<.476 else Vow.Rarity.COMMON)
		choices.append(make(pool[rng.randi_range(0,pool.size()-1)],tier))
	return choices

func power(key: StringName) -> int:
	var vow: Vow = ranks.get(key) as Vow
	return vow.power() if vow else 0

func color(action: StringName) -> Color:
	for i: int in range(owned.size()-1,-1,-1):
		if owned[i].trigger==action:
			return Vow.TINTS[owned[i].patron]
	if not owned.is_empty():
		return Vow.TINTS[owned.back().patron]
	return Color("ffc97b") if action==&"cast" else Color("ff2614")
