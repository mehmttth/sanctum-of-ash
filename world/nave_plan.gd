class_name NavePlan
extends RefCounted
## Seeded, single-owner geometry. No scene tree, physics or rendering server calls.

class Candle:
	var at: Vector3
	var tint: Color
	var energy: float
	var radius: float

const STONE: Color = Color("62616c")
const CHISEL: Color = Color("807782")
const SOOT: Color = Color("242231")
const WROUGHT: Color = Color("2b2630")
const BRASS: Color = Color("a8784a")
const TORCH: Color = Color("ffab5f")
const SKY: Color = Color("a0bcff")
const PAVERS: Array[Color] = [Color("5c5c64"), Color("615e61"), Color("555764"), Color("676668"), Color("59606a"), Color("51535d")]
var rand: RandomNumberGenerator = RandomNumberGenerator.new()
var half: Vector2 = Vector2(8.2,8.0)
var masonry: Stonework = Stonework.new()
var flags: Stonework = Stonework.new()
var cloth: Stonework = Stonework.new()
var detail: Stonework = Stonework.new()
var glass: Stonework = Stonework.new()
var shafts: Stonework = Stonework.new()
var reflections: Stonework = Stonework.new()
var sparks: Array[Vector3] = []
var variant: int = 0
var dual: bool = false
var danger_points: Array[Vector3] = []
var urn_points: Array[Vector3] = []

var cellars: Stonework
var lamps: Array[Candle]=[]
var halos: Array[Vector3]=[]
var piers: Array[Vector3]=[]
var braziers: Array[Vector3]=[]
var entries: Array[Vector4]=[]
var solids: Array[Vector3]=[]
var tombs: Array[Vector4]=[]
var obstacles: Array[Vector3]=[]

static func create(seed_value: int, template: int, exits: bool) -> NavePlan:
	var plan: NavePlan=NavePlan.new()
	plan._build(seed_value,template,exits)
	return plan

func _build(seed_value: int, template: int, exits: bool) -> void:
	variant = template
	dual = exits
	match variant:
		1: half = Vector2(9.36,8.14)
		2: half = Vector2(8.58,7.78)
		3: half = Vector2(5.676,10.731)
		4: half = Vector2(8.76,8.454)
		5: half = Vector2(9.4,9.7)
	rand.seed = seed_value
	_tiles()
	if variant in [0,3,5,6]:
		_carpet()
	if variant==5:
		_altar()
	else:
		_north_wall()
	match variant:
		0,6: _aisles()
		1: _cloister()
		2: _crypt()
		3: _bridge()
		4: _ossuary()
		5: _altar_aisles()
	if dual:
		for s: int in [-1,1]:
			urn_points.append(Vector3((half.x-1.251)*s,0,half.y-2.334))
			urn_points.append(Vector3((half.x-1.714)*s,0,-half.y+3.738))
			urn_points.append(Vector3((half.x-1.643)*s,0,.936*s))
	_parapet(Vector3(0,0,half.y+.13),half.x*2.0,0)
	if variant!=3:
		_parapet(Vector3(half.x+.104,0,0),half.y*2.0,PI*.5)
	cellars=Undercroft.assemble(half,variant)
	for batch: Stonework in [masonry,flags,cloth,detail,glass,shafts,reflections,cellars]:
		batch.bake()

func _add_gate(pos: Vector3, yaw: float) -> void:
	entries.append(Vector4(pos.x,pos.y,pos.z,yaw))

func _pier(pos: Vector3) -> void:
	piers.append(pos)
	solid(pos,.653)

func _brazier(pos: Vector3) -> void:
	braziers.append(pos)
	solid(pos,.335)
	for k: int in 26:
		sparks.append(pos+Vector3.UP*1.428)

func _light(at: Vector3, tint: Color, energy: float, radius: float) -> void:
	var lamp: Candle=Candle.new()
	lamp.at=at
	lamp.tint=tint
	lamp.energy=energy
	lamp.radius=radius
	lamps.append(lamp)

func solid(pos: Vector3, radius: float) -> void:
	var record: Vector3=Vector3(pos.x,radius,pos.z)
	solids.append(record)
	obstacles.append(record)

