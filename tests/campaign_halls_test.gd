extends TestCase

const Hall := preload("res://scripts/visuals/campaign_hall.gd")


func test_scenery_loads_with_bound_materials_and_independent_machinery() -> void:
	var seen := {}
	for n in Hall.SETS:
		var hall := Hall.new()
		var route := preload("res://scripts/data/campaign_route.gd")
		var zone := route.section_index(n) if n <= 25 else route.Side.district(n - 25)
		var theme: String = ["industrial", "undercroft", "cathedral", "belltower", "forge"][zone]
		hall.install(n, Stage3DBackdrop.BIOME_CONFIG[theme], false)
		var root := hall.get_child(0)
		eq(String(root.name), Hall.SETS[n], "room model has no panorama dependency")
		for child in hall.get_children():
			ok(not child is MeshInstance3D, "no full-screen quad behind the machinery")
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
	eq(seen.size(), 50)
