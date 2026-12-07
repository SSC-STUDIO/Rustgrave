class_name MegaSetDressing
extends RefCounted
## 70-room thematic HD set-dressing orchestrator for the 268 unique authored mega props
## (assets/hd/env/authored/mega/*.png). Every room receives its own bespoke, non-repeating
## architectural & environmental storytelling props anchored strictly on verified solid
## ground spans (never over pits, doors, gates, nests, or boss spawns) or indoor ceiling
## undersides (never floating in outdoor skies).

const MEGA_ROOT := "res://assets/env/authored/mega/"
const FLOOR_Y := 320.0

## All hanging prop IDs from assets/hd/env/authored/mega/CATALOG.json.
const HANGING_IDS := {
	"fac_gantry_hoist": true,
	"fac_hook_swivel": true,
	"fac_hook_triple": true,
	"fac_air_intake_cowl": true,
	"fac_smelt_ladle": true,
	"fac_hatch_ladder": true,
	"fac_steam_gauge": true,
	"fac_flow_sightglass": true,
	"fac_industrial_lamp": true,
	"fac_wall_sconce_hood": true,
	"fac_maintenance_cagelight": true,
	"fac_spanner_shadowboard": true,
	"fac_iris_port": true,
	"fac_door_track": true,
	"fac_casting_shroud": true,
	"fac_steam_silencer": true,
	"oss_bone_chute": true,
	"oss_hanging_iron_cage": true,
	"oss_cage_wall_hook": true,
	"oss_lantern_hook": true,
	"oss_censer_bucket": true,
	"und_shelf_fungi": true,
	"und_stalactite_cluster": true,
	"und_kelp_curtain": true,
	"und_root_cascade": true,
	"und_cave_flowstone": true,
	"und_overflow_skimmer": true,
	"und_drowned_lantern": true,
	"und_spring_spout": true,
	"und_silt_bucket_chain": true,
	"cat_thurible_censer": true,
	"cat_stained_glass_fan": true,
	"cat_stained_glass_quatrefoil": true,
	"cat_leadwork_template": true,
	"cat_liturgical_banner": true,
	"cat_vestment_wall_rack": true,
	"grv_mourner_lamp_wall": true,
	"bel_cracked_bell_a": true,
	"bel_cracked_bell_c": true,
	"bel_broken_clapper": true,
	"bel_chain_counterweight": true,
	"bel_slide_counterweight": true,
	"bel_louvered_shutter_a": true,
	"bel_louvered_shutter_b": true,
	"bel_beast_corbelling": true,
	"bel_rope_pulley_a": true,
	"bel_rope_pulley_b": true,
	"bel_sound_horn_b": true,
	"bel_chime_rack": true,
	"ram_drawbridge_chain_sheave": true,
	"ram_broken_truss_end": true,
	"ram_signal_shutter": true,
	"ram_torn_garrison_pennant": true,
	"ram_weighted_windsock": true,
	"ram_hay_net": true,
	"ram_harness_pegboard": true,
	"ram_cinder_catch_pot": true,
	"frg_core_inspection_iris": true,
	"frg_mother_mold_upper": true,
	"frg_tap_spout": true,
	"frg_blast_collar": true,
	"frg_trip_hammer_head": true,
	"frg_annealing_hood": true,
	"frg_heat_shield_chain": true,
	"frg_crucible_grapple": true,
	"frg_emergency_shutter": true,
	"frg_fusible_link_box": true,
}

