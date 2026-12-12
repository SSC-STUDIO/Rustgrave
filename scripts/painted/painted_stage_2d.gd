extends Node2D
## Detached depth planes use a fraction of camera travel. Connected supports,
## decking, platforms and handrails always share the exact collision transform.
const Definition := preload("room_definition.gd")
const ROOT := "res://assets/painted/rooms/"
const GLOW := preload("mechanism_art/glow.png")
const DISTANT := preload("res://assets/shaders/painted/distant.gdshader")
const DRAFT := preload("res://assets/painted/rooms/draft.png")
const WATER := preload("res://assets/shaders/painted/basin.gdshader")
const BREEZE := preload("res://assets/shaders/painted/breath.gdshader")
const TONES := {"A1":Color("f48b44"),"A9":Color("54bbbe"),"A14":Color("e8b971")}
var layers: Array[Node2D] = []
var rates: Array[float] = []
var room: String
var spec: Dictionary
var base: String
var floor_y: float
var water: Sprite2D
var wet := 0.0
var splash_at := -1.0
var drained := false
var valve: Sprite2D
var tags: Array[Sprite2D] = []
var cast := preload("mechanism_art/flywheel.png")
class Bearing extends StaticBody2D:
	var skin := "stone"

var horizon := preload("depth_motion.gd").new()
var plate: Sprite2D
var phase := 0.0
var glow_items: Array[Sprite2D] = []
var lights: Array[PointLight2D] = []
var shadow: Sprite2D
var hero_light: PointLight2D
var beam_glow: Sprite2D
var dust: Node2D
var deck_normal: Texture2D
var camera_x := 0.0
var dynamic_light := true
var focal_light: PointLight2D
var emphasis := 0.0
var _mat_add := CanvasItemMaterial.new()
var _mat_sub := CanvasItemMaterial.new()
var _low := false

func layer(label: String, depth: int, ratio := 1.0) -> Node2D:
	var group := Node2D.new()
	group.name = label
	group.z_index = depth
	add_child(group)
	layers.append(group)
	rates.append(ratio)
	return group

func place(parent: Node2D, key: String, x: float, bottom: float, width: float,
		height := 0.0, tint := Color.WHITE) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = key
	sprite.texture = load(ROOT+key+".webp")
	var dims := sprite.texture.get_size()
	if height <= 0.0:
		height = width * dims.y / dims.x
	sprite.scale = Vector2(width,height)/dims
	sprite.position = Vector2(x,bottom-height*0.5)
	sprite.modulate = tint
	parent.add_child(sprite)
	return sprite

func glow(parent: Node2D, center: Vector2, size: Vector2, color: Color, amount: float) -> Sprite2D:
	var spot := Sprite2D.new()
	spot.texture = GLOW
	spot.position = center
	spot.material = _mat_add
	spot.modulate = Color(color,amount)
	spot.scale = size/GLOW.get_size()
	spot.set_meta("base_alpha",amount)
	parent.add_child(spot)
	glow_items.append(spot)
	return spot

func lamp(where: Vector2, color: Color, strength: float, radius: float) -> PointLight2D:
	var source := PointLight2D.new()
	source.texture = GLOW
	source.texture_scale = radius*2.0/GLOW.get_width()
	source.position = where
	source.color = color
	source.height = 35
	source.energy = strength
	source.range_z_min = -8
	source.set_meta("power",strength)
	source.shadow_enabled = not _low and lights.size() < 3
	source.shadow_color = Color(0,0,0,.68)
	source.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	add_child(source)
	lights.append(source)
	return source

