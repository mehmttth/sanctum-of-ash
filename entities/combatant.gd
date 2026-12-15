class_name Combatant
extends CharacterBody3D

var arena: Battlefield
var kind: StringName
var health: int
var maximum: int
var radius: float
var face: Vector3 = Vector3.BACK
var impulse: Vector3
var dead: bool = false
var body: Node3D
var paint: ShaderMaterial
var spine: Node3D
var hood: Node3D
var cape: Node3D
var lamp: Node3D
var arm_r: Node3D
var arm_l: Node3D
var fore_r: Node3D
var fore_l: Node3D
var leg_r: Node3D
var leg_l: Node3D
var shin_r: Node3D
var shin_l: Node3D
var hand_r: Node3D
var hand_l: Node3D
var blade: Node3D
var offhand: Node3D
var cadence: float = .0
var age: float = .0
var flash: float = .0
var gait: float = .0
var base_y: float
var hip_y: float
var recoil: float = 0.
var lean: PoseSpring=PoseSpring.new()

func configure(field: Battlefield, id: StringName, pos: Vector3, hp: int, size: float, stem: String) -> void:
	arena = field
	kind = id
	position = pos
	health = hp
	maximum = hp
	radius = size
	name = id
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0
	collision_layer = 2 if kind==&"penitent" else 4
	collision_mask = 1
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = size
	shape.height = 1.49
	var col: CollisionShape3D = CollisionShape3D.new()
	col.position.y = .754
	col.shape = shape
	add_child(col)
	paint = Art.surface(.26,.68,.297 if id==&"penitent" else .253)
	body = Art.model(self,stem,paint)
	_actor_light(body)
	spine = part("Spine")
	hood = part("Hood")
	cape = part("Cape")
	lamp = part("Lantern")
	arm_r = part("ArmR")
	arm_l = part("ArmL")
	leg_r = part("LegR")
	leg_l = part("LegL")
	fore_r = part("ForeR")
	fore_l = part("ForeL")
	shin_r = part("ShinR")
	shin_l = part("ShinL")
	hand_r = part("HandR")
	hand_l = part("HandL")
	if leg_r:
		hip_y=leg_r.position.y
	if spine:
		base_y = spine.position.y
	Art.halo(self,Vector3.UP*.041,size*5.32,Color(0.0,0.0,0.0,.85),0)

func _actor_light(model: Node3D) -> void:
	if model is MeshInstance3D:
		(model as MeshInstance3D).layers = 2
	for m: Node in model.find_children("*","MeshInstance3D",true,false):
		(m as MeshInstance3D).layers = 2

func part(tag: String) -> Node3D:
	return body.find_child(tag,true,false) as Node3D

func turn(dir: Vector3, dt: float, speed: float = 18.0) -> void:
	if dir.length_squared() < .04:
		return
	var angle: float = atan2(dir.x,dir.z)
	rotation.y = lerp_angle(rotation.y,angle,1.0-exp(-dt*speed))
	face = transform.basis.z

func look(dir: Vector3) -> void:
	if dir.length_squared()>.04:
		face = dir.normalized()
		rotation.y = atan2(face.x,face.z)

func flash_hit(color: Color) -> void:
	flash = 1.0
	recoil=.204
	paint.set_shader_parameter(&"hit_tint",color)
	paint.set_shader_parameter(&"flash",flash)

func age_hit(dt: float) -> void:
	age += dt
	recoil=maxf(0.,recoil-dt)
	if flash>0:
		flash = move_toward(flash,0,dt*8.7)
		paint.set_shader_parameter(&"flash",flash)
	impulse = impulse.lerp(Vector3.ZERO,1.-exp(-dt*9.74))

func slide(motion: Vector3) -> void:
	velocity = motion + impulse
	velocity.y = 0.0
	move_and_slide()
	position.y = 0.0
	position.x = clampf(position.x,-arena.room.half.x+radius,arena.room.half.x-radius)
	position.z = clampf(position.z,-arena.room.half.y+radius,arena.room.half.y-radius)

