extends Node
## Recorded traversal uses the public InputMap and never writes actor transforms
## or gameplay state. Only the separately labelled layers mode moves a camera.
const Entry := preload("res://scenes/ui/GamePresentation.tscn")
const Rooms := preload("res://scripts/painted/room_definition.gd")
var room
var actor: Player
var mode := "play"
var id: String
var failed := false
var ticks := 0
var caption: Label
var before := 0
var times: Array[float] = []
var measuring := false
var readback := false
var previous_pixel := Color.BLACK
var changes := 0
var viewport:SubViewport

func _ready() -> void:
	get_window().content_scale_size = Vector2i(1280,720)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--mode="):
			mode = arg.substr(7)
	if mode=="horizon":
		Settings.set_value(&"resolution",Vector2i(2560,1440),false)
	var shell := Entry.instantiate()
	add_child(shell)
	room = GameContext.world_root()
	id = room.current_room_id
	actor = room._player
	if mode=="perf":
		readback = "--readback" in OS.get_cmdline_user_args()
		viewport = shell.world_viewport
		Engine.max_fps = 120 if readback else 0
		RenderingServer.frame_post_draw.connect(_measure)
	if mode!="play" and mode!="perf" and mode!="route":
		room._hud.hide()
	if mode in ["collision","layers"]:
		caption = room._label(Rect2(40,24,1170,55),27,Color("ffe3a5"))
		var overlay := CanvasLayer.new()
		overlay.layer = 40
		add_child(overlay)
		PresentationMetrics.bind_layer(overlay)
		caption.reparent(overlay,false)
	if mode=="collision":
		var trace := Outline.new()
		trace.z_index = 400
		room.scene_root.add_child(trace)
		trace.collect(room.scene_root)
		caption.text = id+"   /   碰撞检查      青 · 承重面      金 · 可动结构      白 · 骑士"
	_check(Rooms.validate().is_empty(),"bearing layout")
	_check(shell.world_viewport.disable_3d and shell.find_children("*","Node3D",true,false).is_empty(),"pure 2D")
	print("RUN ",id," ",mode," screen=",get_window().size," world=",shell.world_viewport.size," quality=",Settings.value(&"stage_quality",0))
	call_deferred("_run")

func _measure() -> void:
	if readback:
		# Synchronize with the completed world texture before counting a frame.
		var frame := viewport.get_texture().get_image()
		if frame==null or frame.get_size()!=viewport.size:
			failed = true
			return
		var at := frame.get_pixel(frame.get_width()/2,frame.get_height()/2)
		if measuring and previous_pixel!=at:
			changes += 1
		previous_pixel = at
	var now := Time.get_ticks_usec()
	if measuring and before>0:
		times.append((now-before)/1000.)
	before = now

func _report() -> void:
	measuring = false
	if mode!="perf":
		return
	_check(times.size()>100,"presented frames")
	if times.is_empty():
		return
	if readback:
		_check(changes>50,"distinct centre samples "+str(changes))
	var total := 0.
	for t in times:
		total += t
	times.sort()
	var n := times.size()
	print("PERF ",JSON.stringify({"room":id,"readback":readback,"changes":changes,"frames":n,"elapsed_ms":total,"fps":1000*n/total,
		"p50_ms":times[n/2],"p95_ms":times[ceili(n*.95)-1],"p99_ms":times[ceili(n*.99)-1],"max_ms":times[-1]}))

func _check(ok:bool,what:String) -> void:
	print("PASS " if ok else "FAIL ",ticks," ",id," ",what," foot=",actor.position)
	failed = failed or not ok

func _wait(n:int) -> void:
	for i in n:
		await get_tree().physics_frame
		ticks += 1

func _tap(action:String,hold:=3) -> void:
	Input.action_press(action)
	await _wait(hold)
	Input.action_release(action)

