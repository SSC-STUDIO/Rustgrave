extends StageRoomBuilder
## Disabled shell while the campaign is rebuilt. Never open or modify a profile.
func _init() -> void:
	configure_stage("gauntlet", "industrial", "")


func room_ids() -> Array[String]:
	return []


func room_info(_id: String) -> Dictionary:
	return {"challenge": ""}
