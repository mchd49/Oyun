extends Node3D
class_name ArenaPitch
var materials: Dictionary = {}
var crowd: MultiMeshInstance3D
var shadows := true

func material(c: Color, lit: bool = true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = .9
	if not lit:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func box(at: Vector3, size: Vector3, mat: Material, parent: Node3D = self) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	n.position = at
	parent.add_child(n)
	return n

func line(a: Vector3,b: Vector3,w: float,m: Material) -> void:
	var diff := b-a
	var n := box((a+b)*.5,Vector3(w,.017,diff.length()),m)
	n.rotation.y = atan2(diff.x,diff.z)

func circle(at: Vector3,r: float,a: float,b: float,m: Material,segments: int=64) -> void:
	for i in segments:
		var p := a+(b-a)*float(i)/segments
		var q := a+(b-a)*float(i+1)/segments
		line(at+Vector3(cos(p)*r,0,sin(p)*r),at+Vector3(cos(q)*r,0,sin(q)*r),.095,m)

func rod(a: Vector3,b: Vector3,r: float,m: Material) -> void:
	var diff := b-a
	var mesh := CylinderMesh.new()
	mesh.height = diff.length()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.radial_segments = 6
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	add_child(n)
	n.position = (a+b)*.5
	if absf(diff.normalized().dot(Vector3.UP)) < .999:
		n.basis = Basis.looking_at(diff.normalized(),Vector3.UP).rotated(Vector3.RIGHT,PI/2)
		# Align cylinder Y with segment.
		n.quaternion = Quaternion(Vector3.UP,diff.normalized())

func build() -> void:
	var base := material(Color("#235b37"))
	var grass_a := material(Color("#337943"))
	var grass_b := material(Color("#2b6d3d"))
	var noise := FastNoiseLite.new()
	noise.frequency = .18
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.noise = noise
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color("#65765c"),Color("#d2e2b9")])
	tex.color_ramp = ramp
	tex.seamless = true
	for m in [grass_a,grass_b]:
		m.albedo_texture = tex
		m.uv1_scale = Vector3(7,7,7)
	box(Vector3(0,-.28,0),Vector3(123,.5,86),base)
	for i in 14:
		box(Vector3(-52.5+(i+.5)*7.5,-.024,0),Vector3(7.5,.04,68),grass_a if i%2==0 else grass_b)
	var white := material(Color("#ecf2d9"))
	var yy := .012
	for z in [-34.0,34.0]:
		line(Vector3(-52.5,yy,z),Vector3(52.5,yy,z),.12,white)
	for x in [-52.5,0.0,52.5]:
		line(Vector3(x,yy,-34),Vector3(x,yy,34),.12,white)
	circle(Vector3(0,yy,0),9.15,0,TAU,white)
	box(Vector3(0,.023,0),Vector3(.21,.015,.21),white)
	for side in [-1.0,1.0]:
		var end: float = side*52.5
		for dims in [Vector2(16.5,20.16),Vector2(5.5,9.16)]:
			var front: float = end-side*dims.x
			for z in [-dims.y,dims.y]:
				line(Vector3(end,yy,z),Vector3(front,yy,z),.12,white)
			line(Vector3(front,yy,-dims.y),Vector3(front,yy,dims.y),.12,white)
		var spot := Vector3(end-side*11,yy,0)
		box(spot,Vector3(.2,.02,.2),white)
		var angle := 0.93
		circle(spot,9.15,PI-angle,PI+angle,white,30) if side > 0 else circle(spot,9.15,-angle,angle,white,30)
		for side_z in [-1.0,1.0]:
			var corner := Vector3(end,yy,side_z*34)
			var start := PI if side>0 else -0.0
			if side_z > 0:
				start = PI if side>0 else -PI/2
			else:
				start = PI/2 if side>0 else 0
			circle(corner,1,start,start+PI/2,white,12)
		build_goal(side,white)
	build_stands()

