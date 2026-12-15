extends Node

var chamber: int = 1
var defiance: bool = false
var won: bool = false
var end_reason: String = ""
var counted: bool = false
var kills: int = 0
var hp: int = 100
var capacity: int = 100
var weapon: int = 0
var run_seed: int = 107
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var book: VowBook = VowBook.new()
var run_ash: int = 0
var rooms: Array[int] = []
var reward: StringName = &"vow"
var routes: Array[StringName] = []
var draft: Array[Vow] = []
var current_wave: int = 0
var wave_count: int = 2
var cleared: bool = false
var collected: bool = false
var plans: NaveLoader=NaveLoader.new()

const REWARDS: Array[StringName] = [&"vow",&"ash",&"chalice",&"font"]
const REWARD_NAMES: Dictionary = {&"vow":"Blessing Shrine",&"ash":"Ash Cache",&"chalice":"Max Vitality Chalice",&"font":"Healing Font"}
const ROOM_NAMES: Array[String] = ["Nave Hall","Cloister Courtyard","Reliquary Crypt","Belltower Bridge","Ossuary Pit","High Altar","The Nave"]

func _ready() -> void:
	plans.prepare(NaveLoader.TITLE,0,false)

func _exit_tree() -> void:
	plans.close()

func restart(seed_value: int) -> void:
	run_seed = seed_value
	rng.seed = run_seed
	chamber = 1
	kills = 0
	capacity = 100+SaveManager.levels[0]*12
	hp = capacity
	defiance = SaveManager.levels[4]>0
	won = false
	end_reason = ""
	counted = false
	weapon = SaveManager.weapon
	run_ash = 0
	book = VowBook.new()
	rooms.assign([0])
	var pool: Array[int] = [1,2,3,4]
	while not pool.is_empty():
		rooms.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
	var last: int = rng.randi_range(0,4)
	if last==rooms[4]:
		last = (last+1)%5
	rooms.append(last)
	rooms.append(5)
	chamber_start(&"vow")

func chamber_start(prize: StringName) -> void:
	reward = prize
	current_wave = 0
	wave_count = 2 if chamber<=3 else 3
	cleared = false
	collected = false
	draft.clear()
	var pool: Array[StringName] = REWARDS.duplicate()
	routes.clear()
	var first: StringName = &"vow" if chamber%2==0 else pool[rng.randi_range(0,3)]
	pool.erase(first)
	routes.append(first)
	routes.append(pool[rng.randi_range(0,pool.size()-1)])
	if rng.randi_range(0,1):
		routes.reverse()

func earn(amount: int) -> void:
	run_ash += amount
	SaveManager.ash += amount

func next_wave() -> Array[StringName]:
	current_wave += 1
	var squad: Array[StringName] = []
	if chamber==1 and current_wave==1:
		squad.assign([&"verger",&"zealot"])
		return squad
	var order: Array[StringName] = [&"verger",&"zealot",&"acolyte",&"gargoyle",&"wraith"]
	var types: int = mini(5,2+chamber)
	var count: int = 2+int(chamber>=2)+int(chamber>=5 and current_wave>=2)
	squad.append(order[mini(4,chamber+current_wave-1)])
	squad.append(order[rng.randi_range(0,1)])
	while squad.size()<count:
		var id: StringName = order[rng.randi_range(0,types-1)]
		if squad.count(id)<2 and (id not in [&"wraith",&"acolyte"] or squad.count(id)==0):
			squad.append(id)
	return squad
