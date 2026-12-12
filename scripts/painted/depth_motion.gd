extends Node2D
## Fine movement on the same plane as the landmark. The parallax transform
## belongs to the parent. Positions below use original 768 × 512 art units.
var room: String
var time := 0.
var power := 0.
var spindle := 0.
var particles := PackedVector3Array()

func setup(id:String) -> void:
	room = id
	var random := RandomNumberGenerator.new()
	random.seed = room.hash()+731
	for i in 108:
		particles.append(Vector3(random.randf(),random.randf(),random.randf()))

func advance(t:float, running:bool, dt:float) -> void:
	time = t
	power = move_toward(power,1. if running else 0.,dt*.32)
	spindle = fposmod(spindle + dt*.86*(1.-power), TAU)
	queue_redraw()

func _draw() -> void:
	match room:
		"A1": _mine()
		"A9": _sluice()
		"A14": _tracery()
		"A2": _floating(Vector2(668,127),Vector2(99,130),Color("c6daeb"))
		"A3": _floating(Vector2(426,99),Vector2(101,103),Color("fff3bd"))
		"A4": _sparks(Vector2(221,208),53.)
		"A5": _floating(Vector2(540,189),Vector2(126,118),Color("a9b1bf"))
		"A6": _floating(Vector2(388,165),Vector2(182,182),Color("ffe6a9"))
		"B1": _sparks(Vector2(155,156),104.,Color("292433"))
		"B2": _floating(Vector2(694,147),Vector2(64,104),Color("7bc8dd"))
		"B3": _sparks(Vector2(219,236),39.)
		"B4": _sparks(Vector2(566,241),25.)
		"B5": _floating(Vector2(599,130),Vector2(100,134),Color("eddbb6"))

func _mine() -> void:
	# Freight cage slides between two guides on the smaller headframe.
	var drop := 82.*smoothstep(-.86,.86,-cos(time*.58))
	var y := 154.+drop
	for x in [342,355]:
		draw_line(Vector2(x,146),Vector2(x,266),Color("122638"),.85,true)
		draw_line(Vector2(x+.36,146),Vector2(x+.36,266),Color("46627a"),.33,true)
	for x in [346,351]:
		draw_line(Vector2(x,145),Vector2(x,y),Color("0f2434"),.66,true)
	draw_rect(Rect2(343,y,11,16),Color("122532"))
	for k in [0.,4.,8.,11.]:
		draw_line(Vector2(343+k,y),Vector2(343+k,y+16),Color("34516a"),.5,true)
	for k in [0,12,16]:
		draw_rect(Rect2(342,y+k,13,1),Color("42637b"))
	draw_circle(Vector2(345,y+3),1.7,Color("ed984a42"),true,-1,true)
	draw_circle(Vector2(345,y+3),.68,Color("ffc873"),true,-1,true)
	for p in particles:
		var u := fposmod(time*(.24+.18*p.z)+p.x,1.)
		var at := Vector2(90+p.y*11.-6.+u*11.+sin(p.z*34.+u*8.)*3.,248-u*47.)
		if p.z>.48:
			at += Vector2(47.,72.)
		draw_circle(at,.14+p.z*.25,Color(1.,.57,.18,sin(PI*u)*.8),true,-1,true)

func _sluice() -> void:
	for p in particles:
		var u := fposmod(time*(.82+.8*p.z)+p.y,1.)
		var x := (478. if p.x<.5 else 595.)+fmod(p.x*134.,67.)
		var q := Vector2(x-11.*u,333.+u*(43.+u*48.))
		draw_line(q,q+Vector2(-.5,2.+u*5.),Color(.7,.91,1.,(.26+.18*power)*sin(PI*u)),.4,true)
		var drop := Vector2(x-11.+u*(p.z-.5)*32.,418.-(8.+18.*p.z)*4.*u*(1.-u))
		draw_circle(drop,.24+p.z*.49,Color(.68,.9,.96,.57*(1.-u)),true,-1,true)

func _tracery() -> void:
	for p in particles:
		var u := fposmod(.032*time*(.85+p.z)+p.x,1.)
		var pos := Vector2(86.+u*387.+p.y*83.,52.+u*212.+p.y*67.+sin(p.z*38.+time*.86)*7.)
		var lit := .18+.55*pow(.5+.5*sin(p.y*48.+time*1.3),2.)
		draw_circle(pos,.19+.45*p.z,Color(.92,.91,.8,lit*sin(PI*u)),true,-1,true)

func _floating(center:Vector2, extents:Vector2, shade:Color) -> void:
	for p in particles:
		var u := fposmod(p.y+time*(.018+.035*p.z),1.)
		var at := center+Vector2(2*p.x-1.,u*2.-1.)*extents
		at += Vector2(13.*sin(time*.43+p.z*52.)-39.*u,5.*cos(p.y*37.+time*.56))
		draw_circle(at,.22+p.z*.5,Color(shade,sin(PI*u)*(.26+.23*sin(time*1.9+p.x*56.))),true,-1,true)

func _sparks(center:Vector2, width:float, shade:=Color("ffbd45")) -> void:
	for p in particles:
		var u := fposmod(time*(.29+.31*p.z)+p.y,1.)
		var path := Vector2(width*(p.x*2.-1.)+u*23.+5.*sin(p.y*11.+u*5.),-u*(49.+68.*p.z))
		draw_line(center+path,center+path+Vector2(.23,-.5-p.z),Color(shade,.74*sin(PI*u)),.26+p.z*.44,true)
