extends Node3D
## A hooded stranger with a staff, walking away from the fire into the forest, then fading out.

const U = preload("res://scripts/util.gd")

var sb := Node3D.new()
var mats: Array[StandardMaterial3D] = []
var s_legs: Array[Node3D] = []
var s_arms: Array[Node3D] = []
var t := 0.0
var dur := 22.0
var wait := 6.0
var a := Vector3(-1.6, 0, -5.2)
var b := Vector3(-2.7, 0, -13.2)


func _fade_mat(h: int, two_sided := false) -> StandardMaterial3D:
	var m: StandardMaterial3D = U.mat(h, 1.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	if two_sided:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats.append(m)
	return m


func _ready() -> void:
	var str_m := _fade_mat(0x17171c)
	var str_d := _fade_mat(0x0d0d10)
	var staff_m := _fade_mat(0x2a2018)
	var coat_m := _fade_mat(0x141418, true)
	add_child(sb)
	for k in [-1.0, 1.0]:
		var h := Node3D.new()
		h.position = Vector3(k * 0.09, 0.92, 0)
		sb.add_child(h)
		U.mi(U.cyl(0.06, 0.05, 0.86, 10), str_d, h, Vector3(0, -0.43, 0))
		U.mi(U.box(0.1, 0.07, 0.25), str_d, h, Vector3(0, -0.885, 0.05))
		s_legs.append(h)
	U.mi(U.capsule(0.17, 0.42), str_m, sb, Vector3(0, 1.25, 0)).scale = Vector3(1.15, 1, 0.75)
	U.mi(U.cyl(0.21, 0.37, 0.9, 22, false), coat_m, sb, Vector3(0, 0.97, 0))
	U.mi(U.sphere(1.0, 16, 10), str_m, sb, Vector3(0, 1.48, 0)).scale = Vector3(0.25, 0.1, 0.15)
	U.mi(U.sphere(0.1, 16, 12), str_d, sb, Vector3(0, 1.66, 0.01))
	U.mi(U.sphere(0.125, 18, 14), str_m, sb, Vector3(0, 1.68, -0.025)).scale = Vector3(1, 1.12, 1.12)
	U.mi(U.cyl(0.0, 0.2, 0.32, 18, false), coat_m, sb, Vector3(0, 1.52, -0.03))
	for k in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(k * 0.25, 1.45, 0)
		arm.rotation.z = k * 0.07
		sb.add_child(arm)
		U.mi(U.cyl(0.055, 0.045, 0.62, 10), str_m, arm, Vector3(0, -0.31, 0))
		U.mi(U.sphere(0.045, 10, 8), str_d, arm, Vector3(0, -0.64, 0))
		if k > 0.0:
			U.mi(U.cyl(0.018, 0.022, 1.75, 8), staff_m, arm, Vector3(0, -0.5, 0.03)).rotation.x = 0.12
		s_arms.append(arm)
	rotation.y = atan2(b.x - a.x, b.z - a.z)
	visible = false


func update(dt: float) -> void:
	t += dt
	if t > dur + wait:
		t = 0.0
	var u := t / dur
	if u >= 1.0:
		visible = false
		return
	visible = true
	var x := lerpf(a.x, b.x, u)
	var z := lerpf(a.z, b.z, u)
	var ph := t * 2.6
	var sw := sin(ph)
	position = Vector3(x, U.gh(x, z) + absf(cos(ph)) * 0.022, z)
	s_legs[0].rotation.x = sw * 0.28
	s_legs[1].rotation.x = -sw * 0.28
	s_arms[0].rotation.x = -sw * 0.25
	s_arms[1].rotation.x = sw * 0.14
	sb.rotation.z = sw * 0.015
	var op := minf(1.0, t / 3.0) * minf(1.0, (dur - t) / 5.0)
	for m in mats:
		m.albedo_color.a = op
