extends "res://tests/fixtures/title_world_case.gd"
## title_vault_adversarial_test.gd
##
## Adversarial stress tests for Phase 2 FarVault & FarHaze:
## 1. Zero PointLight2D nodes added by FarVault and FarHaze.
## 2. TitleWorld.light_count() <= 8 across all variants (cold, act1..4, give, keep, snuff).
## 3. TitleWorld.node_count() <= 150 across all variants.
## 4. FarVault parallax depth is strictly -0.45 (< HallFar -0.30, and < FarHaze -0.42).
## 5. world.prop_nodes().size() == 7 (_heat_props is unpolluted).
## 6. All window and shaft dimensions are valid.
## 7. Extreme pointer / parallax stress (rapid shaking at limits [-1, 1], out-of-bounds, max zoom push):
##    finite layer positions within the parallax limits.
## 8. Intro camera dolly with stress interruptions and rapid skip idempotence.

const FarVaultScript := preload("res://scripts/ui/title_far_vault.gd")
const FarHazeScript := preload("res://scripts/ui/title_far_haze.gd")


# -----------------------------------------------------------------------------------------
# Test 1: FarVault Standalone & In-Scene Zero-Light Contract
# -----------------------------------------------------------------------------------------
func test_far_vault_standalone_and_in_scene_zero_lights() -> void:
	# 1. Standalone instance
	var vault := FarVaultScript.new()
	eq(vault.get_child_count(), 0, "Standalone FarVault has exactly 0 children")
	var standalone_lights := vault.find_children("*", "PointLight2D", true, false)
	eq(standalone_lights.size(), 0, "Standalone FarVault has 0 PointLight2D nodes")
	vault.free()

	# 2. In TitleWorld across variants: cold, act2, keep, snuff
	var variants_to_test: Array[String] = ["cold", "act2", "keep", "snuff"]
	for v in variants_to_test:
		var world := _make_world(_state(v))
		await flush(2)
		var fv := world.far_vault()
		ok(fv != null, "%s: far_vault() returns valid node" % v)
		eq(fv.get_child_count(), 0, "%s: FarVault node in TitleWorld has 0 children" % v)
		var lights := fv.find_children("*", "PointLight2D", true, false)
		eq(lights.size(), 0, "%s: FarVault adds strictly 0 PointLight2D instances" % v)
		await _free_world(world)


# -----------------------------------------------------------------------------------------
# Test 2: Node and Light Budgets across ALL Variants
# -----------------------------------------------------------------------------------------
func test_node_and_light_budgets_across_all_variants() -> void:
	for v in _all_variants():
		var world := _make_world(_state(v))
		await flush(2)
		var lc := world.light_count()
		ok(lc <= TitleWorld.MAX_LIGHTS, "%s: light_count() (%d) <= MAX_LIGHTS (%d)" % [v, lc, TitleWorld.MAX_LIGHTS])
		var all_lights := world.find_children("*", "PointLight2D", true, false)
		ok(all_lights.size() <= TitleWorld.MAX_LIGHTS, "%s: actual PointLight2D count (%d) <= 8" % [v, all_lights.size()])

		var nc := world.node_count()
		ok(nc <= 150, "%s: node_count() (%d) strictly <= 150 budget" % [v, nc])
		var tree_nodes: int = world.find_children("*", "", true, false).size() + 1
		ok(tree_nodes <= 150, "%s: total descendant nodes (%d) <= 150" % [v, tree_nodes])
		await _free_world(world)


# -----------------------------------------------------------------------------------------
# Test 3: Strict Parallax Depth Ordering
# -----------------------------------------------------------------------------------------
func test_parallax_depth_hierarchy_strictly_layered() -> void:
	var world := _make_world(_state("act2"))
	await flush(2)
	var vault := world.far_vault()
	ok(vault != null, "far_vault() exists")

	var hall_far := world.get_node_or_null("HallFar") as Node2D
	ok(hall_far != null, "HallFar exists")

	var haze := world.get_node_or_null("FarHaze") as Node2D
	ok(haze != null, "FarHaze exists")

	var d_vault: float = world.parallax_depth(vault)
	var d_haze: float = world.parallax_depth(haze)
	var d_hall: float = world.parallax_depth(hall_far)

	almost(d_vault, -0.45, 0.001, "FarVault parallax depth is strictly -0.45")
	almost(d_haze, -0.42, 0.001, "FarHaze parallax depth is strictly -0.42")
	almost(d_hall, -0.30, 0.001, "HallFar parallax depth is strictly -0.30")

	ok(d_vault < d_haze, "FarVault is deeper than FarHaze: -0.45 < -0.42")
	ok(d_haze < d_hall, "FarHaze is deeper than HallFar: -0.42 < -0.30")
	ok(d_vault < d_hall, "FarVault is strictly deeper than HallFar: -0.45 < -0.30")

	ok(world.parallax_layers().has(vault), "FarVault is present in parallax_layers()")
	ok(world.parallax_layers().has(haze), "FarHaze is present in parallax_layers()")
	ok(world.parallax_layers().has(hall_far), "HallFar is present in parallax_layers()")

	await _free_world(world)


