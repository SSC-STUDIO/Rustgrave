extends Node3D
## Per-entity hero view pool for the arena.
##
## MobaSim publishes every hero as an entity (the blue player knight and the
## red AI knight, and future heroes) with the same keys as minions. This pool
## maps entity id -> MobaHeroView, so the player hero is no longer a special
## node: both heroes share the same rendering path and are distinguished only
## by their team tint inside the view.

const HERO_VIEW := preload("res://scripts/moba/present/moba_hero_view.gd")

var _views: Dictionary = {}
var created_count := 0


## Makes sure the player's view exists before the first sim sync (the camera
## and input code need it immediately after scene start).
func ensure_player(id: int) -> Node3D:
	if _views.has(id) and is_instance_valid(_views[id]):
		return _views[id] as Node3D
	var view = _create(id, 0)
	_views[id] = view
	return view as Node3D


## `entities` are only the kind=&"hero" entities of this frame. The player's
## hero_state() (can_act / respawn) is handed to the player view only.
func sync_heroes(entities: Array, player_id: int, player_state: Dictionary, delta: float) -> void:
	var seen: Dictionary = {}
	for raw in entities:
		if raw is not Dictionary:
			continue
		var entity: Dictionary = raw
		var id := int(entity.get("id", 0))
		var view: Variant = _views.get(id)
		if view == null or not is_instance_valid(view):
			view = _create(id, int(entity.get("team", 0)))
			_views[id] = view
		seen[id] = true
		view.apply_hero(entity, delta)
		if id == player_id and not player_state.is_empty():
			view.apply_player_state(player_state)
	for id_v in _views.keys():
		var id := int(id_v)
		if seen.has(id):
			continue
		var view: Variant = _views[id]
		if is_instance_valid(view):
			view.queue_free()
		_views.erase(id)


func flash(id: int) -> void:
	var view: Variant = _views.get(id)
	if view != null and is_instance_valid(view):
		view.flash()


func view_for(id: int) -> Node3D:
	var view: Variant = _views.get(id)
	if view != null and is_instance_valid(view):
		return view as Node3D
	return null


## The player's own view (same id the sim reports through hero_id()).
func player_view(id: int) -> Node3D:
	return view_for(id)


func active_views() -> Array:
	var out: Array = []
	for view in _views.values():
		if is_instance_valid(view):
			out.append(view)
	return out


func active_count() -> int:
	return _views.size()


func clear() -> void:
	for view in _views.values():
		if is_instance_valid(view):
			view.queue_free()
	_views.clear()
	created_count = 0


func _create(id: int, team: int) -> Variant:
	var view: Variant = HERO_VIEW.new()
	view.name = "Hero%d" % id
	view.setup(team)
	add_child(view)
	created_count += 1
	return view
