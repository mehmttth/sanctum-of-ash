class_name Stonework
extends RefCounted
## A room uses a few indexed batches instead of a draw call per brick.

var surface: SurfaceTool = SurfaceTool.new()
var faces: int = 0
var baked: Array=[]

func _init() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func _vert(point: Vector3, n: Vector3, color: Color, uv: Vector2) -> void:
	surface.set_color(color)
	surface.set_normal(n)
	surface.set_uv(uv)
	surface.add_vertex(point)

func tri(a: Vector3, b: Vector3, c: Vector3, color: Color, uv_a: Vector2 = Vector2.ZERO, uv_b: Vector2 = Vector2.RIGHT, uv_c: Vector2 = Vector2.ONE) -> void:
	var n: Vector3 = (b-a).cross(c-a)
	if n.length_squared() < 0.00000000001:
		return
	n = n.normalized()
	var col: Color = color.srgb_to_linear()
	_vert(a, n, col, uv_a)
	_vert(c, n, col, uv_c)
	_vert(b, n, col, uv_b)
	faces += 1

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	tri(a,b,c,color)
	tri(a,c,d,color,Vector2.ZERO,Vector2.ONE,Vector2.DOWN)

func bridge(lo: PackedVector3Array, hi: PackedVector3Array, col: Color) -> void:
	for i: int in lo.size():
		var j: int = (i+1)%lo.size()
		quad(lo[i], lo[j], hi[j], hi[i], col)

func cap(pts: PackedVector3Array, col: Color) -> void:
	for i: int in range(1,pts.size()-1):
		tri(pts[0],pts[i],pts[i+1],col)

func tile(center: Vector3, half: Vector3, col: Color, bevel: float = 0.025, cut: float = 0.04, axis: Basis = Basis.IDENTITY) -> void:
	var h: Vector3 = half
	var clipping: float = minf(cut,minf(h.x,h.z)*0.75)
	var lip: float = minf(bevel,minf(h.y,minf(h.x,h.z))*0.8)
	var prev: PackedVector3Array
	for layer: int in 3:
		var w: float = h.x - (lip if layer == 2 else 0.0)
		var z: float = h.z - (lip if layer == 2 else 0.0)
		var v: float = [-h.y, h.y-lip, h.y][layer]
		var k: float = clipping
		var line: PackedVector3Array = PackedVector3Array([
			Vector3(-w+k,v,z),Vector3(w-k,v,z),Vector3(w,v,z-k),Vector3(w,v,-z+k),
			Vector3(w-k,v,-z),Vector3(-w+k,v,-z),Vector3(-w,v,-z+k),Vector3(-w,v,z-k)])
		for i: int in 8:
			line[i] = center+axis*line[i]
		if layer > 0:
			bridge(prev,line,col.lightened(0.063) if layer==2 else col.darkened(0.12))
		else:
			line.reverse()
			cap(line,col)
			line.reverse()
		prev=line
	cap(prev,col)

func rod(a: Vector3, b: Vector3, radius: float, col: Color, sides: int = 6, end: float = -1.0) -> void:
	if a.is_equal_approx(b):
		return
	var dir: Vector3 = (b-a).normalized()
	var u: Vector3 = dir.cross(Vector3.FORWARD if absf(dir.y)>0.9 else Vector3.UP).normalized()
	var v: Vector3 = u.cross(dir)
	var ring_a: PackedVector3Array
	var ring_b: PackedVector3Array
	for i: int in sides:
		var t: float = float(i)*TAU/sides
		var normal: Vector3 = u*sin(t)+v*cos(t)
		ring_a.push_back(a+normal*radius)
		ring_b.push_back(b+normal*(radius if end < 0 else end))
	bridge(ring_a,ring_b,col)
	cap(ring_b,col)
	ring_a.reverse()
	cap(ring_a,col)

func line(a: Vector3, b: Vector3, width: float, color: Color, normal: Vector3 = Vector3.UP) -> void:
	var side: Vector3 = normal.cross(b-a).normalized()*width*0.5
	quad(a-side,b-side,b+side,a+side,color)

func medallion(at: Vector3, rad: float, tint: Color, points: int) -> void:
	var center: Vector3 = at+Vector3.UP*.037
	for k: int in range(points*4):
		var a: Vector3 = Vector3.BACK.rotated(Vector3.UP,k*TAU/(points*4))*rad
		var b: Vector3 = a.rotated(Vector3.UP,TAU/(points*4))
		line(center+a,center+b,.066,tint)
		line(center+a*.911,center+b*.911,.024,tint)
		if k%4==0:
			line(center+a*.843,center+a.rotated(Vector3.UP,TAU*3/points)*.843,.041,tint)

func bake() -> void:
	if faces==0 or not baked.is_empty():
		return
	surface.index()
	baked=surface.commit_to_arrays()
	surface=null

func mesh() -> ArrayMesh:
	bake()
	var result: ArrayMesh=ArrayMesh.new()
	if not baked.is_empty():
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,baked)
	return result

func spawn(parent: Node3D, mat: Material, title: String, shadows: bool = true) -> MeshInstance3D:
	var result: MeshInstance3D = MeshInstance3D.new()
	result.name = title
	if faces > 0:
		var geometry: ArrayMesh = mesh()
		# Keep generated geometry alive until after MeshInstance3D releases its RID on 4.3.
		result.set_meta(&"geometry",geometry)
		result.mesh = geometry
	result.material_override = mat
	if not shadows:
		result.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(result)
	return result
