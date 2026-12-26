extends Node3D
class_name Athlete

var team := 0
var number := 1
var role := "CM"
var anchor := Vector3.ZERO
var keeper := false
var speed := 6.8
var phase := 0.0
var motion := Vector3.ZERO
var facing := Vector3.FORWARD
var kick_timer := 0.0
var dive_timer := 0.0
var dive_direction := 1.0
var model: Node3D
var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []
var arms: Array[Node3D] = []
var forearms: Array[Node3D] = []
var select_ring: MeshInstance3D
var height_scale := 1.0

func mat(c: Color, rough: float = .85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

func capsule(parent: Node3D, xyz: Vector3, radius: float, h: float, material: Material) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = maxf(h, radius * 2.0)
	mesh.radial_segments = 8
	mesh.rings = 4
	return add_mesh(parent, mesh, xyz, material)

func sphere(parent: Node3D, xyz: Vector3, xyz_scale: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 10
	mesh.rings = 5
	var instance := add_mesh(parent, mesh, xyz, material)
	instance.scale = xyz_scale
	return instance

func add_mesh(parent: Node3D, mesh: Mesh, xyz: Vector3, material: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = material
	n.position = xyz
	parent.add_child(n)
	return n

func pivot(parent: Node3D, xyz: Vector3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = xyz
	return n

func configure(t: int, num: int, r: String, pos: Vector3) -> void:
	team = t
	number = num
	role = r
	keeper = r == "GK"
	anchor = pos
	position = pos
	speed = 7.2 if r == "FW" else (6.6 if r == "CB" else 6.9)
	height_scale = 1.03 if keeper else 0.96 + float((number * 7 + team) % 11) * .009
	phase = num * .73
	var home := Color("#f4d022") if t == 0 else Color("#ec8d24")
	var away := Color("#0d254d") if t == 0 else Color("#9b1d32")
	if keeper:
		home = Color("#29ad93") if t == 0 else Color("#82a9ec")
		away = home.darkened(.22)
	var skins := [Color("#e4ad85"), Color("#b87b56"), Color("#87523a"), Color("#e7ba97"), Color("#62402a")]
	var skin := mat(skins[(number * 3 + team) % skins.size()])
	var hair := mat(Color("#241b19") if number % 3 != 0 else Color("#79503b"))
	var shirt := mat(home)
	var dark := mat(away)
	var boot := mat(Color("#202635") if number % 3 == 0 else Color("#e5e9e8"))
	var shorts := mat(Color("#152b49") if t == 0 and not keeper else Color("#e8e6dc") if not keeper else away)
	model = pivot(self, Vector3.ZERO)
	model.scale = Vector3.ONE * height_scale
	# Body proportions and individual articulated limbs. Forward is local -Z.
	var torso := CylinderMesh.new()
	torso.top_radius = .235
	torso.bottom_radius = .177
	torso.height = .48
	torso.radial_segments = 12
	var body := add_mesh(model, torso, Vector3(0,1.24,0), shirt)
	body.scale.z = .63
	var stripe := BoxMesh.new()
	stripe.size = Vector3(.088, .43, .026)
	for x in [-.117,.117]:
		add_mesh(model,stripe,Vector3(x,1.23,-.128),dark)
		add_mesh(model,stripe,Vector3(x,1.23,.128),dark)
	sphere(model,Vector3(0,.96,0),Vector3(.37,.23,.26),shorts)
	capsule(model,Vector3(0,1.51,0),.066,.15,skin)
	sphere(model,Vector3(0,1.67,0),Vector3(.23,.28,.22),skin)
	sphere(model,Vector3(0,1.74,.019),Vector3(.232,.16,.226),hair)
	# Ears and face plane detail.
	for side in [-1.0,1.0]:
		sphere(model,Vector3(side*.108,1.66,0),Vector3(.042,.069,.04),skin)
	sphere(model,Vector3(0,1.65,-.105),Vector3(.054,.064,.065),skin)
	for side in [-1.0,1.0]:
		var a := pivot(model, Vector3(side * .24,1.40,0))
		a.rotation.z = side * .12
		capsule(a,Vector3(0,-.09,0),.084,.20,dark if keeper else shirt)
		capsule(a,Vector3(0,-.218,0),.049,.22,skin)
		var fore := pivot(a,Vector3(0,-.29,0))
		capsule(fore,Vector3(0,-.118,0),.042,.247,skin)
		sphere(fore,Vector3(0,-.244,0),Vector3(.095,.13,.08),mat(Color("#dce4e8")) if keeper else skin)
		arms.append(a)
		forearms.append(fore)
		var leg := pivot(model, Vector3(side*.105,.92,0))
		capsule(leg,Vector3(0,-.115,0),.108,.25,shorts)
		capsule(leg,Vector3(0,-.303,0),.074,.23,skin)
		var shin := pivot(leg,Vector3(0,-.405,0))
		capsule(shin,Vector3(0,-.177,0),.065,.39,dark)
		sphere(shin,Vector3(0,-.43,-.052),Vector3(.145,.13,.25),boot)
		thighs.append(leg)
		shins.append(shin)
	var label := Label3D.new()
	label.text = str(number)
	label.font_size = 38
	label.pixel_size = .004
	label.outline_size = 2
	label.modulate = Color.WHITE
	label.position = Vector3(0,1.29,.154)
	label.rotate_y(PI)
	model.add_child(label)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = .36
	ring_mesh.outer_radius = .40
	ring_mesh.rings = 20
	ring_mesh.ring_segments = 8
	var rm := mat(Color("#bfff70"))
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	select_ring = add_mesh(self,ring_mesh,Vector3(0,.028,0),rm)
	select_ring.visible = false

func move_to(target: Vector3, delta: float, pace: float = 1.0) -> void:
	var d := target - position
	d.y = 0
	if d.length() > .12:
		var vel := d.normalized() * minf(speed * pace, d.length()/maxf(delta,.001))
		motion = motion.lerp(vel,minf(delta*9.0,1))
	else:
		motion = motion.move_toward(Vector3.ZERO,delta*35.0)
	position += motion * delta
	position.x = clampf(position.x,-52.1,52.1)
	position.z = clampf(position.z,-33.4,33.4)
	if motion.length() > .4:
		face(motion,delta)
	animate(delta)

func face(direction: Vector3, delta: float = 1.0) -> void:
	var dir := Vector3(direction.x,0,direction.z)
	if dir.length() > .02:
		facing = dir.normalized()
		rotation.y = lerp_angle(rotation.y, atan2(-facing.x,-facing.z), minf(delta*12.0,1.0))

func animate(delta: float) -> void:
	if not is_instance_valid(model):
		return
	var amount := clampf(motion.length()/7.0,0,1)
	phase += delta * (2.5+amount*9.0)
	kick_timer = maxf(kick_timer-delta,0)
	dive_timer = maxf(dive_timer-delta,0)
	model.position.y = absf(sin(phase))*.032*amount
	model.rotation.z = lerpf(model.rotation.z, (sin(phase)*.035*amount) if dive_timer <= 0 else dive_direction*1.20, minf(delta*9.0,1))
	model.rotation.x = -.08*amount
	for i in 2:
		var wave := sin(phase + i*PI)*.65*amount
		thighs[i].rotation.x = wave
		shins[i].rotation.x = maxf(-wave*.85,0)
		arms[i].rotation.x = -wave*.72
		forearms[i].rotation.x = -.22 - amount*.26
		if kick_timer > 0 and i == 0:
			thighs[i].rotation.x = -sin(kick_timer/.32*PI)*1.15
			shins[i].rotation.x = .3
		if dive_timer > 0:
			arms[i].rotation.z = (-1.0 if i == 0 else 1.0)*.95
		else:
			arms[i].rotation.z = (-1.0 if i == 0 else 1.0)*.12