## Curated per-room prop rosters: all 268 installed mega props mapped across all 70 rooms
## with ZERO reuse across any two rooms in the entire campaign.
const ROOM_ROSTERS := {
	# --- FACTORY (56 props: stage01 10 rooms + stage04 5 rooms + branch02 3 rooms) ---
	"stage01/S1": ["fac_boiler_a", "fac_industrial_lamp", "fac_warning_beacon"],
	"stage01/S1_PATH": ["fac_boiler_horizontal", "fac_condensate_trap", "fac_wall_sconce_hood"],
	"stage01/S2": ["fac_coolant_drum", "fac_coolant_radiator", "fac_flow_sightglass"],
	"stage01/S2_FORK": ["fac_mold_rack", "fac_sand_flask", "fac_maintenance_cagelight"],
	"stage01/S2_BRIDGE": ["fac_gantry_hoist", "fac_chain_winch", "fac_hook_swivel", "fac_rail_buffer"],
	"stage01/S4": ["fac_valve_bank", "fac_pressure_regulator"],
	"stage01/S3": ["fac_furnace_bellows", "fac_smelt_ladle", "fac_floor_vent"],
	"stage01/S3_KEEPER": ["fac_sword_blank_rack", "fac_mold_tong_cradle", "fac_hook_triple"],
	"stage01/S4_GATE": ["fac_riveted_bulkhead", "fac_iris_port", "fac_coolant_pump", "fac_iron_grate"],
	"stage01/S5": ["fac_rivet_column_jacket", "fac_door_track", "fac_casting_shroud", "fac_blast_fan"],
	"stage04/S1": ["fac_hydraulic_press", "fac_press_die_stack", "fac_pedal_control", "fac_air_intake_cowl"],
	"stage04/S1B": ["fac_firebox_door", "fac_quench_trough"],
	"stage04/S2": ["fac_tool_bench", "fac_spanner_shadowboard", "fac_chain_oiler", "fac_oil_barrel"],
	"stage04/S2B": ["fac_slag_cart", "fac_steam_gauge"],
	"stage04/S3": ["fac_ingot_pallet", "fac_tundish_stand", "fac_hot_runner", "fac_iron_staircase"],
	"branch02/B1": ["fac_broken_piston", "fac_scrap_bin", "fac_hatch_ladder"],
	"branch02/B2": ["fac_expansion_bellows", "fac_pipe_elbow", "fac_steam_silencer"],
	"branch02/B3": ["fac_pipe_tripod", "fac_patch_plate_cart"],

	# --- OSSUARY (24 ossuary + 1 wall lamp + 1 fallen grave urn -> branch01 5 rooms) ---
	"branch01/B1": ["oss_bone_chute", "oss_corpse_stretcher", "oss_skull_pile", "oss_lantern_hook", "grv_moss_draped_urn", "oss_spine_crate"],
	"branch01/B2": ["oss_hanging_iron_cage", "oss_broken_shackles", "oss_cage_wall_hook", "oss_cell_gate_leaf", "grv_mourner_lamp_wall"],
	"branch01/B3": ["oss_rusted_sluice_gate", "oss_drainage_grate", "oss_silt_strainer", "oss_drain_cleanout", "oss_roller_table", "oss_ash_sifter"],
	"branch01/B4": ["oss_iron_sarcophagus", "oss_ossuary_alcove", "oss_marrow_barrel", "oss_bone_ash_urn", "oss_censer_bucket"],
	"branch01/B5": ["oss_lantern_pedestal", "oss_candle_rib_frame", "oss_bone_scale", "oss_femur_brace"],

	# --- UNDERCROFT (32 props -> stage02 7 rooms) ---
	"stage02/S1": ["und_aqueduct_railing", "und_mossy_steps", "und_lichen_pillar", "und_aqueduct_keystone"],
	"stage02/S1B": ["und_stalactite_cluster", "und_cave_flowstone"],
	"stage02/S2": ["und_moss_mushrooms", "und_shelf_fungi", "und_moss_shrine", "und_glow_spore_log", "und_kelp_curtain"],
	"stage02/S3": ["und_waterwheel_cog", "und_waterwheel_paddle", "und_sluice_handwheel", "und_mill_bearing", "und_root_cascade"],
	"stage02/S4": ["und_bronze_conduit_bend", "und_bronze_conduit_tee", "und_conduit_saddle", "und_overflow_skimmer"],
	"stage02/S5": ["und_water_altar", "und_drowned_lantern", "und_reed_votive_cluster", "und_spring_spout", "und_silt_bucket_chain", "und_sounder_reel"],
	"stage02/S6": ["und_submerged_bell_a", "und_submerged_bell_b", "und_drowned_anchor", "und_bell_yoke_fragment", "und_drowned_tool_chest", "und_silt_stop_planks"],

	# --- CATHEDRAL (40 props -> stage03 6 rooms + branch03 3 rooms) ---
	"stage03/S1": ["cat_shattered_pew", "cat_broken_pillar_base", "cat_nave_kneeler", "cat_thurible_censer"],
	"stage03/S2": ["cat_candelabra_a", "cat_candelabra_b", "cat_votive_niche", "cat_stained_glass_fan"],
	"stage03/S3": ["cat_headless_saint", "cat_kneeling_saint", "cat_gargoyle_plinth", "cat_saint_ward_fragment", "cat_stained_glass_quatrefoil"],
	"stage03/S3B": ["cat_incense_rail", "cat_glazier_shard_box"],
	"stage03/S4": ["cat_choir_lectern", "cat_liturgical_banner", "cat_choir_stall_end", "cat_antiphon_bookstand", "cat_processional_standard"],
	"stage03/S5": ["cat_reliquary_shrine", "cat_stone_coffin", "cat_reliquary_lattice", "cat_processional_bier", "cat_rose_tracery_spur"],
	"branch03/B1": ["cat_toppled_bookshelf", "cat_locked_scroll_cabinet", "cat_scriptorium_desk", "cat_scroll_sorting_tray", "cat_leadwork_template"],
	"branch03/B2": ["cat_vestment_press", "cat_embroidered_pall", "cat_vestment_wall_rack", "cat_holy_water_stoup", "cat_bridge_chain_stanchion"],
	"branch03/B3": ["cat_wax_disc_console", "cat_disc_storage_carousel", "cat_etching_lathe", "cat_wax_disc_case", "cat_arm_reliquary"],

	# --- GRAVEYARD (22 grounded outdoor props -> stage04b 5 rooms) ---
	"stage04b/S1": ["grv_cemetery_fence_a", "grv_cemetery_gate_leaf", "grv_crooked_tombstone_a", "grv_crooked_cross_a", "grv_broken_street_lantern_a"],
	"stage04b/S1B": ["grv_dead_raven_branch_a", "grv_root_upturn"],
	"stage04b/S2": ["grv_crooked_tombstone_b", "grv_crooked_tombstone_c", "grv_crooked_cross_b", "grv_anvil_gravestone", "grv_fallen_obelisk", "grv_spilt_urn"],
	"stage04b/S2B": ["grv_vigil_candle_shelter", "grv_dead_raven_branch_b"],
	"stage04b/S3": ["grv_cemetery_fence_b", "grv_vine_choked_arch", "grv_crooked_cross_c", "grv_greatsword_burial", "grv_broken_street_lantern_b", "grv_memorial_tablet", "grv_wind_torn_yew"],

	# --- BELLTOWER (32 props -> stage05 5 rooms + branch04 3 rooms) ---
	"stage05/S1": ["bel_casting_core_a", "bel_bell_mold_half", "bel_casting_compass", "bel_bronze_crucible"],
	"stage05/S2": ["bel_pouring_yoke", "bel_cooling_trivet", "bel_founders_skim_tool", "bel_winch_wheel_a", "bel_chain_counterweight"],
	"stage05/S2B": ["bel_rope_pulley_a", "bel_beast_corbelling"],
	"stage05/S3": ["bel_winged_chimera_a", "bel_stone_bat_finial", "bel_cleat_ladder", "bel_rope_tension_drum", "bel_rope_pulley_b"],
	"stage05/S4": ["bel_casting_core_b", "bel_cracked_bell_a", "bel_cracked_bell_b", "bel_broken_clapper"],
	"branch04/B1": ["bel_louvered_shutter_a", "bel_louvered_shutter_b", "bel_winch_wheel_b", "bel_slide_counterweight"],
	"branch04/B2": ["bel_sound_horn_a", "bel_sound_horn_b", "bel_tuning_comb", "bel_chime_rack"],
	"branch04/B3": ["bel_lightning_spire", "bel_storm_vane", "bel_winged_chimera_b", "bel_cracked_bell_c"],

	# --- RAMPARTS (28 props -> stage06 6 outdoor rooms + branch05 2 indoor stable rooms) ---
	"stage06/S1": ["ram_arrow_slit_pier", "ram_parapet_end"],
	"stage06/S2": ["ram_bridge_hinge_block", "ram_bridge_threshold", "ram_bastion_rubble_fan"],
	"stage06/S2B": ["ram_beacon_tripod", "ram_split_merlon"],
	"stage06/S3": ["ram_watch_shelter", "ram_flag_socket"],
	"stage06/S4": ["ram_wind_bent_bollard", "ram_gale_brace"],
	"stage06/S5": ["ram_slag_spill_apron", "ram_slag_encrusted_marker", "ram_ash_deflector_screen"],
	"branch05/B1": ["ram_stall_breastgate", "ram_horse_trough", "ram_stall_partition", "ram_hay_net", "ram_harness_pegboard", "ram_broken_truss_end", "ram_signal_shutter"],
	"branch05/B2": ["ram_saddle_trestle", "ram_farrier_box", "ram_mane_brush_stand", "ram_drawbridge_chain_sheave", "ram_torn_garrison_pennant", "ram_weighted_windsock", "ram_cinder_catch_pot"],

	# --- FORGE (32 props -> stage07 5 rooms + stage08_true 5 rooms) ---
	"stage07/S1": ["frg_lava_runoff_chute", "frg_tap_spout", "frg_tap_plug_rack", "frg_heat_shield_chain"],
	"stage07/S1B": ["frg_skull_strainer", "frg_mold_jack_pair"],
	"stage07/S2": ["frg_tuyere_cluster", "frg_blast_collar", "frg_damper_sector", "frg_crucible_grapple"],
	"stage07/S2B": ["frg_wind_chest", "frg_fireclay_bin"],
	"stage07/S3": ["frg_hammer_guides", "frg_trip_hammer_head", "frg_anvil_block", "frg_strike_test_coupon"],
	"stage08_true/T1": ["frg_firebrick_drying_rack", "frg_annealing_hood", "frg_kiln_shelf_cart"],
	"stage08_true/T2": ["frg_shutdown_lever", "frg_emergency_shutter", "frg_fusible_link_box"],
	"stage08_true/T2B": ["frg_reel_heat_guard", "frg_chain_saddle_foot"],
	"stage08_true/T3": ["frg_core_yoke", "frg_core_inspection_iris", "frg_refractory_crown", "frg_heart_ash_cup", "frg_cooldown_vent_monolith"],
	"stage08_true/T4": ["frg_mother_mold_lower", "frg_mother_mold_upper", "frg_alignment_wedge"],
}

