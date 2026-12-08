extends RefCounted
## Two travellers sitting on logs with their backs to the camera, facing the fire.

const U = preload("res://scripts/util.gd")


static func build_all(parent: Node3D, seat_mat: Material) -> void:
	build(parent, seat_mat, {
		"pos": Vector3(-1.72, 0, 0.98), "sh": 0.93, "lean": 0.05, "headF": 0.02,
		"knee": [0.12, 0.47, 0.42], "elbow": [0.22, 0.64, 0.2], "hand": [0.13, 0.53, 0.42],
		"hat": true, "poncho": true, "chest": 0.15, "cloth": 0x2b2420, "skin": 0x5a3e2e, "hair": 0x77716a,
	})
	build(parent, seat_mat, {
		"pos": Vector3(1.62, 0, 1.22), "sh": 0.86, "lean": 0.2, "headF": 0.08,
		"knee": [0.11, 0.48, 0.42], "elbow": [0.15, 0.55, 0.36], "hand": [0.06, 0.64, 0.5],
		"book": true, "chest": 0.165, "cloth": 0x1d2129, "skin": 0x6b4a38, "hair": 0x15110f,
	})


static func _limb(g: Node3D, a: Vector3, b: Vector3, r: float, m: Material) -> MeshInstance3D:
	var node: MeshInstance3D = U.mi(U.capsule(r, maxf(0.001, a.distance_to(b))), m, g)
	U.span(node, a, b)
	return node


static func _ball(g: Node3D, p: Vector3, s: Vector3, m: Material) -> MeshInstance3D:
	var node: MeshInstance3D = U.mi(U.sphere(1.0, 22, 16), m, g, p)
	node.scale = s
	return node


static func build(parent: Node3D, seat_mat: Material, o: Dictionary) -> Node3D:
	var g := Node3D.new()
	parent.add_child(g)
	var cloth: StandardMaterial3D = U.mat(o["cloth"], 1.0)
	var skin: StandardMaterial3D = U.mat(o["skin"], 0.85)
	var dark: StandardMaterial3D = U.mat(0x14110f, 1.0)
	var hair: StandardMaterial3D = U.mat(o["hair"], 0.95)
	var sh: float = o["sh"]
	var lean: float = o["lean"]
	var head_f: float = o["headF"]
	var knee: Array = o["knee"]
	var elbow: Array = o["elbow"]
	var hand: Array = o["hand"]

	var seat: MeshInstance3D = U.mi(U.cyl(0.16, 0.17, 1.1, 18), seat_mat, g, Vector3(0, 0.17, -0.02))
	seat.rotation.z = PI / 2
	seat.set_instance_shader_parameter("radius", 0.17)

	var s := Vector3(0, sh, lean)
	var hd := Vector3(0, sh + 0.2, lean + head_f)
	_ball(g, Vector3(0, 0.43, 0), Vector3(0.17, 0.11, 0.14), cloth)
	_limb(g, Vector3(0, 0.48, 0), s, o["chest"], cloth).scale = Vector3(1.2, 1, 0.82)
	_ball(g, Vector3(0, sh - 0.04, lean), Vector3(0.23, 0.085, 0.13), cloth)
	_limb(g, s, Vector3(0, sh + 0.1, lean + head_f * 0.5), 0.05, skin)
	_ball(g, hd, Vector3(0.088, 0.104, 0.096), hair)
	for sx in [-1.0, 1.0]:
		var k := Vector3(sx * knee[0], knee[1], knee[2])
		var f := Vector3(sx * (knee[0] + 0.02), 0.07, knee[2] + 0.06)
		_limb(g, Vector3(sx * 0.09, 0.43, 0), k, 0.075, cloth)
		_limb(g, k, f, 0.058, cloth)
		_ball(g, Vector3(sx * (knee[0] + 0.02), 0.045, knee[2] + 0.14), Vector3(0.05, 0.04, 0.12), dark)
		var sp := Vector3(sx * 0.19, sh - 0.03, lean)
		var e := Vector3(sx * elbow[0], elbow[1], elbow[2])
		var hp := Vector3(sx * hand[0], hand[1], hand[2])
		_limb(g, sp, e, 0.058, cloth)
		_limb(g, e, hp, 0.05, cloth)
		_ball(g, hp, Vector3(0.045, 0.035, 0.06), skin)

	if o.get("poncho", false):
		var pm: ShaderMaterial = U.shader_mat("res://shaders/serape.gdshader")
		var pc: MeshInstance3D = U.mi(U.cyl(0.19, 0.4, sh - 0.38, 32, false), pm, g, Vector3(0, (sh + 0.43) / 2.0, lean * 0.5))
		pc.rotation.x = atan2(lean, sh - 0.43)
	if o.get("hat", false):
		var hm: StandardMaterial3D = U.mat(0x6b5a3e, 1.0)
		hm.cull_mode = BaseMaterial3D.CULL_DISABLED
		var br: MeshInstance3D = U.mi(U.cyl(0.27, 0.28, 0.014, 40), hm, g, hd + Vector3(0, 0.07, 0))
		br.rotation.x = 0.08
		U.mi(U.cyl(0.085, 0.11, 0.13, 24), hm, g, hd + Vector3(0, 0.13, 0))
	if o.get("book", false):
		var b: MeshInstance3D = U.mi(U.box(0.17, 0.014, 0.12), U.mat(0xd3cab4, 0.9), g, Vector3(0, 0.67, 0.5))
		b.rotation.x = -0.55

	var pos: Vector3 = o["pos"]
	g.transform = Transform3D(U.face(-pos), pos)
	return g
