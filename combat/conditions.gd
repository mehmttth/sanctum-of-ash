class_name Conditions
extends RefCounted

var scorch_time: float = .0
var burn_power: int = 0
var chill_time: float = .0
var slow: float = .0
var bleed_time: float = .0
var bleed_stacks: int = 0
var bleed_power: int = 0
var root_time: float = .0
var burn_clock: float = .0
var bleed_clock: float = .0
var contacts: int = 0

func ignite(heat: int) -> void:
	if scorch_time<=0:
		burn_clock=0.
	scorch_time = 3.
	burn_power = maxi(heat,burn_power)

func chill(percent: int, freeze: float = 0.0) -> void:
	chill_time = 2.69
	slow = maxf(slow,clampf(percent*.01,0.,.69))
	root_time = maxf(root_time,freeze)

func cut(power: int, count: int = 1) -> void:
	if bleed_time<=0:
		bleed_clock=0.
	bleed_time = 3.
	bleed_stacks = mini(5,bleed_stacks+count)
	bleed_power = maxi(bleed_power,power)

func tempo() -> float:
	if root_time>0:
		return 0.
	return 1.0-slow if chill_time>0 else 1.0

func advance(dt: float) -> Vector2i:
	var ticks: Vector2i
	# Only accrue active time. Reapplication refreshes duration without postponing a tick.
	burn_clock+=minf(dt,scorch_time)
	bleed_clock+=minf(dt,bleed_time)
	while burn_clock>=.5-.000001:
		burn_clock-=.5
		ticks.x+=burn_power
	while bleed_clock>=.5-.000001:
		bleed_clock-=.5
		ticks.y+=bleed_power*bleed_stacks
	scorch_time = maxf(.0,scorch_time-dt)
	chill_time = maxf(.0,chill_time-dt)
	bleed_time = maxf(.0,bleed_time-dt)
	root_time = maxf(.0,root_time-dt)
	if scorch_time<=.000001:
		scorch_time=0.
		burn_power = 0
	if chill_time<=0:
		slow = 0
	if bleed_time<=.000001:
		bleed_time=0.
		bleed_power = 0
		bleed_stacks = 0
	return ticks
