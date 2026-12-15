class_name Interface
extends ActionHUD

var stage: Sanctum
var notice: String = ""
var remaining: float = 0
var selected: int = 0
var clock: float = 0.
var return_page: GameManager.Mode=GameManager.Mode.TITLE
var drag_index: int=-1
var title_font: FontVariation
var title_fade: GradientTexture2D
const OPTIONS: Array[String] = ["master","sfx","ambience","shake","retro"]
const LABELS: Array[String] = ["Master volume","Sound effects","Ambience","Screen shake","Retro dither & vignette"]

func bind(scene: Sanctum) -> void:
	stage = scene
	theme=CathedralTheme.create()
	title_font=FontVariation.new()
	title_font.base_font=HEAD
	title_font.variation_opentype={0x77676874:632.}
	title_font.spacing_glyph=2
	title_fade=GradientTexture2D.new()
	title_fade.gradient=Gradient.new()
	title_fade.gradient.offsets=PackedFloat32Array([.0,.301,.537,1.])
	title_fade.gradient.colors=PackedColorArray([Color("070611fa"),Color("0a0913ea"),Color("0b0a1364"),Color("0b091000")])
	title_fade.width=512
	title_fade.height=4
	title_fade.fill_to=Vector2.RIGHT
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	EventBus.notice.connect(show_notice)
	EventBus.mode_changed.connect(_mode_changed)

func _mode_changed(_mode: int) -> void:
	drag_index=-1
	selected=0
	queue_redraw()

func show_notice(s: String) -> void:
	notice=s
	remaining=1.66

func _process(dt: float) -> void:
	remaining = maxf(0,remaining-dt)
	clock+=dt
	queue_redraw()

func _input(event: InputEvent) -> void:
	if GameManager.mode!=GameManager.Mode.VOW:
		if not GameManager.playing():
			_menu_input(event)
		return
	var option: int = -1
	if event is InputEventMouse:
		for i: int in 3:
			if card_rect(i).has_point(event.position):
				if selected!=i:
					EventBus.sound.emit(&"hover")
				selected=i
				if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
					option=i
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1,KEY_2,KEY_3: option=event.keycode-KEY_1
			KEY_LEFT,KEY_A: selected=posmod(selected-1,3)
			KEY_RIGHT,KEY_D: selected=posmod(selected+1,3)
			KEY_E,KEY_ENTER,KEY_SPACE: option=selected
	elif event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"interact"):
		option=selected
	elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"ui_right"):
		selected=posmod(selected+(-1 if event.is_action_pressed(&"ui_left") else 1),3)
	if option>=0:
		GameManager.block_primary=true
		stage.flow.choose_card(option)
	if not event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()

func _draw() -> void:
	if not stage or not is_instance_valid(stage.field):
		return
	if GameManager.mode==GameManager.Mode.VOW:
		_vows()
	elif GameManager.playing():
		_hud()
		if stage.hub:
			_sanctuary()
		if stage.flow and is_instance_valid(stage.flow.boss):
			_boss(stage.flow.boss)
	else:
		_menu()

func _hud() -> void:
	var hero: Knight = stage.field.hero
	draw_vitals(hero,stage.hub!=null)
	draw_kit(hero)
	for e: Foe in stage.field.foes:
		if not is_instance_valid(e) or e.dead or e.health>=e.maximum or e is Malakor:
			continue
		var xy: Vector2 = stage.lens.unproject_position(e.position+Vector3.UP*2.56)
		draw_rect(Rect2(xy-Vector2(29,3),Vector2(58,6)),INK)
		draw_rect(Rect2(xy-Vector2(28,2),Vector2(56.*e.health/e.maximum,4)),RUBY)
	if stage.flow:
		if RunManager.cleared and not stage.flow.chosen:
			for gate: CathedralGate in stage.room.gates:
				var pos: Vector2 = stage.lens.unproject_position(gate.position+Vector3(0,.368,.84))
				var label: String = RunManager.REWARD_NAMES[gate.reward]
				var w: float = BOOK.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+33.
				if pos.y>90.0 and pos.x<size.x-w*.5 and pos.x>w*.5 and gate!=stage.flow.nearest_gate():
					facet_rect(Rect2(pos-Vector2(w*.5,16),Vector2(w,31)),7,SHADE,BORDER)
					text_at(BOOK,label,pos+Vector2(0,6),18,BONE)
		var message: String = stage.flow.prompt()
		if message!="":
			facet_rect(Rect2(size.x*.5-233,size.y-89,466,53),9,SHADE,BORDER)
			text_at(HEAD,message,Vector2(size.x*.5,size.y-55),19,GOLD)
	draw_notice(notice,remaining,RunManager.chamber==7)

