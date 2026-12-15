class_name ActionHUD
extends Illumination

func draw_vitals(hero: Knight, safe: bool) -> void:
	var metal: Color = theme.get_color("filigree","Ash")
	var fill: Color = theme.get_color("health","Ash")
	var panel: Color = theme.get_color("panel","Ash")
	var origin: Vector2=Vector2(62,56)
	facet_rect(Rect2(54,57,229,39),8,panel,Color(metal,.763))
	facet_rect(Rect2(42,30,278,39),9,panel,metal,1.33)
	var t: float=float(hero.health)/hero.maximum
	var bar: Color=fill.lerp(Color("f0412a"),.37) if t<.312 else fill
	var w: float=234.*t
	draw_rect(Rect2(78,36,234.,26),Color("281321"))
	if w>.01:
		draw_rect(Rect2(78,36,w,26),bar)
		draw_rect(Rect2(78,36,w,9),Color("e77f7540"))
		draw_rect(Rect2(78,36,w,2),Color("ffa079b3"))
		draw_rect(Rect2(78,58,w,4),Color("7710228a"))
		draw_line(Vector2(78+w,36),Vector2(78+w,62),BONE,1.)
	for i: int in 4:
		var x: float=78.+(i+1)*234./5.
		draw_line(Vector2(x,37),Vector2(x-2.,42),Color("420f20bf"),2.)
		draw_line(Vector2(x,61),Vector2(x+2.,56),Color("420f20bf"),2.)
	var hp: String="%d   /   %d" % [hero.health,hero.maximum]
	text_at(HEAD,hp,Vector2(192,56),17,PALE)
	diamond(Vector2(319,49),5,9,metal)
	diamond(origin,41,44,INK)
	diamond(origin,38,41,metal,false,1.4)
	diamond(origin,34,37,BORDER,false)
	draw_circle(origin,26,Color("421624"))
	draw_arc(origin,26.5,0,TAU,44,BORDER,1.5,true)
	var ruby: PackedVector2Array=PackedVector2Array([origin+Vector2(0,-21),origin+Vector2(14,2),origin+Vector2(11,12),origin+Vector2(0,19),origin+Vector2(-11,12),origin+Vector2(-14,2)])
	draw_colored_polygon(ruby,Color("b62138"))
	draw_colored_polygon([ruby[0],ruby[1],ruby[2],origin+Vector2(-2,7)],Color("f75247"))
	draw_colored_polygon([ruby[0],origin+Vector2(-2,7),ruby[5]],Color("de3749"))
	draw_colored_polygon([ruby[5],origin+Vector2(-2,7),ruby[3],ruby[4]],Color("731426"))
	diamond(origin+Vector2(5,0),2.2,5.,Color("ffe1a4"))
	diamond(Vector2(103,82),5,7,Color("d6b1fc"))
	var balance: String=str(SaveManager.ash)
	if SaveManager.ash>=1000000:
		balance="%.1fm" % (SaveManager.ash/1000000.)
	elif SaveManager.ash>=10000:
		balance="%.1fk" % (SaveManager.ash/1000.)
	text_at(BOOK,balance,Vector2(112,88),17 if balance.length()<=5 else 14,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	draw_line(Vector2(156,74),Vector2(156,89),BORDER,1.)
	var loc: String="Sanctuary" if safe else ("High Altar" if RunManager.chamber==7 else "Chamber %d" % RunManager.chamber)
	text_at(HEAD,loc,Vector2(218,87),15,BONE)
	if RunManager.defiance:
		diamond(Vector2(301,81),12,16,INK)
		diamond(Vector2(301,81),10,14,metal,false)
		diamond(Vector2(301,81),4,7,GOLD)

func _blade_mark(c: Vector2, angle: float, dagger: bool = false) -> void:
	var axis: Vector2=Vector2.UP.rotated(angle)
	var side: Vector2=axis.orthogonal()
	var points: PackedVector2Array=PackedVector2Array()
	var factor: float=.71 if dagger else 1.
	for xy: Vector2 in [Vector2(-3,-8),Vector2(-4,9),Vector2(0,21),Vector2(4,9),Vector2(3,-8)]:
		points.append(c+(side*xy.x+axis*xy.y)*factor)
	if dagger:
		points[2]+=side*5.3
	draw_colored_polygon(points,Color("c5c7cc"))
	draw_colored_polygon([points[0],points[1],points[2],c-axis*7*factor],PALE)
	draw_line(c-axis*19*factor,c-axis*8*factor,Color("a47658"),3,true)
	draw_line(c+(side*9-axis*8)*factor,c-(side*9+axis*8)*factor,GOLD,2.5,true)
	diamond(c-axis*19*factor,2.5,2.6,GOLD)

func _weapon_mark(c: Vector2, id: int) -> void:
	match id:
		0: _blade_mark(c,.583)
		1:
			_blade_mark(c-Vector2.RIGHT*5.,-.418,true)
			_blade_mark(c+Vector2.RIGHT*5.,.418,true)
		2:
			draw_line(c+Vector2(-11,18),c+Vector2(8,-15),GOLD,3,true)
			draw_colored_polygon([c+Vector2(13,-10),c+Vector2(4,-18),c+Vector2(-13,-16),c+Vector2(-19,-3),c+Vector2(-10,-10),c+Vector2(2,-12)],BONE)
			draw_line(c+Vector2(10,-12),c+Vector2(10,1),BORDER,1.2,true)
			diamond(c+Vector2(10,3),3,4,Color("ff9933"))

func _pips(c: Vector2, count: int, max_count: int, percent: float, color: Color) -> void:
	for i: int in max_count:
		var p: Vector2=c+Vector2(i*23.,0)
		diamond(p,10,12,BLACK)
		diamond(p,9,11,color if i<count else BORDER,false,1.21)
		if i<count:
			diamond(p,6,8,color)
			diamond(p-Vector2.UP*1.,2.,3.,Color("fff5d4"))
		elif i==count and percent>.027:
			diamond(p,6*percent,8*percent,color)

func draw_kit(hero: Knight) -> void:
	var base: Vector2=Vector2(65,size.y-64.)
	facet_rect(Rect2(base+Vector2(-3,-29),Vector2(293,58)),10,SHADE,BORDER,1.25)
	diamond(base,43,44,INK)
	diamond(base,40,41,GOLD,false,1.45)
	diamond(base,36,37,BORDER,false,1.)
	_weapon_mark(base,RunManager.weapon)
	var label_a: String="A" if GameManager.using_pad else "Space"
	var label_b: String="Y" if GameManager.using_pad else "Q"
	text_at(HEAD,"Dash",base+Vector2(52,-3),15,BONE,HORIZONTAL_ALIGNMENT_LEFT)
	text_at(BOOK,label_a,base+Vector2(53,17),14,DUST,HORIZONTAL_ALIGNMENT_LEFT)
	_pips(base+Vector2(116,0),hero.dash_charges,hero.max_dashes,1.-hero.dash_cd/Knight.DASH_RELOAD,GOLD)
	draw_line(base+Vector2(161,-16),base+Vector2(161,16),BORDER,1.)
	text_at(HEAD,"Cast",base+Vector2(179,-3),15,BONE,HORIZONTAL_ALIGNMENT_LEFT)
	text_at(BOOK,label_b,base+Vector2(179,17),14,DUST,HORIZONTAL_ALIGNMENT_LEFT)
	_pips(base+Vector2(238,0),hero.cast_charges,2,1.-hero.cast_cd/hero.cast_reload,Color("96dafa"))
	var book: VowBook=RunManager.book
	if not book.owned.is_empty():
		var p: Vector2=base+Vector2(-13,-77)
		for v: Vow in book.owned:
			var tint: Color=Vow.TINTS[v.patron]
			facet_rect(Rect2(p-Vector2(20,21),Vector2(40,42)),7,SHADE,Vow.TRIMS[v.rarity])
			glyph(v.patron,p,14,tint)
			p.x+=46
		if not GameManager.using_pad:
			facet_rect(Rect2(p-Vector2(20,13),Vector2(47,26)),4,SHADE,BORDER)
			text_at(BOOK,"Tab",p+Vector2(3,5),15,DUST)

func draw_notice(message: String, life: float, boss: bool) -> void:
	if life<=0. or message.is_empty():
		return
	var center: Vector2=Vector2(size.x*.5,117. if boss else 51.)
	var w: float=HEAD.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+58.
	var alpha: float=smoothstep(.0,.382,life)
	facet_rect(Rect2(center-Vector2(w*.5,19),Vector2(w,38)),7,Color(INK,alpha*.886),Color(BORDER,alpha*.837))
	text_at(HEAD,message,center+Vector2(0,6),18,Color(PALE,alpha))
	for s: int in [-1,1]:
		diamond(center+Vector2(s*(w*.5-13),0),3.,5.,Color(GOLD,alpha))
