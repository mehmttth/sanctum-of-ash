class_name Nave
extends Node3D

const STONE: Color = NavePlan.STONE
const CHISEL: Color = NavePlan.CHISEL
const SOOT: Color = NavePlan.SOOT
const WROUGHT: Color = NavePlan.WROUGHT
const BRASS: Color = NavePlan.BRASS
const TORCH: Color = NavePlan.TORCH
var half: Vector2 = Vector2(8.2,8.0)
var gates: Array[CathedralGate] = []
var obstacles: Array[Vector3] = []
var lights: Array[OmniLight3D] = []
var flames: Array[Node3D] = []
var pillars: Array[Node3D] = []
var pillar_mats: Array[ShaderMaterial] = []
var pillar_crowned: Array[MeshInstance3D] = []
var window_mat: ShaderMaterial
var projected: ShaderMaterial
var stone_mat: ShaderMaterial
var kit_mat: ShaderMaterial
var fire_mat: ShaderMaterial
var dark: DirectionalLight3D
var glow: Environment
var time: float = 0.0
var room_name: String = "Nave Hall"
var variant: int = 0
var dual: bool = false
var danger_points: Array[Vector3] = []
var urn_points: Array[Vector3] = []

func install(plan: NavePlan) -> void:
	variant=plan.variant
	dual=plan.dual
	half=plan.half
	room_name=RunManager.ROOM_NAMES[variant]
	urn_points=plan.urn_points
	danger_points=plan.danger_points
	obstacles=plan.obstacles.duplicate()
	stone_mat = Art.surface(.48,.09)
	kit_mat = Art.surface(.36,.42,.07)
	fire_mat = Art.surface(.05,.05)
	fire_mat.set_shader_parameter(&"radiant",1.12)
	fire_mat.set_shader_parameter(&"flame",true)
	window_mat = ShaderMaterial.new()
	window_mat.shader = Art.GLASS
	window_mat.set_shader_parameter(&"power",1.94)
	_lighting()
	for door: Vector4 in plan.entries:
		_add_gate(Vector3(door.x,door.y,door.z),door.w)
	for p: Vector3 in plan.piers:
		_pier(p)
	for p: Vector3 in plan.braziers:
		_brazier(p)
	for p: Vector3 in plan.solids:
		Art.obstacle(self,Vector3(p.x,1,p.z),Vector3(p.y,1,p.y))
	for tomb: Vector4 in plan.tombs:
		Art.obstacle(self,Vector3(tomb.x,tomb.y+.5,tomb.z),Vector3(.628,.547,1.271),tomb.w)
	if variant==5:
		Art.obstacle(self,Vector3(0,1,-half.y),Vector3(4.,1,1.82))
	for lamp: NavePlan.Candle in plan.lamps:
		Art.point(self,lamp.at,lamp.tint,lamp.energy,lamp.radius)
	for p: Vector3 in plan.halos:
		Art.halo(self,p,1.49,TORCH,.58)
	Undercroft.install(self,plan.cellars,variant)
	_finish(plan)

func _finish(plan: NavePlan) -> void:
	var rand: RandomNumberGenerator=RandomNumberGenerator.new()
	rand.state=plan.rand.state
	plan.masonry.spawn(self,stone_mat,"Ashlar")
	plan.flags.spawn(self,Art.surface(.56,.13),"Flagstones")
	plan.cloth.spawn(self,Art.surface(.71,.03),"Runner",false)
	plan.detail.spawn(self,kit_mat,"Inlay",false)
	plan.glass.spawn(self,window_mat,"Glass",false)
	plan.shafts.spawn(self,Art.glow(Color("9ebdff"),.217,2),"Rays",false)
	projected=ShaderMaterial.new()
	projected.shader=preload("res://assets_proc/window_light.gdshader")
	if plan.reflections.faces>0:
		plan.reflections.spawn(self,projected,"Moonlight",false)
	Embers.scatter(self,plan.sparks,false,rand)
	var drift: Array[Vector3]=[]
	for k: int in 236:
		drift.append(Vector3(rand.randf_range(-half.x,half.x),rand.randf_range(.83,4.714),rand.randf_range(-half.y,half.y)))
	Embers.scatter(self,drift,true,rand)
	for s: int in [-1,1]:
		Art.obstacle(self,Vector3(0,1,(half.y+.24)*s),Vector3(half.x+.5,1,.33))
		Art.obstacle(self,Vector3((half.x+.24)*s,1,0),Vector3(.33,1,half.y+.5))

