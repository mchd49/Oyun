extends Node3D

const PITCH_LENGTH := 105.0
const PITCH_WIDTH := 68.0
const BALL_R := .11
const GOAL_W := 7.32
const GOAL_H := 2.44
const WALL_DISTANCE := 9.15
const GRAVITY := 9.81
const TEAM_NAMES := ["FENERBAHÇE","GALATASARAY"]
const CAMERA_NAMES := ["TV","Yakın","Taktik","Kale arkası"]
const SHOT_NAMES := ["Normal","Falso","Aşırtma","Plase"]

var athletes: Array[Athlete] = []
var pitch: ArenaPitch
var sun: DirectionalLight3D
var ball: MeshInstance3D
var ball_shadow: MeshInstance3D
var ball_pos := Vector3(0,BALL_R,0)
var ball_vel := Vector3.ZERO
var ball_spin := 0.0
var carrier := -1
var active := 9
var camera: Camera3D
var camera_mode := 0
var mode := "menu"
var resume_mode := "match"
var paused := false
var score := [0,0]
var clock := 0.0
var game_time := 0.0
var last_touch := 0
var next_ai := 0.0
var possession_lock := 0.0
var reset_delay := 0.0
var sprint := false
var sprint_finger := -1
var user_dir := Vector2.ZERO
var joystick_id := -1
var joystick_origin := Vector2(124,589)
var joystick_knob: Panel
var shot_finger := -1
var shoot_hold := 0.0
var charging := false
var practice_shot := false
var practice_finished := false
var training_goals := 0
var training_attempts := 0
var shot_style := 1
var shot_power := .68
var aim := 0.65
var practice_distance := 24.0
var trajectory: Array[MeshInstance3D] = []
var wall_mark: MeshInstance3D
var root: Control
var hud: Control
var overlay: Control
var practice_ui: Control
var match_ui: Control
var score_label: Label
var clock_label: Label
var status_label: Label
var camera_button: Button
var shot_button: Button
var aim_slider: HSlider
var power_slider: HSlider
var distance_slider: HSlider
var distance_label: Label
var practice_info: Label
var shot_style_button: Button
var radar: Control
var message_time := 0.0
var quality_high := true
var match_rng := RandomNumberGenerator.new()
var career_form := [65.0,65.0]
var career_table := [0,0]
var career_logs: Array[String] = []
var manager_label: Label
var manager_option: OptionButton
var career_history: Array[Vector2] = [Vector2(65,65)]
var manager_chart: Control
var ratings := [[80,79,83,81,79,82,84,80,83,85,82],[82,78,81,83,79,81,83,79,84,84,81]]
var career_round := 0

func _ready() -> void:
	match_rng.seed=905271
	build_world()
	build_roster()
	build_ui()
	load_career()
	reset_ball(Vector3.ZERO)
	show_menu()
	if "--self-test" in OS.get_cmdline_user_args():
		call_deferred("self_test")

func build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#718baf")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d4e2f7")
	env.ambient_light_energy = .72
	var we := WorldEnvironment.new()
	we.environment=env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-53,-33,0)
	sun.light_energy=1.2
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=100
	add_child(sun)
	pitch=ArenaPitch.new()
	add_child(pitch)
	pitch.build()
	camera=Camera3D.new()
	add_child(camera)
	camera.current=true
	camera.fov=48
	camera.near=.15
	camera.far=240
	camera.position=Vector3(-10,30,47)
	camera.look_at(Vector3.ZERO)
	var mesh:=SphereMesh.new()
	mesh.radius=BALL_R
	mesh.height=BALL_R*2
	mesh.radial_segments=16
	mesh.rings=8
	ball=MeshInstance3D.new()
	ball.mesh=mesh
	var bm:=StandardMaterial3D.new()
	# Original monochrome panel pattern generated procedurally, not a commercial ball.
	var img:=Image.create(256,128,false,Image.FORMAT_RGB8)
	for y in 128:
		for x in 256:
			var u:=float(x)/256.0
			var v:=float(y)/128.0
			var pattern:=cos(u*TAU*5+sin(v*TAU*2)) + cos(v*TAU*3)
			img.set_pixel(x,y,Color("#27333f") if pattern>1.38 else Color("#f5f5e9"))
	bm.albedo_texture=ImageTexture.create_from_image(img)
	bm.roughness=.72
	ball.material_override=bm
	add_child(ball)
	var sm:=CylinderMesh.new()
	sm.height=.008
	sm.top_radius=.15
	sm.bottom_radius=.15
	sm.radial_segments=16
	ball_shadow=MeshInstance3D.new()
	ball_shadow.mesh=sm
	ball_shadow.material_override=pitch.material(Color("#183323"))
	add_child(ball_shadow)
	var dot:=SphereMesh.new()
	dot.radius=.085
	dot.height=.17
	dot.radial_segments=6
	dot.rings=3
	var dm:=pitch.material(Color("#c7ff81"),false)
	for i in 32:
		var n:=MeshInstance3D.new()
		n.mesh=dot
		n.material_override=dm
		n.visible=false
		add_child(n)
		trajectory.append(n)
	var marker:=TorusMesh.new()
	marker.inner_radius=9.12
	marker.outer_radius=9.18
	marker.rings=64
	marker.ring_segments=4
	wall_mark=MeshInstance3D.new()
	wall_mark.mesh=marker
	wall_mark.material_override=pitch.material(Color("#a6d577"),false)
	add_child(wall_mark)
	wall_mark.visible=false

func build_roster() -> void:
	var layout: Array[Vector2]=[Vector2(-49,0),Vector2(-32,-23),Vector2(-36,-7),Vector2(-36,7),Vector2(-32,23),Vector2(-15,-20),Vector2(-17,0),Vector2(-15,20),Vector2(4,-19),Vector2(-1,0),Vector2(4,19)]
	var roles := ["GK","LB","CB","CB","RB","LM","CM","RM","FW","FW","FW"]
	for t in 2:
		for i in 11:
			var f:=Athlete.new()
			add_child(f)
			var p:=Vector3(layout[i].x,0,layout[i].y)
			if t==1:
				p.x=-p.x
			f.configure(t,i+1,roles[i],p)
			f.face(Vector3.RIGHT if t==0 else Vector3.LEFT)
			athletes.append(f)
	athletes[active].select_ring.visible=true

