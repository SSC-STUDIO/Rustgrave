extends RefCounted
## Positions are written in each plane's local coordinates. Only the masonry,
## contact surfaces, fixtures and foreground objects can intersect the actor.
const Definition := preload("room_definition.gd")
const CLOTH := preload("res://assets/shaders/painted/breath.gdshader")
# Bay centres, working equipment, overhead fittings, objects on this path,
# light posts, and the nearest overhead jambs. Each has an independent silhouette.
const LAYOUT := {
	"A2":[[18,267,826],[["coal",84,93],["cask",187,55],["coal",741,86]],
		[["iron_hook",116,141],["chain",367,99],["iron_hook",711,74]],
		[["coal",49,78],["hatch",150,55],["rubble",413,62],["book",857,40],["cask",942,68]],[233,802],[42,907]],
	"A3":[[92,216,596,727],[["glass_saint",154,46],["altar",257,80],["glass_angel",663,68]],
		[["glass_standard",66,190],["water_ivy",226,83],["glass_standard",690,157],["water_ivy",853,56]],
		[["rubble",118,94],["altar",403,58],["book",857,38],["altar",947,62]],[176,458,772],[16,588,1086]],
	"A4":[[26,386,792],[["water_pipe",65,52],["water_gauge",368,20],["cask",700,79]],
		[["chain",96,133],["iron_hook",243,107],["chain",594,82],["iron_hook",832,201]],
		[["rubble",71,132],["cask",239,48],["water_gauge",695,19],["rubble",948,78]],[168,752],[159,732,1024]],
	"A5":[[15,302,799],[["cage",123,145],["cage",251,105],["iron_pipe",768,45]],
		[["iron_standard",144,142],["chain",247,179],["iron_standard",616,137],["chain",773,188]],
		[["cage",37,87],["nest",166,32],["hatch",393,48],["cage",794,78],["book",962,39]],[308,910],[110,511,830]],
	"A6":[[28,720,842],[["glass_angel",98,64],["seal",187,61],["seal",615,61],["glass_angel",780,64]],
		[["iron_standard",122,194],["iron_standard",182,153],["iron_standard",642,153],["iron_standard",702,194]],
		[["seal",57,59],["nest",180,32],["rubble",475,47],["seal",857,60],["rubble",992,76]],[278,792],[64,948]],
	"B1":[[20,182,775],[["coal",106,101],["cask",664,66],["coal",812,110]],
		[["chain",147,129],["iron_hook",268,91],["chain",723,68],["iron_hook",869,113]],
		[["rubble",42,71],["coal",275,60],["cask",823,68],["coal",954,85]],[129,758],[37,697,1038]],
	"B2":[[66,378,813],[["water_gauge",111,22],["iron_pipe",192,45],["water_pipe",437,53],["iron_pipe",762,52]],
		[["chain",62,86],["iron_standard",235,111],["chain",485,123],["iron_standard",799,157]],
		[["cask",48,67],["water_gauge",390,17],["water_gauge",805,17],["rubble",958,76]],[188,603,938],[16,431,797]],
	"B3":[[31,197,787],[["iron_pipe",111,44],["water_pipe",290,52],["water_gauge",643,21],["cask",748,77]],
		[["iron_hook",168,122],["chain",372,109],["iron_hook",563,167],["chain",835,124]],
		[["cask",78,63],["rubble",311,48],["water_gauge",663,23],["cask",919,66]],[206,790],[81,634,922]],
	"B4":[[45,324,823],[["desk",132,103],["desk",242,102],["desk",467,127],["cask",775,76]],
		[["glass_standard",116,78],["chain",281,117],["iron_hook",522,64],["chain",727,99]],
		[["cask",34,69],["desk",176,110],["rubble",432,77],["desk",796,97],["book",878,33]],[284,709],[52,364,707,1011]],
	"B5":[[39,518,818],[["cards",103,91],["cards",192,90],["cards",322,86],["cards",710,107]],
		[["glass_standard",203,117],["chain",340,97],["chain",591,154],["glass_standard",842,92]],
		[["desk",104,102],["cards",203,71],["cards",491,85],["book",857,34],["cards",954,60]],[273,572,906],[77,780,1111]],
}