func biped(dt: float, pace: float, action: float, swing: float, dive: float = 0.0) -> void:
	# All angles are additive to the authored +Z-facing pose. Reset child joints, never the body.
	gait = move_toward(gait,clampf(pace,0.,1.),dt*11.)
	cadence += dt*(7.8+6.9*gait)
	var step_r: float = sin(cadence)*gait
	var breath: float = sin(age*3.18)+.16*sin(age*6.36)
	var stride: float = step_r*.605*(1.-.69*action)
	var running: Vector3=lean.step(Vector3(gait,0.,.0),dt,18.3,.774)
	var relax: float=1.-maxf(dive,action)
	leg_r.position.y=hip_y
	leg_l.position.y=hip_y
	leg_r.rotation = Vector3(stride-.141,-.056,-.132+.026*gait)
	leg_l.rotation = Vector3(-stride-.105,.068,.119-.021*gait)
	shin_r.rotation = Vector3(maxf(0.,-cos(cadence))*.759*gait+.158,0,0)
	shin_l.rotation = Vector3(maxf(0.,cos(cadence))*.759*gait+.129,0,0)
	spine.position.y = base_y+.014*breath*relax+absf(step_r)*.052*relax
	spine.rotation = Vector3(.233*running.x*relax+.016*breath,.158*step_r*relax+swing*.48,.062*step_r*relax)
	hood.rotation = Vector3(-.141*running.x*relax+.025*breath,-.111*step_r*relax-swing*.287,-.047*step_r)
	arm_l.rotation = Vector3(stride*.77+.118+.021*breath,.068,.158+.015*breath)
	arm_r.rotation = Vector3(-stride*.612-.158+.024*breath,-.069,-.123-.015*breath)
	fore_l.rotation = Vector3(-.26-.225*gait,0,0)
	fore_r.rotation = Vector3(-.264-.197*gait,0,0)
	if hand_l:
		hand_l.basis=Basis.IDENTITY
	if hand_r:
		hand_r.basis=Basis.IDENTITY
	if cape:
		cape.rotation = Vector3(.097+running.x*.394+.038*breath+.107*step_r,.093*step_r+.137*swing,.051*sin(age*4.))
	if lamp:
		lamp.rotation = Vector3(-.085+stride*.72+.068*sin(age*3.6),.093*step_r,.094)

func flinch() -> float:
	var t: float=1.-recoil/.204
	return smoothstep(0.,.14,t)*(1.-smoothstep(.14,1.,t))

func reach_hand(left: bool, goal: Vector3, bend_to: Vector3, weight: float) -> Vector3:
	var upper: Node3D=arm_l if left else arm_r
	var lower: Node3D=fore_l if left else fore_r
	var palm: Node3D=hand_l if left else hand_r
	return place_chain(upper,lower,palm.position,goal,bend_to,weight)

func place_chain(upper: Node3D, lower: Node3D, end: Vector3, goal: Vector3, bend_to: Vector3, weight: float) -> Vector3:
	# Two rigid links. The triangle's third side is the goal relative to
	# the shoulder or hip. All rotations preserve the authored limb lengths.
	var shoulder: Vector3=spine.transform*upper.position
	var relative: Vector3=goal-shoulder
	var a: float=lower.position.length()
	var b: float=end.length()
	var distance: float=clampf(relative.length(),absf(a-b)+.012,a+b-.003)
	var direction: Vector3=relative.normalized() if relative.length_squared()>.00001 else Vector3.BACK
	var plane: Vector3=bend_to.slide(direction)
	if plane.length_squared()<.001:
		plane=(Vector3.BACK if absf(direction.z)<.97 else Vector3.UP).slide(direction)
	var x: float=(distance*distance+a*a-b*b)/(2.*distance)
	var y: float=sqrt(maxf(0.,a*a-x*x))
	var elbow: Vector3=direction*x+plane.normalized()*y
	var wrist: Vector3=direction*distance-elbow
	var inv: Basis=spine.basis.transposed()
	var arm_basis: Basis=Basis(Quaternion(lower.position.normalized(),(inv*elbow).normalized()))
	var fore_basis: Basis=Basis(Quaternion(end.normalized(),(arm_basis.transposed()*inv*wrist).normalized()))
	upper.basis=upper.basis.slerp(arm_basis,weight).orthonormalized()
	lower.basis=lower.basis.slerp(fore_basis,weight).orthonormalized()
	return spine.transform*upper.transform*lower.transform*end

func orient_grip(left: bool, desired: Basis, follow_arm: float=.0, tip: Vector3=Vector3.ZERO, clearance: float=.06) -> Basis:
	# +Y is the blade axis. Only rotate the wrist, leaving the held mesh at its grip origin.
	var upper: Node3D=arm_l if left else arm_r
	var lower: Node3D=fore_l if left else fore_r
	var palm: Node3D=hand_l if left else hand_r
	var chain_basis: Basis=spine.basis*upper.basis*lower.basis
	var guide: Vector3=(upper.basis*(lower.position+lower.basis*palm.position)).normalized()
	var axis: Vector3=desired.y.lerp(spine.basis*guide,follow_arm).normalized()
	var grasp: Basis=Basis(Quaternion(desired.y.normalized(),axis))*desired
	if not tip.is_zero_approx():
		# Keep a long blade, haft or trailing weight clear of the floor by
		# adjusting the wrist. Never move the grip away from the fingers.
		var offset: Vector3=grasp*tip
		var origin: Vector3=spine.transform*upper.transform*lower.transform*palm.position
		if origin.y+offset.y<clearance:
			var rise: float=clampf((clearance-origin.y)/offset.length(),-.999,.999)
			var along: Vector3=Vector3(offset.x,0,offset.z).normalized()
			if along.is_zero_approx():
				along=Vector3.BACK
			var corrected: Vector3=along*sqrt(1.-rise*rise)+Vector3.UP*rise
			grasp=Basis(Quaternion(offset.normalized(),corrected))*grasp
	palm.basis=(chain_basis.transposed()*grasp).orthonormalized()
	return chain_basis*palm.basis

func blade_frame(yaw: float, pitch: float, roll: float) -> Basis:
	return Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.UP,roll)
