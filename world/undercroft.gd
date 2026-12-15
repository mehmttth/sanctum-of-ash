class_name Undercroft
extends RefCounted
## A sunken arcade under the exposed sides of each room, all in one draw batch.

const BASALT: Color=Color("313142")
const LIP: Color=Color("47475b")
const RECESS: Color=Color("181828")
const COPPER: Color=Color("645049")
const GOLD: Color=Color("f98921")

static func assemble(bounds: Vector2, variant: int) -> Stonework:
	var b: Stonework=Stonework.new()
	_side(b,Vector3(0,0,bounds.y),0.,bounds.x*2.+.47)
	_side(b,Vector3(bounds.x,0,0),PI*.5,bounds.y*2.+.47)
	if variant==3 or variant==1:
		_side(b,Vector3(-bounds.x,0,0),-PI*.5,bounds.y*2.+.47)
	_distant_chapel(b,Vector3(bounds.x+3.916,-1.321,-bounds.y-1.387),1.425)
	_distant_chapel(b,Vector3(bounds.x+8.811,-1.942,-bounds.y-3.436),2.083)
	for j: int in 3:
		_distant_chapel(b,Vector3(bounds.x+1.716+j*3.689,-3.037,-bounds.y-7.364-j*1.283),1.204+.212*(j%2))
		_distant_chapel(b,Vector3(bounds.x+3.284+j*3.949,-2.816,-bounds.y-12.663),1.626-.432*(j%2))
	for i: int in 7:
		var pos: Vector3=Vector3(bounds.x+4.041,-3.757,-bounds.y+2.341+i*3.633)
		_distant_chapel(b,pos,.838+.156*(i%3))
		var at: Vector3=Vector3(-bounds.x+i*3.961,-3.354,bounds.y+4.049)
		_distant_chapel(b,at,.827+.178*((i+1)%3))
	return b

static func install(root: Node3D, b: Stonework, variant: int) -> void:
	b.spawn(root,Art.surface(.54,.148),"Undercroft",false)
	var mist: Stonework=Stonework.new()
	mist.quad(Vector3(-96,-9,-96),Vector3(-96,-9,96),Vector3(96,-9,96),Vector3(96,-9,-96),Color.WHITE)
	var shade: ShaderMaterial=ShaderMaterial.new()
	shade.shader=preload("res://assets_proc/abyss.gdshader")
	shade.set_shader_parameter(&"grain",Art.noise)
	shade.set_shader_parameter(&"haze",Color("25263c"))
	if variant==4:
		shade.set_shader_parameter(&"haze",Color("632234"))
	mist.spawn(root,shade,"Abyss",false)

static func _side(b: Stonework, origin: Vector3, yaw: float, width: float) -> void:
	var basis: Basis=Basis(Vector3.UP,yaw)
	b.tile(origin+basis*Vector3(0,-4.997,-.262),Vector3(width*.5,4.693,.415),RECESS,.03,.04,basis)
	for y: float in [-.449,-.79,-3.527]:
		b.tile(origin+basis*Vector3(0,y,.179),Vector3(width*.5+.126,.104,.264),LIP if y==-.449 else BASALT,.039,.067,basis)
	var count: int=ceili(width/2.843)
	var length: float=width/count
	for i: int in count+1:
		var pier: Vector3=origin+basis*Vector3(i*length-width*.5,.0,.314)
		b.rod(pier+Vector3.DOWN*9.36,pier+Vector3.DOWN*.582,.289,BASALT,8,.202)
		b.rod(pier+Vector3.DOWN*.967,pier+Vector3.DOWN*.487,.209,LIP,8,.379)
		b.rod(pier+Vector3.DOWN*3.657,pier+Vector3.DOWN*3.369,.34,LIP,8,.362)
		if i%2==1:
			var tip: Vector3=pier+basis*Vector3(0,-1.735,.531)
			b.rod(pier+Vector3.DOWN*2.414,tip,.085,COPPER,5)
			b.rod(tip,tip+Vector3.UP*.193,.124,COPPER,7,.213)
			b.rod(tip+Vector3.UP*.176,tip+Vector3.UP*.524,.137,GOLD,5,.0)
		if i==count:
			continue
		var mid: Vector3=pier+basis*Vector3(length*.5,-1.165,0)
		for side: int in [-1,1]:
			var prev: Vector3=mid
			for j: int in 5:
				var t: float=(j+1)*.2
				var arc: Vector3=mid+basis*Vector3(length*.5*side*sin(PI*.5*t),-1.519*t,0)
				b.rod(prev,arc,.136,LIP,5)
				prev=arc
		b.rod(mid+Vector3.UP*.112,mid+Vector3.DOWN*.361,.167,COPPER,4,.0)
		var out: Vector3=basis.z
		var foot: Vector3=mid+Vector3.DOWN*5.255+out*1.671
		b.rod(foot+Vector3.UP*.91,mid+Vector3.DOWN*1.733,.075,BASALT,5)
		b.rod(foot+Vector3.DOWN*3.046,foot,.373,BASALT,8)
		b.rod(foot,foot+Vector3.UP*1.359,.426,LIP,7,.0)

static func _distant_chapel(b: Stonework, at: Vector3, scale: float) -> void:
	b.rod(at+Vector3.DOWN*9.8,at,scale,BASALT,8)
	b.rod(at+Vector3.DOWN*.192,at+Vector3.UP*.113,scale*1.056,LIP,8)
	b.rod(at,at+Vector3.UP*2.486*scale,scale*.976,RECESS,8,.061)
	b.rod(at+Vector3.UP*2.288*scale,at+Vector3.UP*2.834*scale,.087,COPPER,5,.0)
	for j: int in 8:
		var off: Vector3=Vector3.FORWARD.rotated(Vector3.UP,TAU*j/8.)*scale
		var side: Vector3=at+off
		b.rod(side+Vector3.DOWN*7.986,side+Vector3.UP*.067,.129,LIP,5)
		b.rod(side,side+Vector3.UP*(.712*scale),.156,BASALT,5,.0)
		if j%3==0:
			var window: Vector3=at+off.rotated(Vector3.UP,PI/8.)*.95
			b.rod(window+Vector3.DOWN*2.426,window+Vector3.DOWN*.917,.071,GOLD,4,.053)