func _tiles() -> void:
	flags.tile(Vector3(0,-.222,0),Vector3(half.x+.301,.161,half.y+.301),SOOT)
	var zz: float = -half.y-.043
	while zz < half.y+.235:
		var len_z: float = rand.randf_range(.742,1.018)
		if zz+len_z>half.y-.048:
			len_z=half.y+.251-zz
		var xx: float = -half.x-rand.randf_range(.02,.8)
		while xx < half.x+.235:
			var w: float = rand.randf_range(.92,1.534)
			if xx+w>half.x-.048:
				w=half.x+.251-xx
			var x: float = xx+w*.5
			var clipped: float=maxf(.0,-half.x-.236-xx)
			x+=clipped*.5
			var z: float = zz+len_z*.5
			var tint: Color = PAVERS[rand.randi_range(0,PAVERS.size()-1)]
			var top: float = rand.randf_range(-.012,.0)
			flags.tile(Vector3(x,top-.066,z),Vector3((w-clipped)*.5-.009,.066,len_z*.5-.011),
				tint,.032,rand.randf_range(.025,.126))
			if rand.randf() < .476:
				_crack(x,z,top,w-clipped,len_z)
			xx += w
		zz += len_z
	for i: int in 210:
		var angle: float = rand.randf()*TAU
		var p: Vector3 = Vector3((half.x-rand.randf_range(.2,1.6))*(1 if i%2 else -1),.01,rand.randf_range(-half.y,half.y))
		if i%3 == 0:
			p = Vector3(rand.randf_range(-half.x,half.x),.01,-half.y+rand.randf_range(.1,1.14))
		if absf(p.x) < 2.07:
			continue
		var scale_r: float = rand.randf_range(.032,.161)
		masonry.tile(p,Vector3(scale_r,.65*scale_r,.76*scale_r),PAVERS[i%PAVERS.size()],.014,.024,
			Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,angle*.38))

func _crack(x: float,z: float,h: float,w: float,d: float) -> void:
	var p: Vector3 = Vector3(x+rand.randf_range(-.31,.27)*w,h+.003,z-.46*d)
	var sign_x: float = 1.0 if rand.randf()>.5 else -1.0
	for k: int in rand.randi_range(3,6):
		var next: Vector3 = p+Vector3(rand.randf_range(-.105,.191)*sign_x,0,rand.randf_range(.055,.166))
		if absf(next.x-x)>.452*w or absf(next.z-z)>.455*d:
			break
		flags.line(p,next,.023-k*.0027,SOOT)
		if k==1:
			flags.line(next,next+Vector3(-.14*sign_x,0,.07),.009,SOOT)
		p=next