func card_rect(i: int) -> Rect2:
	return Rect2(size*.5+Vector2(-503+342*i,-201),Vector2(322,462))

func card_type_size(copy: String) -> int:
	for pixels: int in [19,18,17]:
		if BOOK.get_multiline_string_size(copy,HORIZONTAL_ALIGNMENT_CENTER,272,pixels).y<=3.*BOOK.get_multiline_string_size("Ag",HORIZONTAL_ALIGNMENT_CENTER,272,pixels).y:
			return pixels
	return 16

func _vows() -> void:
	var center: Vector2 = size*.5
	draw_rect(Rect2(Vector2.ZERO,size),Color("090712db"))
	text_at(HEAD,"Saints’ Vows",center+Vector2(0,-263),47,PALE)
	ornament(center+Vector2(0,-235),497)
	for i: int in RunManager.draft.size():
		var vow: Vow = RunManager.draft[i]
		var box: Rect2 = card_rect(i)
		var p: Vector2 = box.position+Vector2(box.size.x*.5,0)
		var tint: Color = Vow.TINTS[vow.patron]
		var border: Color = Vow.TRIMS[vow.rarity]
		var active: bool = selected==i
		facet_rect(box,19,BLACK,border if active else Color(border,.67),2.4 if active else 1.15)
		facet_rect(box.grow(-7),17,BLACK.lerp(tint,.102 if active else .043),Color(border,.474))
		_window_art(p+Vector2(0,20),tint)
		glyph(vow.patron,p+Vector2(0,112),47,tint)
		if not GameManager.using_pad and i==selected:
			diamond(p+Vector2(0,-4),8,11,border)
		text_at(HEAD,Vow.PATRONS[vow.patron],p+Vector2(0,207),19,tint)
		text_at(HEAD,vow.title,p+Vector2(0,248),23,BONE)
		ornament(p+Vector2(0,269),182,border)
		draw_multiline_string(BOOK,p+Vector2(-136,297),vow.text(),HORIZONTAL_ALIGNMENT_CENTER,272,card_type_size(vow.text()),-1,Color("e4dacc"),TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND)
		text_at(HEAD,Vow.TIERS[vow.rarity].to_upper(),p+Vector2(0,391),16,border)
		diamond(p+Vector2(0,425),19,19,border if active else BLACK)
		diamond(p+Vector2(0,425),19,19,border,false)
		text_at(HEAD,str(i+1),p+Vector2(0,431),19,INK if active else border)
	var hint: String="Choose one vow     •     D-pad   /   A" if GameManager.using_pad else "Choose one vow     •     1   2   3     /     Click a card"
	text_at(BOOK,hint,center+Vector2(0,313),19,DUST)

func _window_art(top: Vector2, tint: Color) -> void:
	var axis: Vector2 = top+Vector2(0,96)
	for side: int in [-1,1]:
		var last: Vector2 = top
		for j: int in 15:
			var t: float = float(j+1)/15.
			var v: Vector2 = top+Vector2(side*90.*sin(t*1.57),t*90.)
			draw_colored_polygon([last,v,axis],Color(tint,.033+(j%4)*.021))
			draw_line(last,v,Color(tint,.609),1.285,true)
			draw_line(v,axis,Color(tint,.133),1,true)
			last=v
		draw_line(last,last+Vector2.DOWN*74.,Color(tint,.6),1.4,true)
		for j: int in 4:
			var x: float = (90.-j*9.)*side
			polyline([top+Vector2(x,94),top+Vector2(x,164),top+Vector2(0,149)],Color(tint,.21),1.)
		diamond(top+Vector2(90*side,88),5,9,tint)