## Legacy generic prop keys that tended to repeat identically across rooms.
## When a room is dressed with bespoke mega props, excess legacy filler is thinned
## so each room maintains generous negative space and crisp character silhouettes.
const THIN_LEGACY_KEYS := {
	"rubble": true, "rubble_dry": true, "rubble_dry_b": true, "rubble_dry_c": true,
	"rock_pile": true, "pipe_valve": true, "beam": true, "beam_bolts": true,
	"beam_narrow": true, "broken_machine": true, "fence": true, "balustrade": true,
	"balustrade_wall": true, "grave_cross": true, "stone_1": true, "stone_2": true,
	"stone_3": true, "stone_4": true, "column": true, "skull_column": true,
	"arch": true, "ruin_tower": true, "gargoyle": true, "fire_vent": true,
	"life_remains": true, "girder_l": true, "girder_r": true,
	"res://assets/env/authored/rubble_stone_hd.png": true,
	"res://assets/env/authored/pipe_valve_hd.png": true,
	"res://assets/env/authored/grave_marker.png": true,
	"res://assets/env/authored/fence.png": true,
	"res://assets/env/authored/iron_arch.png": true,
	"res://assets/env/authored/bone_slag.png": true,
	"res://assets/env/authored/rubble.png": true,
}


static func roster_for(stage_id: String, room_id: String) -> Array:
	var key := "%s/%s" % [stage_id, room_id]
	return ROOM_ROSTERS.get(key, [])