func build(id: String) -> void:
	room = id
	spec = Definition.DATA[id]
	floor_y = float(spec.y)
	base = "ground"+room.substr(1)
	_low = int(Settings.value(&"stage_quality",0)) != 0
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mat_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_mat_sub.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	var surface_id:String = {"iron":"a1","water":"a9","glass":"a14"}[spec.kit]
	deck_normal = load(ROOT+surface_id+"_relief.webp")
	var deep := layer(spec.landmark,-40,.29)
	# 640 visible + 384 * .29 parallax + bleed. Crop sky and cellar per
	# composition. Never scale one axis independently of the other.
	plate = place(deep,room.to_lower()+"_depth",381,0,768)
	var crop := float({"A1":3,"A9":110,"A14":5}.get(room,spec.get("crop",0)))
	plate.position.y = plate.texture.get_height()*plate.scale.y*.5-crop
	var sky := ShaderMaterial.new()
	sky.shader = DISTANT
	sky.set_shader_parameter("scene",int(id.substr(1)) if id.begins_with("A") else -int(id.substr(1)))
	sky.set_shader_parameter("draft",DRAFT)
	plate.material = sky
	deep.add_child(horizon)
	horizon.position = Vector2(-3.,-crop)
	horizon.setup(id)
	if spec.has("profile"):
		preload("foundry_set.gd").build(self)
	else:
		_sample_set()
	shadow = Sprite2D.new()
	shadow.texture = GLOW
	shadow.scale = Vector2(49,6)/GLOW.get_size()
	shadow.z_index = -1
	shadow.modulate = Color(0,0,0,.87)
	add_child(shadow)
	hero_light = lamp(Vector2.ZERO,Color("ffe1b8"),.92,97)
	if room=="A14":
		focal_light = lamp(Vector2(535,180),Color("ffb663"),1.2,194)
		lamp(Vector2(805,140),Color("b5ceff"),.36,216)
	dust = Motes.new()
	dust.z_index = 3
	add_child(dust)
	dust.call("seed_room",id,55 if _low else 118)

func _sample_set() -> void:
	var rear := layer("远层支廊",-33,.56)
	var kit := str(spec.kit)
	var pitch := [0,287,735,898] if room=="A1" else ([28,237,732,896] if room=="A9" else [35,244,781,870])
	for x in pitch:
		place(rear,kit+"_pier",x,278,62,315,Color(.46,.52,.63))
	if room=="A1":
		place(rear,base+"_footing",420,328,908,75,Color(.36,.42,.54))
		place(rear,base+"_rail",420,259,906,21,Color(.41,.48,.61))
	else:
		# The far maintenance walk stops on either side of the discharge.
		for section in [Vector2(115,290),Vector2(720,320)]:
			place(rear,base+"_footing",section.x,337,section.y,84,Color(.33,.39,.49))
			place(rear,base+"_rail",section.x,259,section.y,21,Color(.38,.45,.58))
	var works := layer("工事与祭器",-25,.56)
	match room:
		"A1":
			for x in [40,246,763]:
				place(works,"coffins",x,257,75,46,Color(.7,.71,.78))
			for x in [8,313,854]:
				place(works,"iron_pipe",x,257,41,300,Color(.55,.62,.75))
		"A9":
			for x in [58,752,837]:
				place(works,"water_pipe",x,263,64,297,Color(.54,.67,.7))
			place(works,"water_gauge",210,265,19,132,Color(.88,.9,.8))
			place(works,"rubble",706,258,106,57,Color(.6,.75,.73))
		"A14":
			for x in [90,847]:
				place(works,"glass_angel",x,258,58,223,Color(.75,.78,.96))
			for x in [193]:
				place(works,"glass_saint",x,257,36,149,Color(.75,.76,.96))
	var hanging := layer("悬挂织物与索具",-21,.73)
	for x in ([99,273,720,874] if room=="A1" else ([38,191,571,809] if room=="A9" else [114,293,759,866])):
		var key := "iron_hook" if room=="A1" and x!=273 else ("water_ivy" if room=="A9" else kit+"_standard")
		var length := 86.0 + fmod(x*1.5,89)
		var banner := place(hanging,key,x,length-18,length*(.158 if key=="iron_hook" else .30),length,Color(.71,.76,.91))
		if key!="iron_hook":
			var mat := ShaderMaterial.new()
			mat.shader = BREEZE
			mat.set_shader_parameter("cycle",float(x))
			banner.material = mat
	var footing := layer(spec.feature,-15)
	var walkway := layer("可行走铺面",-12)
	var rail := layer("临边护栏",-10)
	for bank: Vector2 in spec.banks:
		_bank(bank,footing,walkway,rail)
	var story := layer("现场遗物",-7)
	var hard := layer("照明器具",-6)
	for x in ([132,822] if room=="A1" else ([102,628,934] if room=="A9" else [165,611,904])):
		var h := 104 if room=="A1" else (114 if room=="A9" else 72)
		var foot := Definition.level(room,x)
		place(hard,kit+"_lamp",x,foot,h*(.182 if room=="A1" else (.121 if room=="A9" else .23)),h)
		var source := Vector2(x,foot-h*.84)
		glow(hard,source,Vector2(105,115),Color("ff9a46"),.48)
		glow(hard,source,Vector2(24,27),Color("ffe391"),.95)
		lamp(source,Color("ffbd71"),.68,142)
	match room:
		"A1":
			place(story,"coffins",32,floor_y,74)
			place(story,"nest",199,floor_y,29)
			place(story,"book",876,floor_y,35)
			place(story,"coffins",971,floor_y,82)
		"A9":
			place(story,"water_gauge",403,floor_y+6,14,98)
			place(story,"rubble",186,floor_y,83)
			place(story,"hatch",863,315,93,87)
			place(story,"rubble",771,315,43)
			place(story,"water_pipe",688,floor_y,36,294)
			valve = Sprite2D.new()
			valve.texture = cast
			valve.position = Vector2(688,224)
			valve.scale = Vector2(.34,.34)
			story.add_child(valve)
			for j in 7:
				# Corroded registration medallions caught on floating timber.
				var tag := Sprite2D.new()
				tag.texture = cast
				tag.scale = Vector2(.103,.054)
				tag.modulate = Color("c87b46")
				story.add_child(tag)
				tags.append(tag)
		"A14":
			place(story,"altar",48,floor_y,64)
			place(story,"altar",682,floor_y,58)
			place(story,"glass_saint",953,floor_y-63,45)
			place(story,"book",854,floor_y-63,48)
	beam_glow = glow(story,Vector2(199 if room=="A1" else 858,Definition.level(room,858)-28),Vector2(95,90),Color("ffb649"),.38)
	var near := layer("前景构架",10,1.22)
	for x in [0,1120]:
		place(near,kit+"_pier",x,395,102,432,Color(.34,.36,.47))
	if room=="A1":
		for x in [60,785,1085]:
			place(near,"iron_hook",x,135,34,213,Color(.32,.37,.45))
		for x in [110,672,1088]:
			place(near,"iron_pipe",x,519,61,202,Color(.39,.42,.53))
	else:
		for x in [65,346,835,1060]:
			place(near,"water_ivy" if room=="A9" else "glass_standard",x,49+(x%62),48,182,Color(.38,.46,.58))
	var basin := layer(spec.pit,5)
	if room=="A1":
		for x in [164,493,816]:
			glow(basin,Vector2(x,383),Vector2(504,190),Color("ff6a1a"),.69)
	else:
		var pixel := GradientTexture2D.new()
		pixel.gradient = Gradient.new()
		water = Sprite2D.new()
		water.texture = pixel
		water.centered = false
		water.scale = Vector2(1050,100)/pixel.get_size()
		var mat := ShaderMaterial.new()
		mat.shader = WATER
		mat.set_shader_parameter("deep",Color("09212a") if room=="A9" else Color("0b152c"))
		mat.set_shader_parameter("glint",Color("6fb8b6") if room=="A9" else Color("7189cf"))
		water.material = mat
		basin.add_child(water)

