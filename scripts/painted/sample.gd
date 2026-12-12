extends StageLevel
## Review slice. Independent starts, local journal and no story unlocks in the main profile.
const Painted := preload("painted_stage_2d.gd")
const Mechanisms := preload("painted_mechanisms.gd")
const Bed := preload("painted_audio.gd")
const Graph := preload("res://scripts/data/campaign_graph.gd")
const Story := preload("res://scripts/data/campaign_story.gd")
const FONT := preload("res://assets/fonts/LXGWWenKai-Medium.ttf")
const PROFILE := "user://painted_review.cfg"
const LEDGER := "停运百年的运棺簿上，最后一栏只有编号。"
const STARTS := {"A1":"铁锈又在矿道里蔓延了。提起剑——别带恨意。","A9":"闸门背后，还封着一份王室密令。","A14":"烛火映着一行被反复涂抹的祷词。"}
var can_save := true
var set_piece: Painted
var device: Node2D
var foundry: Foundry
const Foundry := preload("foundry_run.gd")
var vital: Label
var sound: Bed
var camera: Camera2D
var scene_root: Node2D
var heading: Label
var goal: Label
var hint: Label
var narration: Label
var keys: Label
var elapsed := 0.0
var note_left := 0.0
var lit := false
var recovered := false
var latch := false
var left := 0.
var falls := 0
var melting := 0.0
var rescue := 0.0
var journal := ConfigFile.new()
var switch_pending := false
var _glow: Sprite2D
var _clue: Sprite2D
var _flash: ColorRect

func _ready() -> void:
	stage_id = "gauntlet"
	layout = create_layout()
	add_child(layout)
	if FileAccess.file_exists(PROFILE):
		can_save = journal.load(PROFILE)==OK
	sound = Bed.new()
	add_child(sound)
	WorldClock.set_zone(WorldClock.Zone.INDOORS)
	_build_hud()
	var wanted := str(journal.get_value("foundry","last","A1"))
	if wanted not in Graph.FOUNDRY:
		wanted = "A1"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--sample=") and arg.substr(9) in Graph.AVAILABLE:
			wanted = arg.substr(9)
	load_room_immediate(wanted)

