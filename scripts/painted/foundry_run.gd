extends Node2D
## Room-specific gameplay under the same isolated profile as the original studies.
const Graph := preload("res://scripts/data/campaign_graph.gd")
const Story := preload("res://scripts/data/campaign_story.gd")
const Rooms := preload("room_definition.gd")
const Machines := preload("works/assembly.gd")
const Encounter := preload("encounters/encounter.gd")
const LABEL := {
	"A2":"拾取窑核","A3":"拾取系绳核","A5":"核对门禁记录","A6":"归还降卒的名字",
	"B4":"查阅交班簿","B5":"打开归档柜"
}
const REPLY := {
	"A2":"窑核已嵌入。它能熔开渠道里的锈锁。左侧检修门通往运煤坡道。",
	"A3":"系绳核已嵌入。铭文下刻着和约签订的日期。",
	"A5":"入场一千七百人。木牌背后，是铆工的记号。",
	"B4":"夜班停伙。所有工牌送往东侧名册室，家属不得代领。",
	"B5":"铆工铜印已收好。工匠失踪的那一夜，刑场还在加班。"
}
var host
var actor:Player
var id:String
var machines:Machines
var arena:Encounter
var lit := false
var cleared := false
var tags := 0
var nest_light: Sprite2D
var dying := 0.0
var awaken := false
var won := false

func setup(level) -> void:
	host = level
	actor = host._player
	id = host.current_room_id
	var s = host.set_piece
	machines = Machines.new()
	add_child(machines)
	machines.setup(id,actor)
	arena = Encounter.new()
	arena.z_index = 3
	add_child(arena)
	if id in ["A2","A3","A4","A5","A6","B4"] and known(id,"read"):
		arena.cleared = true
		cleared = id!="A4"
		won = true
		s.horizon.power = 1.
	else:
		arena.setup(id,actor,s.floor_y)
	if id in ["A5","A6"]:
		var x := 166. if id=="A5" else 932.
		nest_light = s.glow(s.layers[7],Vector2(x,Rooms.level(id,x)-23),Vector2(92,107),Color("ff9b42"),.9)
		lit = known(id,"lamp")
		nest_light.visible = lit
	if id in ["A2","A3","A5","B4","B5"] and known(id,"read"):
		cleared = true
		if id=="B5":
			tags = 3
	cores()
	host.journal.set_value(id,"visited",true)
	host.journal.set_value("foundry","last",id)
	host.persist()
	actor.health.died.connect(_death)

func _death() -> void:
	dying = .88
	host._message("余烬未熄，正在回到这间屋的入口。",.85)

func known(where:String,flag:String) -> bool:
	return host.journal.get_value(where,flag,false)==true

func cores() -> void:
	if known("A2","read"):
		actor.inventory.sockets[0] = AbilityCatalog.kiln_core()
	if known("A3","read"):
		actor.inventory.sockets[1] = AbilityCatalog.tether_core()
	actor.inventory.sockets_changed.emit()
	if known("B5","read") and not actor.has_meta("rivet_bonus"):
		actor.set_meta("rivet_bonus",true)
		actor.health.set_max_hp(actor.health.max_hp+1)
		actor.health.heal_full()

func exits() -> PackedStringArray:
	var visited := PackedStringArray()
	if known("A5","visited"):
		visited.append("A5")
	var choices := Graph.neighbors(id,visited)
	if not known("B5","read"):
		choices.erase("B5" if id=="A5" else "A5" if id=="B5" else "")
	for destination in choices.duplicate():
		if not Graph.is_playable(destination):
			choices.erase(destination)
	return choices

func destination() -> String:
	var x := actor.position.x
	var options := exits()
	if x < 62.:
		return options[0]
	if id=="A2" and absf(x-150.)<35. and known("A2","read"):
		return "B1"
	if id=="A5" and absf(x-393.)<33. and "B5" in options:
		return "B5"
	if x>966. and cleared and arena.cleared:
		if id=="A6":
			return "title" if lit else ""
		if options.size()>1:
			return options[1]
		if id=="B5":
			return "return"
	return ""