static func is_hanging(prop_id: String) -> bool:
	return HANGING_IDS.has(prop_id)


static func decorate(host: Node2D, stage_id: String, room_id: String, pal: Dictionary,
		spans: Array[Dictionary], outdoors: bool, room_w: float) -> void:
	if host == null or not is_instance_valid(host) or not DensityTextures.hd_enabled:
		return
	var roster := roster_for(stage_id, room_id)
	if roster.is_empty():
		return

	var decor := host.get_node_or_null("Decor") as Node2D
	if decor == null:
		decor = Node2D.new()
		decor.name = "Decor"
		decor.z_index = -2
		host.add_child(decor)

	# Idempotence: remove prior mega dressing if room rebuild re-runs on the same host.
	var old_group := decor.get_node_or_null("MegaProps")
	if old_group != null:
		decor.remove_child(old_group)
		old_group.queue_free()

	var ground_ids: Array[String] = []
	var hang_ids: Array[String] = []
	for raw_id in roster:
		var pid := String(raw_id)
		if is_hanging(pid):
			if not outdoors:
				hang_ids.append(pid)
		else:
			ground_ids.append(pid)

	_thin_redundant_legacy(decor, ground_ids.size())

	var mega_root := Node2D.new()
	mega_root.name = "MegaProps"
	decor.add_child(mega_root)

	var blocked := _collect_blocked_xs(host)
	var plat_rects := _collect_platform_rects(host)
	var decor_by_z := _collect_decor_by_z(host)
	var light: Color = pal.get("shaft_col", Color(0.8, 0.85, 0.9))
	var rear_tint := Color(0.80 + light.r * 0.10, 0.80 + light.g * 0.10, 0.80 + light.b * 0.10)
	var mid_tint := Color(0.90 + light.r * 0.06, 0.90 + light.g * 0.06, 0.90 + light.b * 0.06)

	_place_grounded_props(mega_root, ground_ids, spans, blocked, room_w, rear_tint, mid_tint, plat_rects, decor_by_z)
	if not outdoors and not hang_ids.is_empty():
		var ceiling_spans := _collect_ceiling_spans(host, room_w)
		_place_hanging_props(mega_root, hang_ids, ceiling_spans, room_w, rear_tint)


## Thin excess repeated generic legacy decor so bespoke mega props breathe without wall-to-wall clutter.
## Preserves hero interactables, torches, wind-sway foliage, coolant pump, statues, and factory beams.
static func _thin_redundant_legacy(decor: Node2D, grounded_mega_count: int) -> void:
	var max_per_key := 0 if grounded_mega_count >= 4 else 1
	var seen_counts: Dictionary = {}
	var to_hide: Array[Sprite2D] = []
	for child in decor.get_children():
		var spr := child as Sprite2D
		if spr == null or not spr.has_meta("prop_key"):
			continue
		if spr.has_meta("mega_prop_id"):
			continue
		var key := String(spr.get_meta("prop_key"))
		if not THIN_LEGACY_KEYS.has(key):
			continue
		var count := int(seen_counts.get(key, 0)) + 1
		seen_counts[key] = count
		if count > max_per_key:
			to_hide.append(spr)
	for spr in to_hide:
		spr.visible = false
		spr.remove_from_group("grounded")
		if spr.get_parent() != null:
			spr.get_parent().remove_child(spr)
		spr.queue_free()