func panel(col:Color, radius:int=14, outline:Color=Color.TRANSPARENT) -> StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=col
	s.set_corner_radius_all(radius)
	s.set_border_width_all(1)
	s.border_color=outline
	s.content_margin_left=12
	s.content_margin_right=12
	s.content_margin_top=6
	s.content_margin_bottom=6
	return s

func label(parent:Control, txt:String, pos:Vector2, size:Vector2, font:int=22, color:Color=Color.WHITE) -> Label:
	var l:=Label.new()
	l.text=txt
	l.position=pos
	l.size=size
	l.add_theme_font_size_override("font_size",font)
	l.add_theme_color_override("font_color",color)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func button(parent:Control, txt:String, pos:Vector2, size:Vector2, fn:Callable, accent:bool=false) -> Button:
	var b:=Button.new()
	b.text=txt
	b.position=pos
	b.size=size
	var fg:=Color("#13291b") if accent else Color("#eef5ec")
	b.add_theme_color_override("font_color",fg)
	b.add_theme_color_override("font_hover_color",fg)
	b.add_theme_color_override("font_pressed_color",fg)
	b.add_theme_font_size_override("font_size",20)
	b.add_theme_stylebox_override("normal",panel(Color("#beed70") if accent else Color("#152f35eb"),12,Color("#72918288")))
	b.add_theme_stylebox_override("pressed",panel(Color("#92bd54") if accent else Color("#296050"),12))
	b.add_theme_stylebox_override("hover",panel(Color("#d2fa94") if accent else Color("#254b43"),12))
	b.focus_mode=Control.FOCUS_NONE
	parent.add_child(b)
	if fn.is_valid():
		b.pressed.connect(fn)
	return b

func rect_panel(parent:Control, pos:Vector2, size:Vector2, col:Color, radius:int=14) -> Panel:
	var p:=Panel.new()
	p.position=pos
	p.size=size
	p.add_theme_stylebox_override("panel",panel(col,radius))
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p

func full_control(parent:Node, name_string:String) -> Control:
	var c:=Control.new()
	c.name=name_string
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c

func build_ui() -> void:
	var layer:=CanvasLayer.new()
	add_child(layer)
	root=full_control(layer,"MobileUI")
	hud=full_control(root,"MatchHUD")
	rect_panel(hud,Vector2(22,18),Vector2(350,68),Color("#10282eea"))
	score_label=label(hud,"FB  0 — 0  GS",Vector2(34,24),Vector2(230,36),30)
	clock_label=label(hud,"00:00",Vector2(270,30),Vector2(91,32),24,Color("#c4ef8e"))
	camera_button=button(hud,"Kamera · TV",Vector2(995,18),Vector2(173,54),cycle_camera)
	button(hud,"Ⅱ",Vector2(1182,18),Vector2(76,54),pause_toggle)
	status_label=label(hud,"",Vector2(390,24),Vector2(580,55),26,Color("#eaf4c4"))
	status_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	match_ui=full_control(hud,"MatchControls")
	var base:=rect_panel(match_ui,joystick_origin-Vector2(72,72),Vector2(144,144),Color("#122b3c82"),72)
	base.add_theme_stylebox_override("panel",panel(Color("#122b3c82"),72,Color("#ecf9e58a")))
	joystick_knob=rect_panel(match_ui,joystick_origin-Vector2(30,30),Vector2(60,60),Color("#e6f8d493"),30)
	label(match_ui,"YÖN",Vector2(92,666),Vector2(80,26),15,Color("#eff8df"))
	make_play_button("PAS",Vector2(1003,573),false)
	make_play_button("ŞUT",Vector2(1157,548),true)
	make_play_button("ORTA",Vector2(1146,653),false)
	make_play_button("SPRİNT",Vector2(996,675),false)
	button(match_ui,"DEĞİŞTİR",Vector2(20,104),Vector2(142,41),switch_player)
	rect_panel(match_ui,Vector2(538,605),Vector2(204,99),Color("#0a23259f"),10)
	radar=Control.new()
	radar.position=Vector2(544,610)
	radar.size=Vector2(192,88)
	radar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	match_ui.add_child(radar)
	radar.draw.connect(draw_radar)
	practice_ui=full_control(hud,"PracticeControls")
	rect_panel(practice_ui,Vector2(18,492),Vector2(405,207),Color("#102a31e9"),16)
	label(practice_ui,"VURUŞ AYARI",Vector2(34,503),Vector2(280,29),21,Color("#bdec82"))
	label(practice_ui,"Yön",Vector2(36,550),Vector2(85,24),18)
	aim_slider=slider(practice_ui,Vector2(118,548),Vector2(278,28),-.98,.98,aim)
	aim_slider.value_changed.connect(func(v:float): aim=v; update_trajectory())
	label(practice_ui,"Güç",Vector2(36,592),Vector2(80,27),18)
	power_slider=slider(practice_ui,Vector2(118,590),Vector2(278,28),.22,1.0,shot_power)
	power_slider.value_changed.connect(func(v:float): shot_power=v; update_trajectory())
	distance_label=label(practice_ui,"24 m",Vector2(36,637),Vector2(82,29),19)
	distance_slider=slider(practice_ui,Vector2(118,637),Vector2(278,28),18,33,practice_distance)
	distance_slider.step=1
	distance_slider.value_changed.connect(func(v:float): practice_distance=v; if_in_practice_reset())
	shot_style_button=button(practice_ui,"Falso",Vector2(1006,493),Vector2(246,60),cycle_shot)
	button(practice_ui,"YENİ TOP",Vector2(1006,570),Vector2(118,106),reset_practice)
	button(practice_ui,"VUR",Vector2(1134,570),Vector2(118,106),take_practice_shot,true)
	practice_info=label(practice_ui,"",Vector2(26,94),Vector2(510,50),20,Color.WHITE)
	overlay=full_control(root,"Menu")
	hud.visible=false