func _label(where:Rect2, font_size:int, color:Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.position = where.position
	l.size = where.size
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font",FONT)
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	l.add_theme_color_override("font_outline_color",Color("070810e8"))
	l.add_theme_constant_override("outline_size",6)
	l.add_theme_constant_override("shadow_offset_y",2)
	l.add_theme_color_override("font_shadow_color",Color.BLACK)
	_hud.add_child(l)
	return l

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 8
	GameContext.ui_host(self).add_child(_hud)
	heading = _label(Rect2(40,24,680,46),30,Color("ffe2a9"))
	goal = _label(Rect2(42,71,730,32),20,Color("d2d9dc"))
	keys = _label(Rect2(540,26,699,36),17,Color("e1d6c4"),HORIZONTAL_ALIGNMENT_RIGHT)
	keys.text = "%s %s  移动   %s  跳跃   %s  交互   F1–F3  选关   H  界面   退格  重试   Esc  返回" % [
		KeyLabels.label(&"move_left"),KeyLabels.label(&"move_right"),KeyLabels.label(&"jump"),KeyLabels.label(&"interact")]
	hint = _label(Rect2(150,588,980,46),25,Color("ffdd96"),HORIZONTAL_ALIGNMENT_CENTER)
	narration = _label(Rect2(10,646,1260,48),21,Color("fff1dc"),HORIZONTAL_ALIGNMENT_CENTER)
	vital = _label(Rect2(925,71,314,32),21,Color("fbc88d"),HORIZONTAL_ALIGNMENT_RIGHT)
	_flash = ColorRect.new()
	_flash.color = Color("070810")
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.size = Vector2(1280,720)
	_hud.add_child(_flash)

func load_room_immediate(id:String, tag:String="west") -> void:
	if not Graph.is_playable(id):
		return
	if is_instance_valid(scene_root):
		remove_child(scene_root)
		scene_root.queue_free()
	scene_root = Node2D.new()
	scene_root.name = "Room"+id
	add_child(scene_root)
	current_room_id = id
	current_spawn_tag = tag
	switch_pending = false
	elapsed = 0
	lit = false
	latch = false
	recovered = false
	melting = 0.0
	rescue = 0.0
	falls = 0
	set_piece = Painted.new()
	scene_root.add_child(set_piece)
	set_piece.build(id)
	_player = PLAYER_SCENE.instantiate()
	_player.position = layout.spawn_for_room(id,tag)
	_player.z_index = 1
	scene_root.add_child(_player)
	if id=="A9":
		# The heat core is picked up in A2, outside this independent sample.
		_player.inventory.sockets[0] = AbilityCatalog.kiln_core()
		_player.inventory.sockets_changed.emit()
	vital.text = ""
	foundry = null
	_clue = null
	_glow = null
	if set_piece.spec.has("profile"):
		foundry = Foundry.new()
		device = foundry
		device.z_index = -3
		scene_root.add_child(device)
		foundry.setup(self)
	else:
		device = Mechanisms.new()
		device.z_index = -3
		scene_root.add_child(device)
		device.setup(id,_player)
		device.changed.connect(_respond)
	_extra_geometry()
	if id=="A1":
		journal.set_value("foundry","last",id)
		if tag=="east" and journal.get_value(id,"read",false):
			recovered = true
			lit = true
			_glow.show()
		persist()
	left = 384. if tag=="east" else 0.
	camera = Camera2D.new()
	camera.position = Vector2(left+320,180)
	scene_root.add_child(camera)
	camera.make_current()
	sound.setup(id)
	set_piece.follow(left,_player,0,false)
	var data := set_piece.spec
	heading.text = "%s   ·   %s   /   %s" % [id, data.district,data.title]
	if journal.get_value(id,"read",false):
		heading.text += "  ◇"
	goal.text = data.goal
	hint.text = ""
	_message(STARTS.get(id,data.get("entry","")),4.5)
	room_changed.emit(id,tag)
	GameEvents.room_entered.emit(stage_id,id)

func _extra_geometry() -> void:
	var clues := set_piece.layers[7]
	for child in clues.get_children():
		if child.name == "hatch" or child.name == "book":
			_clue = child
	for side in [-8.,1032.]:
		_solid(Vector2(side,180),Vector2(16,700))
	if foundry:
		return
	if current_room_id=="A14":
		# A stepped stone choir dais rises over the sealed archive. Every course
		# rests on the plinth, and the plinth is seated on the right abutment.
		for i in 3:
			var width := 321.-i*64
			var y := 286.-21.*(i+1)
			var x := 1024.-width*.5
			set_piece.place(clues,"ground14_deck",x,y+21,width,24)
			_solid(Vector2(x,y+10.5),Vector2(width,21))
	_glow = set_piece.glow(clues,Vector2(199 if current_room_id=="A1" else 858,253 if current_room_id=="A1" else _clue.position.y),Vector2(80,89),Color("ff942e"),.93)
	_glow.hide()

func _solid(pos:Vector2,size:Vector2) -> void:
	var body := StaticBody2D.new()
	var collider := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	collider.shape = rect
	body.position = pos
	body.add_child(collider)
	scene_root.add_child(body)

func _message(line:String, secs:=3.0) -> void:
	narration.text = line
	note_left = secs

func _respond(line:String) -> void:
	_message(line,2.0)
	if line.begins_with("石拱"):
		sound.cue("collapse")
	else:
		sound.cue("use")

func _near(x:float, y:float, distance:=33.) -> bool:
	return absf(_player.position.x-x)<distance and absf(_player.position.y-y)<22

func _offer() -> String:
	if foundry:
		return foundry.offer()
	if current_room_id=="A1" and _near(199,286):
		return "点燃余烬巢" if not lit else "在巢火旁休息"
	if current_room_id=="A9" and device.activated and not set_piece.drained and _near(688,264,42):
		return "开启泄水阀"
	var action:String = device.prompt()
	if action!="" and current_room_id=="A1" and not lit:
		return "先在左侧点燃余烬巢"
	if action!="":
		return action
	if _near(_clue.position.x,_clue.position.y+_clue.texture.get_height()*_clue.scale.y*.5,44):
		if not device.activated:
			return "先启动左侧绞盘"
		if current_room_id=="A1" and not device.load_delivered():
			return "等待棺架落座"
		if current_room_id=="A9" and not latch:
			if melting>0. or set_piece.emphasis<.88:
				return ""
			return "用窑核熔开检修门"
		return ("重读" if recovered else "查阅")+"《"+set_piece.spec.reward+"》"
	if _player.position.x>956 and recovered:
		if current_room_id=="A1":
			return "前往A2 · 装卸坡道"
		return "返回炉厅" if current_room_id=="A14" else "进入下一处样板"
	return ""

func _interact() -> void:
	var action := _offer()
	if action.is_empty():
		return
	if action=="先在左侧点燃余烬巢":
		_message("运棺机的炉膛已冷。先去左侧引火。")
		return
	if action=="等待棺架落座":
		_message("等运棺机停稳，再核对编号。")
		return
	if device.use():
		return
	if action in ["点燃余烬巢","在巢火旁休息"]:
		lit = true
		_glow.show()
		sound.cue("pickup")
		_message("巢火已燃。铁牌上的名字又清楚了一些。")
		journal.set_value("A1","lamp",true)
	elif action=="先启动左侧绞盘":
		_message("回到左岸，用黄铜手轮收紧吊链。")
	elif action=="开启泄水阀":
		set_piece.drained = true
		sound.cue("pickup")
		_message("水位正在下降。沿右侧落差进入检修室。")
	elif action=="用窑核熔开检修门":
		if _player.inventory.has_ability(AbilityIds.HEAT_FORGE):
			melting = 1.6
			_glow.show()
			sound.cue("pickup")
			_message("窑火正熔断锈死的锁栓。",1.6)
	elif action=="前往A2 · 装卸坡道":
		_switch("A2")
		return
	elif action=="进入下一处样板":
		_switch("A14")
		return
	elif action=="返回炉厅":
		_leave()
		return
	else:
		recovered = true
		journal.set_value(current_room_id,"read",true)
		if current_room_id!="A1":
			_glow.show()
		sound.cue("pickup")
		_message(LEDGER if current_room_id=="A1" else Story.relic(current_room_id,true),7.)
	persist()

func persist() -> void:
	if not can_save or journal.save(PROFILE)!=OK:
		_message("探索记录未写入，当前探索仍可继续。")

func _switch(id:String) -> void:
	go_to(id,"west")

func go_to(id:String,tag:String) -> void:
	if switch_pending or not Graph.is_playable(id):
		return
	switch_pending = true
	load_room_immediate.call_deferred(id,tag)

func _leave() -> void:
	GameContext.pending_world_path = GameContext.WORLD_PATH
	switch_pending = true
	Director.fade_to("res://scenes/ui/TitleScreen.tscn")

func _input(event:InputEvent) -> void:
	if switch_pending:
		return
	if event.is_action_pressed(&"ui_cancel"):
		_leave()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if Settings.key_owner(event.physical_keycode)!=&"":
			return
		match event.keycode:
			KEY_F1, KEY_F2, KEY_F3: _switch(Graph.SAMPLE_ROOMS[event.keycode-KEY_F1])
			KEY_H: _hud.visible = not _hud.visible
			KEY_ESCAPE: _leave()
			KEY_BACKSPACE: _switch(current_room_id)

func _physics_process(delta:float) -> void:
	if not is_instance_valid(_player) or switch_pending:
		return
	elapsed += delta
	if foundry:
		foundry.tick(delta)
		return
	if melting>0.:
		melting = maxf(0.,melting-delta)
		_clue.modulate = Color.WHITE.lerp(Color(2.,.64,.35),sin(melting*PI/1.6))
		if melting==0.:
			latch = true
			_message("闸后有一块盖着王室蜡印的铅板。")
	if rescue>0.:
		rescue = maxf(0.,rescue-delta)
		if rescue==0.:
			_player.position = Vector2(309,set_piece.floor_y)
			_player.velocity = Vector2.ZERO
			_player.set_physics_process(true)
			if current_room_id=="A14":
				device.repair_arch()
	if Input.is_action_just_pressed("interact") and rescue==0.:
		_interact()
	var flooded := current_room_id=="A9" and _player.position.x>740 and _player.position.y>=313 and not set_piece.drained
	if rescue==0. and (_player.position.y > 348. or flooded):
		rescue = .67
		falls += 1
		_player.set_physics_process(false)
		sound.cue("splash")
		_message("落水，返回池边。连续跑动越过石拱。" if current_room_id=="A14" else "落水，返回岸边。过桥后先开阀泄水。")
	frame(delta,device.activated)
	var action := _offer()
	hint.text = "〔 %s 〕 %s" % [KeyLabels.label(&"interact"),action] if not action.is_empty() else ""
	if recovered:
		goal.text = "已查阅《"+set_piece.spec.reward+"》   ·   前往右侧出口"
	elif device.activated:
		match current_room_id:
			"A1": goal.text = "在右端查阅运棺簿" if device.load_delivered() else "跟随吊车，前往右侧登记台"
			"A9": goal.text = "从右侧落入检修室，寻找密令" if set_piece.drained else "过桥，在落差前开启泄水阀"
			"A14": goal.text = "跳上右侧祭台，查阅祷书" if _player.position.x>560 else "等吊灯升起，连续跑过石拱"
	elif lit:
		goal.text = "启动前方的运棺机"

func frame(delta:float, active:bool) -> void:
	var target := clampf(_player.position.x+_player.velocity.x*.41-320,0,384)
	left = lerpf(left,target,1-exp(-delta*5.4))
	camera.position.x = left+320.
	if set_piece.focal_light:
		set_piece.focal_light.position = device.chandelier_center()
	set_piece.follow(left,_player,delta,active)
	note_left -= delta
	narration.visible = note_left>0.
	_flash.color.a = maxf(clampf(1.-elapsed*2.5,0.,1.),sin(rescue*PI/.67))

func _exit_tree() -> void:
	if is_instance_valid(_hud):
		_hud.queue_free()
	super()