## Collect x-intervals around interactables, floor destructibles, truth terminals, and boss spawns
## so mega props NEVER intersect platforms or swallow doors/exits/bosses.
static func _collect_blocked_xs(host: Node2D) -> Array[Vector2]:
	var zones: Array[Vector2] = []
	var props_folder := host.get_node_or_null("Props")
	if props_folder != null:
		for child in props_folder.get_children():
			var n := child as Node2D
			if n == null or n is DisobedienceTrigger or n is GuideArrow:
				continue
			if n is RoomGate or n is LevelExit:
				zones.append(Vector2(n.position.x - 28.0, n.position.x + 28.0))
			elif n is RustyGate or n is ArenaDoor:
				# door_arch.png (32x64) at offset (-8, 0) -> [x-8..x+24]; 8px clearance each side.
				zones.append(Vector2(n.position.x - 16.0, n.position.x + 32.0))
			elif n is EmberNest:
				# BASE_OFFSET=(-16,-20), BASE_SIZE=(48,36) -> [x-16..x+32]; 8px clearance each side.
				zones.append(Vector2(n.position.x - 24.0, n.position.x + 40.0))
			elif n is ForgeHeart:
				# bg_altar_cut (36x40) at offset (-10,-8) -> [x-10..x+26]; 8px clearance each side.
				zones.append(Vector2(n.position.x - 18.0, n.position.x + 34.0))
			elif n is PressurePlate:
				# plate_stone (32x10) at offset (-4,-2) -> [x-4..x+28]; 8px clearance each side.
				zones.append(Vector2(n.position.x - 12.0, n.position.x + 36.0))
			elif n is PurificationShrine:
				# statue_keeper (32x38) at offset (-7,-6) -> [x-7..x+25]; 8px clearance each side.
				zones.append(Vector2(n.position.x - 15.0, n.position.x + 33.0))
			elif n is SocketStation:
				# socket_altar (32x48) at offset (-8,-16) -> [x-8..x+24]; 8px clearance each side.
				zones.append(Vector2(n.position.x - 16.0, n.position.x + 32.0))
			elif n is FilterGear:
				# rust_core (14x14) at offset (-1,-2) -> [x-1..x+13]; 8px clearance each side.
				zones.append(Vector2(n.position.x - 9.0, n.position.x + 21.0))
			elif n is ScrapPile:
				# rubble_a (27x24) at offset (-4,-6) -> [x-4..x+23]; 8px clearance each side.
				zones.append(Vector2(n.position.x - 12.0, n.position.x + 31.0))
			elif n is LoreStele:
				zones.append(Vector2(n.position.x - 20.0, n.position.x + 20.0))
			elif n is EquipmentPickup or n is CorePickup:
				if absf(n.position.y - FLOOR_Y) <= 24.0:
					zones.append(Vector2(n.position.x - 16.0, n.position.x + 16.0))
			elif n is TruthFragmentPickup or n is DestructibleProp:
				if absf(n.position.y - FLOOR_Y) <= 12.0:
					zones.append(Vector2(n.position.x - 20.0, n.position.x + 20.0))
			elif n.name.contains("Nest") or n.name.contains("Stele") \
					or n.name.contains("Terminal") or n.name.contains("Gate") \
					or n.name.contains("Door") or n.name.contains("Shrine") \
					or n.name.contains("Crate") or n.name.contains("Filter"):
				zones.append(Vector2(n.position.x - 24.0, n.position.x + 24.0))
	# Protect boss spawns (whether under Enemies/ or inside BossArena containers) with generous
	# arena-center framing clearance so no mega prop crowds the boss silhouette.
	var boss_stack: Array[Node] = []
	for folder_name in ["Enemies", "Arenas", "Props"]:
		var f := host.get_node_or_null(folder_name)
		if f != null:
			boss_stack.append(f)
	while not boss_stack.is_empty():
		var cur: Node = boss_stack.pop_back()
		for ch in cur.get_children():
			boss_stack.append(ch)
			var e := ch as Node2D
			if e == null or not (e is EnemyBase):
				continue
			if e.name.contains("Boss") or e.name.contains("Mother") \
					or e.name.contains("Executioner") or e.name.contains("Bell") \
					or e.name.contains("Warden") or e.name.contains("Choir") \
					or e.name.contains("Founder") or e.name.contains("Herald") \
					or e.name.contains("Nightmare"):
				var gx := e.global_position.x - host.global_position.x
				zones.append(Vector2(gx - 96.0, gx + 96.0))
	return zones


static func _collect_decor_by_z(host: Node2D) -> Dictionary:
	var by_z: Dictionary = {}
	if host == null:
		return by_z
	var ox := host.global_position.x
	var oy := host.global_position.y
	for unit in SpriteAudit.decor_units(host):
		if unit.has_meta("mega_prop_id") or not unit.visible:
			continue
		var cat := SpriteAudit._category(unit)
		if cat == "hanging" or cat == "waymark":
			continue
		var ez := SpriteAudit.effective_z(unit)
		if ez < -3 or ez > -1:
			continue
		var box := SpriteAudit._unit_aabb(unit)
		if not box.has_area() or box.end.y - oy < FLOOR_Y - 72.0:
			continue
		var rect := Rect2(box.position.x - ox, box.position.y - oy, box.size.x, box.size.y)
		if not by_z.has(ez):
			var hard_arr: Array[Rect2] = []
			var wall_arr: Array[Rect2] = []
			by_z[ez] = {"hard": hard_arr, "wall": wall_arr}
		var bucket := by_z[ez] as Dictionary
		if cat == "wall_plate":
			(bucket["wall"] as Array[Rect2]).append(rect)
		else:
			(bucket["hard"] as Array[Rect2]).append(rect)
	return by_z