func slider(p:Control,pos:Vector2,sz:Vector2,lo:float,hi:float,val:float) -> HSlider:
	var s:=HSlider.new()
	s.position=pos
	s.size=sz
	s.min_value=lo
	s.max_value=hi
	s.step=.01
	s.value=val
	p.add_child(s)
	return s

func make_play_button(txt:String,center:Vector2,accent:bool) -> void:
	var p:=rect_panel(match_ui,center-Vector2(49,40),Vector2(98,80),Color("#c8ef7be0") if accent else Color("#123443bf"),40)
	p.add_theme_stylebox_override("panel",panel(Color("#c8ef7be5") if accent else Color("#123443c9"),40,Color("#d8eac577")))
	var l:=label(match_ui,txt,center-Vector2(45,17),Vector2(90,38),20,Color("#132819") if accent else Color.WHITE)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

func clear_overlay() -> void:
	for n in overlay.get_children():
		overlay.remove_child(n)
		n.queue_free()

func show_menu() -> void:
	paused=false
	mode="menu"
	for a in athletes:
		a.visible=true
		a.position=a.anchor
		a.motion=Vector3.ZERO
		a.select_ring.hide()
	for n in trajectory:
		n.hide()
	wall_mark.hide()
	hud.hide()
	overlay.show()
	clear_overlay()
	rect_panel(overlay,Vector2(25,24),Vector2(522,672),Color("#091c27ef"),24)
	label(overlay,"FOOTBALL",Vector2(56,53),Vector2(462,63),55,Color("#f0f7e9"))
	label(overlay,"ARENA 90+",Vector2(56,108),Vector2(460,63),55,Color("#c5f17e"))
	label(overlay,"V4  •  3D MOBİL PROTOTİP",Vector2(60,185),Vector2(460,30),18,Color("#b8cece"))
	button(overlay,"DERBİ  ·  FB — GS",Vector2(60,242),Vector2(450,75),start_match,true)
	button(overlay,"FRİKİK ANTRENMANI",Vector2(60,331),Vector2(450,63),func(): start_practice("free"))
	button(overlay,"PENALTI ANTRENMANI",Vector2(60,408),Vector2(450,63),func(): start_practice("penalty"))
	button(overlay,"MENAJERLİK  ·  SİMÜLASYON",Vector2(60,485),Vector2(450,63),show_manager)
	button(overlay,"Grafik: "+("Yüksek" if quality_high else "Akıcı"),Vector2(60,568),Vector2(450,58),toggle_quality)
	label(overlay,"Orijinal 3D karakterler · çevrimdışı",Vector2(60,643),Vector2(450,30),16,Color("#a3babb"))

func toggle_quality() -> void:
	quality_high=not quality_high
	sun.shadow_enabled=quality_high
	pitch.crowd.visible=quality_high
	show_menu()

func pause_toggle() -> void:
	if paused:
		resume_game()
		return
	if mode not in ["match","free","penalty"]:
		return
	paused=true
	resume_mode=mode
	overlay.show()
	clear_overlay()
	rect_panel(overlay,Vector2(420,160),Vector2(440,400),Color("#0b242ff5"),24)
	label(overlay,"MAÇ DURAKLATILDI",Vector2(455,202),Vector2(370,50),32,Color("#c5ef8c"))
	button(overlay,"DEVAM ET",Vector2(455,286),Vector2(370,70),resume_game,true)
	button(overlay,"ANA MENÜ",Vector2(455,376),Vector2(370,70),show_menu)

func resume_game() -> void:
	paused=false
	mode=resume_mode
	overlay.hide()
	clear_overlay()

func start_match() -> void:
	mode="match"
	paused=false
	overlay.hide()
	hud.show()
	match_ui.show()
	practice_ui.hide()
	camera_mode=0
	camera_button.text="Kamera · TV"
	score=[0,0]
	clock=0
	game_time=0
	training_attempts=0
	reset_kickoff(0)
	show_message("DERBİ BAŞLADI",2)

func reset_kickoff(t:int) -> void:
	for i in athletes.size():
		var p:=athletes[i]
		p.visible=true
		p.position=p.anchor
		p.motion=Vector3.ZERO
		p.face(Vector3.RIGHT if p.team==0 else Vector3.LEFT)
	carrier=9+t*11
	athletes[carrier].position=Vector3(-.35 if t==0 else .35,0,0)
	active=9
	set_active(active)
	reset_ball(Vector3.ZERO)
	carrier=9+t*11
	possession_lock=.4
	for n in trajectory:
		n.hide()
	wall_mark.hide()

func reset_ball(p:Vector3) -> void:
	ball_pos=Vector3(p.x,BALL_R,p.z)
	ball_vel=Vector3.ZERO
	ball_spin=0
	carrier=-1
	ball.position=ball_pos

func set_active(i:int) -> void:
	for p in athletes:
		p.select_ring.visible=false
	active=clampi(i,0,10)
	athletes[active].select_ring.visible=mode=="match"

func switch_player() -> void:
	if mode!="match" or paused:
		return
	if carrier>=0 and carrier<11:
		set_active(carrier)
		return
	var best:=-1
	var dist:=9999.0
	for i in range(1,11):
		if i==active:
			continue
		var d:=athletes[i].position.distance_to(ball_pos)
		if d<dist:
			dist=d
			best=i
	if best>=0:
		set_active(best)

func cycle_camera() -> void:
	camera_mode=(camera_mode+1)%CAMERA_NAMES.size()
	camera_button.text="Kamera · "+CAMERA_NAMES[camera_mode]

func start_practice(which:String) -> void:
	mode=which
	paused=false
	hud.show()
	overlay.hide()
	match_ui.hide()
	practice_ui.show()
	training_goals=0
	training_attempts=0
	camera_mode=3
	camera_button.text="Kamera · "+CAMERA_NAMES[camera_mode]
	aim=.65
	shot_power=.68
	shot_style=1 if which=="free" else 3
	aim_slider.set_value_no_signal(aim)
	power_slider.set_value_no_signal(shot_power)
	shot_style_button.text=SHOT_NAMES[shot_style]+"  ↻"
	distance_slider.visible=which=="free"
	distance_label.visible=which=="free"
	reset_practice()