func offer() -> String:
	if dying>0. or not actor.is_on_floor():
		return ""
	var dest := destination()
	if dest=="title":
		return "第一幕结束，返回炉厅"
	if dest=="return":
		return "乘工班车返回装卸坡道"
	if not dest.is_empty():
		return ("返回" if actor.position.x<62 else "前往")+dest+" · "+Rooms.DATA[dest].title
	var x := actor.position.x
	if nest_light and (id!="A6" or cleared) and absf(x-nest_light.position.x)<34.:
		return "在巢火旁休息" if lit else "点燃余烬巢"
	if id=="A4" and x>800. and not arena.cleared:
		return ""
	var task := machines.prompt()
	if task!="":
		return task
	if id=="B5":
		if absf(x-203.)<36. and not tags&1:
			return "核对日班工牌"
		if absf(x-491.)<36. and not tags&2:
			return "核对夜班工牌"
		if tags!=3:
			return ""
	if id in LABEL and absf(x-(878 if id=="B4" else 857 if id!="A5" else 962))<34. and arena.cleared and not cleared:
		return LABEL[id]
	return ""

func interact() -> void:
	var text := offer()
	if text.is_empty():
		return
	var dest := destination()
	if dest=="title":
		host._leave()
		return
	if dest=="return":
		# The coal incline is the same branch entrance used for the trip out.
		host.go_to("A2","branch")
		return
	if dest!="":
		var tag := "east" if actor.position.x<62 or (id=="A5" and dest=="B5") else "west"
		if (id=="B1" and dest=="A2") or (id=="B5" and dest=="A5"):
			tag = "branch"
		host.go_to(dest,tag)
		return
	if machines.use():
		host.sound.cue("use")
		if machines.completed:
			finish()
	elif text in ["在巢火旁休息","点燃余烬巢"]:
		lit = true
		nest_light.show()
		actor.health.heal_full()
		host.journal.set_value(id,"lamp",true)
		host.persist()
		host._message("余烬巢已燃，体力恢复。")
		host.sound.cue("pickup")
	elif id=="B5" and tags!=3:
		tags |= 1 if actor.position.x<350 else 2
		host._message("夜班栏比日班栏多出了整整一车人。" if tags==3 else "工牌背面刻着同一批车号。")
		host.sound.cue("use")
	else:
		finish()

func finish() -> void:
	cleared = true
	host.journal.set_value(id,"read",true)
	host.persist()
	cores()
	var line:String = REPLY.get(id,"")
	match id:
		"A4": line = Story.relic(id,true)
		"A6": line = Story.JUDGMENT[6]
		"B1": line = "棘爪咬合，运煤车已停稳。"
		"B2": line = "风管安静下来。隔壁传来铁水入井的声音。"
		"B3": line = "铸模卡入右岸支座，可以安全回程。"
	host.sound.cue("redeem" if id=="A6" else "pickup")
	host._message(line,6.)

func goal() -> String:
	if id=="A4" and actor.position.x<600:
		return machines.hint()
	if not arena.cleared:
		return arena.hint()
	if cleared:
		match id:
			"A2": return "右端通往陵墓外廊　·　左侧检修门通往运煤坡道"
			"A5": return "前往刑庭　·　登记窗旁的捷径已开" if "B5" in exits() else "前往右端的刑庭"
			"A6": return "处刑者已安息　·　右端返回炉厅，左端可继续探索" if lit else "点燃刑印右侧的余烬巢，安放降卒的名字"
			"B5": return "体力上限 +1　·　右端可前往刑场前廊" if "A5" in exits() else "体力上限 +1　·　右端乘工班车返回装卸坡道"
		return "前往右端出口　·　也可以从左端原路返回"
	if id=="B5":
		return ["核对两排工牌","核对高台上的夜班工牌","回到左侧核对日班工牌","在右侧登记台领取铆工铜印"][tags]
	if id in LABEL:
		return "前往右侧，"+LABEL[id]
	return machines.hint()

func tick(dt:float) -> void:
	if dying>0.:
		dying -= dt
		if dying<=0.:
			host.go_to(id,"west")
		return
	if actor.position.y>339.:
		host.go_to(id,"west")
		return
	if machines.completed and not cleared:
		finish()
	if id=="A6" and not won:
		if not awaken and actor.position.x>330.:
			host.sound.cue("awaken")
			awaken = true
		if arena.cleared:
			won = true
			host._message("锈壳已碎。走到右侧刑印前，替降卒归名。",5.)
	if Input.is_action_just_pressed("interact"):
		interact()
	if host.switch_pending:
		return
	host.recovered = cleared and arena.cleared
	host.goal.text = goal()
	host.vital.text = "体力  %d / %d" % [actor.health.current,actor.health.max_hp]
	var prompt := offer()
	host.hint.text = "" if prompt.is_empty() else "〔 %s 〕 %s" % [KeyLabels.label(&"interact"),prompt]
	host.frame(dt,host.recovered)
