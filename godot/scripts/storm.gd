extends Node3D
## Snow thunderstorm: forked lightning in the direction the camera looks, flash light, synthesized thunder.

const U = preload("res://scripts/util.gd")
const MIX_RATE := 22050

var storm := 0.0
var target := 1.0
var next := 4.0
var lt := -1.0
var strokes: Array[float] = []
var dir := Vector3(0, 0, -1)
var flash := 0.0
var sound_on := false
var _gen_started := false

var bolt := MeshInstance3D.new()
var bolt_mat: ShaderMaterial
var flash_light := DirectionalLight3D.new()
var players: Array[AudioStreamPlayer] = []
var thunder_streams: Array = []  # [[loud, AudioStreamWAV], ...]
var camera: Camera3D


func _ready() -> void:
	bolt_mat = U.shader_mat("res://shaders/bolt.gdshader")
	bolt.material_override = bolt_mat
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bolt.visible = false
	add_child(bolt)
	flash_light.light_color = Color.hex(0xc8d6ffff)
	flash_light.light_energy = 0.0
	flash_light.shadow_enabled = false
	add_child(flash_light)
	for i in range(3):
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)


func set_sound(on: bool) -> void:
	sound_on = on
	if on and not _gen_started:
		_gen_started = true
		WorkerThreadPool.add_task(_gen_all)
	if not on:
		for p in players:
			p.stop()


func _gen_all() -> void:
	var out: Array = []
	for loud in [1.0, 0.75, 0.5]:
		out.append([loud, _make_thunder(loud)])
	_set_streams.call_deferred(out)


func _set_streams(out: Array) -> void:
	thunder_streams = out


