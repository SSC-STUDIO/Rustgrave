extends TestCase

const Hall := preload("res://scripts/visuals/campaign_hall.gd")


func test_scenery_loads_with_bound_materials_and_independent_machinery() -> void:
	var seen := {}
	for n in Hall.SETS:
		var hall := Hall.new()
		var theme := "industrial" if n <= 6 else ("undercroft" if n <= 11 else ("cathedral" if n <= 16 else ("belltower" if n <= 21 else "forge")))
		hall.install(n, Stage3DBackdrop.BIOME_CONFIG[theme], false)
		var root := hall.get_child(0)
		ok(not seen.has(root.name))
		seen[root.name] = true
		ok(root.get_child_count() > 0)
		for part: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			for i in part.mesh.get_surface_count():
				ok(part.get_surface_override_material(i) != null, "%d %s material %d" % [n, part.name, i])
		var slider := root.get_node_or_null("Sluice") as Node3D
		var wheel := root.get_node_or_null("Rotor") as Node3D
		hall.power(0)
		hall.advance(1.0)
		if wheel:
			eq(wheel.rotation.z, 0.0)
		var home := slider.position.y if slider else 0.0
		hall.power(1)
		hall.advance(1.0)
		if wheel:
			ok(wheel.rotation.z > 0.0)
		if slider:
			ok(slider.position.y > home)
			hall.power(0)
			eq(slider.position.y, home)
		hall.free()
	eq(seen.size(), 25)
