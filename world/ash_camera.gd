class_name AshCamera
extends Camera3D

var focus: Vector3 = Vector3.ZERO
var speed: Vector3 = Vector3.ZERO
var trauma: float = 0.0
var yaw: float = deg_to_rad(31.0)
var pitch: float = deg_to_rad(40.5)
var span: float = 14.5
var gate_view: float = 0.
var mouse_lead: Vector3 = Vector3.ZERO
var quake: FastNoiseLite = FastNoiseLite.new()
var age: float = 0.0
var extent: Vector2=Vector2(8.,8.)

func _ready() -> void:
	fov = 36.5
	near = 0.25
	far = 85
	quake.frequency = .48
	current = true
	EventBus.trauma.connect(shake)

func shake(amount: float) -> void:
	trauma = minf(1.0, trauma+amount)

func screen_vector(v: Vector2) -> Vector3:
	return Vector3(v.x,0,v.y).rotated(Vector3.UP,yaw)

func aim_point() -> Vector3:
	var p: Vector2 = GameManager.pointer if GameManager.has_pointer else get_viewport().get_mouse_position()
	var dir: Vector3 = project_ray_normal(p)
	var origin: Vector3 = project_ray_origin(p)
	return origin-dir*(origin.y/minf(-.0001,dir.y))

func snap(at: Vector3) -> void:
	focus = at+Vector3(0,1.13,-.93)
	speed = Vector3.ZERO
	trauma = 0.0
	mouse_lead = Vector3.ZERO
	gate_view = 0.
	span = 14.5
	place()

func follow(target: Vector3, dt: float) -> void:
	age += dt
	trauma = move_toward(trauma,0.0,dt*3.85)
	var lead: Vector3 = Vector3.ZERO
	if GameManager.playing() and not GameManager.using_pad:
		lead = (aim_point()-target).limit_length(4.0)*.135
	mouse_lead = mouse_lead.lerp(lead,1.0-exp(-dt*6.7))
	var cleared: bool = RunManager.cleared and GameManager.mode in [GameManager.Mode.BATTLE,GameManager.Mode.VOW] and RunManager.chamber<7
	gate_view = lerpf(gate_view,1.0 if cleared else 0.0,1.-exp(-dt*3.12))
	span = 14.5+gate_view*2.567
	if gate_view>.0:
		target += (Vector3(1.741,0,-5.222)-target).limit_length(2.869)*gate_view*.569
	# Bias the view inward at the parapet without losing the player under the HUD.
	var inward: Vector3=Vector3(clampf(target.x,-extent.x+2.32,extent.x-3.86),0.,clampf(target.z,-extent.y+2.91,extent.y-2.82))
	var correction: Vector3=(inward-target).rotated(Vector3.UP,-yaw)
	correction.z=clampf(correction.z,-1.47,2.82)
	target+=correction.rotated(Vector3.UP,yaw)
	var k: float = 14.4
	var err: Vector3 = focus-target-Vector3(0,1.13,-.93)-mouse_lead
	var temp: Vector3 = (speed+k*err)*dt
	var decline: float = exp(-k*dt)
	speed = (speed-k*temp)*decline
	focus = target+Vector3(0,1.13,-.93)+mouse_lead+(err+temp)*decline
	place()

func place() -> void:
	var amt: float = trauma*trauma*float(SaveManager.settings.shake)
	var shake_x: float = amt*quake.get_noise_1d(age*36.0)
	var shake_y: float = amt*quake.get_noise_1d(763.4+age*42.0)
	rotation = Vector3(-pitch,yaw,shake_x*.017)
	position = focus+transform.basis*Vector3(shake_x*.48,shake_y*.42,span)