## Brown noise through a falling low-pass, sharp crack then a few rolling rumbles.
func _make_thunder(loud: float) -> AudioStreamWAV:
	var total := 6.5
	var n := int(total * MIX_RATE)
	var rate := 0.6 + randf() * 0.3
	var noise := PackedFloat32Array()
	noise.resize(n + 2)
	var bn := 0.0
	for i in range(n + 2):
		bn = (bn + 0.02 * (randf() * 2.0 - 1.0)) / 1.02
		noise[i] = bn * 3.5
	# gain envelope: attack, decay, rumbles, tail
	var env_t := PackedFloat32Array([0.0, 0.04, 0.55])
	var env_v := PackedFloat32Array([0.0, 0.85 * loud, 0.3 * loud])
	var tt := 0.55
	for k in range(4):
		tt += 0.3 + randf() * 0.6
		env_t.append(tt)
		env_v.append((0.18 + randf() * 0.4) * loud)
	env_t.append(minf(tt + 2.0, total - 0.05))
	env_v.append(0.001)
	var f0 := 200.0 + 900.0 * loud
	var data := PackedByteArray()
	data.resize(n * 2)
	var lp := 0.0
	var seg := 0
	var start := randf() * 1.5 * MIX_RATE
	for i in range(n):
		var time := float(i) / MIX_RATE
		var fc := f0 * pow(110.0 / f0, minf(time / 2.8, 1.0))
		var alpha := 1.0 - exp(-TAU * fc / MIX_RATE)
		var pos := fmod(start + i * rate, float(n))
		var i0 := int(pos)
		var x := lerpf(noise[i0], noise[i0 + 1], pos - i0)
		lp += alpha * (x - lp)
		while seg < env_t.size() - 2 and time > env_t[seg + 1]:
			seg += 1
		var g := 0.0
		if time < env_t[env_t.size() - 1]:
			var a := env_t[seg]
			var b := env_t[seg + 1]
			var k := clampf((time - a) / maxf(b - a, 1e-4), 0.0, 1.0)
			var va := env_v[seg]
			var vb := env_v[seg + 1]
			g = lerpf(va, vb, k) if (seg < 1 or seg >= 2 and seg < env_t.size() - 2) else va * pow(maxf(vb, 1e-4) / maxf(va, 1e-4), k)
		var s := clampf(lp * g * 2.2, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = MIX_RATE
	w.stereo = false
	w.data = data
	return w


func _thunder(delay: float, loud: float) -> void:
	if not sound_on or thunder_streams.is_empty():
		return
	var best: Array = thunder_streams[0]
	for s in thunder_streams:
		if absf(float(s[0]) - loud) < absf(float(best[0]) - loud):
			best = s
	var p: AudioStreamPlayer = players[0]
	for q in players:
		if not q.playing:
			p = q
			break
	p.stream = best[1]
	p.volume_db = linear_to_db(clampf(loud / float(best[0]), 0.2, 1.5))
	get_tree().create_timer(delay).timeout.connect(func() -> void:
		if sound_on:
			p.play())


func _sub(a: Vector2, b: Vector2, disp: float, lvl: int, w: float, out: Array) -> void:
	if lvl == 0:
		out.append([a, b, w])
		return
	var m := Vector2((a.x + b.x) / 2.0 + (randf() - 0.5) * disp, (a.y + b.y) / 2.0 + (randf() - 0.5) * disp * 0.3)
	_sub(a, m, disp * 0.55, lvl - 1, w, out)
	_sub(m, b, disp * 0.55, lvl - 1, w, out)


func _make_bolt(d: Vector3, dist: float) -> void:
	var segs: Array = []
	var h := 50.0 + randf() * 20.0
	var main: Array = []
	_sub(Vector2(0, h), Vector2((randf() - 0.5) * 24.0, -2.0), h * 0.32, 7, 1.1, main)
	segs.append_array(main)
	for k in range(5):
		var a: Vector2 = main[int(randf() * main.size() * 0.7)][0]
		var l := 8.0 + randf() * 18.0
		var ang := -PI / 2.0 + (-1.0 if randf() < 0.5 else 1.0) * (0.4 + randf() * 0.6)
		_sub(a, a + Vector2(cos(ang), sin(ang)) * l, l * 0.4, 4, 0.45, segs)
	var right := Vector3(-d.z, 0, d.x)
	var base := d * dist
	var verts := PackedVector3Array()
	for s in segs:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var w: float = s[2]
		var dd := b - a
		var l := maxf(dd.length(), 1e-4)
		var nrm := Vector2(-dd.y / l * w / 2.0, dd.x / l * w / 2.0)
		var p1 := _bp(base, right, a + nrm)
		var p2 := _bp(base, right, a - nrm)
		var p3 := _bp(base, right, b + nrm)
		var p4 := _bp(base, right, b - nrm)
		verts.append_array([p1, p2, p3, p2, p4, p3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	bolt.mesh = mesh
	bolt.custom_aabb = AABB(Vector3(-400, -10, -400), Vector3(800, 120, 800))


func _bp(base: Vector3, right: Vector3, p: Vector2) -> Vector3:
	var v := base + right * p.x
	v.y = p.y
	return v


func strike() -> void:
	var fwd := -camera.global_transform.basis.z
	var a := atan2(fwd.z, fwd.x) + (randf() - 0.5) * 0.9
	dir = Vector3(cos(a), 0, sin(a))
	_make_bolt(dir, 90.0 + randf() * 60.0)
	lt = 0.0
	strokes = [0.0]
	var s := 0.0
	for k in range(1 + int(randf() * 3)):
		s += 0.07 + randf() * 0.16
		strokes.append(s)
	var lp := dir * 50.0
	lp.y = 45.0
	flash_light.transform = Transform3D(Basis.looking_at(-lp), lp)
	var delay := 0.8 + randf() * 2.6
	_thunder(delay, minf(1.0, 1.25 - delay * 0.2))


func update(dt: float) -> void:
	storm += (target - storm) * minf(1.0, dt * 0.35)
	var fl := 0.0
	if lt >= 0.0:
		lt += dt
		for s in strokes:
			if lt >= s:
				fl += exp(-(lt - s) / 0.07)
		fl = minf(1.4, fl)
		if lt > 1.6:
			lt = -1.0
	if storm > 0.7:
		next -= dt
		if next <= 0.0:
			strike()
			next = 5.0 + randf() * 10.0
	flash = fl
	bolt_mat.set_shader_parameter("intensity", minf(1.0, fl * 1.4))
	bolt.visible = fl > 0.02
	flash_light.light_energy = fl * 0.8 / PI
