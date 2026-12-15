class_name CathedralTheme
extends Theme

static func create() -> CathedralTheme:
	var t: CathedralTheme=CathedralTheme.new()
	t.default_font=preload("res://assets/fonts/Alegreya.ttf")
	t.default_font_size=20
	t.set_font("font","Button",preload("res://assets/fonts/Cinzel.ttf"))
	t.set_color("font_color","Label",Color("f3e5c7"))
	t.set_color("font_color","Button",Color("ecdabb"))
	t.set_color("font_hover_color","Button",Color("ffe3a6"))
	t.set_color("font_pressed_color","Button",Color("fff0d3"))
	for state: String in ["normal","hover","pressed","focus","disabled"]:
		var style: StyleBoxFlat=StyleBoxFlat.new()
		style.bg_color=Color("351826") if state in ["hover","pressed"] else Color("100f18")
		style.set_border_width_all(1)
		style.border_color=Color("b88e56")
		style.set_corner_radius_all(3)
		style.content_margin_left=19
		style.content_margin_right=19
		t.set_stylebox(state,"Button",style)
		if state=="normal":
			t.set_stylebox("panel","Panel",style)
	t.set_color("title","Ash",Color("f2e1c0"))
	t.set_color("filigree","Ash",Color("c69b62"))
	t.set_color("health","Ash",Color("b1213a"))
	t.set_color("panel","Ash",Color("100e17f4"))
	t.set_font("heading","Ash",preload("res://assets/fonts/Cinzel.ttf"))
	return t