static func _collect_platform_rects(host: Node2D) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var plats := host.get_node_or_null("Platforms")
	if plats != null:
		for child in plats.get_children():
			var sp := child as SolidPlatform
			if sp == null:
				continue
			var nm := String(sp.name)
			if nm.begins_with("Floor") or nm.begins_with("Ceiling") or nm.begins_with("Wall") or nm.begins_with("Pit"):
				continue
			if sp.position.y < FLOOR_Y - 2.0 and sp.position.y >= FLOOR_Y - 128.0:
				rects.append(Rect2(sp.position.x - 6.0, sp.position.y, sp.size.x + 12.0, sp.size.y))
	return rects


static func _collect_ceiling_spans(host: Node2D, room_w: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var plats := host.get_node_or_null("Platforms")
	if plats != null:
		for child in plats.get_children():
			var sp := child as SolidPlatform
			if sp != null and String(sp.name).begins_with("Ceiling") and sp.size.x >= 48.0:
				out.append({
					"x0": sp.position.x + 40.0,
					"x1": sp.position.x + sp.size.x - 40.0,
					"y": sp.position.y + sp.size.y,
				})
	if out.is_empty():
		out.append({"x0": 72.0, "x1": maxf(160.0, room_w - 72.0), "y": 0.0})
	return out


static func _place_grounded_props(parent: Node2D, ids: Array[String], spans: Array[Dictionary],
		blocked: Array[Vector2], room_w: float, rear_tint: Color, mid_tint: Color,
		plat_rects: Array[Rect2] = [], decor_by_z: Dictionary = {}) -> void:
	if ids.is_empty() or spans.is_empty():
		return

	# Build usable grounded segments trimmed safely away from room walls and pit edges.
	var usable: Array[Dictionary] = []
	var total_len := 0.0
	for seg in spans:
		var x0 := maxf(float(seg["x0"]) + 36.0, 68.0)
		var x1 := minf(float(seg["x1"]) - 36.0, room_w - 68.0)
		if x1 - x0 >= 32.0:
			usable.append({"x0": x0, "x1": x1, "len": x1 - x0})
			total_len += (x1 - x0)
	if usable.is_empty():
		for seg in spans:
			var x0 := float(seg["x0"]) + 16.0
			var x1 := float(seg["x1"]) - 16.0
			if x1 > x0 + 8.0:
				usable.append({"x0": x0, "x1": x1, "len": x1 - x0})
				total_len += (x1 - x0)
	if usable.is_empty() or total_len <= 1.0:
		return

	var placed_by_z: Dictionary = {}
	for z_key in [-1, -2, -3]:
		var empty_rects: Array[Rect2] = []
		placed_by_z[z_key] = empty_rects

	var n := ids.size()
	var items: Array[Dictionary] = []
	for i in n:
		var pid := ids[i]
		var path := MEGA_ROOT + pid + ".png"
		var tex := DensityTextures.load_texture(path)
		if tex == null:
			continue
		var w := float(tex.get_width())
		var h := float(tex.get_height())
		var target_dist := ((float(i) + 0.5) / float(n)) * total_len
		items.append({
			"pid": pid,
			"path": path,
			"tex": tex,
			"w": w,
			"h": h,
			"target": target_dist,
			"is_rear": h >= 96.0,
			"idx": i,
		})

	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ar := bool(a["is_rear"])
		var br := bool(b["is_rear"])
		if ar != br:
			return ar
		var aw := float(a["w"])
		var bw := float(b["w"])
		if not is_equal_approx(aw, bw):
			return aw > bw
		return int(a["idx"]) < int(b["idx"])
	)

	var empty_decor: Array[Rect2] = []
	for item in items:
		var pid := String(item["pid"])
		var path := String(item["path"])
		var tex := item["tex"] as Texture2D
		var w := float(item["w"])
		var h := float(item["h"])
		var half_w := w * 0.5
		var target_dist := float(item["target"])
		var is_rear := bool(item["is_rear"])
		var base_x := _target_x_for_dist(target_dist, usable)
		var z_order: Array = [-3, -2, -1] if is_rear else [-1, -2, -3]

		var best_z := int(z_order[0])
		var best_x := base_x
		var best_pen := INF

		for z_idx in z_order.size():
			var z_cand := int(z_order[z_idx])
			var z_bias := float(z_idx) * 1.0
			var bucket := decor_by_z.get(z_cand, {}) as Dictionary
			var hard_decor := bucket.get("hard", empty_decor) as Array[Rect2]
			var wall_decor := bucket.get("wall", empty_decor) as Array[Rect2]
			var z_best_pen := INF

			for seg in usable:
				var sx0 := float(seg["x0"])
				var sx1 := float(seg["x1"])
				var smin := minf(sx0 + minf(half_w * 0.5, (sx1 - sx0) * 0.35), (sx0 + sx1) * 0.5)
				var smax := maxf(sx1 - minf(half_w * 0.5, (sx1 - sx0) * 0.35), (sx0 + sx1) * 0.5)
				var x := smin
				while x < smax:
					var pen := _placement_penalty(x, w, h, base_x, z_cand, z_bias,
							plat_rects, blocked, hard_decor, wall_decor, placed_by_z, decor_by_z)
					if pen < z_best_pen:
						z_best_pen = pen
					if pen < best_pen:
						best_pen = pen
						best_x = x
						best_z = z_cand
					x += 4.0
				for edge_x in [smax, clampf(base_x, smin, smax)]:
					var pen := _placement_penalty(edge_x, w, h, base_x, z_cand, z_bias,
							plat_rects, blocked, hard_decor, wall_decor, placed_by_z, decor_by_z)
					if pen < z_best_pen:
						z_best_pen = pen
					if pen < best_pen:
						best_pen = pen
						best_x = edge_x
						best_z = z_cand
			if z_best_pen < 1.0:
				break

		var chosen_rect := Rect2(best_x - half_w, FLOOR_Y - h, w, h)
		(placed_by_z[best_z] as Array[Rect2]).append(chosen_rect)

		var spr := Sprite2D.new()
		spr.name = "Mega_" + pid
		spr.texture = tex
		spr.centered = false
		spr.texture_filter = DensityTextures.preferred_canvas_filter()
		spr.scale = Vector2.ONE
		var pinned := Vector2(roundf(best_x), FLOOR_Y)
		var opaque_bottom := Level01Env.opaque_bottom_px(tex)
		var land := float(opaque_bottom + 1)
		spr.position = Vector2(roundf(pinned.x - half_w), pinned.y - land)
		spr.z_as_relative = false
		spr.z_index = best_z
		spr.self_modulate = rear_tint if best_z <= -3 else mid_tint
		spr.set_meta("feet", pinned)
		spr.set_meta("foot_anchor", "bottom_center")
		spr.set_meta("opaque_bottom", opaque_bottom)
		spr.set_meta("prop_key", path)
		spr.set_meta("mega_prop_id", pid)
		spr.add_to_group("grounded")
		parent.add_child(spr)