func _carpet() -> void:
	var last: PackedVector3Array
	var trim: Color = Color("aa784c")
	var scroll: Color = Color("ca9a61")
	var scarlet: Array[Color] = [Color("721d2a"),Color("852332"),Color("751822"),Color("6f1627")]
	var step: float = .24
	var rows: int = ceili(2.0*half.y/step)
	for i: int in range(rows+1):
		var z: float = -half.y+i*step
		var l: float = 1.666-rand.randf()*.043
		var r: float = 1.666-rand.randf()*.043
		if i%17 in [0,1,2] or i%31==8:
			l-=rand.randf_range(.055,.38)
		if i%19 in [5,6] or i%27==7:
			r-=rand.randf_range(.04,.38)
		var row: PackedVector3Array
		for off: float in [-l, -1.238, -.49, .48, 1.238, r]:
			row.append(Vector3(off,.019,z))
		if i > 0:
			for j: int in 5:
				var c: Color = scarlet[rand.randi_range(0,3)]
				if j==0 or j==4:
					c = Color("591622") if i%4 else Color("651726")
				cloth.quad(last[j],row[j],row[j+1],last[j+1],c)
			for s: int in [-1,1]:
				var a: int = 0 if s<0 else 5
				var y: float = .023
				var v: float = z-step
				var u: float = 1.422*s
				cloth.line(Vector3(1.252*s,y,v),Vector3(1.252*s,y,z),.03,trim)
				if minf(absf(row[a].x),absf(last[a].x)) > 1.577:
					cloth.line(Vector3(1.562*s,y,v),Vector3(1.562*s,y,z),.036,trim)
					cloth.line(Vector3(1.509*s,y,v),Vector3(1.509*s,y,z),.012,scroll)
					var flip: float = s if i%2 else -s
					cloth.line(Vector3(u-.071*flip,y,v),Vector3(u+.071*flip,y,z),.027,trim)
					if i%2:
						cloth.line(Vector3(u,y,z-.057),Vector3(u+.074*s,y,z),.047,scroll)
						cloth.line(Vector3(u-.038*s,y,z-.015),Vector3(u-.064*s,y,z-.082),.04,trim)
					else:
						cloth.line(Vector3(u+.029*s,y,v),Vector3(u+.038*s,y,v+.071),.059,trim)
					cloth.line(Vector3(u-.057*flip,y,v+.157),Vector3(u+.039*flip,y,z-.102),.019,scroll)
		last = row
	# Faded central quatrefoils and irregular patches where the pile has worn away.
	for j: int in range(-3,4):
		var center: Vector3 = Vector3(0,.022,j*2.65)
		for k: int in 4:
			var d: Vector3 = Vector3.FORWARD.rotated(Vector3.UP,k*PI*.5)
			var p: Vector3 = d.rotated(Vector3.UP,PI*.5)
			var a: Vector3 = center+d*.11
			for side: int in [-1,1]:
				var b: Vector3 = center+d*.564+p*.243*side
				cloth.line(a,b,.066,Color("601825"))
				cloth.line(b,center+d*.893,.061,Color("5c1624"))
	for i: int in 74:
		var c: Vector3 = Vector3(rand.randf_range(-1.259,1.259),.025,rand.randf_range(-half.y,half.y))
		var w: float = rand.randf_range(.033,.193)
		cloth.line(c,c+Vector3(.028,0,.84*w),w,Color("531721") if i%8 else Color("3d3039"))

func _wall(origin: Vector3, width: float, yaw: float, height: float = 7.7) -> void:
	var frame: Basis = Basis(Vector3.UP,yaw)
	var rot: Basis = frame*Basis(Vector3.RIGHT,PI*.5)
	var rows: int = ceili(height/.474)
	masonry.tile(origin+frame*Vector3(0,height*.5,-.31),Vector3(width*.5,.18,height*.5),SOOT,.03,.02,rot)
	for i: int in rows:
		var x: float = -width*.5
		while x<width*.5-.016:
			var w: float = rand.randf_range(.604,1.288)
			if width*.5-x < w+.278:
				w = width*.5-x
			var pt: Vector3 = origin+frame*Vector3(x+w*.5,.237+i*.474,rand.randf_range(-.146,-.094))
			var col: Color = PAVERS[rand.randi_range(0,5)].darkened(rand.randf_range(.073,.237))
			masonry.tile(pt,Vector3(maxf(.03,w*.5-.009),.139,.23),col,.023,rand.randf_range(.022,.062),rot)
			x+=w
	for y: float in [.123,.348,5.902,6.176]:
		masonry.tile(origin+frame*Vector3(0,y,0),Vector3(width*.5,.138 if y<.3 else .087,.218 if y<.3 else .146),STONE,.026,.018,frame)

func _north_wall() -> void:
	_wall(Vector3(0,0,-half.y),half.x*2+.21,0)
	if variant==3:
		for side: int in [-1,1]:
			_add_gate(Vector3(2.349*side,0,-half.y+.308),0)
			_sconce(Vector3(4.84*side,2.076,-half.y+.38))
		_sconce(Vector3(0,1.97,-half.y+.546))
		return
	_add_gate(Vector3(0,0,-half.y+.308),0)
	if dual:
		_add_gate(Vector3(5.46,0,-half.y+.31),0)
	for side: int in [-1,1]:
		_buttress(Vector3((2.762 if dual and side>0 else 3.415)*side,0,-half.y+.15))
		_sconce(Vector3(2.681*side,2.1,-half.y+(.689 if dual and side>0 else .28)))
		if not dual or side<0:
			_window(Vector3(5.644*side,0,-half.y+.246),0,.896,false)

