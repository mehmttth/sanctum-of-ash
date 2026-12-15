extends Node

const SAVE_PATH: String = "user://save_data.json"
const TEST_PATH: String = "res://test_shots/qa_profile.json"
const DEFAULT_SETTINGS: Dictionary = {
	"master": 0.82, "sfx": 0.84, "ambience": 0.56, "shake": 0.65, "retro": true,
}
const GIFTS: Array[Array] = [
	["Vitality","Begin with 12 more Vitality.",5,8],
	["Fleet Passage","Gain a second dash charge.",1,42],
	["Iron Oath","Melee strikes deal 3 more damage.",5,14],
	["Clear Conduit","Restore each Relic charge 0.24s faster.",4,11],
	["Last Vow","Revive at 40% Vitality once per run.",1,54],
]
const RECORDS: Dictionary = {"attempts":0,"clears":0,"best_chamber":0,"total_kills":0}
var settings: Dictionary = DEFAULT_SETTINGS.duplicate()
var stats: Dictionary = RECORDS.duplicate()
var levels: Array[int] = [0,0,0,0,0]
var ash: int = 0
var weapon: int = 0
var path: String = SAVE_PATH
var has_save: bool = false
var corrupt: bool = false

func _ready() -> void:
	var args: String = " ".join(OS.get_cmdline_args())
	if "--ash-qa" in OS.get_cmdline_user_args() or args.contains("tests/run_tests.gd") or args.contains("tests/visual_smoke.gd") or args.contains("tests/playthrough.gd"):
		test_profile()
	else:
		read_save()

func test_profile() -> void:
	path = TEST_PATH
	defaults()

func defaults() -> void:
	settings = DEFAULT_SETTINGS.duplicate()
	stats = RECORDS.duplicate()
	levels.assign([0,0,0,0,0])
	ash = 0
	weapon = 0
	has_save = false
	corrupt = false

func cost(index: int) -> int:
	if index<0 or index>=GIFTS.size() or levels[index]>=int(GIFTS[index][2]):
		return -1
	return int(GIFTS[index][3])*(levels[index]+1)

func purchase(index: int) -> bool:
	var price: int = cost(index)
	if price<0 or ash<price:
		return false
	ash-=price
	levels[index]+=1
	if not write_save():
		levels[index]-=1
		ash+=price
		return false
	EventBus.sound.emit(&"buy")
	return true

func snapshot() -> Dictionary:
	return {"version":1,"ash":ash,"mirror":levels.duplicate(),"weapon":weapon,"stats":stats.duplicate(),"settings":settings.duplicate()}

func _num(value: Variant, fallback: int, cap: int) -> int:
	if value is float or value is int:
		return clampi(int(value),0,cap)
	return fallback

func unpack(data: Dictionary) -> bool:
	var balance: Variant=data.get("ash")
	if _num(data.get("version"),0,1000)!=1 or not (balance is float or balance is int):
		return false
	defaults()
	ash = _num(data.get("ash"),0,999999999)
	weapon = _num(data.get("weapon"),0,2)
	var mirror: Variant = data.get("mirror")
	if mirror is Array:
		for i: int in mini(mirror.size(),levels.size()):
			levels[i] = _num(mirror[i],0,int(GIFTS[i][2]))
	var record: Variant = data.get("stats")
	if record is Dictionary:
		for key: String in RECORDS:
			stats[key] = _num(record.get(key),0,7 if key=="best_chamber" else 999999999)
	var config: Variant = data.get("settings")
	if config is Dictionary:
		for key: String in DEFAULT_SETTINGS:
			var value: Variant = config.get(key)
			if key=="retro":
				if value is bool:
					settings[key]=value
			elif value is float or value is int:
				settings[key]=clampf(float(value),0.,1.)
	has_save = true
	return true

func read_save() -> bool:
	for file: String in [path,path+".bak"]:
		if FileAccess.file_exists(file):
			var reader: JSON=JSON.new()
			var result: Error=reader.parse(FileAccess.get_file_as_string(file))
			if result==OK and reader.data is Dictionary and unpack(reader.data as Dictionary):
				corrupt = file!=path
				return true
			corrupt=true
	return false

func write_save() -> bool:
	var tmp: String = path+".tmp"
	var backup: String = path+(".bad" if corrupt else ".bak")
	var out: FileAccess = FileAccess.open(tmp,FileAccess.WRITE)
	if not out:
		EventBus.notice.emit("Could not write your save")
		return false
	out.store_string(JSON.stringify(snapshot(),"  "))
	out.flush()
	var ok: bool = out.get_error()==OK
	out.close()
	if not ok:
		EventBus.notice.emit("Could not finish your save")
		return false
	var directory: DirAccess = DirAccess.open(path.get_base_dir())
	if not directory:
		return false
	var current: String = path.get_file()
	var spare: String = backup.get_file()
	if directory.file_exists(current):
		if directory.file_exists(spare) and directory.remove(spare)!=OK:
			return false
		if directory.rename(current,spare)!=OK:
			return false
	if directory.rename(tmp.get_file(),current)!=OK:
		if directory.file_exists(spare):
			directory.rename(spare,current)
		EventBus.notice.emit("Could not replace your save")
		return false
	has_save=true
	corrupt=false
	return true