func if_in_practice_reset() -> void:
	if mode=="free" and not practice_shot:
		reset_practice()

func reset_practice() -> void:
	if mode not in ["free","penalty"]:
		return
	practice_shot=false
	practice_finished=false
	paused=false
	var distance:=practice_distance if mode=="free" else 11.0
	var p:=Vector3(52.5-distance,0,0)
	reset_ball(p)
	for a in athletes:
		a.visible=false
		a.motion=Vector3.ZERO
		a.select_ring.hide()
	var kicker:=athletes[9]
	kicker.visible=true
	kicker.position=p-Vector3(1.0,0,0)
	kicker.face(Vector3.RIGHT)
	var g:=athletes[11]
	g.visible=true
	g.position=Vector3(51.85,0,0)
	g.face(Vector3.LEFT)
	g.model.rotation=Vector3.ZERO
	if mode=="free":
		# Wall center is exactly 9.15 m from ball; each member is placed on that arc.
		for i in 4:
			var z:=(float(i)-1.5)*.58
			var a:=athletes[12+i]
			a.visible=true
			a.position=p+Vector3(sqrt(WALL_DISTANCE*WALL_DISTANCE-z*z),0,z)
			a.face(Vector3.LEFT)
	wall_mark.visible=mode=="free"
	wall_mark.position=p+Vector3(0,.018,0)
	distance_label.text=str(roundi(distance))+" m"
	practice_info.text=("Frikik · "+str(roundi(distance))+" m · Baraj 9,15 m") if mode=="free" else "Penaltı · 11 m · 7,32 × 2,44 m kale"
	practice_info.text+="\nGol: "+str(training_goals)+" / "+str(training_attempts)
	show_message("Vuruş türünü, yönü ve gücü seç",2.5)
	update_trajectory()

func cycle_shot() -> void:
	if practice_shot:
		return
	shot_style=(shot_style+1)%SHOT_NAMES.size()
	shot_style_button.text=SHOT_NAMES[shot_style]+"  ↻"
	update_trajectory()

func practice_plan() -> Dictionary:
	var distance:=52.5-ball_pos.x
	var target_z:=aim*3.55
	var time:=distance/lerpf(13.0,28.0,shot_power)
	var target_y:=.42+shot_power*1.65
	var curve:=0.0
	if shot_style==1:
		curve=-signf(aim if absf(aim)>.1 else 1.0)*3.4
		target_y=.83+shot_power*1.25
	elif shot_style==2:
		time=distance/lerpf(8.0,15.0,shot_power)
		target_y=.30+shot_power*1.35
	elif shot_style==3:
		target_y=.40+shot_power*.72
		time*=1.06
	var start:=ball_pos
	# Ballistics account for gravity and lateral acceleration; dotted guide uses this exact model.
	var z_acc:=curve*2.0
	var velocity:=Vector3((52.5-start.x)/time,(target_y-start.y+.5*GRAVITY*time*time)/time,(target_z-start.z-.5*z_acc*time*time)/time)
	return {"v":velocity,"spin":z_acc,"time":time}

func update_trajectory() -> void:
	if mode not in ["free","penalty"] or practice_shot:
		return
	var plan:=practice_plan()
	var vel:Vector3=plan.v
	for i in trajectory.size():
		var t:=float(i+1)/trajectory.size()*float(plan.time)
		trajectory[i].position=ball_pos+vel*t+Vector3(0,-.5*GRAVITY*t*t,.5*float(plan.spin)*t*t)
		trajectory[i].visible=trajectory[i].position.y>=BALL_R

func take_practice_shot() -> void:
	if practice_shot or practice_finished or paused:
		return
	var plan:=practice_plan()
	ball_vel=plan.v
	ball_spin=plan.spin
	practice_shot=true
	training_attempts+=1
	possession_lock=.18
	athletes[9].kick_timer=.32
	for n in trajectory:
		n.hide()
	wall_mark.hide()
	show_message(SHOT_NAMES[shot_style].to_upper()+" VURUŞ",1.4)

func finish_practice(good:bool,why:String) -> void:
	if practice_finished:
		return
	practice_finished=true
	practice_shot=false
	ball_vel=Vector3.ZERO
	ball_spin=0.0
	if good:
		training_goals+=1
	practice_info.text=("Frikik" if mode=="free" else "Penaltı")+"  ·  Gol: "+str(training_goals)+" / "+str(training_attempts)
	show_message(why+"  ·  YENİ TOP",60)

func show_message(txt:String,duration:float) -> void:
	status_label.text=txt
	message_time=duration

