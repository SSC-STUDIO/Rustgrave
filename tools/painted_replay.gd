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
	if mode!="play" and mode!="perf":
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
		var target := Vector2i(2560,1440) if "--low" in OS.get_cmdline_user_args() else Vector2i(1920,1080)
		var world:SubViewport = get_child(0).world_viewport
		_check(get_window().size==target and world.size==target,"native target "+str(world.size))
		print("VSYNC ",DisplayServer.window_get_vsync_mode())
	measuring = true
	if mode=="horizon":
		await _horizon()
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
	_check(room._offer() in ["进入下一处样板","返回炉厅"],"exit in reach")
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