func _aisles() -> void:
	_wall(Vector3(-half.x,0,0),half.y*2+.182,PI*.5)
	for i: int in 3:
		var z: float = (i-1)*5.083-1.366
		_window(Vector3(-half.x+.228,0,z),PI*.5,1.072,true)
		_buttress(Vector3(-half.x+.132,0,z+2.532))
	for i: int in range(3):
		var z: float = -5.086+5.013*i
		_pier(Vector3(-4.962,0,z))
		_brazier(Vector3(-4.008,0,z+.227))
		if i < 2:
			if not dual or i>0:
				_pier(Vector3(5.77,0,z-.653))
			_brazier(Vector3(3.194 if dual and i==0 else 4.257,0,z-.035))

func _buttress(pos: Vector3) -> void:
	masonry.rod(pos,pos+Vector3.UP*6.61,.444,STONE,8)
	for y: float in [0.0,.43,3.658,3.847,5.961]:
		masonry.rod(pos+Vector3.UP*y,pos+Vector3.UP*(y+.192),.574,CHISEL,8,.514)

func _sconce(pos: Vector3) -> void:
	var p: Vector3 = pos + Vector3.BACK*.32
	detail.rod(pos-Vector3.UP*.441,p,.057,WROUGHT)
	detail.rod(p,p+Vector3.UP*.203,.125,BRASS,7,.173)
	detail.rod(p+Vector3.UP*.165,p+Vector3.UP*.557,.137,Color("ffab21"),6,0.0)
	halos.append(p+Vector3.UP*.277)
	for i: int in 8:
		sparks.append(p+Vector3.UP*.311)
	_light(p+Vector3.UP*.345,TORCH,3.26,3.56)

func _lancet(w: float,h: float,rise: float,t: float,offset: float,depth: float) -> Vector3:
	var c: float = (rise*rise-w*w)/(2.0*w)
	var a: float = atan2(rise,c)*absf(t)
	return Vector3((1.0 if t>=0.0 else -1.0)*((w+c+offset)*cos(a)-c),h+(w+c+offset)*sin(a),depth)