static func build(s) -> void:
	var id:String = s.room
	var cfg:Array = LAYOUT[id]
	var kit:String = s.spec.kit
	var ground:String = {"iron":"ground1","water":"ground9","glass":"ground14"}[kit]
	var back:Node2D = s.layer("后廊与支柱",-33,.56)
	var field:Node2D = s.layer("后排工事",-25,.56)
	var fabric:Node2D = s.layer("悬挂物与索具",-21,.73)
	var support:Node2D = s.layer(s.spec.feature,-15)
	var floor_plane:Node2D = s.layer("行走面",-12)
	var rail:Node2D = s.layer("后缘护栏",-10)
	var traces:Node2D = s.layer("现场遗物",-7)
	var lights:Node2D = s.layer("灯具",-6)
	var front:Node2D = s.layer("近景构架",10,1.22)
	var pit:Node2D = s.layer(s.spec.pit,5)
	var back_y := int(s.spec.y)-18
	for x in cfg[0]:
		s.place(back,kit+"_pier",x,back_y+12,53,318,Color("767788"))
	var sections := [[-32,895]]
	if id in ["A4","B3"]:
		sections = [[-32,339],[558,930]]
	for section in sections:
		var width:float = section[1]-section[0]
		var middle:float = (section[0]+section[1])*.5
		s.place(back,ground+"_footing",middle,back_y+128,width,128,Color("525364"))
		s.place(back,ground+"_rail",middle,back_y+2,width,29,Color("797c86"))
	for a in cfg[1]:
		s.place(field,a[0],a[1],back_y+2,a[2],0.,Color("969eae"))
	for a in cfg[2]:
		var cloth:bool = a[0].ends_with("standard") or a[0]=="water_ivy"
		var obj:Sprite2D = s.place(fabric,a[0],a[1],a[2]-13,a[2]*(.31 if cloth else (.12 if a[0]=="iron_hook" else .032)),a[2],Color("a4a4bc"))
		if cloth:
			obj.material = ShaderMaterial.new()
			obj.material.shader = CLOTH
			obj.material.set_shader_parameter("cycle",float(a[1]))
	for span in s.spec.profile:
		_span(s,span,ground,support,floor_plane,rail)
	for a in cfg[3]:
		s.place(traces,a[0],a[1],Definition.level(id,a[1]),a[2])
	for x in cfg[4]:
		var y := Definition.level(id,x)
		var h:float = {"iron":98,"glass":73,"water":119}[kit]
		s.place(lights,kit+"_lamp",x,y,h*{"iron":.18,"glass":.23,"water":.12}[kit],h)
		var at := Vector2(x,y-h*.84)
		s.glow(lights,at,Vector2(112,128),Color("ff8d3b"),.49)
		s.glow(lights,at,Vector2(23,28),Color("ffda83"),.89)
		s.lamp(at,Color("ffb269"),.73,149)
	var spot:float = {"A5":166,"A6":180,"B1":520,"B2":307,"B3":360,"B4":878,"B5":203}.get(id,857)
	s.beam_glow = s.glow(traces,Vector2(spot,Definition.level(id,spot)-23),Vector2(86,76),Color("ffb95c"),.32)
	for x in [4,1106]:
		s.place(front,kit+"_pier",x,398,92,447,Color("474055"))
	for x in cfg[5]:
		s.place(front,{"iron":"iron_hook","water":"iron_pipe","glass":"glass_standard"}[kit],x,56+x%59,39 if kit!="glass" else 57,209,Color("534e60"))
	if id in ["A4","B3"]:
		var center := 510. if id=="A4" else 466.
		s.glow(pit,Vector2(center,379),Vector2(426,192),Color("ff5c0b"),.95)
		s.lamp(Vector2(center,332),Color("ff6926"),1.22,160)
		var lava := Lava.new()
		lava.position = Vector2(center,341)
		lava.half_width = 90. if id=="A4" else 66.
		pit.add_child(lava)

static func _span(s,a:Array,base:String,support:Node2D,deck:Node2D,rail:Node2D) -> void:
	var width:float = a[1]-a[0]
	var grade:float = (a[3]-a[2])/width
	var count := ceili(width/310.)
	var length := width/count
	var body:StaticBody2D = s.Bearing.new()
	body.skin = "iron" if base=="ground1" else "stone"
	var hit := CollisionPolygon2D.new()
	hit.polygon = PackedVector2Array([Vector2(a[0],a[2]),Vector2(a[1],a[3]),Vector2(a[1],412),Vector2(a[0],412)])
	body.add_child(hit)
	s.add_child(body)
	for i in count:
		var x:float = a[0]+length*(i+.5)
		var top:float = a[2]+(x-a[0])*grade
		for row in [[support,"footing",143,128,Color("bdc1c8")],[deck,"deck",21,24,Color.WHITE],[rail,"rail",1,28,Color("c1bcc4")]]:
			var panel:Sprite2D = s.place(row[0],base+"_"+row[1],x,top+row[2],length+.24,row[3],row[4])
			# Shear the strip along its actual bearing. Uprights remain vertical.
			var t := panel.transform
			t.x.y = t.x.x*grade
			panel.transform = t
			if row[0]==deck:
				var surface := CanvasTexture.new()
				surface.diffuse_texture = panel.texture
				surface.normal_texture = s.deck_normal
				panel.texture = surface
		if base=="ground1":
			s.place(support,"iron_pier",x,top+203,45,178,Color("797680"))

class Lava extends Node2D:
	var half_width: float
	var age := 0.
	func _process(dt:float) -> void:
		age += dt
		queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(-half_width,1,half_width*2,26),Color("91300e"))
		for i in 24:
			var stream := PackedVector2Array()
			for j in 71:
				var x := half_width*(j/35.-1.)
				var y := i+1.3*sin(.23*x-age*3.+i*.4)+.7*cos(.6*x-age*1.5+i*.9)
				stream.append(Vector2(x,y))
			draw_polyline(stream,Color("ffad32").lerp(Color("7a1a08"),.45+.41*sin(i*2.+age*2.)),1.6,true)