func _walk(x:float) -> void:
	var direction := signf(x-actor.position.x)
	var action := "move_right" if direction>0 else "move_left"
	Input.action_press(action)
	var limit := ticks+ceili(absf(x-actor.position.x)*1.1)+75
	while (x-actor.position.x)*direction>13 and ticks<limit:
		await _wait(1)
	Input.action_release(action)
	await _wait(27)
	_check(absf(x-actor.position.x)<15,"reach %.0f" % x)

func _use() -> void:
	print("E ",ticks," ",room.hint.text)
	await _tap("interact")

func _run() -> void:
	await _wait(135)
	if mode=="perf":
		var target := Vector2i(2560,1440) if "--low" in OS.get_cmdline_user_args() or "--qhd" in OS.get_cmdline_user_args() else Vector2i(1920,1080)
		var world:SubViewport = get_child(0).world_viewport
		_check(get_window().size==target and world.size==target,"native target "+str(world.size))
		print("VSYNC ",DisplayServer.window_get_vsync_mode())
	measuring = true
	if mode=="horizon":
		await _horizon()
	elif mode=="route":
		await _route()
	elif room.foundry and mode!="layers":
		await _foundry()
	elif mode=="layers":
		await _layers()
	else:
		await _traverse()
	_report()
	room.sound._stop()
	await GameContext.drain_audio(get_tree())
	if DisplayServer.get_name()=="headless":
		for voice in get_tree().root.find_children("*","AudioStreamPlayer",true,false):
			voice.stop()
			voice.stream = null
		OS.delay_msec(180)
	for j in 18:
		await get_tree().process_frame
	print("RESULT ",id," ",mode," ",("FAIL" if failed else "PASS")," steps=",ticks)
	get_tree().quit(2 if failed else 0)

func _traverse() -> void:
	var main := mode in ["play","perf"]
	if id=="A1":
		await _walk(199)
		await _use()
		_check(room.lit,"nest")
		await _wait(117 if main else 48)
	await _walk(352 if id=="A14" else 340)
	await _wait(55)
	await _use()
	_check(room.device.activated,"winch")
	match id:
		"A1":
			await _wait(155)
			await _walk(553)
			await _wait(255)
			_check(room.device.load_delivered(),"bier received")
			await _walk(876)
		"A9":
			await _wait(220 if main else 135)
			await _walk(688)
			_check(actor.is_on_floor() and room.falls==0,"cross hinged span")
			if mode=="clean":
				Input.action_press("move_right")
				await _wait(54)
				Input.action_release("move_right")
				await _wait(96)
				_check(room.falls==1 and actor.position.x<414,"flooded landing / rescue")
				await _tap("dash")
				await _walk(688)
			await _wait(60)
			await _use()
			_check(room.set_piece.drained,"sluice")
			await _wait(214)
			await _walk(863)
			_check(absf(actor.position.y-315.)<2.,"service landing")
			await _use()
			await _wait(152)
			_check(room.latch,"heated lock")
		"A14":
			await _wait(185)
			if mode!="clean":
				await _walk(450)
				await _wait(191)
				_check(room.falls==1 and actor.position.x<430 and actor.is_on_floor(),"failed arch / checkpoint")
			await _walk(685)
			_check(actor.position.x>560 and actor.is_on_floor(),"cross arch")
			for i in 3:
				Input.action_press("move_right")
				await _tap("jump",23)
				var limit := ticks+72
				while not actor.is_on_floor() and ticks<limit:
					await _wait(1)
				_check(absf(actor.position.y-(265-21*i))<2,"step %d" % (i+1))
				while actor.position.x < (844 if i==2 else 746+64*i) and ticks<limit:
					await _wait(1)
				Input.action_release("move_right")
				await _wait(20)
			_check(absf(actor.position.x-854)<44,"choir book")
	await _wait(49)
	await _use()
	_check(room.recovered,"read")
	await _wait(425 if main else 81)
	await _walk(978)
	_check(room._offer() in ["进入下一处样板","返回炉厅","前往A2 · 装卸坡道"],"exit in reach")
	await _wait(93)