func build_goal(side: float, white: Material) -> void:
	var x := side*52.5
	var back := x+side*2.2
	var w := 3.66
	var h := 2.44
	for z in [-w,w]:
		rod(Vector3(x,0,z),Vector3(x,h,z),.06,white)
		rod(Vector3(x,h,z),Vector3(back,1.8,z),.026,white)
		rod(Vector3(back,0,z),Vector3(back,1.8,z),.025,white)
		rod(Vector3(x,0,z),Vector3(back,0,z),.026,white)
	rod(Vector3(x,h,-w),Vector3(x,h,w),.06,white)
	var nm := material(Color("#d5e2d3"))
	var transforms: Array[Transform3D] = []
	for i in range(31):
		var z := -w+i*2*w/30
		transforms.append(segment(Vector3(x,h,z),Vector3(back,1.8,z),.012))
		transforms.append(segment(Vector3(back,1.8,z),Vector3(back,0,z),.012))
	for j in range(9):
		var y := float(j)*1.8/8
		transforms.append(segment(Vector3(back,y,-w),Vector3(back,y,w),.012))
		for z in [-w,w]:
			transforms.append(segment(Vector3(x,y* h/1.8,z),Vector3(back,y,z),.012))
	for k in range(9):
		var ratio := float(k)/8
		var xx := lerpf(x,back,ratio)
		var top := lerpf(h,1.8,ratio)
		transforms.append(segment(Vector3(xx,top,-w),Vector3(xx,top,w),.012))
		for z in [-w,w]:
			transforms.append(segment(Vector3(xx,0,z),Vector3(xx,top,z),.012))
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i,transforms[i])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = mm
	instance.material_override = nm
	add_child(instance)


func segment(a:Vector3,b:Vector3,r:float) -> Transform3D:
	var d := b-a
	var basis := Basis(Quaternion(Vector3.UP,d.normalized())).scaled_local(Vector3(r,d.length(),r))
	return Transform3D(basis,(a+b)*.5)

func build_stands() -> void:
	var concrete := material(Color("#26333f"))
	var seat := material(Color("#394c66"))
	var dark := material(Color("#112438"))
	var rail := material(Color("#9bb4b7"))
	var ad := material(Color("#133a32"),false)
	for side in [-1.0,1.0]:
		for i in range(6):
			box(Vector3(0,.45+i*.65,side*(39.5+i*1.45)),Vector3(118,.85+i*1.3,1.52),concrete)
			box(Vector3(0,1.0+i*.65,side*(39.5+i*1.45)),Vector3(116,.18,1.17),seat)
			box(Vector3(side*(58.5+i*1.45),.45+i*.65,0),Vector3(1.5,.85+i*1.3,77),concrete)
			box(Vector3(side*(58.5+i*1.45),1.0+i*.65,0),Vector3(1.18,.18,76),seat)
		box(Vector3(0,8.7,side*47.8),Vector3(125,.45,7),dark)
		box(Vector3(side*66.5,8.7,0),Vector3(6,.45,89),dark)
		box(Vector3(0,.7,side*36.6),Vector3(110,1.2,.25),ad)
		box(Vector3(side*55.4,.7,0),Vector3(.25,1.2,73),ad)
		for j in range(9):
			box(Vector3(-53+j*13,4.4,side*48.5),Vector3(.35,8.4,.35),rail)
		for j in range(8):
			var label := Label3D.new()
			label.text = "ARENA 90+   ·   FOOTBALL"
			label.font_size = 38
			label.pixel_size = .014
			label.modulate = Color("#dcf5b1")
			label.position = Vector3(-48+j*13,.76,side*36.45)
			label.rotation.y = PI if side>0 else 0
			add_child(label)
	var crowd_mesh := CapsuleMesh.new()
	crowd_mesh.radius=.23
	crowd_mesh.height=.72
	crowd_mesh.radial_segments=5
	crowd_mesh.rings=2
	var mm := MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=crowd_mesh
	mm.instance_count=2600
	var rng := RandomNumberGenerator.new()
	rng.seed=9027
	var colors := [Color("#f2cc2b"),Color("#22436d"),Color("#b3293a"),Color("#eee1ce"),Color("#556b81"),Color("#e89530")]
	for i in range(mm.instance_count):
		var s := -1.0 if i%2==0 else 1.0
		var row := i%6
		var pos := Vector3(rng.randf_range(-56,56),1.4+row*.65,s*(39.5+row*1.45))
		if i%5==0:
			pos = Vector3(s*(58.5+row*1.45),1.4+row*.65,rng.randf_range(-36,36))
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,pos))
		mm.set_instance_color(i,colors[rng.randi_range(0,colors.size()-1)])
	crowd = MultiMeshInstance3D.new()
	crowd.multimesh=mm
	var cm := StandardMaterial3D.new()
	cm.vertex_color_use_as_albedo=true
	cm.roughness=.95
	crowd.material_override=cm
	add_child(crowd)