func _sanctuary() -> void:
	var hub: Sanctuary = stage.hub
	var names: Dictionary = {&"Mirror":"Reliquary Mirror",&"Rack":"Weapon Rack",&"Effigy":"Training Effigy",&"Gate":"Begin Run"}
	var near: StringName=hub.nearest()
	var reserved: Array[Rect2]=[Rect2(0,0,341,110),Rect2(0,size.y-126.,374,126)]
	if remaining>0:
		reserved.append(Rect2(size.x*.5-238,16,476,66))
	var hero_screen: Vector2=stage.lens.unproject_position(stage.field.hero.position+Vector3.UP)
	reserved.append(Rect2(hero_screen-Vector2(58,83),Vector2(116,169)))
	var ordering: Array[StringName]=[]
	if near!=&"":
		ordering.append(near)
	for other: StringName in names:
		if other!=near:
			ordering.append(other)
	for id: StringName in ordering:
		var high: float = {&"Mirror":3.311,&"Rack":2.614,&"Effigy":2.581,&"Gate":1.281}[id]
		var pos: Vector2 = stage.lens.unproject_position(hub.targets[id]+Vector3.UP*high)
		var active: bool = near==id
		var label: String = str(names[id])
		if id==&"Effigy" and hub.training.total>0:
			label="%d damage" % hub.training.total
		elif active:
			label=("B   " if GameManager.using_pad else "E   ")+label
		var w: float=HEAD.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+32.
		if not active and (pos.y>size.y-34. or pos.y<22. or pos.x<2. or pos.x>size.x-2.):
			continue
		pos.x=clampf(pos.x,w*.5+10.,size.x-w*.5-10.)
		pos.y=clampf(pos.y,29,size.y-37)
		var area: Rect2=Rect2(pos-Vector2(w*.5,17),Vector2(w,38))
		var occupied: bool=false
		for rect: Rect2 in reserved:
			if rect.intersects(area):
				occupied=true
		if occupied:
			if not active:
				continue
			pos=Vector2(size.x*.5,size.y-63)
			area.position=pos-Vector2(w*.5,17)
		reserved.append(area.grow(6))
		var border: Color=GOLD if active else BORDER
		facet_rect(Rect2(pos-Vector2(w*.5,17),Vector2(w,33)),7,Color("0d0b13ed"),border,1.7 if active else 1.)
		text_at(HEAD,label,pos+Vector2(0,6),16,GOLD if active else BONE)
		diamond(pos+Vector2(0,18),4,5,border)

func _boss(boss: Malakor) -> void:
	var c: Vector2=Vector2(size.x*.5,39)
	var w: float=531.
	facet_rect(Rect2(c-Vector2(w*.5,22),Vector2(w,69)),13,SHADE,BORDER)
	text_at(HEAD,"Archdeacon Malakor   •   The Ashen Choir",c+Vector2(0,5),18,GOLD)
	var start: Vector2=c+Vector2(-w*.5+19,17)
	draw_rect(Rect2(start,Vector2(w-38,13)),PURPLE)
	draw_rect(Rect2(start,Vector2((w-38)*boss.health/boss.maximum,13)),RUBY if boss.phase==1 else Color("ea4630"))
	diamond(c+Vector2(0,23.5),4,9,GOLD)
	if boss.exposed:
		text_at(HEAD,"Exposed",c+Vector2(0,68),16,PALE)

func count_rows() -> int:
	match GameManager.mode:
		GameManager.Mode.TITLE: return 4
		GameManager.Mode.SETTINGS: return 6
		GameManager.Mode.CONTROLS,GameManager.Mode.LEDGER: return 1
		GameManager.Mode.PAUSE: return 5
		GameManager.Mode.MIRROR: return 6
		GameManager.Mode.RACK: return 4
		GameManager.Mode.SUMMARY: return 1
	return 0

