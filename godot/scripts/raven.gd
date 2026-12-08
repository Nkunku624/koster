extends Node3D
## The raven: perches on the stump, takes off into the dark, comes back circling the fire and lands again.

const U = preload("res://scripts/util.gd")
const PSEAT := Vector3(0.95, 0.763, -1.95)

var rb := Node3D.new()
var head_g := Node3D.new()
var legs := Node3D.new()
var wings: Array = []
var state := "perch"
var t := 0.0
var dur := 8.0
var phase := 0.0
var spread := 0.0
var curve: Array = []  # [points: PackedVector3Array, lengths: PackedFloat32Array]
var to_fire := Vector3(-PSEAT.x, 0, -PSEAT.z).normalized()


func _ready() -> void:
	var m: ShaderMaterial = U.shader_mat("res://shaders/raven.gdshader")
	add_child(rb)
	var body: MeshInstance3D = U.mi(U.sphere(1.0, 22, 16), m, rb)
	body.scale = Vector3(0.072, 0.078, 0.2)
	var ruff: MeshInstance3D = U.mi(U.sphere(1.0, 16, 12), m, rb, Vector3(0, 0.035, 0.14))
	ruff.scale = Vector3(0.05, 0.058, 0.075)
	head_g.position = Vector3(0, 0.06, 0.2)
	head_g.rotation_order = EULER_ORDER_XYZ
	rb.add_child(head_g)
	var hm: MeshInstance3D = U.mi(U.sphere(0.052, 16, 12), m, head_g, Vector3(0, 0, 0.012))
	hm.scale = Vector3(1, 1, 1.2)
	var beak: MeshInstance3D = U.mi(U.cyl(0.0, 0.021, 0.095, 10), m, head_g, Vector3(0, -0.006, 0.1))
	beak.rotation.x = PI / 2
	var eye_m: StandardMaterial3D = U.mat(0x000000, 0.06, 0.6)
	for sx in [-1.0, 1.0]:
		U.mi(U.sphere(0.0085, 8, 6), eye_m, head_g, Vector3(sx * 0.04, 0.014, 0.045), false)
	U.mi(U.flat_shape(PackedFloat32Array([-0.03, 0, 0.03, 0, 0.07, 0.2, 0, 0.24, -0.07, 0.2]), false), m, rb, Vector3(0, 0, -0.17))
	var inner := PackedFloat32Array([0, -0.025, 0.22, -0.012, 0.22, 0.15, 0.11, 0.17, 0, 0.18])
	var outer := PackedFloat32Array([0, -0.012, 0.12, -0.004, 0.22, 0.02, 0.30, 0.056, 0.25, 0.072, 0.296, 0.092, 0.238, 0.1, 0.272, 0.126, 0.212, 0.124, 0.238, 0.152, 0.176, 0.142, 0.19, 0.168, 0.12, 0.162, 0, 0.15])
	for side in [1.0, -1.0]:
		var w := Node3D.new()
		w.position = Vector3(side * 0.068, 0.04, 0.08)
		rb.add_child(w)
		U.mi(U.flat_shape(inner, side < 0.0), m, w)
		var o := Node3D.new()
		o.position = Vector3(side * 0.22, 0, 0)
		o.rotation_order = EULER_ORDER_XYZ
		w.add_child(o)
		U.mi(U.flat_shape(outer, side < 0.0), m, o)
		wings.append([w, o, side])
	for sx in [-1.0, 1.0]:
		U.mi(U.cyl(0.006, 0.006, 0.08, 6), m, legs, Vector3(sx * 0.03, -0.1, 0))
		U.mi(U.box(0.03, 0.006, 0.05), m, legs, Vector3(sx * 0.03, -0.14, 0.015))
	legs.rotation_order = EULER_ORDER_XYZ
	rb.add_child(legs)
	rb.rotation_order = EULER_ORDER_XYZ
	rb.rotation.x = -0.42
	rb.scale = Vector3.ONE * 1.15
	_perch_pose()