func _window(pos: Vector3, yaw: float, w: float, cast_rays: bool) -> void:
	var basis_w: Basis = Basis(Vector3.UP,yaw)
	var h: float = 3.454
	var rise: float = 1.755
	var low: float = .975
	var depth: float = .139
	for s: int in [-1,1]:
		for j: int in 9:
			var a: Vector3 = _lancet(w,h,rise,j/9.0,0,0)
			var b: Vector3 = _lancet(w,h,rise,(j+1)/9.0,0,0)
			a.x*=s
			b.x*=s
			var c: Vector3 = Vector3(b.x,low,0)
			var d: Vector3 = Vector3(a.x,low,0)
			var ua: Vector2 = Vector2(.5+.5*a.x/w,(a.y-low)/(h+rise-low))
			var ub: Vector2 = Vector2(.5+.5*b.x/w,(b.y-low)/(h+rise-low))
			glass.tri(pos+basis_w*a,pos+basis_w*b,pos+basis_w*c,Color.WHITE,ua,ub,Vector2(ub.x,0))
			glass.tri(pos+basis_w*c,pos+basis_w*d,pos+basis_w*a,Color.WHITE,Vector2(ub.x,0),Vector2(ua.x,0),ua)
		for off: float in [.0,.123,.335]:
			var radius: float = .071 if off==.0 else (.187 if off>.3 else .086)
			var offset: Vector3 = basis_w*Vector3(s*(w+off),0,depth)
			var col: Color = WROUGHT if off==.0 else (CHISEL if off<.22 else STONE)
			masonry.rod(pos+offset+Vector3.UP*low,pos+offset+Vector3.UP*h,radius,col,7)
			for k: int in 8:
				var a: Vector3 = _lancet(w,h,rise,k/8.0,off,depth)
				var b: Vector3 = _lancet(w,h,rise,(k+1)/8.0,off,depth)
				a.x*=s
				b.x*=s
				masonry.rod(pos+basis_w*a,pos+basis_w*b,radius*(1.12 if k%2 else 1.),col,6)
		# Triple lancet tracery.
		var origin: Vector3 = pos+basis_w*Vector3(s*w*.335,.0,.098)
		detail.rod(origin+Vector3.UP*low,origin+Vector3.UP*3.47,.049,WROUGHT,6)
		for t: int in [-1,1]:
			for k: int in 5:
				var a: Vector3 = _lancet(w*.332,3.41,.644,k/5.0,0,.097)
				var b: Vector3 = _lancet(w*.332,3.41,.644,(k+1)/5.0,0,.097)
				a.x = s*(w*.662+t*a.x)
				b.x = s*(w*.662+t*b.x)
				detail.rod(pos+basis_w*a,pos+basis_w*b,.052,WROUGHT,5)
				if t==1:
					a.x-=s*w*.662
					b.x-=s*w*.662
					detail.rod(pos+basis_w*a,pos+basis_w*b,.052,WROUGHT,5)
	for y: float in [1.936,2.967]:
		detail.rod(pos+basis_w*Vector3(-w,y,.064),pos+basis_w*Vector3(w,y,.064),.025,WROUGHT,4)
	for i: int in 16:
		var a: float = i*TAU/16
		var b: float = (i+1)*TAU/16
		var center: Vector3 = Vector3(0,4.417,.101)
		detail.rod(pos+basis_w*(center+Vector3(sin(a),cos(a),0)*.358),
			pos+basis_w*(center+Vector3(sin(b),cos(b),0)*.358),.061,WROUGHT,5)
		if i%4 == 0:
			detail.rod(pos+basis_w*center,pos+basis_w*(center+Vector3(sin(a),cos(a),0)*.327),.023,BRASS,4)
	masonry.tile(pos+Vector3.UP*.911,Vector3(w+.361,.125,.485),CHISEL,.036,.059,basis_w)
	_light(pos+basis_w*Vector3(0,2.985,.568),SKY,1.55,4.15)
	if cast_rays:
		var depth_len: float=4.697 if absf(yaw)>.1 else 3.441
		reflections.quad(pos+basis_w*Vector3(-w-.061,.041,1.065),
			pos+basis_w*Vector3(w+.061,.041,1.065),pos+basis_w*Vector3(w+.767,.041,depth_len),
			pos+basis_w*Vector3(-w+.411,.041,depth_len),Color.WHITE)
		for i: int in 3:
			var z: float = -.2+i*.46
			var end: Vector3 = Vector3(.758,.153,4.93+i*.638)
			shafts.quad(pos+basis_w*Vector3(-w,4.425,z),pos+basis_w*Vector3(w,4.425,z),
				pos+basis_w*(end+Vector3.RIGHT*1.47),pos+basis_w*(end-Vector3.RIGHT*1.47),Color.WHITE)
		_light(pos+basis_w*Vector3(.52,1.76,2.517),SKY,1.15,4.69)

func _parapet(at: Vector3, length: float, yaw: float) -> void:
	var axis: Basis = Basis(Vector3.UP,yaw)
	var count: int = ceili(length/1.254)
	var step: float = length/count
	for i: int in count:
		var p: Vector3 = at+axis*Vector3(-length*.5+(i+.5)*step,0,0)
		masonry.tile(p+Vector3.UP*.137,Vector3(step*.5-.006,.175,.21),STONE,.045,.038,axis)
		masonry.tile(p+Vector3.UP*.36,Vector3(step*.5-.003,.058,.268),CHISEL,.022,.051,axis)
		if i%3==0:
			masonry.rod(p,p+Vector3.UP*.633,.315,STONE,8)
			masonry.rod(p+Vector3.UP*.633,p+Vector3.UP*.711,.343,CHISEL,8,.277)