func menu_rect(i: int) -> Rect2:
	var c: Vector2=size*.5
	match GameManager.mode:
		GameManager.Mode.TITLE:
			return Rect2(Vector2(title_center()-162,c.y+14+i*59),Vector2(324,51))
		GameManager.Mode.PAUSE:
			return Rect2(c+Vector2(-176,-126+i*63),Vector2(352,53))
		GameManager.Mode.SETTINGS:
			if i>=5:
				return Rect2(c+Vector2(-126,175),Vector2(252,54))
			return Rect2(c+Vector2(-321,-132+57*i),Vector2(642,52))
		GameManager.Mode.CONTROLS,GameManager.Mode.LEDGER:
			return Rect2(c+Vector2(-126,219),Vector2(252,52))
		GameManager.Mode.MIRROR:
			if i>=5:
				return Rect2(c+Vector2(-154,211),Vector2(308,54))
			return Rect2(c+Vector2(-329,-163+i*71),Vector2(658,64))
		GameManager.Mode.RACK:
			if i==3:
				return Rect2(c+Vector2(-154,164),Vector2(308,54))
			return Rect2(c+Vector2(-314,-133+i*91),Vector2(628,78))
		GameManager.Mode.SUMMARY:
			return Rect2(c+Vector2(-204,194),Vector2(408,59))
	return Rect2()

func _menu_input(event: InputEvent) -> void:
	if GameManager.mode==GameManager.Mode.LEDGER and event.is_action_pressed(&"ledger"):
		_back()
		get_viewport().set_input_as_handled()
		return
	var n: int=count_rows()
	if n==0:
		return
	if event is InputEventKey and event.echo:
		return
	if event is InputEventMouse:
		if GameManager.mode==GameManager.Mode.SETTINGS:
			if event is InputEventMouseButton and not event.pressed:
				drag_index=-1
			if drag_index>=0:
				_drag(event.position.x)
				return
		for i: int in n:
			if menu_rect(i).has_point(event.position):
				_select(i)
				if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
					if GameManager.mode==GameManager.Mode.SETTINGS and i<4:
						drag_index=i
						_drag(event.position.x)
					else:
						_accept()
				break
	elif event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"walk_up"):
		_select(posmod(selected-1,n))
	elif event.is_action_pressed(&"ui_down") or event.is_action_pressed(&"walk_down"):
		_select(posmod(selected+1,n))
	elif GameManager.mode==GameManager.Mode.SETTINGS and (event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"walk_left")):
		_adjust(-.05)
	elif GameManager.mode==GameManager.Mode.SETTINGS and (event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"walk_right")):
		_adjust(.05)
	elif event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause_game"):
		_back()
	elif event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"interact"):
		_accept()
	elif event is InputEventKey and event.pressed and event.keycode>=KEY_1 and event.keycode<=KEY_5:
		var i: int=event.keycode-KEY_1
		if i<n-1:
			_select(i)
			_accept()
	if not event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()

func _select(i: int) -> void:
	if i!=selected:
		EventBus.sound.emit(&"hover")
		selected=i

func _accept() -> void:
	GameManager.block_primary=true
	EventBus.sound.emit(&"select")
	match GameManager.mode:
		GameManager.Mode.TITLE:
			match selected:
				0: stage.go_home.call_deferred()
				1: _open(GameManager.Mode.SETTINGS)
				2: _open(GameManager.Mode.CONTROLS)
				3: stage.quit_game()
		GameManager.Mode.PAUSE:
			match selected:
				0: stage.resume()
				1: _open(GameManager.Mode.SETTINGS)
				2: _open(GameManager.Mode.CONTROLS)
				3:
					if stage.hub:
						stage.title_screen.call_deferred()
					else:
						stage.leave_for_home.call_deferred()
				4: stage.quit_game()
		GameManager.Mode.CONTROLS,GameManager.Mode.LEDGER: _back()
		GameManager.Mode.SETTINGS:
			if selected==5:
				_back()
			else:
				_adjust(.05)
		GameManager.Mode.MIRROR:
			if selected==5:
				_back()
			elif SaveManager.purchase(selected):
				stage.field.hero.sync_upgrades()
			else:
				EventBus.sound.emit(&"clank")
		GameManager.Mode.RACK:
			if selected==3:
				_back()
				return
			SaveManager.weapon=selected
			RunManager.weapon=selected
			stage.field.hero.equip(selected)
			SaveManager.write_save()
			_back()
			EventBus.notice.emit(stage.field.hero.kit.title)
		GameManager.Mode.SUMMARY:
			stage.go_home.call_deferred()

