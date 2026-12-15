class_name Illumination
extends Control

const HEAD: Font = preload("res://assets/fonts/Cinzel.ttf")
const BOOK: Font = preload("res://assets/fonts/Alegreya.ttf")
const INK: Color = Color("0c0b13")
const BLACK: Color = Color("11101a")
const BORDER: Color = Color("95704a")
const GOLD: Color = Color("ecc485")
const BONE: Color = Color("f3e5c7")
const RUBY: Color = Color("bb2b43")
const DUST: Color = Color("bfad9d")
const PALE: Color = Color("fff0d3")
const SHADE: Color = Color("08070cec")
const PURPLE: Color = Color("241d2b")

func text_at(font: Font, s: String, pos: Vector2, pixels: int, tint: Color = BONE, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, width: float = -1.) -> void:
	var base: Vector2 = pos
	var box: float = width if width>0 else font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x+2.
	if align==HORIZONTAL_ALIGNMENT_CENTER:
		base.x -= box*.5
	elif align==HORIZONTAL_ALIGNMENT_RIGHT:
		base.x -= box
	draw_string(font,base.round(),s,align,box,pixels,tint)

func polyline(pts: PackedVector2Array, col: Color, weight: float = 1.0) -> void:
	draw_polyline(pts,col,weight,true)

func diamond(c: Vector2, w: float, h: float, col: Color, filled: bool = true, weight: float = 1.) -> void:
	if minf(w,h)<.081:
		return
	var shape: PackedVector2Array = PackedVector2Array([c+Vector2(0,-h),c+Vector2(w,0),c+Vector2(0,h),c-Vector2(w,0)])
	if filled:
		draw_colored_polygon(shape,col)
	else:
		shape.push_back(shape[0])
		polyline(shape,col,weight)

func facet_rect(box: Rect2, bevel: float, fill: Color, line: Color, edge: float = 1.) -> void:
	var p: Vector2 = box.position
	var s: Vector2 = box.size
	var pts: PackedVector2Array = PackedVector2Array([p+Vector2(bevel,0),p+Vector2(s.x-bevel,0),
		p+Vector2(s.x,bevel),box.end-Vector2(0,bevel),box.end-Vector2(bevel,0),
		p+Vector2(bevel,s.y),p+Vector2(0,s.y-bevel),p+Vector2(0,bevel)])
	draw_colored_polygon(pts,fill)
	if edge>0:
		pts.push_back(pts[0])
		polyline(pts,line,edge)

func ornament(c: Vector2, width: float, col: Color = BORDER) -> void:
	diamond(c,4.,7.,col)
	for s: int in [-1,1]:
		var a: Vector2 = c+Vector2(10*s,0)
		var b: Vector2 = c+Vector2(width*.5*s,0)
		draw_line(a,b,col,1,true)
		diamond(a,2.6,3.3,col)
		diamond(b,2.1,2.1,col)

func glyph(patron: int, c: Vector2, r: float, tint: Color) -> void:
	draw_arc(c,r*.932,0,TAU,52,Color(tint,.38),1.25,true)
	for j: int in 8:
		var axis: Vector2 = Vector2.UP.rotated(j*PI*.25)
		var t: float = 1.162 if j%2==0 else 1.
		draw_line(c+axis*r*.84,c+axis*r*t,Color(tint,.64),1.35,true)
	match patron:
		0:
			var pts: PackedVector2Array = PackedVector2Array()
			for v: Vector2 in [Vector2(.14,-.814),Vector2(-.369,-.214),Vector2(-.328,-.441),Vector2(-.576,.161),Vector2(-.419,.527),Vector2(0,.759),Vector2(.459,.458),Vector2(.547,-.018),Vector2(.358,-.324),Vector2(.29,-.042)]:
				pts.append(c+v*r)
			draw_colored_polygon(pts,tint)
			diamond(c+Vector2(0,r*.33),r*.244,r*.423,BLACK)
			diamond(c+Vector2(0,r*.459),r*.112,r*.217,tint)
		1:
			for j: int in 6:
				var d: Vector2 = Vector2.UP.rotated(j*TAU/6)
				draw_line(c+d*r*.241,c+d*r*.789,tint,maxf(1.5,r*.065),true)
				for s: int in [-1,1]:
					draw_line(c+d*r*.371,c+(d*.601+d.orthogonal()*.174*s)*r,tint,maxf(1.24,r*.042),true)
			diamond(c,r*.223,r*.317,tint,false,2)
		2:
			diamond(c,r*.478,r*.8,tint,false,2)
			draw_line(c+Vector2(0,-r*.8),c+Vector2(0,r*.59),tint,2.5,true)
			for s: int in [-1,1]:
				polyline([c+Vector2(s*r*.606,-r*.333),c+Vector2(s*r*.572,r*.087),c+Vector2(0,r*.539)],tint,2)
			diamond(c,r*.163,r*.262,tint)