func _tree(at: Vector3, size: float) -> void:
	var trunk: Color = Color("47333b")
	var p: Vector3 = at
	for j: int in 5:
		var end: Vector3 = p+Vector3(rand.randf_range(-.21,.21),.739,rand.randf_range(-.21,.21))*size
		masonry.rod(p,end,(.259-.041*j)*size,trunk,7,(.21-.041*j)*size)
		p=end
		if j==0:
			continue
		for i: int in 3:
			var dir: Vector3 = Vector3.BACK.rotated(Vector3.UP,j*1.913+i*TAU/3.)
			var k: Vector3 = p+(dir*.876+Vector3.UP*.397)*size
			var v: Vector3 = k+(dir*.467+Vector3.UP*.659)*size
			masonry.rod(p,k,.089*size,trunk,5,.056*size)
			masonry.rod(k,v,.058*size,trunk,5,.021*size)
			masonry.rod(v,v+(Vector3.UP*.491+dir*.063)*size,.03*size,trunk,4,0)
			masonry.rod(k,k+(dir.rotated(Vector3.UP,.641)*.777+Vector3.UP*.495)*size,.044*size,trunk,4,0)

func _cloister() -> void:
	detail.medallion(Vector3.ZERO,3.163,Color("a99772"),8)
	var basin: Vector3 = Vector3.ZERO
	masonry.rod(basin,basin+Vector3.UP*.271,1.08,CHISEL,12,.961)
	masonry.rod(basin+Vector3.UP*.25,basin+Vector3.UP*.68,.791,STONE,12,1.077)
	masonry.rod(basin+Vector3.UP*.689,basin+Vector3.UP*.712,.924,Color("409da1"),12)
	masonry.rod(basin+Vector3.UP*.71,basin+Vector3.UP*.914,.274,BRASS,8,.421)
	_light(Vector3.UP*1.139,Color("57deeb"),2.69,4.13)
	solid(basin,.948)
	for s: int in [-1,1]:
		for j: int in [-1,1]:
			var at: Vector3 = Vector3(s*4.08,0,j*3.053)
			_pier(at)
			_brazier(at-Vector3.RIGHT*s*.986)
			var bed: Vector3 = Vector3(s*7.376,0,j*4.287)
			masonry.tile(bed,Vector3(1.055,.34,1.036),STONE,.046,.153)
			masonry.tile(bed+Vector3.UP*.32,Vector3(.935,.079,.938),Color("3e463a"))
			solid(bed,1.04)
			_tree(bed+Vector3.UP*.33,.852)
		_parapet(Vector3(-half.x,0,s*half.y*.5),half.y,PI*.5)
	for k: int in 4:
		var p: Vector3 = Vector3(-half.x-.696,0,-6+k*4.)
		_buttress(p)
		for side: int in [-1,1]:
			for j: int in 8:
				var a: Vector3 = _lancet(2.,3.72,2.556,j/8.,.091,0)
				var b: Vector3 = _lancet(2.,3.72,2.556,(j+1)/8.,.091,0)
				masonry.rod(p+Vector3(0,a.y,side*(2.-a.x)),p+Vector3(0,b.y,side*(2.-b.x)),.26,STONE,6)
	_wall(Vector3(-half.x-4.38,-3.229,0),half.y*2.611,PI*.5,6.46)


func _casket(at: Vector3, yaw: float) -> void:
	var m: Basis = Basis(Vector3.UP,yaw)
	var base: Color = Color("4c4a5b")
	for i: int in 3:
		var height: float = [.149,.492,.817][i]
		var w: float = [.66,.578,.673][i]
		masonry.tile(at+Vector3.UP*height,Vector3(w,.211 if i==1 else .126,1.226+w*.2),
			base if i!=2 else STONE,.052,.18,m)
	for z: float in [-.912,.912]:
		masonry.tile(at+m*Vector3(0,.932,z),Vector3(.626,.031,.058),BRASS,.013,.024,m)
	detail.line(at+m*Vector3(0,.948,-.739),at+m*Vector3(0,.948,.696),.116,CHISEL)
	detail.line(at+m*Vector3(-.321,.949,-.31),at+m*Vector3(.321,.949,-.31),.116,CHISEL)
	tombs.append(Vector4(at.x,at.y,at.z,yaw))
	for i: int in [-1,0,1]:
		var p: Vector3 = at+m*Vector3(0,0,i*.768)
		obstacles.append(Vector3(p.x,.603,p.z))