func _layers() -> void:
	var stage:Node2D = room.set_piece
	room.set_physics_process(false)
	actor.set_physics_process(false)
	caption.text = id+"   /   图层检查     从远景开始叠加"
	for i in 141:
		var x := 192.*smoothstep(0.,140.,i)
		room.camera.position.x = 320+x
		stage.follow(x,actor,1./60.,false)
		await _wait(1)
	for layer in stage.layers:
		layer.hide()
	actor.hide()
	room.device.hide()
	stage.shadow.hide()
	stage.dust.hide()
	stage.dynamic_light = false
	stage.follow(192,actor,0.,false)
	for i in 10:
		var layer:Node2D = stage.layers[i]
		layer.show()
		caption.text = "%s   /   %02d     %s" % [id,i+1,layer.name]
		await _wait(112)
	room.device.show()
	stage.layers[10].show()
	stage.dust.show()
	actor.show()
	stage.shadow.show()
	caption.text = id+"   /   装入机关与角色     关闭场景动态光"
	await _wait(162)
	stage.dynamic_light = true
	caption.text = id+"   /   开启场景动态光与投影"
	for i in 200:
		var x := 192.+192.*smoothstep(0.,170.,i)
		room.camera.position.x = 320+x
		stage.follow(x,actor,1./60.,false)
		await _wait(1)

class Outline extends Node2D:
	var shapes: Array[CollisionShape2D] = []
	func collect(root:Node2D) -> void:
		for item in root.find_children("*","CollisionShape2D",true,false):
			if item.get_parent() is PhysicsBody2D:
				shapes.append(item)
	func _process(_dt:float) -> void:
		queue_redraw()
	func _draw() -> void:
		for hit in shapes:
			if not is_instance_valid(hit) or hit.disabled or not hit.get_parent().collision_layer:
				continue
			var color := Color("6debd8")
			if hit.get_parent() is AnimatableBody2D:
				color = Color("ffce61")
			if hit.get_parent() is Player:
				color = Color.WHITE
			draw_set_transform_matrix(global_transform.affine_inverse()*hit.global_transform)
			if hit.shape is RectangleShape2D:
				var size:Vector2 = hit.shape.size
				draw_rect(Rect2(-size*.5,size),Color(color,.12))
				draw_rect(Rect2(-size*.5,size),color,false,1.1,true)
			elif hit.shape is CapsuleShape2D:
				var r:float = hit.shape.radius
				var end:float = hit.shape.height*.5-r
				for side in [-1.,1.]:
					draw_line(Vector2(side*r,-end),Vector2(side*r,end),color,1.,true)
					draw_arc(Vector2(0,side*end),r,0,side*PI,24,color,1.,true)

func _horizon() -> void:
	# Isolated environment study. No navigation or other gameplay claims.
	var target := Vector2i(2560,1440)
	var view:SubViewport = get_child(0).world_viewport
	_check(get_window().size==target and view.size==target,"native QHD depth")
	room.set_physics_process(false)
	actor.set_physics_process(false)
	var stage = room.set_piece
	for i in range(1,stage.layers.size()):
		stage.layers[i].hide()
	for item in [actor,room.device,stage.dust,stage.shadow]:
		item.hide()
	for i in 720:
		var offset := 384.*smoothstep(196.,603.,i)
		room.camera.position.x = 320+offset
		stage.follow(offset,actor,1./60.,false)
		await _wait(1)