func _input(event:InputEvent) -> void:
	if mode!="match" or paused:
		return
	if event is InputEventScreenTouch:
		var pos:Vector2=event.position
		if event.pressed:
			if pos.distance_to(joystick_origin)<110 and joystick_id==-1:
				joystick_id=event.index
				update_joystick(pos)
				get_viewport().set_input_as_handled()
			elif pos.distance_to(Vector2(1157,548))<58:
				shot_finger=event.index
				charging=true
				shoot_hold=0
				get_viewport().set_input_as_handled()
			elif pos.distance_to(Vector2(1003,573))<58:
				do_pass(false)
				get_viewport().set_input_as_handled()
			elif pos.distance_to(Vector2(1146,653))<58:
				do_pass(true)
				get_viewport().set_input_as_handled()
			elif pos.distance_to(Vector2(996,675))<58:
				sprint_finger=event.index
				sprint=true
				get_viewport().set_input_as_handled()
		else:
			if event.index==joystick_id:
				joystick_id=-1
				update_joystick(joystick_origin)
			if event.index==shot_finger:
				shot_finger=-1
				shoot_release()
			if event.index==sprint_finger:
				sprint_finger=-1
				sprint=false
	elif event is InputEventScreenDrag:
		if event.index==joystick_id:
			update_joystick(event.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			if event.position.distance_to(joystick_origin)<90:
				joystick_id=-2
				update_joystick(event.position)
			elif event.position.distance_to(Vector2(1157,548))<58:
				charging=true
				shoot_hold=0
			elif event.position.distance_to(Vector2(1003,573))<58:
				do_pass(false)
			elif event.position.distance_to(Vector2(1146,653))<58:
				do_pass(true)
			elif event.position.distance_to(Vector2(996,675))<58:
				sprint=true
		else:
			if joystick_id==-2:
				joystick_id=-1
				update_joystick(joystick_origin)
			if charging:
				shoot_release()
			sprint=false
	elif event is InputEventMouseMotion and joystick_id==-2:
		update_joystick(event.position)
	elif event is InputEventKey and not event.echo:
		if event.keycode==KEY_SPACE:
			if event.pressed:
				charging=true
				shoot_hold=0
			else:
				shoot_release()
		elif event.pressed:
			match event.keycode:
				KEY_E: do_pass(false)
				KEY_Q: do_pass(true)
				KEY_TAB: switch_player()
				KEY_C: cycle_camera()

func update_joystick(pos:Vector2) -> void:
	user_dir=(pos-joystick_origin).limit_length(57)/57.0
	joystick_knob.position=joystick_origin+user_dir*57-Vector2(30,30)

func shoot_release() -> void:
	charging=false
	if mode!="match":
		return
	if carrier==active:
		var goal:=Vector3(52.5,1.05,clampf(-athletes[active].position.z*.07,-2.7,2.7))
		var p:=lerpf(.35,1.0,clampf(shoot_hold/1.1,0,1))
		kick_to(active,goal,lerpf(15.0,29.0,p),1.1+p*.65,0)
	else:
		tackle()

func do_pass(lob:bool) -> void:
	if mode!="match" or paused:
		return
	if carrier!=active:
		switch_player()
		return
	var from:=athletes[active]
	var desired:=Vector3(user_dir.x,0,user_dir.y)
	if desired.length()<.1:
		desired=from.facing
	var best:=-1
	var best_s:=-9999.0
	for i in range(1,11):
		if i==active:
			continue
		var dif:=athletes[i].position-from.position
		var value:=desired.normalized().dot(dif.normalized())*11 - absf(dif.length()-(20 if lob else 12))*.22
		if value>best_s:
			best_s=value
			best=i
	if best>=0:
		var target:=athletes[best].position+athletes[best].motion*.25
		kick_to(active,target,19.0 if lob else 13.0,3.0 if lob else .16,0)
		set_active(best)

func kick_to(i:int,target:Vector3,speed:float,apex:float,spin:float) -> void:
	var from:=athletes[i]
	from.kick_timer=.32
	last_touch=from.team
	carrier=-1
	var delta:=target-ball_pos
	delta.y=0
	var t:=maxf(delta.length()/speed,.14)
	ball_vel=delta/t
	if apex<.3:
		ball_vel.y=.1
	else:
		ball_vel.y=minf(13.0,(target.y-ball_pos.y)/t+GRAVITY*t*.5) if target.y>.3 else sqrt(2*GRAVITY*apex)
	ball_spin=spin
	possession_lock=.32

func tackle() -> void:
	if carrier<11:
		return
	var p:=athletes[active]
	if p.position.distance_to(athletes[carrier].position)<1.65:
		if match_rng.randf()<.16:
			show_message("FAUL · Rakip serbest vuruş",2.5)
			set_piece_in_match(1)
		else:
			carrier=active
			last_touch=0
			possession_lock=.4
			show_message("TOP KAZANILDI",1.3)

func set_piece_in_match(team:int) -> void:
	var spot:=ball_pos
	spot.y=0
	var taker:=carrier if carrier>=0 else 9+team*11
	reset_ball(spot)
	carrier=taker
	athletes[taker].position=spot-Vector3(.45 if team==0 else -.45,0,0)
	var direction:=1.0 if team==0 else -1.0
	var index:=0
	for i in athletes.size():
		if athletes[i].team==team or athletes[i].keeper or index>=4:
			continue
		var z:=(index-1.5)*.6
		var wall_p:=spot+Vector3(direction*sqrt(WALL_DISTANCE*WALL_DISTANCE-z*z),0,z)
		if absf(wall_p.x)<52.1 and absf(wall_p.z)<33.4:
			athletes[i].position=wall_p
			index+=1
	possession_lock=1.0
	next_ai=game_time+1.1

func _physics_process(delta:float) -> void:
	if not is_instance_valid(ball):
		return
	if message_time>0:
		message_time-=delta
		if message_time<=0:
			status_label.text=""
	if mode=="menu" or mode=="manager":
		update_camera(delta)
		return
	if paused:
		return
	game_time+=delta
	possession_lock=maxf(possession_lock-delta,0)
	if mode=="match":
		if reset_delay>0:
			reset_delay-=delta
			if reset_delay<=0:
				reset_kickoff(1-last_touch)
		else:
			clock+=delta*15.0
			if clock>=90*60:
				show_message("MAÇ SONU",60)
				paused=true
				pause_toggle_end()
				return
			update_match(delta)
		score_label.text="FB  "+str(score[0])+" — "+str(score[1])+"  GS"
		clock_label.text="%02d:%02d"%[floori(clock/60),floori(clock)%60]
		radar.queue_redraw()
	else:
		score_label.text="ANTRENMAN"
		clock_label.text=str(training_goals)+"/"+str(training_attempts)
		if practice_shot:
			update_practice(delta)
		else:
			athletes[9].animate(delta)
			athletes[11].animate(delta)
	ball.position=ball_pos
	ball.rotate_z(ball_vel.length()*delta*1.2)
	ball_shadow.position=Vector3(ball_pos.x,.02,ball_pos.z)
	update_camera(delta)

func update_match(dt:float) -> void:
	var p:=athletes[active]
	var keyboard:=Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	var dir:=(user_dir+keyboard).limit_length(1.0)
	p.move_to(p.position+Vector3(dir.x,0,dir.y)*4.0,dt,1.34 if sprint or Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
	if charging:
		shoot_hold=minf(shoot_hold+dt,1.15)
		show_message("ŞUT GÜCÜ  %d%%"%roundi(shoot_hold/1.15*100),.1)
	var nearest:=[-1,-1]
	var dist:=[9999.0,9999.0]
	for i in athletes.size():
		if athletes[i].keeper or i==active:
			continue
		var d:=athletes[i].position.distance_to(ball_pos)
		var team:=athletes[i].team
		if d<dist[team]:
			dist[team]=d
			nearest[team]=i
	for i in athletes.size():
		if i==active:
			continue
		var a:=athletes[i]
		var target:=a.anchor+Vector3(clampf(ball_pos.x*.26,-12,12),0,clampf(ball_pos.z*.13,-5,5))
		if a.keeper:
			target=Vector3(-51.7 if a.team==0 else 51.7,0,clampf(ball_pos.z*.29,-3.1,3.1))
		elif i==carrier:
			target=a.position+Vector3(11 if a.team==0 else -11,0,-a.position.z*.13)
		elif i==nearest[a.team] and (carrier<0 or athletes[carrier].team!=a.team):
			target=Vector3(ball_pos.x,0,ball_pos.z)
		a.move_to(target,dt,.80 if i!=carrier else .92)
	if carrier>=0:
		var owner:=athletes[carrier]
		ball_pos=owner.position+owner.facing*.47+Vector3(0,BALL_R,0)
		ball_vel=Vector3.ZERO
		if carrier>=11 and game_time>=next_ai:
			next_ai=game_time+match_rng.randf_range(.8,1.8)
			if owner.position.x < -20 and match_rng.randf()<.7:
				kick_to(carrier,Vector3(-52.5,match_rng.randf_range(.5,1.9),match_rng.randf_range(-3.1,3.1)),24,1.4,0)
			elif match_rng.randf()<.43:
				var candidate:=carrier
				var best:=999.0
				for j in range(12,22):
					if j==carrier:
						continue
					var d:=owner.position.distance_to(athletes[j].position)
					if d<best and athletes[j].position.x<owner.position.x+7:
						best=d
						candidate=j
				if candidate!=carrier:
					kick_to(carrier,athletes[candidate].position,14,.16,0)
		# Opponents can intercept through nearby pressure (not an automatic every-frame steal).
		if possession_lock<=0:
			for i in athletes.size():
				if athletes[i].team!=owner.team and athletes[i].position.distance_to(ball_pos)<.62 and match_rng.randf()<dt*1.4:
					carrier=i
					last_touch=athletes[i].team
					possession_lock=.5
					if i<11:
						set_active(i)
					break
	else:
		var previous:=ball_pos
		advance_ball(dt)
		if goal_crossed(previous,ball_pos):
			var team:=0 if ball_pos.x>0 else 1
			score[team]+=1
			last_touch=team
			reset_delay=2.7
			ball_vel=Vector3.ZERO
			show_message("GOOOOL!  "+TEAM_NAMES[team],2.7)
			return
		if absf(ball_pos.x)>52.7 or absf(ball_pos.z)>34.2:
			var t:=1-last_touch
			var pt:=Vector3(clampf(ball_pos.x,-51.7,51.7),0,clampf(ball_pos.z,-33.4,33.4))
			reset_ball(pt)
			var best:=9999.0
			for i in range(t*11+1,t*11+11):
				var d:=athletes[i].position.distance_to(ball_pos)
				if d<best:
					carrier=i
					best=d
			athletes[carrier].position=pt-Vector3(.3,0,0)
			if t==0:
				set_active(carrier)
			possession_lock=.4
			show_message("TOP OYUN DIŞI · "+TEAM_NAMES[t],1.5)
			return
		if possession_lock<=0:
			for i in athletes.size():
				var a:=athletes[i]
				var dist_flat:=Vector2(a.position.x-ball_pos.x,a.position.z-ball_pos.z).length()
				if dist_flat<(.82 if a.keeper else .63) and ball_pos.y< (1.85 if a.keeper else .40):
					carrier=i
					last_touch=a.team
					possession_lock=.42
					if a.keeper:
						a.dive_timer=.38
						# Keepers distribute automatically, including the player's keeper.
						kick_to(i,a.position+Vector3(17 if a.team==0 else -17,0,4),18,2.5,0)
					elif a.team==0:
						set_active(i)
					break

func advance_ball(dt:float) -> void:
	if ball_pos.y<=BALL_R+.015 and ball_vel.y<.15:
		ball_vel.y=0
		ball_pos.y=BALL_R
		var planar:=Vector3(ball_vel.x,0,ball_vel.z)
		planar=planar.move_toward(Vector3.ZERO,dt*2.8)
		ball_vel.x=planar.x
		ball_vel.z=planar.z
	else:
		ball_pos.y+=ball_vel.y*dt-.5*GRAVITY*dt*dt
		ball_vel.y-=GRAVITY*dt
	ball_pos.x+=ball_vel.x*dt
	ball_pos.z+=ball_vel.z*dt+.5*ball_spin*dt*dt
	ball_vel.z+=ball_spin*dt
	if ball_pos.y<BALL_R:
		ball_pos.y=BALL_R
		ball_vel.y=absf(ball_vel.y)*.38
		ball_spin*=.35

func goal_crossed(a:Vector3,b:Vector3) -> bool:
	for sign_x in [-1.0,1.0]:
		# Entire ball must cross the goal line, and fit under the crossbar.
		var x:float=sign_x*(52.5+BALL_R)
		if (a.x-x)*sign_x<0 and (b.x-x)*sign_x>=0:
			var cross:=a.lerp(b,(x-a.x)/(b.x-a.x))
			if absf(cross.z)<=GOAL_W*.5-BALL_R and cross.y<=GOAL_H-BALL_R and cross.y>=BALL_R-.01:
				return true
	return false

func update_practice(dt:float) -> void:
	var prev:=ball_pos
	advance_ball(dt)
	var keeper:=athletes[11]
	var distance:=52.5-ball_pos.x
	var time_to_goal:=maxf(distance/maxf(ball_vel.x,.2),0)
	var predicted_z:=ball_pos.z+ball_vel.z*time_to_goal+.5*ball_spin*time_to_goal*time_to_goal
	var reaction:=distance<7.0 if mode=="penalty" else distance<13.0
	if reaction:
		keeper.move_to(Vector3(51.85,0,clampf(predicted_z,-3.05,3.05)),dt,.42 if mode=="penalty" else .49)
	else:
		keeper.animate(dt)
	athletes[9].animate(dt)
	if mode=="free" and possession_lock<=0:
		for i in range(12,16):
			var a:=athletes[i]
			if absf(ball_pos.x-a.position.x)<.34 and absf(ball_pos.z-a.position.z)<.36 and ball_pos.y<1.95:
				finish_practice(false,"BARAJDAN DÖNDÜ")
				return
	if ball_pos.x>51.05 and ball_pos.x<52.4 and ball_pos.y<2.02 and absf(ball_pos.z-keeper.position.z)<(.66 if ball_pos.y<1.45 else .44):
		keeper.dive_direction=signf(ball_pos.z-keeper.position.z)
		keeper.dive_timer=.42
		finish_practice(false,"KALECİ KURTARDI")
		return
	if goal_crossed(prev,ball_pos):
		finish_practice(true,"GOOOOL!")
	elif ball_pos.x>54.9 or absf(ball_pos.z)>12 or (ball_vel.length()<.25 and ball_pos.y<=BALL_R+.01):
		finish_practice(false,"AUT")

func update_camera(dt:float) -> void:
	var target:=Vector3(ball_pos.x*.62,0,ball_pos.z*.64)
	var pos:=Vector3(0,28,43)+target
	var fov:=48.0
	if mode=="menu" or mode=="manager":
		pos=Vector3(18,22,42)
		target=Vector3(10,0,0)
	elif mode=="free" or mode=="penalty":
		var origin:float=52.5-(practice_distance if mode=="free" else 11)
		target=Vector3(47.5,1.3,0)
		match camera_mode:
			0: pos=Vector3(origin+2,14,21)
			1: pos=Vector3(origin-6,4.0,5.5)
			2: pos=Vector3(43,24,13)
			3: pos=Vector3(origin-7,4.1,2.0); fov=52
	else:
		match camera_mode:
			1: pos=target+Vector3(-9,9,17); fov=59
			2: pos=target+Vector3(0,46,11); fov=55
			3: pos=target+Vector3(-25,12,0); fov=59
	camera.position=camera.position.lerp(pos,minf(dt*4.0,1))
	camera.look_at(target,Vector3.UP)
	camera.fov=lerpf(camera.fov,fov,minf(dt*4,1))

func draw_radar() -> void:
	radar.draw_rect(Rect2(Vector2.ZERO,radar.size),Color("#b2d0a096"),false,1)
	radar.draw_line(Vector2(96,0),Vector2(96,88),Color("#b2d0a096"),1)
	radar.draw_arc(Vector2(96,44),15,0,TAU,20,Color("#b2d0a096"),1)
	for a in athletes:
		var p:=Vector2((a.position.x+52.5)/105*192,(a.position.z+34)/68*88)
		radar.draw_circle(p,3.1,Color("#ffe061") if a.team==0 else Color("#e86a64"))
	radar.draw_circle(Vector2((ball_pos.x+52.5)/105*192,(ball_pos.z+34)/68*88),2.4,Color.WHITE)

func pause_toggle_end() -> void:
	overlay.show()
	clear_overlay()
	rect_panel(overlay,Vector2(400,185),Vector2(480,350),Color("#0c2733f5"),24)
	label(overlay,"MAÇ SONU",Vector2(455,213),Vector2(370,58),42,Color("#c9fa8c"))
	label(overlay,"FB  "+str(score[0])+" — "+str(score[1])+"  GS",Vector2(455,293),Vector2(370,58),40)
	button(overlay,"ANA MENÜ",Vector2(455,392),Vector2(370,70),show_menu,true)

func show_manager() -> void:
	mode="manager"
	paused=false
	overlay.show()
	hud.hide()
	clear_overlay()
	rect_panel(overlay,Vector2(32,27),Vector2(1216,665),Color("#0a232df5"),24)
	label(overlay,"MENAJERLİK  /  DERBİ MİNİ LİGİ",Vector2(64,51),Vector2(1000,55),36,Color("#c9f68d"))
	label(overlay,"Maçı oynamadan sonuçlandır · form ve taktik puanı etkiler",Vector2(64,111),Vector2(1110,34),21,Color("#c3d5d3"))
	manager_option=OptionButton.new()
	manager_option.position=Vector2(64,168)
	manager_option.size=Vector2(270,58)
	for s in ["Dengeli","Hücum","Savunma"]:
		manager_option.add_item(s)
	overlay.add_child(manager_option)
	button(overlay,"MAÇI SİMÜLE ET",Vector2(355,168),Vector2(330,58),simulate_manager,true)
	button(overlay,"ANA MENÜ",Vector2(1000,168),Vector2(190,58),show_menu)
	manager_label=label(overlay,"",Vector2(64,251),Vector2(715,400),22)
	rect_panel(overlay,Vector2(785,252),Vector2(405,328),Color("#142f39"),14)
	label(overlay,"TAKIM FORMU",Vector2(805,267),Vector2(340,36),24,Color("#c9f68d"))
	manager_chart=Control.new()
	manager_chart.position=Vector2(805,315)
	manager_chart.size=Vector2(360,223)
	manager_chart.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.add_child(manager_chart)
	manager_chart.draw.connect(draw_form_chart)
	label(overlay,"FB  ·  Sarı     GS  ·  Kırmızı",Vector2(805,542),Vector2(360,29),17,Color("#dce5de"))
	render_manager()

func poisson(lambda:float) -> int:
	var threshold:=exp(-lambda)
	var p:=1.0
	var k:=0
	while p>threshold and k<10:
		k+=1
		p*=match_rng.randf()
	return maxi(0,k-1)

func simulate_manager() -> void:
	# Estimated goals: squad attack/defense indices, form, tactical risk, and home advantage.
	var quality:=[squad_quality(0),squad_quality(1)]
	var tactics:=manager_option.selected
	var tactical_attack:=.33 if tactics==1 else -.30 if tactics==2 else 0.0
	var tactical_risk:=.38 if tactics==1 else -.21 if tactics==2 else 0.0
	var home:=.17 if career_round%2==0 else -.17
	var xg0:=clampf(1.35+(quality[0]-quality[1])*.045+(career_form[0]-career_form[1])*.013+home+tactical_attack,.20,3.7)
	var xg1:=clampf(1.35+(quality[1]-quality[0])*.045+(career_form[1]-career_form[0])*.013-home+tactical_risk,.20,3.7)
	var a:=poisson(xg0)
	var b:=poisson(xg1)
	career_table[0]+=3 if a>b else 1 if a==b else 0
	career_table[1]+=3 if b>a else 1 if a==b else 0
	career_form[0]=clampf(career_form[0]*.80+(85 if a>b else 65 if a==b else 40)*.20,0,100)
	career_form[1]=clampf(career_form[1]*.80+(85 if b>a else 65 if a==b else 40)*.20,0,100)
	career_round+=1
	career_history.append(Vector2(career_form[0],career_form[1]))
	if career_history.size()>15:
		career_history.pop_front()
	career_logs.push_front("FB %d — %d GS    |    xG %.2f — %.2f    |    Form %d / %d"%[a,b,xg0,xg1,roundi(career_form[0]),roundi(career_form[1])])
	if career_logs.size()>30:
		career_logs.pop_back()
	save_career()
	render_manager()

func render_manager() -> void:
	var s:="FENERBAHÇE  ·  %d puan  ·  Form %d/100\nGALATASARAY  ·  %d puan  ·  Form %d/100\n\nSON MAÇLAR\n"%[career_table[0],roundi(career_form[0]),career_table[1],roundi(career_form[1])]
	for i in range(mini(career_logs.size(),6)):
		s+=career_logs[i]+"\n"
	manager_label.text=s
	if is_instance_valid(manager_chart):
		manager_chart.queue_redraw()

func squad_quality(t:int) -> float:
	var total:=0.0
	var weights:=0.0
	for i in range(11):
		var w:=1.25 if i==0 or i>=8 else 1.0
		total+=float(ratings[t][i])*w
		weights+=w
	return total/weights

func draw_form_chart() -> void:
	var width:=320.0
	var height:=185.0
	var origin:=Vector2(34,9)
	for n in range(5):
		var y:=origin.y+height*n/4.0
		manager_chart.draw_line(Vector2(origin.x,y),Vector2(origin.x+width,y),Color("#56737a"),1)
		manager_chart.draw_string(ThemeDB.fallback_font,Vector2(0,y+5),str(100-n*25),HORIZONTAL_ALIGNMENT_LEFT,30,13,Color("#b0c9c6"))
	for t in 2:
		var points:=PackedVector2Array()
		for i in career_history.size():
			var value:=career_history[i].x if t==0 else career_history[i].y
			points.append(origin+Vector2(width*float(i)/maxf(career_history.size()-1,1),height*(1.0-value/100.0)))
		var col:=Color("#f9d65b") if t==0 else Color("#ee6d75")
		if points.size()>1:
			manager_chart.draw_polyline(points,col,3.0,true)
		for point in points:
			manager_chart.draw_circle(point,3.4,col)

func save_career() -> void:
	if "--self-test" in OS.get_cmdline_user_args():
		return
	var cfg:=ConfigFile.new()
	cfg.set_value("career","form",career_form)
	cfg.set_value("career","points",career_table)
	cfg.set_value("career","logs",career_logs)
	cfg.set_value("career","history",career_history)
	cfg.set_value("career","round",career_round)
	cfg.save("user://arena_career.cfg")

func load_career() -> void:
	if "--self-test" in OS.get_cmdline_user_args():
		return
	var cfg:=ConfigFile.new()
	if cfg.load("user://arena_career.cfg")!=OK:
		return
	career_form=cfg.get_value("career","form",[65.0,65.0])
	career_table=cfg.get_value("career","points",[0,0])
	career_logs.assign(cfg.get_value("career","logs",[]))
	career_history.assign(cfg.get_value("career","history",[Vector2(65,65)]))
	career_round=cfg.get_value("career","round",0)

func self_test() -> void:
	start_practice("free")
	var distance:=Vector2(athletes[12].position.x-ball_pos.x,athletes[12].position.z-ball_pos.z).length()
	assert(absf(distance-WALL_DISTANCE)<.01)
	aim=.88
	shot_style=1
	shot_power=.72
	take_practice_shot()
	for i in 300:
		if not practice_shot:
			break
		update_practice(1.0/120.0)
	assert(practice_finished and training_goals==1)
	print("TEST free kick: ",status_label.text," wall=",distance)
	start_practice("penalty")
	aim=.96
	shot_style=2
	shot_power=.60
	take_practice_shot()
	for i in 300:
		if not practice_shot:
			break
		update_practice(1.0/120.0)
	assert(practice_finished and training_goals==1)
	print("TEST penalty: ",status_label.text)
	assert(goal_crossed(Vector3(52.4,1,3.2),Vector3(52.8,1,3.2)))
	assert(not goal_crossed(Vector3(52.4,2.5,0),Vector3(52.8,2.5,0)))
	start_match()
	assert(athletes.size()==22)
	for i in 120:
		update_match(1.0/60.0)
	do_pass(false)
	for i in 120:
		update_match(1.0/60.0)
	print("TEST match: 22 players, passing and AI update complete")
	show_manager()
	for i in 8:
		simulate_manager()
	assert(career_logs.size()==8)
	print("TEST manager: ",career_table," / ",career_form)
	print("ALL TESTS PASSED")
	get_tree().quit()