func _crypt() -> void:
	_wall(Vector3(-half.x,0,0),half.y*2+.182,PI*.5,5.811)
	for side: int in [-1,1]:
		for k: int in [-1,1]:
			var at: Vector3 = Vector3(side*3.82,0,k*2.686)
			_casket(at,side*k*.247)
			_brazier(Vector3(side*5.611,0,k*2.253))
			detail.medallion(Vector3(side*1.599,0,k*2.785),1.153,Color("7c6969"),8)
			danger_points.append(Vector3(side*1.599,0,k*2.785))
		for j: int in 3:
			var p: Vector3 = Vector3(side*(half.x-.713),0,(j-1)*4.425)
			_pier(p)
			_sconce(p+Vector3(-side*.712,1.98,0))
		danger_points.append(Vector3(side*4.18,0,0))
	for i: int in 6:
		var p: Vector3 = Vector3(-half.x+.145,0,(i-2.5)*2.308)
		masonry.tile(p+Vector3.UP*1.843,Vector3(.144,1.47,.747),SOOT,.024,.176)
		for k: int in 3:
			var y: float = .622+k*.868
			masonry.tile(p+Vector3(.227,y,0),Vector3(.37,.091,.81),CHISEL)
			for j: int in 3:
				_skull(p+Vector3(.362,y+.251,(j-1)*.381),.151,1.157)
		_light(p+Vector3(1.093,1.82,.0),Color("75bbf9"),1.832,3.41)
	detail.medallion(Vector3.ZERO,1.33,BRASS,8)

func _bell(at: Vector3, size: float) -> void:
	var tarnish: Color = Color("674231")
	var prev: Vector3 = at
	var width: float = 1.156
	for section: Vector2 in [Vector2(.099,1.174), Vector2(.231,.959), Vector2(.364,.906),Vector2(.453,.845),
			Vector2(1.245,.647),Vector2(1.343,.703),Vector2(1.588,.534),Vector2(1.703,.228)]:
		var p: Vector3 = at+Vector3.UP*section.x*size
		var rim: bool = section.x<.121 or is_equal_approx(section.x,1.343)
		masonry.rod(prev,p,width*size,BRASS if rim else tarnish,12,section.y*size)
		prev=p
		width=section.y
	masonry.rod(at+Vector3.DOWN*.405*size,prev,.089*size,WROUGHT)
	masonry.rod(at+Vector3.DOWN*.334*size,at+Vector3.DOWN*.529*size,.223*size,BRASS,8,.15*size)
	masonry.rod(prev,prev+Vector3.UP*1.341,.123,WROUGHT)
	for i: int in 8:
		var d: Vector3 = Vector3.BACK.rotated(Vector3.UP,i*TAU/8)
		masonry.rod(at+(d*.823+Vector3.UP*.544)*size,at+(d*.669+Vector3.UP*1.226)*size,.032,BRASS,4)

func _bridge() -> void:
	for s: int in [-1,1]:
		_parapet(Vector3(s*half.x,0,0),half.y*2,PI*.5)
		for k: int in [-1,0,1]:
			var p: Vector3 = Vector3(s*(half.x-.14),0,6.41*k)
			_pier(p)
			_brazier(p-Vector3.RIGHT*s*1.036+Vector3.BACK*.593)
			var tower: Vector3 = p+Vector3.RIGHT*4.756*s
			_buttress(tower-Vector3.UP*3.689)
			masonry.rod(tower+Vector3.UP*2.591,p+Vector3.UP*4.493,.134,WROUGHT,8)
			_bell(p+Vector3.RIGHT*3.137*s+Vector3.UP*(.86 if s==-1 else -.36),1.145)
	_wall(Vector3(-half.x-8.464,-6.02,0),half.y*3.3,PI*.5,11.365)
	for j: int in 5:
		_window(Vector3(-half.x-8.318,-2.117,(j-2)*5.951),PI*.5,1.381,false)

func _skull(pos: Vector3, size: float, yaw: float) -> void:
	var m: Basis = Basis(Vector3.UP,yaw)
	var bone: Color = Color("aca18b")
	masonry.rod(pos+Vector3.DOWN*size,pos+Vector3.UP*size*.206,size*.641,bone,6,size)
	masonry.rod(pos+Vector3.UP*size*.193,pos+Vector3.UP*size*.941,size,bone,6,size*.543)
	for s: int in [-1,1]:
		var p: Vector3 = pos+m*Vector3(.392*s,.1,.827)*size
		masonry.rod(p,p+m*Vector3.BACK*.084,size*.314,SOOT,5,size*.244)

