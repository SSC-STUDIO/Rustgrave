extends TestCase
## Shared save-state and scene fixtures for the live title tests.

const WORLD_SCENE := preload("res://scenes/ui/TitleWorld.tscn")
const Preview := preload("res://tools/title_preview.gd")


func setup() -> void:
	TitleWorld.forced_state = {}


func teardown() -> void:
	TitleWorld.forced_state = {}


func _peek(level_id: String = "", flags: Array = [], ending: String = "", has_save: bool = true,
		skin: String = "", origin: String = "") -> Dictionary:
	return {
		"has_save": has_save,
		"scene": GameContext.scene_for(level_id),
		"flags": PackedStringArray(flags),
		"ending": ending,
		"skin": skin,
		"origin": origin,
		"rank": 3,
		"points": 1,
	}


func _journey(cleared: int) -> Dictionary:
	var state := TitleWorld.build_state(_peek("gauntlet"))
	Preview.apply_journey_progress(state, cleared)
	return state


func _state(variant: String) -> Dictionary:
	if variant == "cold":
		return TitleWorld.build_state(_peek("", [], "", false))
	if Preview.ACT_CLEARS.has(variant):
		return _journey(int(Preview.ACT_CLEARS[variant]))
	return TitleWorld.build_state(_peek("gauntlet", [], variant))


func _all_variants() -> Array:
	return ["cold"] + Preview.ACT_CLEARS.keys() + Preview.ENDINGS


func _make_world(state: Dictionary) -> TitleWorld:
	var viewport := SubViewport.new()
	viewport.size = PresentationMetrics.WORLD_SIZE
	viewport.world_2d = World2D.new()
	viewport.disable_3d = true
	viewport.snap_2d_transforms_to_pixel = not DensityTextures.hd_enabled
	add_child(viewport)
	var world := WORLD_SCENE.instantiate() as TitleWorld
	world.state = state
	viewport.add_child(world)
	return world


func _free_world(world: TitleWorld) -> void:
	world.get_parent().queue_free()
	await get_tree().process_frame


func _assert_finite_layers(world: TitleWorld, context: String) -> void:
	var layers := world.parallax_layers()
	ok(layers.size() >= 10, "%s: title keeps its parallax layers" % context)
	for layer in layers:
		ok(layer.position.is_finite(), "%s: %s has a finite position" % [context, layer.name])
