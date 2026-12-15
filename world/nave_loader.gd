class_name NaveLoader
extends RefCounted
## One in-flight data-only recipe. All scene objects and GPU resources stay on the main thread.

const TITLE: int=30236
const HOME: int=71263
var task: Thread
var requested: Vector3i
var ready: Dictionary={}
var cache_hits: int=0
var completed: int=0
var last_wait_ms: float=0.

func _join() -> void:
	if task==null:
		return
	var plan: NavePlan=task.wait_to_finish() as NavePlan
	task=null
	if plan!=null:
		ready[requested]=plan
		completed+=1

func _key(seed_value: int, variant: int, exits: bool) -> Vector3i:
	return Vector3i(seed_value&0xFFFFFFFF,variant,int(exits))

func prepare(seed_value: int, variant: int, exits: bool) -> void:
	var key: Vector3i=_key(seed_value,variant,exits)
	if ready.has(key) or (task!=null and requested==key):
		return
	if task and task.is_alive():
		return
	_join()
	for old: Vector3i in ready.keys():
		if old.x!=HOME and old.x!=TITLE:
			ready.erase(old)
	requested=key
	task=Thread.new()
	if task.start(NavePlan.create.bind(seed_value,variant,exits),Thread.PRIORITY_LOW)!=OK:
		task=null

func take(seed_value: int, variant: int, exits: bool) -> NavePlan:
	var key: Vector3i=_key(seed_value,variant,exits)
	var begin: int=Time.get_ticks_usec()
	if task and requested==key:
		_join()
	var plan: NavePlan=ready.get(key) as NavePlan
	if plan:
		cache_hits+=1
		if seed_value!=TITLE and seed_value!=HOME:
			ready.erase(key)
	else:
		plan=NavePlan.create(seed_value,variant,exits)
	last_wait_ms=(Time.get_ticks_usec()-begin)*.001
	return plan

func close() -> void:
	_join()
	ready.clear()