func _ossuary() -> void:
	_wall(Vector3(-half.x,0,0),half.y*2+.23,PI*.5,6.274)
	for j: int in 5:
		var angle: float = TAU*j/5+.64
		var p: Vector3 = Vector3.BACK.rotated(Vector3.UP,angle)*4.201
		danger_points.append(p)
		detail.medallion(p,1.559,Color("865033"),5)
		masonry.rod(p,p+Vector3.UP*.012,1.28,WROUGHT,12)
		for k: int in range(-3,4):
			masonry.tile(p+Vector3(.298*k,.014,0),Vector3(.036,.014,sqrt(1.4-k*k*.096)),BRASS,.012,.015)
	danger_points.append(Vector3.ZERO)
	detail.medallion(Vector3.ZERO,1.533,BRASS,5)
	for s: int in [-1,1]:
		for j: int in 3:
			var at: Vector3 = Vector3(s*6.305,0,(j-1)*4.33)
			_brazier(at)
			_light(at+Vector3(s*.89,.741,1.225),Color("ff491c"),2.493,3.18)
		for k: int in 8:
			var p: Vector3 = Vector3(s*8.256,0,(k-3.5)*1.946)
			masonry.tile(p+Vector3.UP*.386,Vector3(.434,.417,.949),SOOT,.047,.046)
			for i: int in 9:
				var t: Vector3 = p+Vector3(-s*rand.randf_range(0,.3),.914+(i/3)*.338,(i%3-1)*.551)
				_skull(t,rand.randf_range(.168,.235),rand.randf_range(-.4,.45)-s*.999)
			masonry.rod(p+Vector3.BACK*.874,p+Vector3.BACK*.874+Vector3.UP*2.848,.117,BRASS,5,.035)
	for k: int in 3:
		_pier(Vector3(-6.972,0,(k-1)*4.279+.649))


func _altar() -> void:
	_wall(Vector3(0,0,-half.y),half.x*2+.56,0.,9.34)
	for j: int in range(-2,3):
		var p: Vector3 = Vector3(j*3.731,0,-half.y+.233)
		_window(p,0,1.246,true)
		_buttress(p+Vector3(1.795,0,.071))
	for i: int in 4:
		masonry.tile(Vector3(0,.131+i*.196,-half.y+.37),Vector3(4.137-.31*i,.124,1.493-.16*i),STONE,.048,.091)
	solid(Vector3(0,0,-half.y),1.649)
	var top: Vector3 = Vector3(0,1.463,-half.y+1.154)
	masonry.tile(top-Vector3.UP*.165,Vector3(2.279,.468,.681),SOOT,.043,.172)
	masonry.tile(top+Vector3.UP*.336,Vector3(2.423,.078,.757),CHISEL,.028,.117)
	for i: int in range(-8,9):
		var p: Vector3 = top+Vector3(i*.253,.409,.437)
		var h: float=rand.randf_range(.264,.623)
		masonry.rod(p,p+Vector3.UP*h,.061,Color("eacf97"))
		detail.rod(p+Vector3.UP*h,p+Vector3.UP*(h+.166),.054,Color("ffac1e"),5,0.)
	_light(top+Vector3(0,1.089,.641),TORCH,5.71,4.931)
	detail.medallion(Vector3.ZERO,4.119,BRASS,12)
	detail.medallion(Vector3.ZERO,3.021,Color("873a36"),8)

func _altar_aisles() -> void:
	_wall(Vector3(-half.x,0,0),half.y*2+.182,PI*.5)
	for j: int in range(-1,2):
		_window(Vector3(-half.x+.224,0,j*5.728),PI*.5,1.341,true)
		for side: int in [-1,1]:
			_pier(Vector3(side*5.786,0,j*5.256))
			_brazier(Vector3(side*7.114,0,j*5.256+.227))