func _bank(bank:Vector2,footing:Node2D,deck:Node2D,rail:Node2D) -> void:
	var end := bank.y
	var start := bank.x
	var segments := ceili((end-start)/405.0)
	var w := (end-start)/segments
	var top := float(spec.y) + (51 if room=="A9" and start>=740 else 0)
	for i in segments:
		var x := start + w*(i+.5)
		var h := 24.0 if room=="A1" else 25.0
		var panel := place(deck,base+"_deck",x,top+h-4,w+.3,h)
		var tex := CanvasTexture.new()
		tex.diffuse_texture = panel.texture
		tex.normal_texture = deck_normal
		panel.texture = tex
		var depth := 92. if room=="A1" else 63.
		place(footing,base+"_footing",x,top+14+depth,w+.2,depth,Color(.69,.75,.87))
		if room=="A1":
			place(footing,"iron_pier",start+w*i,467,48,159,Color(.51,.57,.7))
		var rail_width := w - 8
		place(rail,base+"_rail",x,top+2,rail_width,31,Color(.68,.72,.84))
	var body := Bearing.new()
	body.skin = {"A1":"iron","A9":"moss","A14":"stone"}[room]
	body.name = "Abutment"
	var hit := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(end-start,154)
	hit.shape = box
	hit.position = Vector2((end+start)*.5,top+77)
	body.add_child(hit)
	var block := LightOccluder2D.new()
	block.occluder = OccluderPolygon2D.new()
	block.occluder.polygon = PackedVector2Array([Vector2(start,top+9),Vector2(end,top+9),
		Vector2(end,top+18),Vector2(start,top+18)])
	body.add_child(block)
	add_child(body)