static func _target_x_for_dist(target_dist: float, usable: Array[Dictionary]) -> float:
	var acc := 0.0
	var base_x := (float(usable[0]["x0"]) + float(usable[0]["x1"])) * 0.5
	for seg in usable:
		var slen := float(seg["len"])
		if acc + slen >= target_dist:
			base_x = float(seg["x0"]) + (target_dist - acc)
			break
		acc += slen
		base_x = float(seg["x1"])
	return base_x


static func _placement_penalty(cx: float, w: float, h: float, base_x: float,
		z_cand: int, z_bias: float, plat_rects: Array[Rect2], blocked: Array[Vector2],
		hard_decor: Array[Rect2], wall_decor: Array[Rect2], placed_by_z: Dictionary,
		decor_by_z: Dictionary = {}) -> float:
	var half_w := w * 0.5
	var prop_box := Rect2(cx - half_w, FLOOR_Y - h, w, h)
	var prop_area := maxf(w * h, 1.0)
	var pen := 0.0

	for pr in plat_rects:
		var ov := LevelSanity._overlap(prop_box, pr)
		if ov.x > 2.0 and ov.y > 2.0:
			var ratio := (ov.x * ov.y) / prop_area
			if ratio >= 0.22:
				pen += 5000.0 + ratio * 1000.0
			else:
				pen += 120.0 + ratio * 400.0

	var p0 := cx - half_w
	var p1 := cx + half_w
	for bz in blocked:
		var ov := minf(p1, bz.y) - maxf(p0, bz.x)
		if ov > 0.0:
			pen += 3000.0 + ov * 10.0

	for dr in hard_decor:
		var ov := LevelSanity._overlap(prop_box, dr)
		if ov.x > 2.0 and ov.y > 2.0:
			var min_a := maxf(minf(prop_area, dr.get_area()), 1.0)
			var r := (ov.x * ov.y) / min_a
			if r >= 0.24:
				pen += 2000.0 + r * 400.0
			else:
				pen += r * 40.0

	for wr in wall_decor:
		var ov := LevelSanity._overlap(prop_box, wr)
		if ov.x > 2.0 and ov.y > 2.0:
			var min_a := maxf(minf(prop_area, wr.get_area()), 1.0)
			var r := (ov.x * ov.y) / min_a
			if r >= 0.24:
				pen += 1500.0 + r * 300.0
			else:
				pen += r * 20.0

	var same_placed := placed_by_z[z_cand] as Array[Rect2]
	for mr in same_placed:
		var ov := LevelSanity._overlap(prop_box, mr)
		if ov.x > 2.0 and ov.y > 2.0:
			var min_a := maxf(minf(prop_area, mr.get_area()), 1.0)
			var r := (ov.x * ov.y) / min_a
			if r >= 0.22:
				pen += 2500.0 + r * 500.0
			else:
				pen += 80.0 + r * 200.0
		elif prop_box.position.y < mr.end.y and mr.position.y < prop_box.end.y:
			var gap := maxf(0.0, maxf(prop_box.position.x - mr.end.x, mr.position.x - prop_box.end.x))
			if gap < 8.0:
				pen += (8.0 - gap) * 1.5

	var other_zs: Array[int] = []
	for oz in [-1, -2, -3]:
		if oz == z_cand:
			continue
		other_zs.append(oz)
		var other_placed := placed_by_z[oz] as Array[Rect2]
		for mr in other_placed:
			var ov := LevelSanity._overlap(prop_box, mr)
			if ov.x > 2.0 and ov.y > 2.0:
				var min_a := maxf(minf(prop_area, mr.get_area()), 1.0)
				var r := (ov.x * ov.y) / min_a
				if r >= 0.25:
					pen += (35.0 + r * 120.0) * (1.4 if absi(oz - z_cand) == 1 else 1.0)

	# Hard 3-layer stack guard across both MegaProps (placed_by_z) and legacy decor (hard + wall).
	var oz_a := other_zs[0]
	var oz_b := other_zs[1]
	var hits_a: Array[Rect2] = []
	for mr in (placed_by_z[oz_a] as Array[Rect2]):
		var inter := prop_box.intersection(mr)
		if inter.size.x > 4.0 and inter.size.y > 4.0:
			hits_a.append(inter)
	var bucket_a := decor_by_z.get(oz_a, {}) as Dictionary
	for dr in (bucket_a.get("hard", []) as Array):
		var inter := prop_box.intersection(dr as Rect2)
		if inter.size.x > 4.0 and inter.size.y > 4.0:
			hits_a.append(inter)
	for wr in (bucket_a.get("wall", []) as Array):
		var inter := prop_box.intersection(wr as Rect2)
		if inter.size.x > 4.0 and inter.size.y > 4.0:
			hits_a.append(inter)

	var three_stack := false
	if not hits_a.is_empty():
		var bucket_b := decor_by_z.get(oz_b, {}) as Dictionary
		for list_b in [placed_by_z[oz_b], bucket_b.get("hard", []), bucket_b.get("wall", [])]:
			for rb in (list_b as Array):
				var inter_b := prop_box.intersection(rb as Rect2)
				if inter_b.size.x <= 4.0 or inter_b.size.y <= 4.0:
					continue
				for ia in hits_a:
					var i3 := ia.intersection(inter_b)
					if i3.size.x > 4.0 and i3.size.y > 4.0:
						three_stack = true
						break
				if three_stack:
					break
			if three_stack:
				break
	if three_stack:
		pen += 2800.0

	pen += absf(cx - base_x) * 0.002 + z_bias
	return pen