func _fight() -> void:
	var age := ticks
	var dodge := -1000
	var parried := false
	var faced_rage := false
	var roster = room.foundry.arena
	while is_instance_valid(actor) and not roster.cleared and ticks-age<2010:
		for key in ["move_left","move_right","attack","dash"]:
			Input.action_release(key)
		if not roster.fighters.is_empty():
			var foe = roster.fighters[0]
			var gap:float = foe.position.x-actor.position.x
			if id=="A3" and roster.wave==1:
				if actor.position.x<423.:
					Input.action_press("move_right")
				for bolt in roster.get_children():
					if bolt.has_method("can_deflect"):
						if bolt.deflected:
							parried = true
						elif absf(bolt.position.x-actor.position.x-50.)<=1.1:
							Input.action_press("attack")
			else:
				if foe.enraged:
					faced_rage = true
				if "地面开裂" in roster.hint() and ticks-dodge>100:
					Input.action_press("dash")
					dodge = ticks
				if gap>33. or ticks-dodge<34:
					Input.action_press("move_right")
				elif gap < -33. and ticks-dodge>70:
					Input.action_press("move_left")
				if absf(gap)<40 and (ticks-age)%20==0 and (not faced_rage or dodge>0) and ticks-dodge>70:
					Input.action_press("attack")
		await _wait(1)
	for key in ["move_left","move_right","attack","dash"]:
		Input.action_release(key)
	if not is_instance_valid(actor):
		printerr("Actor died in ",id)
		get_tree().quit(3)
		await get_tree().process_frame
		return
	_check(roster.cleared and actor.health.current>0,"clear wave %d hp=%d"%( [roster.wave,actor.health.current] ))
	if id=="A3":
		_check(parried,"deflected")
	if id=="A6":
		_check(faced_rage and dodge>0,"second phase fissure")
	await _wait(115)

func _foundry() -> void:
	if id=="A5":
		await _walk(166.)
		await _use()
		_check(room.foundry.lit,"light nest")
		await _wait(85)
	if id!="A4" and not room.foundry.arena.cleared:
		await _fight()
	match id:
		"A4":
			await _walk(395)
			await _use()
			await _wait(63)
			await _walk(465)
			await _wait(160)
			_check(actor.position.x>535. and actor.is_on_floor(),"rode the carriage")
			await _fight()
		"B1":
			await _walk(520)
			var limit := ticks+530
			while not room.foundry.machines.completed and ticks<limit:
				if not room.foundry.machines.prompt().is_empty():
					await _wait(8)
					if not room.foundry.machines.prompt().is_empty():
						await _use()
				await _wait(1)
			await _wait(95)
		"B2":
			for x in [307,723]:
				await _walk(x)
				await _wait(34)
				await _use()
				await _wait(67)
		"B3":
			await _walk(360)
			await _use()
			await _wait(145)
			await _walk(640)
			_check(actor.is_on_floor(),"casting table latched")
		"B5":
			for x in [203,491]:
				await _walk(x)
				await _use()
				await _wait(107)
	if id not in ["B1","B2","B3"]:
		await _walk({"A5":962,"B4":878}.get(id,857))
		await _wait(54)
		await _use()
	if id=="A6":
		await _wait(190)
		await _walk(932.)
		await _use()
		_check(room.foundry.lit,"light court after judgment")
	await _wait(266 if mode in ["play","perf"] else 81)
	_check(room.recovered,"objective")
	await _walk(990)
	_check(not room._offer().is_empty(),"exit "+room._offer())
	await _wait(96)

func _next(dest:String) -> void:
	await _use()
	await _wait(55)
	id = room.current_room_id
	actor = room._player
	_check(id==dest,"arrive "+dest)
	if id!=dest:
		get_tree().quit(4)

func _route() -> void:
	await _traverse()
	await _next("A2")
	await _foundry()
	await _next("A3")
	await _foundry()
	await _next("A4")
	await _foundry()
	await _next("A5")
	# Walk back on foot, then take the detour with the A5 side already visited.
	await _walk(34)
	await _next("A4")
	await _walk(625)
	await _use()
	await _wait(135)
	if not room._offer().is_empty():
		await _use()
	await _walk(555)
	await _wait(145)
	await _walk(37)
	await _next("A3")
	_check(room.foundry.arena.cleared,"tomb remains peaceful")
	await _walk(37)
	await _next("A2")
	_check(room.foundry.arena.cleared,"return through loading ramp")
	await _walk(150)
	for i in range(1,6):
		await _next("B%d"%i)
		await _foundry()
	await _next("A5")
	_check(room.foundry.known("B5","read") and room.foundry.known("A4","read"),"two separate records")
	await _foundry()
	await _next("A6")
	await _foundry()
	_check(room.foundry.known("A6","read"),"judgment")