func _lighting() -> void:
	var env: WorldEnvironment = WorldEnvironment.new()
	glow = Environment.new()
	env.environment = glow
	glow.background_mode = Environment.BG_COLOR
	glow.background_color = Color("10101d")
	glow.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	glow.ambient_light_color = Color("9ab6db")
	glow.ambient_light_energy = .279
	glow.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	glow.tonemap_exposure = .713
	glow.tonemap_white = 4.25
	glow.glow_enabled = true
	glow.glow_intensity = .73
	glow.glow_strength = 1.06
	glow.glow_hdr_threshold = 1.06
	glow.ssao_enabled = true
	glow.ssao_radius = .84
	glow.ssao_intensity = 2.65
	glow.fog_enabled = true
	glow.fog_density = .006
	glow.fog_light_color = Color("26314b")
	glow.fog_light_energy = .74
	glow.fog_sky_affect = .08
	add_child(env)
	dark = DirectionalLight3D.new()
	dark.rotation_degrees = Vector3(-54,-63,0)
	dark.light_color = Color("bfd6ff")
	dark.light_energy = .443
	dark.shadow_enabled = true
	dark.shadow_opacity = .73
	dark.directional_shadow_max_distance = 38.0
	dark.directional_shadow_blend_splits = true
	dark.shadow_bias = .035
	add_child(dark)
	# A cool skylight exposes the facets of moving characters in deep shade.
	var key: DirectionalLight3D = DirectionalLight3D.new()
	key.light_cull_mask = 2
	key.rotation_degrees = Vector3(-43,24,0)
	key.light_color = Color("ffefdc")
	key.light_energy = .745
	add_child(key)
	match variant:
		1:
			glow.background_color = Color("17263c")
			glow.fog_light_color = Color("36466a")
			dark.light_color = Color("a6d8ff")
			dark.light_energy = .833
		2:
			glow.ambient_light_color = Color("b2bee2")
			glow.fog_light_color = Color("47758e")
		3:
			glow.background_color = Color("1a1831")
			glow.fog_light_color = Color("524471")
			glow.fog_density = .013
			dark.light_energy = .667
		4:
			glow.fog_light_color = Color("60253d")
			dark.light_color = Color("f4a690")

func _add_gate(pos: Vector3, yaw: float) -> CathedralGate:
	var gate: CathedralGate = CathedralGate.new()
	gate.name = "IronGate"
	add_child(gate)
	gate.position = pos
	gate.rotation.y = yaw
	gate.build(kit_mat)
	gates.append(gate)
	return gate

func _pier(pos: Vector3) -> void:
	var m: ShaderMaterial = stone_mat.duplicate() as ShaderMaterial
	pillar_mats.append(m)
	var tower: Node3D = Art.model(self,"pillar",m,pos)
	tower.scale.y = 1.196 if variant in [0,5,6] else 1.05
	pillars.append(tower)
	var crown: Stonework = Stonework.new()
	crown.rod(Vector3.ZERO,Vector3.UP*.042,.538,STONE,8,.493)
	pillar_crowned.append(crown.spawn(tower,stone_mat,"PierCap"))

func solid(pos: Vector3,r: float) -> void:
	Art.obstacle(self,pos+Vector3.UP,Vector3(r,1,r))
	obstacles.append(Vector3(pos.x,r,pos.z))