func _perch_pose() -> void:
	transform = Transform3D(U.face(Vector3(-PSEAT.x, 0, -PSEAT.z)), PSEAT)


func _rdir() -> Vector3:
	var a := randf() * TAU
	return Vector3(cos(a), 0, sin(a))


# --- centripetal Catmull-Rom, as THREE.CatmullRomCurve3, sampled by arc length ---

func _make_curve(pts: Array) -> void:
	var n := pts.size()
	var samples := PackedVector3Array()
	var steps := 400
	for s in range(steps + 1):
		samples.append(_cr_point(pts, float(s) / steps))
	var lens := PackedFloat32Array([0.0])
	for s in range(1, samples.size()):
		lens.append(lens[s - 1] + samples[s].distance_to(samples[s - 1]))
	curve = [samples, lens]
	assert(n >= 2)


func _cr_point(pts: Array, tt: float) -> Vector3:
	var l := pts.size()
	var p := (l - 1) * tt
	var ip := int(floor(p))
	var w := p - ip
	if ip >= l - 1:
		ip = l - 2
		w = 1.0
	var p1: Vector3 = pts[ip]
	var p2: Vector3 = pts[ip + 1]
	var p0: Vector3 = pts[ip - 1] if ip > 0 else p1 * 2.0 - p2
	var p3: Vector3 = pts[ip + 2] if ip + 2 < l else p2 * 2.0 - p1
	var dt0 := pow(p0.distance_squared_to(p1), 0.25)
	var dt1 := pow(p1.distance_squared_to(p2), 0.25)
	var dt2 := pow(p2.distance_squared_to(p3), 0.25)
	if dt1 < 1e-4:
		dt1 = 1.0
	if dt0 < 1e-4:
		dt0 = dt1
	if dt2 < 1e-4:
		dt2 = dt1
	var t1 := ((p1 - p0) / dt0 - (p2 - p0) / (dt0 + dt1) + (p2 - p1) / dt1) * dt1
	var t2 := ((p2 - p1) / dt1 - (p3 - p1) / (dt1 + dt2) + (p3 - p2) / dt2) * dt1
	var c2 := -3.0 * p1 + 3.0 * p2 - 2.0 * t1 - t2
	var c3 := 2.0 * p1 - 2.0 * p2 + t1 + t2
	return p1 + t1 * w + c2 * w * w + c3 * w * w * w


func _point_at(u: float) -> Vector3:
	var samples: PackedVector3Array = curve[0]
	var lens: PackedFloat32Array = curve[1]
	var target := clampf(u, 0.0, 1.0) * lens[lens.size() - 1]
	var i := lens.bsearch(target)
	if i <= 0:
		return samples[0]
	if i >= lens.size():
		return samples[samples.size() - 1]
	var seg := lens[i] - lens[i - 1]
	var f := 0.0 if seg <= 0.0 else (target - lens[i - 1]) / seg
	return samples[i - 1].lerp(samples[i], f)


func _tangent_at(u: float) -> Vector3:
	var a := _point_at(maxf(u - 0.002, 0.0))
	var b := _point_at(minf(u + 0.002, 1.0))
	var d := b - a
	return d.normalized() if d.length() > 1e-6 else Vector3.FORWARD


func _start_leave() -> void:
	var d := _rdir()
	if d.z > 0.2:
		d.z = -d.z
	_make_curve([PSEAT, PSEAT + to_fire * 0.6 + Vector3.UP * 0.6, PSEAT + d * 5.0 + Vector3.UP * 3.8, d * 20.0 + Vector3.UP * 11.0, d * 46.0 + Vector3.UP * 18.0])
	state = "leave"
	t = 0.0
	dur = 6.5


