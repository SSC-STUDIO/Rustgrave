extends SceneTree
## Isolated Act I and horizon stress test. Time is synchronous construction until return,
## excluding the frames used for the physics check and deferred destruction.
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var ids = load("res://scripts/data/campaign_graph.gd").AVAILABLE
	var definition = load("res://scripts/painted/room_definition.gd")
	change_scene_to_file("res://scenes/ui/GamePresentation.tscn")
	for j in 30:
		await physics_frame
	var room = current_scene.get_node("WorldViewport/Gauntlet")
	var durations: Array[float] = []
	var first := {}
	var last := {}
	var failures := 0
	for i in range(100+ids.size()):
		var id:String = ids[(i+1)%ids.size()]
		var old:WeakRef = weakref(room.scene_root)
		var start := Time.get_ticks_usec()
		room.load_room_immediate(id)
		var cost := (Time.get_ticks_usec()-start)/1000.
		for j in 6:
			await process_frame
		await physics_frame
		var actual:float = room._player.position.y
		var ground:float = definition.level(id,room._player.position.x)
		var started:bool = room.device.activated if room.foundry==null else room.foundry.machines.completed
		if old.get_ref()!=null or room.current_room_id!=id or started or not room._player.is_on_floor() or absf(actual-ground)>2:
			printerr("FAIL ",i," ",id," ",actual)
			failures += 1
		if i<ids.size():
			continue
		durations.append(cost)
		var snapshot := [int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),OS.get_static_memory_usage()]
		if not first.has(id):
			first[id] = snapshot
		last[id] = snapshot
		if (i-ids.size())%10==0:
			print("SAMPLE ",i-ids.size()+1," ",id," nodes=",snapshot[0]," bytes=",snapshot[1])
	durations.sort()
	for id in ids:
		print("DELTA ",id," nodes=",last[id][0]-first[id][0]," bytes=",last[id][1]-first[id][1])
		if last[id][0]-first[id][0]>2:
			failures += 1
	print("SWITCH n=",durations.size()," p95_ms=",durations[94]," max_ms=",durations[-1]," failures=",failures)
	room.sound._stop()
	root.get_node("Music").set_process(false)
	root.get_node("Sfx").set_process(false)
	for kind in ["AudioStreamPlayer","AudioStreamPlayer2D"]:
		for voice in root.find_children("*",kind,true,false):
			voice.stop()
			voice.stream = null
	current_scene.queue_free()
	for i in 40:
		await process_frame
	OS.delay_msec(220)
	quit(1 if failures else 0)
