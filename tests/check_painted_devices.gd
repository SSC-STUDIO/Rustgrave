extends SceneTree
const Mech := preload("res://scripts/painted/painted_mechanisms.gd")
var actor : CharacterBody2D
var body : Node2D
var boxes : Array[StaticBody2D] = []
var tests := 0
var fails := 0
func _initialize():
	body=Node2D.new()
	body.position = Vector2(-180,0)
	root.add_child(body)
	actor = CharacterBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(14,26)
	shape.shape=box
	shape.position=Vector2(0,-13)
	actor.add_child(shape)
	actor.collision_layer=2
	actor.collision_mask=1
	actor.floor_snap_length=4
	body.add_child(actor)
	call_deferred("run")
func ok(yes:bool, message:String):
	tests+=1
	if yes:print("ok ",message)
	else:
		print("FAIL ",message)
		fails+=1
func floor_box(start:float,end:float,y:float):
	var ground:=StaticBody2D.new()
	var shape:=CollisionShape2D.new()
	var box:=RectangleShape2D.new()
	box.size = Vector2(end-start,42)
	shape.shape=box
	shape.position=Vector2((end+start)/2,y+21)
	ground.add_child(shape)
	body.add_child(ground)
	boxes.append(ground)
func step(v:=0.0):
	await physics_frame
	actor.velocity.y=minf(410,actor.velocity.y+980.0/60.0)
	actor.velocity.x=v
	actor.move_and_slide()
func run():
	for id in ["A1","A9","A14"]:
		var m:=Mech.new()
		body.add_child(m)
		m.setup(id,actor)
		var y := 264 if id=="A9" else 286
		if id=="A1":
			floor_box(0,1024,y)
		elif id=="A9":
			floor_box(0,414,y)
			floor_box(586,1024,y)
		else:
			floor_box(0,430,y)
			floor_box(560,1024,y)
		actor.position=Vector2(190,y)
		actor.velocity=Vector2.ZERO
		ok(m.prompt()=="" and not m.use(),id+" out of range")
		actor.position=Vector2(340,y)
		for i in range(8):await step()
		ok(not m.prompt().is_empty() and m.use(),id+" activates")
		ok(m.activated and not m.use(),id+" locks")
		for i in range(220):await step()
		if id=="A1":
			ok(m._cargo.position.y<165,"hoisted")
			for cable in m._cables:
				ok(absf(cable.points[0].distance_to(cable.points[1])-67.)<.1,"taut sling")
			for i in range(350):await step()
			ok(m._cargo.position.distance_to(Vector2(664,256))<0.1,"landed safely")
		elif id=="A9":
			ok(is_zero_approx(m._bridge.rotation),"deck aligns banks")
			ok(m._weight.position.y>=45,"weight clears top")
			var tip := m._bridge.transform * Mech.TIP_EYE
			ok(m._cables[0].points[1].distance_to(tip)<.1,"cable lands on bridge eye")
			ok((m._bridge.transform*Vector2(172,0)).distance_to(Vector2(586,264))<.1,"bearing engagement")
			var stable:=true
			for i in range(160):
				await step(108)
				stable = stable and absf(actor.position.y-y)<1
			print("A9 arrival ",actor.position)
			ok(stable and actor.position.x>600,"body crosses bridge")
			m.reset_devices()
			for i in range(10):await step()
			ok(m._bridge.rotation<-.9,"raised after reset")
		else:
			ok(m._chandelier.position.y<95,"light lifts")
			for i in range(141):await step(108)
			print("A14 arrival ",actor.position)
			ok(actor.position.x>565 and actor.position.y<288,"crosses at speed")
			for i in range(100):await step()
			ok(not m._stones[0].visible,"deck falls")
			for i in range(200):await step()
			ok(not m._stones[1].visible and m._stones[1].collision_layer==0,"no spontaneous repair")
			m.repair_arch()
			for i in 5:await step()
			ok(m._stones[1].visible and m._stones[1].collision_layer==1,"checkpoint restores stone")
			actor.position=Vector2(490,286)
			for i in range(100):await step()
			ok(actor.position.y>350,"loitering drops actor")
		m.queue_free()
		for box in boxes:
			box.queue_free()
		boxes.clear()
		await process_frame
	print(tests," checks ",fails," failed")
	quit(fails)