func _back() -> void:
	GameManager.block_primary=true
	match GameManager.mode:
		GameManager.Mode.PAUSE,GameManager.Mode.LEDGER: stage.resume()
		GameManager.Mode.CONTROLS,GameManager.Mode.SETTINGS:
			if GameManager.mode==GameManager.Mode.SETTINGS:
				SaveManager.write_save()
			GameManager.enter(return_page)
		GameManager.Mode.MIRROR,GameManager.Mode.RACK:
			GameManager.enter(GameManager.Mode.HUB)
		GameManager.Mode.SUMMARY:
			stage.go_home.call_deferred()

func _frame(title: String, sub: String, dimensions: Vector2) -> void:
	var c: Vector2=size*.5
	var rect: Rect2=Rect2(c-dimensions*.5,dimensions)
	draw_rect(Rect2(Vector2.ZERO,size),Color("070610ad"))
	facet_rect(rect,23,Color("0f0d16f9"),BORDER,1.75)
	facet_rect(rect.grow(-8),19,Color("15121c"),Color(BORDER,.47))
	for x: int in [-1,1]:
		for y: int in [-1,1]:
			diamond(c+Vector2(x,y)*(dimensions*.5-Vector2(24,24)),4,7,GOLD)
	text_at(HEAD,title,Vector2(c.x,rect.position.y+65),34,PALE)
	text_at(BOOK,sub,Vector2(c.x,rect.position.y+98),21,GOLD)
	ornament(Vector2(c.x,rect.position.y+120),dimensions.x*.73)

func _button(i: int, label: String) -> void:
	var box: Rect2 = menu_rect(i)
	var active: bool = i==selected
	facet_rect(box,9,Color("491825") if active else BLACK,GOLD if active else BORDER,1.6 if active else 1.)
	text_at(HEAD,label,box.get_center()+Vector2(0,7),20,PALE if active else DUST)
	if active:
		diamond(Vector2(box.position.x+19,box.get_center().y),4,7,GOLD)
		diamond(Vector2(box.end.x-19,box.get_center().y),4,7,GOLD)