# -----------------------------------------------------------------------------------------
# Test 4: Prop Nodes Unpolluted (Size strictly 7)
# -----------------------------------------------------------------------------------------
func test_heat_props_unpolluted_and_size_strictly_seven() -> void:
	var check_variants: Array[String] = ["cold", "act2", "keep", "snuff"]
	for v in check_variants:
		var world := _make_world(_state(v))
		await flush(2)
		var props := world.prop_nodes()
		eq(props.size(), 7, "%s: prop_nodes().size() == 7" % v)
		var vault := world.far_vault()
		ok(not props.has(vault), "%s: FarVault is NOT in prop_nodes()" % v)
		var haze := world.get_node("FarHaze")
		ok(not props.has(haze), "%s: FarHaze is NOT in prop_nodes()" % v)

		# Verify the 7 expected props
		var names: Array[String] = []
		for p in props:
			names.append(String(p.name))
		names.sort()
		var expected: Array[String] = ["Banner0", "Banner1", "Braziers", "Crucible", "Ghosts", "Hammer", "SwordChain"]
		eq(names, expected, "%s: prop_nodes contains exactly the 7 expected heat-reacting props" % v)
		await _free_world(world)


# -----------------------------------------------------------------------------------------
# Test 5: FarVault window and shaft geometry
# -----------------------------------------------------------------------------------------
func test_far_vault_geometry_uses_valid_windows_and_shafts() -> void:
	var plate := FarVaultScript.PLATE
	var image := FarVaultScript.VAULT.get_image()
	ok(image != null, "远厅彩窗随游戏打包")
	if image == null:
		return
	var scale_px := Vector2(image.get_size()) / plate.size
	for window in FarVaultScript.WINDOWS:
		# Sample the pane between the mullions just above each shaft, then the masonry beside it.
		var sill := Vector2(window[0], window[2])
		var pane := sill + Vector2(float(window[3]) * 0.25, -5.0)
		var stone := pane + Vector2(float(window[3]) * 0.55, 0.0)
		var glass := image.get_pixelv(Vector2i((pane - plate.position) * scale_px))
		var jamb := image.get_pixelv(Vector2i((stone - plate.position) * scale_px))
		ok(glass.g > jamb.g + 0.12, "光束从透光的窗格下方出发 %s" % sill)
		ok(float(window[3]) > 0.0, "window has positive width")
		ok(float(window[2]) > float(window[1]), "sill sits below the window top")
	for shaft in FarVaultScript.SHAFTS:
		ok(int(shaft[0]) in range(FarVaultScript.WINDOWS.size()), "shaft starts at a window")
		ok(float(shaft[2]) > 0.0, "shaft reaches into the vault")
		ok(float(shaft[3]) > 0.0 and float(shaft[4]) > 0.0, "shaft has positive width")
	for mote in FarVaultScript.MOTES:
		ok(int(mote[0]) in range(FarVaultScript.SHAFTS.size()), "dust mote follows an authored shaft")


# -----------------------------------------------------------------------------------------
# Test 6: Extreme Pointer & Parallax Stress Test
# -----------------------------------------------------------------------------------------
func test_extreme_pointer_and_parallax_stress() -> void:
	var world := _make_world(_state("act2"))
	await flush(2)

	var vault := world.far_vault()
	ok(vault != null, "FarVault is valid")

	# Test extreme out-of-bounds pointer clamping
	world.set_pointer(Vector2(9999.0, -9999.0))
	eq(world._pointer, Vector2(1.0, -1.0), "Pointer clamped to limits [1, -1]")
	world.set_pointer(Vector2(-12345.0, 54321.0))
	eq(world._pointer, Vector2(-1.0, 1.0), "Pointer clamped to limits [-1, 1]")

	# Rapid violent shaking between extreme diagonal limits with max pushes
	var shake_coords: Array[Vector2] = [
		Vector2(-1.0, -1.0),
		Vector2(1.0, 1.0),
		Vector2(-1.0, 1.0),
		Vector2(1.0, -1.0),
		Vector2(0.0, 0.0),
		Vector2(-0.8, -0.6),
		Vector2(0.9, 0.7),
		Vector2(-1.0, 0.0),
		Vector2(1.0, 0.0),
		Vector2(0.0, -1.0),
		Vector2(0.0, 1.0)
	]

	# Stress run over 120 iterations
	for i in 120:
		var target: Vector2 = shake_coords[i % shake_coords.size()]
		world.set_pointer(target)
		if i % 15 == 0:
			world.enter_push(12.0, 0.2)
		if i % 8 == 0:
			world.nudge(3.0)

		# Step world simulation with varying delta
		var dt: float = 0.016 if i % 2 == 0 else 0.033
		world._process(dt)

		# Verify finite subpixel positions across ALL parallax layers
		for layer in world.parallax_layers():
			var pos: Vector2 = layer.position
			ok(not is_nan(pos.x) and not is_inf(pos.x), "Frame %d: layer %s pos.x is finite" % [i, layer.name])
			ok(not is_nan(pos.y) and not is_inf(pos.y), "Frame %d: layer %s pos.y is finite" % [i, layer.name])

		# Specific check for FarVault: within reasonable parallax envelope
		var v_pos: Vector2 = vault.position
		ok(absf(v_pos.x) < 40.0, "Frame %d: FarVault X offset within [-40, 40] (got %.1f)" % [i, v_pos.x])
		ok(absf(v_pos.y) < 40.0, "Frame %d: FarVault Y offset within [-40, 40] (got %.1f)" % [i, v_pos.y])

	await _free_world(world)