func _start_return() -> void:
	var d := _rdir()
	var a0 := atan2(d.z, d.x)
	var cw := 1.0 if randf() < 0.5 else -1.0
	var pts: Array = [d * 48.0 + Vector3.UP * 18.0, d * 16.0 + Vector3.UP * 10.0]
	for k in range(4):
		var a := a0 + cw * (k + 1) * 1.25
		pts.append(Vector3(cos(a) * 3.0, 2.1 - k * 0.15, sin(a) * 3.0))
	pts.append(PSEAT - to_fire * 1.7 + Vector3.UP * 0.9)
	pts.append(PSEAT - to_fire * 0.25 + Vector3.UP * 0.12)
	pts.append(PSEAT)
	_make_curve(pts)
	state = "return"
	t = 0.0
	dur = 12.0
	visible = true


func update(dt: float) -> void:
	t += dt
	var amp := 0.0
	var fr := 0.0
	var target := 0.0
	var p_t := 0.0
	var hx := 0.0
	var hy := 0.0
	if state == "perch":
		_perch_pose()
		var h := fmod(t, 5.3)
		if h < 0.25:
			position.y += sin(h / 0.25 * PI) * 0.04
		p_t = -0.42 + sin(t * 1.3) * 0.02
		hx = sin(t * 1.7) * 0.12
		hy = sin(t * 0.9) * 0.55 * sin(t * 0.31)
		target = 0.22 if fmod(t, 7.1) < 0.6 else 0.0
		legs.visible = true
		if t > dur:
			_start_leave()
	elif state == "away":
		if t > dur:
			_start_return()
	else:
		var u := t / dur
		if u >= 1.0:
			if state == "leave":
				state = "away"
				t = 0.0
				dur = 5.0 + randf() * 8.0
				visible = false
			else:
				state = "perch"
				t = 0.0
				dur = 9.0 + randf() * 11.0
		else:
			var e := u * u * (1.6 - 0.6 * u) if state == "leave" else 1.0 - pow(1.0 - u, 1.7)
			var pos := _point_at(minf(e, 1.0))
			var tg := _tangent_at(minf(e, 0.999))
			var tg2 := _tangent_at(minf(e + 0.01, 0.999))
			var b := U.face(tg) if absf(tg.y) < 0.999 else basis
			b = b * Basis(Vector3(0, 0, 1), clampf((tg.x * tg2.z - tg.z * tg2.x) * 30.0, -0.8, 0.8))
			transform = Transform3D(b, pos)
			var landing := state == "return" and u > 0.86
			var takeoff := state == "leave" and u < 0.14
			target = 1.0
			if landing:
				amp = 0.9
				fr = 6.5
				p_t = -0.55 * (u - 0.86) / 0.14
			elif takeoff:
				amp = 1.0
				fr = 6.0
				p_t = -0.3
			else:
				var glide := tg.y < -0.12 or sin(t * 0.8) > 0.45
				amp = 0.07 if glide else 0.75
				fr = 1.2 if glide else 4.2
			legs.visible = landing or takeoff
	rb.rotation.x += (p_t - rb.rotation.x) * minf(1.0, dt * 7.0)
	legs.rotation.x = -rb.rotation.x
	head_g.rotation = Vector3(-rb.rotation.x * (1.0 if state == "perch" else 0.7) + hx, hy, 0)
	spread += (target - spread) * minf(1.0, dt * 6.0)
	phase += dt * fr * TAU
	var sp := spread
	var cl := 1.0 - sp
	var f := sin(phase) * amp * sp
	var f2 := sin(phase - 0.7) * amp * sp * 0.7
	for wg in wings:
		var w: Node3D = wg[0]
		var o: Node3D = wg[1]
		var side: float = wg[2]
		w.rotation = Vector3(-1.57 * cl, side * 1.45 * cl, side * (f * 0.9 + 0.05 * sp))
		w.scale = Vector3(1.0 - 0.25 * cl, 1.0, 1.0 - 0.5 * cl)
		o.rotation = Vector3(0, 0, side * (0.3 * cl + f2 * 0.8))
	rb.position.y = -sin(phase) * 0.02 * amp * sp