func follow(left: float, hero: Player, delta:float, active: bool) -> void:
	camera_x = left
	phase += delta
	for i in layers.size():
		layers[i].position.x = left*(1.0-rates[i])
	# Keep painted filigree on physical texels at native density even while panning.
	horizon.advance(phase,drained or active,delta)
	var density := (get_viewport() as SubViewport).size.x/640. if get_viewport() is SubViewport else 1.
	if plate.material:
		plate.material.set_shader_parameter("age",phase)
		plate.material.set_shader_parameter("activity",emphasis if room=="A9" else horizon.power)
		plate.material.set_shader_parameter("spindle",horizon.spindle)
	if is_equal_approx(density*plate.scale.x,1.):
		layers[0].position.x = left-roundf(left*rates[0]*density)/density
	for item in layers[9].get_children():
		var d := absf(item.global_position.x-hero.global_position.x)
		item.self_modulate.a = smoothstep(12.,69.,d) if item.position.y>100 else 1.
	shadow.position = hero.position
	shadow.visible = hero.is_on_floor()
	hero_light.position = hero.position + Vector2(-10,-24)
	for i in lights.size():
		lights[i].energy = (float(lights[i].get_meta("power"))*(1.0+.06*sin(phase*5+i*2))) if dynamic_light else 0.
	for i in glow_items.size():
		glow_items[i].modulate.a = float(glow_items[i].get_meta("base_alpha"))*(.94+.06*cos(phase*7+i)) if dynamic_light else 0.0
	beam_glow.modulate.a *= (1.6 if active else .62)
	emphasis = move_toward(emphasis,1.0 if drained else 0.0,delta*.32)
	if valve:
		valve.rotation = TAU*smoothstep(0.,.5,emphasis)
	if water:
		var surface := (298.0+emphasis*41 if room=="A9" else 335.0)+1.5*sin(phase*1.6)
		water.position.y = surface
		for i in tags.size():
			var x := fposmod(i*23.+phase*8.,151.)
			tags[i].position = Vector2(424+x,surface-1.3+1.4*sin(phase*2.7+i))
			tags[i].rotation = .17*sin(phase*2.4+i)
		var mat := water.material as ShaderMaterial
		mat.set_shader_parameter("line",surface/360.)
		mat.set_shader_parameter("drift",left/640.)
		mat.set_shader_parameter("time",phase)
		if hero.position.y >= surface-4:
			wet = .75
			splash_at = hero.position.x
		wet = maxf(0.,wet-delta)
		mat.set_shader_parameter("impact",Vector2((splash_at-left)/640.,surface/360.) if wet>0 else Vector2(-5,-5))

class Motes extends Node2D:
	var points := PackedVector2Array()
	var velocities := PackedVector2Array()
	var shade : Color
	var age := 0.0
	func seed_room(id:String,n:int) -> void:
		shade = {"A1":Color("ff9939"),"A9":Color("8dc5d5"),"A14":Color("f8ddaf")}.get(id,Color("ffca82"))
		var rng := RandomNumberGenerator.new()
		rng.seed = id.hash()
		for i in n:
			points.append(Vector2(rng.randf()*1024,rng.randf()*360))
			var vy := rng.randf_range(-31.,-6.) if id=="A1" else (rng.randf_range(62,180) if id=="A9" else rng.randf_range(-5.,3.))
			velocities.append(Vector2(rng.randf_range(-3.,3.),vy))
	func _process(delta:float) -> void:
		age += delta
		queue_redraw()
	func _draw() -> void:
		for i in points.size():
			var v := velocities[i]
			var p := (points[i]+age*v+Vector2(6*sin(age*.7+i),0)).posmodv(Vector2(1024,360))
			if v.y > 10.:
				draw_line(p,p+Vector2(.1,3),Color(shade,.31),.45,true)
			else:
				draw_circle(p,.33+i%4*.14,Color(shade,.45+.35*sin(age*1.46+i)),true,-1,true)