# -----------------------------------------------------------------------------------------
# Test 7: Intro Dolly with Stress Interruption & Rapid Skip Idempotence
# -----------------------------------------------------------------------------------------
func test_intro_dolly_with_stress_interruption_and_skip() -> void:
	var world := _make_world(_state("act2"))
	await flush(2)

	# 1. Start intro, inject extreme pointer & nudges mid-flight, then skip
	world.play_intro(0.16)
	eq(world._dolly, TitleWorld.DOLLY_FROM, "Intro started with _dolly == DOLLY_FROM")

	for i in 20:
		world.set_pointer(Vector2(sin(float(i)), cos(float(i))))
		if i == 5:
			world.nudge(2.0)
		world._process(0.02)
		for layer in world.parallax_layers():
			ok(is_finite(layer.position.x) and is_finite(layer.position.y), "Mid-dolly frame %d: layer %s pos finite" % [i, layer.name])

	# Mid-flight skip
	world.skip_intro()
	eq(world._dolly, Vector2.ZERO, "Immediate skip: _dolly zeroed")
	ok(world._intro_level >= 1.0, "Immediate skip: intro level restored")
	for layer in world.parallax_layers():
		ok(is_finite(layer.position.x) and is_finite(layer.position.y), "Post-skip: layer %s pos finite" % layer.name)

	# 2. Stress rapid skip_intro invocations (10 back-to-back skips in one frame)
	for i in 10:
		world.skip_intro()
		eq(world._dolly, Vector2.ZERO, "Repeated skip %d keeps _dolly at ZERO" % i)

	# 3. Repeated play_intro -> skip_intro cycles
	for cycle in 5:
		world.play_intro(0.1)
		world._process(0.05)
		world.skip_intro()
		eq(world._dolly, Vector2.ZERO, "Cycle %d: skip_intro zeroes _dolly" % cycle)
		for layer in world.parallax_layers():
			ok(is_finite(layer.position.x) and is_finite(layer.position.y), "Cycle %d: layer %s pos finite" % [cycle, layer.name])

	await _free_world(world)


# -----------------------------------------------------------------------------------------
# Test 8: FarHaze Upward Bounce Parameters & Budgets
# -----------------------------------------------------------------------------------------
func test_far_haze_bounce_parameters_and_budgets() -> void:
	var haze := FarHazeScript.new()
	eq(haze.get_child_count(), 0, "FarHaze has 0 children")
	var lights := haze.find_children("*", "PointLight2D", true, false)
	eq(lights.size(), 0, "FarHaze adds strictly 0 PointLight2D instances")

	# The bounce spans the lower background with a fine gradient.
	almost(FarHazeScript.BOUNCE_TOP_Y, 180.0, 0.001)
	almost(FarHazeScript.BOUNCE_BOTTOM_Y, 340.0, 0.001)
	ok(FarHazeScript.BOUNCE_BANDS >= 16, "bounce uses a fine gradient")

	haze.free()


func test_far_hall_uses_the_same_cutout_at_hd_and_4k() -> void:
	var original_density := DensityTextures.world_density
	for density in [4, 6]:
		DensityTextures.set_world_density(density)
		var tex := DensityTextures.load_texture("res://assets/title/hall_far.png")
		ok(tex != null, "the far wall is available at density %d" % density)
		if tex == null:
			continue
		eq(tex.get_size(), Vector2(704, 368), "the wall keeps its parallax coordinates")
		var plate := DensityTextures.logical_image(tex)
		ok(plate.get_pixel(355, 133).a < 0.65, "the main arch opens onto the vault")
		ok(plate.get_pixel(265, 152).a > 0.95, "the left jamb remains solid")
	DensityTextures.set_world_density(original_density)
