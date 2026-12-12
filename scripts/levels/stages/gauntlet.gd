extends StageRoomBuilder
## Preview entry geometry is derived from the same masonry definition as the floor.
const Graph := preload("res://scripts/data/campaign_graph.gd")
const Rooms := preload("res://scripts/painted/room_definition.gd")

func _init() -> void:
	configure_stage("gauntlet", "industrial", "")
	room_w = 1024

func room_ids() -> Array[String]:
	var rooms: Array[String] = []
	rooms.assign(Graph.AVAILABLE)
	return rooms

func room_info(id: String) -> Dictionary:
	return {"challenge": Rooms.DATA[id].goal, "width":1024, "number":id.substr(1).to_int()}

func spawn_for_room(id:String, tag:String) -> Vector2:
	if not Rooms.DATA.has(id):
		return Vector2.INF
	var x := 952 if tag=="east" else 92
	if tag=="branch":
		x = 150 if id=="A2" else 393
	return Vector2(x,Rooms.level(id,x))