static func _place_hanging_props(parent: Node2D, ids: Array[String], ceiling_spans: Array[Dictionary],
		room_w: float, tint: Color) -> void:
	if ids.is_empty() or ceiling_spans.is_empty():
		return
	var usable: Array[Dictionary] = []
	var total_len := 0.0
	for seg in ceiling_spans:
		var x0 := maxf(float(seg["x0"]), 76.0)
		var x1 := minf(float(seg["x1"]), room_w - 76.0)
		if x1 - x0 >= 32.0:
			usable.append({"x0": x0, "x1": x1, "y": float(seg["y"]), "len": x1 - x0})
			total_len += (x1 - x0)
	if usable.is_empty() or total_len <= 1.0:
		return

	var n := ids.size()
	for i in n:
		var pid := ids[i]
		var path := MEGA_ROOT + pid + ".png"
		var tex := DensityTextures.load_texture(path)
		if tex == null:
			continue
		var frac := (float(i) + 0.5) / float(n)
		var target_dist := frac * total_len
		var acc := 0.0
		var chosen: Dictionary = usable[0]
		var cx := (float(chosen["x0"]) + float(chosen["x1"])) * 0.5
		for seg in usable:
			var slen := float(seg["len"])
			if acc + slen >= target_dist:
				chosen = seg
				cx = float(seg["x0"]) + (target_dist - acc)
				break
			acc += slen
			chosen = seg
			cx = float(seg["x1"])
		var top_y := float(chosen["y"])
		var w := float(tex.get_width())
		var spr := Sprite2D.new()
		spr.name = "MegaHang_" + pid
		spr.texture = tex
		spr.centered = false
		spr.texture_filter = DensityTextures.preferred_canvas_filter()
		spr.scale = Vector2.ONE
		var top_pt := Vector2(roundf(cx), roundf(top_y))
		spr.position = Vector2(roundf(top_pt.x - w * 0.5), top_pt.y)
		spr.z_as_relative = false
		spr.z_index = -3
		spr.self_modulate = tint
		spr.set_meta("hang_top", top_pt)
		spr.set_meta("prop_key", path)
		spr.set_meta("mega_prop_id", pid)
		parent.add_child(spr)