func _menu() -> void:
	match GameManager.mode:
		GameManager.Mode.TITLE: _title()
		GameManager.Mode.LEDGER: _ledger()
		GameManager.Mode.PAUSE: _pause_panel()
		GameManager.Mode.SETTINGS: _settings()
		GameManager.Mode.CONTROLS: _controls()
		GameManager.Mode.MIRROR:
			_frame("Reliquary Mirror","%d Ash   •   Permanent upgrades" % SaveManager.ash,Vector2(752,603))
			for i: int in 5:
				var box: Rect2=menu_rect(i)
				var p: Vector2=box.position
				var gift: Array=SaveManager.GIFTS[i]
				var price: int=SaveManager.cost(i)
				var active: bool=i==selected
				facet_rect(box,8,Color("36202a") if active else BLACK,GOLD if active else Color(BORDER,.43))
				text_at(HEAD,str(gift[0]),p+Vector2(23,25),19,BONE,HORIZONTAL_ALIGNMENT_LEFT)
				text_at(BOOK,str(gift[1]),p+Vector2(23,50),17,DUST,HORIZONTAL_ALIGNMENT_LEFT)
				for j: int in int(gift[2]):
					diamond(p+Vector2(413+20*j,32),6,9,GOLD if j<SaveManager.levels[i] else BORDER,j<SaveManager.levels[i])
				text_at(HEAD,("%d Ash" % price) if price>=0 else "Full",p+Vector2(628,39),18,GOLD if price<=SaveManager.ash else DUST,HORIZONTAL_ALIGNMENT_RIGHT)
			_button(5,"Return")
		GameManager.Mode.RACK:
			_frame("Weapon Rack","Choose a weapon to wield in the Nave",Vector2(726,528))
			for i: int in 3:
				var kit: WeaponKit=WeaponKit.get_kit(i)
				var box: Rect2=menu_rect(i)
				var p: Vector2=box.position
				var active: bool=i==selected
				facet_rect(box,9,Color("36202a") if active else BLACK,GOLD if active else BORDER)
				text_at(HEAD,kit.title,p+Vector2(24,31),22,BONE,HORIZONTAL_ALIGNMENT_LEFT)
				var style: String=["Balanced cleaves","Quick alternating cuts","Wide reaping arcs"][i]
				text_at(BOOK,"%s   •   %d hits   •   %d dash damage" % [style,kit.length(),kit.dash_damage],p+Vector2(24,59),18,DUST,HORIZONTAL_ALIGNMENT_LEFT)
				text_at(HEAD,"Equipped" if i==SaveManager.weapon else "Equip",p+Vector2(601,46),17,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
			_button(3,"Return")
		GameManager.Mode.SUMMARY:
			_summary()

func _summary() -> void:
	var c: Vector2=size*.5
	_frame(RunManager.end_reason,"Victory" if RunManager.won else "Death",Vector2(786,582))
	var labels: Array[String]=["Chamber","Slain","Ash earned"]
	var amounts: Array[int]=[RunManager.chamber,RunManager.kills,RunManager.run_ash]
	for i: int in 3:
		var p: Vector2=c+Vector2((i-1)*207,-95)
		text_at(HEAD,str(amounts[i]),p,39,GOLD)
		text_at(HEAD,labels[i],p+Vector2(0,31),16,BONE)
	ornament(c+Vector2(0,-34),494)
	text_at(HEAD,"Saints’ Vows",c+Vector2(0,8),19,GOLD)
	for i: int in RunManager.book.owned.size():
		var vow: Vow=RunManager.book.owned[i]
		var p: Vector2=c+Vector2(-151+302*(i%2),42+28*(i/2))
		text_at(BOOK,vow.title,p,21,Vow.TINTS[vow.patron].lightened(.29))
	if RunManager.book.owned.is_empty():
		text_at(BOOK,"No vows taken",c+Vector2(0,53),20,DUST)
	text_at(BOOK,"Attempts  %d    •    Clears  %d    •    Best chamber  %d    •    Total kills  %d" % [SaveManager.stats.attempts,SaveManager.stats.clears,SaveManager.stats.best_chamber,SaveManager.stats.total_kills],c+Vector2(0,161),18,DUST)
	_button(0,"Return to Sanctuary")


func _open(page: GameManager.Mode) -> void:
	return_page=GameManager.mode
	GameManager.enter(page)

func _drag(x: float) -> void:
	var start: float = menu_rect(drag_index).position.x+284.
	var value: float = snappedf(clampf((x-start)/257.,0.,1.),.01)
	SaveManager.settings[OPTIONS[drag_index]]=clampf(value,0.,1.)
	EventBus.settings_changed.emit()

func _adjust(dt: float) -> void:
	if selected==4:
		SaveManager.settings.retro=not SaveManager.settings.retro
	elif selected<4:
		var key: String=OPTIONS[selected]
		SaveManager.settings[key]=clampf(snappedf(float(SaveManager.settings[key])+dt,.01),0.,1.)
	EventBus.settings_changed.emit()
	EventBus.sound.emit(&"hover")

func _settings() -> void:
	_frame("Settings","Sound & display",Vector2(724,540))
	for i: int in 5:
		var box: Rect2=menu_rect(i)
		var p: Vector2=box.position
		var active: bool=i==selected
		var border: Color=GOLD if active else BORDER
		facet_rect(box,6,Color("34202a") if active else BLACK,border if active else Color(border,.311))
		text_at(HEAD,LABELS[i],p+Vector2(18,33),18,BONE,HORIZONTAL_ALIGNMENT_LEFT)
		if i==4:
			var enabled: bool=SaveManager.settings.retro
			diamond(p+Vector2(537,26),11,11,GOLD,false,1.4)
			if enabled:
				diamond(p+Vector2(537,26),6,6,GOLD)
			text_at(HEAD,"On" if enabled else "Off",p+Vector2(616,33),18,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
		else:
			var v: float=SaveManager.settings[OPTIONS[i]]
			var start: Vector2=p+Vector2(284,26)
			var marker: Vector2=start+Vector2(257.*v,0)
			draw_line(start,start+Vector2(257,0),Color("50404b"),4)
			draw_line(start,marker,border,4)
			diamond(marker,7,11,GOLD)
			diamond(marker,2,4,BLACK)
			text_at(BOOK,"%d%%" % roundi(v*100.),p+Vector2(613,32),19,BONE,HORIZONTAL_ALIGNMENT_RIGHT)
	_button(5,"Done")

func _controls() -> void:
	_frame("Controls","Keyboard & mouse     /     Gamepad",Vector2(823,625))
	var rows: Array[Array]=[
		["Move","W A S D   /   Arrows","Left stick"],
		["Aim","Mouse","Right stick"],
		["Attack  •  Hold to chain","Left click","X"],
		["Dash  •  Dodge through hits","Space   /   Shift","A"],
		["Dash-strike","Dash then attack","A then X"],
		["Relic cast","Right click   /   Q","Y"],
		["Interact","E","B"],
		["Select a Vow","1  /  2  /  3   or   Click","D-pad + A"],
		["Active Vows","Tab","Back"],
		["Pause","Esc   /   P","Start"]]
	for i: int in rows.size():
		var c: Vector2=size*.5+Vector2(0,-152+i*37)
		draw_line(c-Vector2(361,-12),c+Vector2(361,12),Color(BORDER,.276))
		text_at(BOOK,rows[i][0],c-Vector2(352,0),20,BONE,HORIZONTAL_ALIGNMENT_LEFT)
		text_at(BOOK,rows[i][1],c+Vector2(65,0),20,GOLD)
		text_at(BOOK,rows[i][2],c+Vector2(352,0),19,DUST,HORIZONTAL_ALIGNMENT_RIGHT)
	_button(0,"Return")

func _pause_panel() -> void:
	var hub: bool=stage.hub!=null
	_frame("Paused",stage.room.room_name+"     •     "+stage.field.hero.kit.title,Vector2(511,531))
	var labels: Array[String]=["Resume","Settings","Controls","Title Screen" if hub else "Return to Sanctuary","Quit"]
	for i: int in labels.size():
		_button(i,labels[i])
	text_at(BOOK,"Progress in the Mirror is permanent." if hub else "Returning ends this run. You keep your Ash.",size*.5+Vector2(0,225),18,DUST)


func title_center() -> float:
	return maxf(306.,size.x*.256)

func _title() -> void:
	draw_texture_rect(title_fade,Rect2(Vector2.ZERO,size),false)
	var c: Vector2=Vector2(title_center(),size.y*.5)
	var crest: Vector2=c-Vector2(0,238)
	var glow: Color=theme.get_color("filigree","Ash")
	var title: Color=theme.get_color("title","Ash")
	for s: int in [-1,1]:
		for ring: int in 2:
			var start: float=-.5*PI+.291
			var stop: float=.5*PI-.269
			var angle: float=0 if s==1 else PI
			draw_arc(crest,35.+ring*5.,start+angle,stop+angle,41,Color(glow,.71),1.0,true)
		for i: int in 5:
			var ray: Vector2=Vector2(s,0).rotated((i-2)*.48)
			draw_line(crest+ray*43.,crest+ray*(53. if i%2==0 else 47.),glow,1.1,true)
		diamond(crest+Vector2(63*s,0),4,5,GOLD)
		draw_line(crest+Vector2(71*s,0),crest+Vector2(154*s,0),Color(BORDER,.731),1,true)
		diamond(crest+Vector2(156*s,0),2,3,BORDER)
		polyline([crest+Vector2(s*27,2),crest+Vector2(s*27,-9),crest+Vector2(s*12,11),crest+Vector2(0,15)],GOLD,2.)
		polyline([crest+Vector2(s*22,11),crest+Vector2(0,46),crest+Vector2(0,23)],glow,1.3)
	diamond(crest-Vector2(0,17),18,31,Color("63152b"))
	diamond(crest-Vector2(0,17),18,31,GOLD,false,2.)
	diamond(crest-Vector2(0,16),9,15,Color("e14d34"))
	diamond(crest-Vector2(0,17),4,11,Color("ffbe68"))
	diamond(crest+Vector2(0,12),3,46,GOLD)
	diamond(crest-Vector2(0,56),3,5,GOLD)
	text_at(title_font,"SANCTUM",c+Vector2(0,-91),79,title)
	text_at(title_font,"OF",c+Vector2(-98,-35),30,glow)
	draw_line(c+Vector2(-134,-70),c+Vector2(-63,-70),glow,1.,true)
	draw_line(c+Vector2(-134,-23),c+Vector2(-63,-23),glow,1.,true)
	text_at(title_font,"ASH",c+Vector2(53,-22),83,title)
	var labels: Array[String]=["Continue" if SaveManager.stats.attempts>0 else "Play","Settings","Controls","Quit"]
	for i: int in 4:
		var box: Rect2=menu_rect(i)
		var mid: Vector2=box.get_center()
		var focused: bool=i==selected
		if focused:
			facet_rect(box,12,Color("521426ee"),glow,1.35)
			facet_rect(box.grow(-4),10,Color("5b1b2a66"),Color(BORDER,.642),1.)
			for side: int in [-1,1]:
				var p: Vector2=mid+Vector2(141*side,0)
				diamond(p,4,7,GOLD)
				diamond(p+Vector2(side*33,0),4,4,GOLD)
				draw_line(p+Vector2(side*39,0),p+Vector2(side*73,0),BORDER,1.,true)
		text_at(HEAD,labels[i],mid+Vector2(0,8),24 if focused else 22,PALE if focused else BONE)
	ornament(c+Vector2(0,271),237)
	if SaveManager.stats.attempts>0:
		text_at(BOOK,"Ash  %d     •     Attempts  %d     •     Clears  %d" % [SaveManager.ash,SaveManager.stats.attempts,SaveManager.stats.clears], c+Vector2(0,309),18,DUST)


func _ledger() -> void:
	var book: VowBook=RunManager.book
	var c: Vector2=size*.5
	_frame("Saints’ Vows",stage.field.hero.kit.title+"   •   "+stage.room.room_name,Vector2(1092,652))
	if book.owned.is_empty():
		text_at(BOOK,"Clear your first chamber to earn a Vow.",c,25,DUST)
	for i: int in book.owned.size():
		var v: Vow=book.owned[i]
		var p: Vector2=c+Vector2(-493+499*(i%2),-170+71*(i/2))
		glyph(v.patron,p+Vector2(14,4),17,Vow.TINTS[v.patron])
		text_at(HEAD,v.title,p+Vector2(52,-6),18,Vow.TRIMS[v.rarity],HORIZONTAL_ALIGNMENT_LEFT)
		draw_multiline_string(BOOK,p+Vector2(52,17),v.text(),HORIZONTAL_ALIGNMENT_LEFT,412,17,-1,BONE)
	if book.links.size()>0:
		ornament(c+Vector2(0,102),619)
		for i: int in book.links.size():
			var link: Array=VowBook.DUOS[book.links[i]]
			var p: Vector2=c+Vector2(-201,130+i*30)
			text_at(HEAD,link[0],p,17,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
			text_at(BOOK,link[1],p+Vector2(31,0),18,BONE,HORIZONTAL_ALIGNMENT_LEFT)
	_button(0,"Resume")

