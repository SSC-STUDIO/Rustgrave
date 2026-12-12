extends SceneTree
const Rooms := preload("res://scripts/painted/room_definition.gd")

func _initialize() -> void:
	var errors := Rooms.validate()
	for id in Rooms.DATA:
		var data:Dictionary = Rooms.DATA[id]
		if not data.has("profile"):
			continue
		for x in [92.,952.]:
			if Rooms.level(id,x)<180. or Rooms.level(id,x)>310.:
				errors.append(id+" unsafe entry")
		if id in ["A2","A3","A5","A6","B4"]:
			for x in range(460,781,8):
				if Rooms.level(id,x)!=data.y:
					errors.append(id+" uneven arena")
	print("LOAD PATHS ",Rooms.DATA.size()," ",errors)
	quit(int(not errors.is_empty()))