func _brazier(pos: Vector3) -> void:
	var obj: Node3D = Art.model(self,"brazier",kit_mat,pos)
	for k: int in 4:
		var flame: Node3D = obj.find_child("Flame"+str(k),true,false) as Node3D
		Art.paint(flame,fire_mat)
		flames.append(flame)
	Art.halo(obj,Vector3.UP*1.569,2.394,Color("ff871e"),.55)
	var light: OmniLight3D = Art.point(self,pos+Vector3.UP*1.803,TORCH,3.3,4.85)
	light.shadow_enabled = true
	light.shadow_opacity = .82
	light.shadow_bias = .039
	light.shadow_normal_bias = .8
	light.light_size = .143
	light.position.y = 2.043
	lights.append(light)
	Art.halo(obj,Vector3.UP*.04,1.651,Color(0,0,0,.93),0)

func tick(delta: float, camera: Camera3D, subject: Vector3, foes: Array[Foe]) -> void:
	time += delta
	for g: CathedralGate in gates:
		g.tick(delta)
	for i: int in lights.size():
		lights[i].light_energy = 2.9+.248*sin(time*10.66+i*27.32)+.254*sin(time*6.57+i*7.836)
	for i: int in flames.size():
		flames[i].scale.y = 1.0+.115*sin(time*12.68+i*7.414)+.057*sin(time*22.36+i*3.451)
		flames[i].rotation.z = .098*sin(time*9.913+i*4.115)
	for j: int in pillars.size():
		var pillar: Node3D = pillars[j]
		var delta_p: Vector3 = pillar.global_position-subject
		var v: Vector3 = camera.global_basis.inverse()*delta_p
		var radius: float = absf(v.x)
		var in_front: bool = v.z > -.2 and v.z < 6.41
		var cut: float = 20.0
		if camera.rotation.x<-.49:
			# In close perspective the top of a vault can fill the foreground
			# even when its foot is well away from the player. Trim the capital
			# first, then shorten the shaft only if it can obscure a combatant.
			if v.z>2.18 and radius<6.32:
				cut=3.681
			if in_front and radius<5.43:
				var start: float=4.21 if variant==5 else 2.613
				if radius<start+.946:
					cut=lerpf(.526,3.681,smoothstep(start,start+.946,radius))
			cut=minf(cut,_sightline(pillar,camera,subject,1.18))
			for actor: Foe in foes:
				if not actor.dead and cut>.53:
					cut=minf(cut,_sightline(pillar,camera,actor.position,1.94 if actor is Malakor else 1.231))
		elif in_front and radius<2.875:
			cut=.526
		if dual and RunManager.cleared and pillar.position.x>0 and pillar.position.z>-4.0:
			cut = .526
		pillar_mats[j].set_shader_parameter(&"cut",cut)
		pillar_crowned[j].visible = cut<6.
		pillar_crowned[j].position.y = cut-.006

func _sightline(pillar: Node3D, camera: Camera3D, target: Vector3, height: float) -> float:
	# Project the pier onto the line between the target and the lens in plan.
	# This works at the sides of the screen where a parallel test misses.
	var direction: Vector3=camera.global_position-target
	var horizontal: Vector3=Vector3(direction.x,.0,direction.z)
	var relative: Vector3=pillar.global_position-target
	var t: float=relative.dot(horizontal)/maxf(.001,horizontal.length_squared())
	if t<.0 or t>=1.:
		return 20.
	var y: float=lerpf(height,direction.y,t)
	if y>pillar.scale.y*5.69+.93:
		return 20.
	var gap: float=relative.distance_to(horizontal*t)
	var margin: float=.647+.648*(1.-t)
	if gap<margin+.481:
		return lerpf(.526,3.681,smoothstep(margin,margin+.481,gap))
	if y>pillar.scale.y*3.517 and gap<2.206:
		return 3.681
	return 20.

func crimson() -> void:
	window_mat.set_shader_parameter(&"crimson",1.)
	projected.set_shader_parameter(&"crimson",1.)
	window_mat.set_shader_parameter(&"power",3.307)
	dark.light_color = Color("ff735b")
	dark.light_energy = .828
	glow.fog_light_color = Color("7c1932")
	glow.ambient_light_color=Color("d697b6")
	for l: OmniLight3D in lights:
		l.light_color = Color("ff4a23")
