extends Node3D
## «Костёр»: a campfire in a snowy valley at night, two travellers, a raven, a stranger and a snow thunderstorm.

const U = preload("res://scripts/util.gd")
const People = preload("res://scripts/people.gd")
const RavenScript = preload("res://scripts/raven.gd")
const StrangerScript = preload("res://scripts/stranger.gd")
const StormScript = preload("res://scripts/storm.gd")
const OrbitCam = preload("res://scripts/orbit_camera.gd")
const UiScript = preload("res://scripts/ui.gd")

const MOON_DIR := Vector3(-0.55, 0.42, -0.72)
const FOG_BASE := Color("060914")
const FOG_STORM := Color("0d1324")
const FOG_FLASH := Color("222b44")
const SNOW_FLAKES := 60000

var env: Environment
var sky_mat: ShaderMaterial
var moon: DirectionalLight3D
var fire_light: OmniLight3D
var low_light: OmniLight3D
var fire: MeshInstance3D
var fire_mat: ShaderMaterial
var mound_mat: ShaderMaterial
var log_mat: ShaderMaterial
var seat_mat: ShaderMaterial
var ash_mat: ShaderMaterial
var coals: Array = []
var extra: Array = []
var sparks: GPUParticles3D
var burst: GPUParticles3D
var snow_pm: ShaderMaterial
var snow_dm: ShaderMaterial
var drift_pm: ShaderMaterial
var drift_dm: ShaderMaterial
var raven: RavenScript
var stranger: StrangerScript
var storm: StormScript
var cam: OrbitCam
var ui: UiScript
var heat := 1.0
var time := 0.0

var shot_path := ""
var shot_frames := 0
var strike_frame := -1
var log_frame := -1
var frame := 0


func _ready() -> void:
	_parse_args()
	_build_env()
	_build_lights()
	_build_ground()
	_build_firepit()
	People.build_all(self, seat_mat)
	_build_raven()
	stranger = StrangerScript.new()
	add_child(stranger)
	_build_trees()
	_build_fire()
	_build_particles()
	storm = StormScript.new()
	add_child(storm)
	cam = OrbitCam.new()
	add_child(cam)
	cam.current = true
	storm.camera = cam
	_build_overlay()
	if shot_path != "":
		_apply_shot_args()


# ---------------------------------------------------------------- setup

func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		if kv.size() < 2:
			continue
		match kv[0]:
			"shot":
				shot_path = kv[1]
			"frames":
				shot_frames = int(kv[1])
			"strike":
				strike_frame = int(kv[1])
			"log":
				log_frame = int(kv[1])


func _apply_shot_args() -> void:
	cam.idle = -1e9
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		if kv.size() < 2:
			continue
		match kv[0]:
			"cam":
				var c: PackedFloat64Array = kv[1].split_floats(",")
				cam.theta = c[0]
				cam.phi = c[1]
				cam.radius = c[2]
				cam._apply()
			"advance":
				var s := float(kv[1])
				var n := int(s * 30.0)
				for i in range(n):
					raven.update(1.0 / 30.0)
					stranger.update(1.0 / 30.0)
			"storm":
				storm.storm = float(kv[1])
				storm.target = float(kv[1])
			"hide":
				for nm in kv[1].split(","):
					var nd: Node = find_child(nm, false, false)
					if nd:
						nd.visible = false


func _build_env() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = U.shader_mat("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("moon_dir", MOON_DIR.normalized())
	sky.sky_material = sky_mat
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("27365a")
	env.ambient_light_energy = 0.45 / PI
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	# Godot's ACES has a built-in 1.8x bias; with a far white point this matches the web version's curve
	env.tonemap_exposure = 1.07
	env.tonemap_white = 12.0
	env.glow_enabled = true
	for i in range(7):
		env.set_glow_level(i, [1.0, 0.55, 0.15, 0.0, 0.0, 0.0, 0.0][i])
	env.glow_normalized = false
	env.glow_intensity = 0.45
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = 1.0
	env.glow_hdr_luminance_cap = 6.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = FOG_BASE
	env.fog_light_energy = 1.0
	env.fog_sun_scatter = 0.0
	env.fog_density = 1.0
	env.fog_sky_affect = 0.0
	env.fog_depth_begin = 0.0
	env.fog_depth_end = 30.0
	env.fog_depth_curve = 1.4
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.02
	env.volumetric_fog_albedo = Color(0.5, 0.56, 0.72)
	env.volumetric_fog_emission = Color(0, 0, 0)
	env.volumetric_fog_anisotropy = 0.35
	env.volumetric_fog_length = 48.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_ambient_inject = 1.0
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_temporal_reprojection_enabled = true
	env.volumetric_fog_temporal_reprojection_amount = 0.75
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.4
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _build_lights() -> void:
	var md := MOON_DIR.normalized()
	moon = DirectionalLight3D.new()
	moon.light_color = Color("9fb4e8")
	moon.light_energy = 0.55 / PI
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 40.0
	moon.transform = Transform3D(Basis.looking_at(-md), md * 30.0)
	add_child(moon)
	fire_light = OmniLight3D.new()
	fire_light.light_color = Color("ff8a3c")
	fire_light.light_energy = 20.0 / PI
	fire_light.omni_range = 40.0
	fire_light.omni_attenuation = 2.0
	fire_light.shadow_enabled = true
	fire_light.shadow_bias = 0.05
	fire_light.light_volumetric_fog_energy = 0.45
	fire_light.position = Vector3(0, 1.15, 0)
	add_child(fire_light)
	low_light = OmniLight3D.new()
	low_light.light_color = Color("ff5a1a")
	low_light.light_energy = 4.0 / PI
	low_light.omni_range = 10.0
	low_light.omni_attenuation = 2.0
	low_light.position = Vector3(0, 0.3, 0)
	add_child(low_light)


func _build_ground() -> void:
	var n := 201
	var hs := PackedFloat32Array()
	hs.resize(n * n)
	for j in range(n):
		for i in range(n):
			hs[j * n + i] = U.gh(-100.0 + i, -100.0 + j)
	var verts := PackedVector3Array()
	var nrms := PackedVector3Array()
	verts.resize(n * n)
	nrms.resize(n * n)
	for j in range(n):
		for i in range(n):
			var k := j * n + i
			var hl := hs[k - 1] if i > 0 else hs[k]
			var hr := hs[k + 1] if i < n - 1 else hs[k]
			var hd := hs[k - n] if j > 0 else hs[k]
			var hu := hs[k + n] if j < n - 1 else hs[k]
			verts[k] = Vector3(-100.0 + i, hs[k], -100.0 + j)
			nrms[k] = Vector3(hl - hr, 2.0, hd - hu).normalized()
	var idx := PackedInt32Array()
	for j in range(n - 1):
		for i in range(n - 1):
			var a := j * n + i
			idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = nrms
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m: StandardMaterial3D = U.mat(0xdae3f0, 0.78)
	U.mi(mesh, m, self, Vector3.ZERO, false)
	var ash := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3.6, 3.6)
	ash.mesh = pm
	ash_mat = U.shader_mat("res://shaders/ash.gdshader")
	ash.material_override = ash_mat
	ash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ash.position.y = 0.012
	add_child(ash)


func _log_mesh(length: float, r: float) -> CylinderMesh:
	return U.cyl(r * 0.88, r, length, 18)


func _log_at(a: Vector3, b: Vector3, r: float) -> MeshInstance3D:
	var m: MeshInstance3D = U.mi(_log_mesh(a.distance_to(b) + 0.06, r), log_mat, self)
	m.set_instance_shader_parameter("radius", r)
	U.span(m, a, b)
	return m


func _build_firepit() -> void:
	log_mat = U.shader_mat("res://shaders/log.gdshader")
	seat_mat = U.shader_mat("res://shaders/log.gdshader")
	seat_mat.set_shader_parameter("glow", 0.0)
	mound_mat = U.shader_mat("res://shaders/mound.gdshader")

	# ash mound: polar height field
	var rings := 20
	var segs := 80
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector3] = []
	for k in range(rings + 1):
		var r := lerpf(0.001, 0.82, float(k) / rings)
		for j in range(segs):
			var ang := TAU * j / segs
			var x := cos(ang) * r
			var z := sin(ang) * r
			var y := U.mh(r) + 0.014 * sin(x * 23.0 + z * 7.0) * sin(z * 19.0 - x * 5.0) * minf(1.0, (0.82 - r) * 8.0) + 0.012
			pts.append(Vector3(x, y, z))
	for k in range(rings):
		for j in range(segs):
			var j2 := (j + 1) % segs
			var a := pts[k * segs + j]
			var b := pts[k * segs + j2]
			var c := pts[(k + 1) * segs + j]
			var d := pts[(k + 1) * segs + j2]
			for p in [a, c, b, b, c, d]:
				st.add_vertex(p)
	st.index()
	st.generate_normals()
	var mound: MeshInstance3D = U.mi(st.commit(), mound_mat, self)
	mound.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# stone ring with snow on top
	var stone_mat: ShaderMaterial = U.shader_mat("res://shaders/stone.gdshader")
	for i in range(15):
		var o := i * 3.7
		var arrs: Array = U.sphere(1.0, 28, 18).get_mesh_arrays()
		var vs: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		for k in range(vs.size()):
			var v := vs[k]
			var f := 1.0 + 0.16 * sin(v.x * 2.1 + o) * sin(v.y * 2.7 + o * 0.7) + 0.1 * sin(v.z * 3.3 + v.x * 1.3 + o) + 0.035 * sin(v.x * 9.0 + v.y * 7.0 + v.z * 8.0 + o)
			vs[k] = Vector3(v.x * f, v.y * f * (0.55 if v.y < 0.0 else 1.0), v.z * f)
		var sst := SurfaceTool.new()
		sst.begin(Mesh.PRIMITIVE_TRIANGLES)
		var sidx: PackedInt32Array = arrs[Mesh.ARRAY_INDEX]
		for q in sidx:
			sst.add_vertex(vs[q])
		sst.index()
		sst.generate_normals()
		var a := i / 15.0 * TAU + U.rnd() * 0.2
		var r := 1.02 + U.rnd() * 0.12
		var sc := 0.8 + U.rnd() * 0.5
		var s: MeshInstance3D = U.mi(sst.commit(), stone_mat, self)
		var rx := (U.rnd() - 0.5) * 0.5
		var ry := U.rnd() * 7.0
		var rz := (U.rnd() - 0.5) * 0.5
		s.transform = Transform3D(U.euler_xyz(rx, ry, rz) * Basis.from_scale(Vector3(0.17, 0.12, 0.16) * sc), Vector3(cos(a) * r, 0.06 * sc, sin(a) * r))

	# three logs lying like spokes, two leaning together in the flames
	for i in range(3):
		var a := i / 3.0 * TAU + 1.2
		var ca := cos(a)
		var sa := sin(a)
		_log_at(Vector3(ca * 0.2, 0.18, sa * 0.2), Vector3(ca * 0.84, 0.05, sa * 0.84), 0.055 + U.rnd() * 0.015)
	_log_at(Vector3(-0.52, 0.08, -0.14), Vector3(0.12, 0.74, 0.04), 0.085)
	_log_at(Vector3(0.5, 0.08, 0.2), Vector3(-0.1, 0.76, -0.06), 0.08)

	# bones and skulls
	var bone_mat: StandardMaterial3D = U.mat(0x7d725f, 0.75)
	var bone_d: StandardMaterial3D = U.mat(0x3e3630, 0.85)
	var hole_mat: StandardMaterial3D = U.mat(0x050403, 1.0)
	for i in range(14):
		var a := U.rnd() * 7.0
		var r := 0.22 + U.rnd() * 0.7
		var length := 0.2 + U.rnd() * 0.24
		var bm: StandardMaterial3D = bone_d if U.rnd() < 0.4 else bone_mat
		var g := Node3D.new()
		add_child(g)
		U.mi(U.cyl(0.015, 0.013, length, 8), bm, g)
		for e in [-1.0, 1.0]:
			for side in [-1.0, 1.0]:
				U.mi(U.sphere(0.021, 10, 8), bm, g, Vector3(side * 0.012, e * length / 2.0, 0))
		g.position = Vector3(cos(a) * r, U.mh(r) + 0.01, sin(a) * r)
		var bx := PI / 2.0 + (U.rnd() - 0.5) * 0.35
		var by := U.rnd() * 7.0
		var bz := U.rnd() * 7.0
		g.rotation = Vector3(bx, by, bz)
	var skulls := [
		[Vector3(0.42, U.mh(0.57) + 0.06, 0.38), Vector3(-0.1, -1.05, 0.08), 1.0],
		[Vector3(-0.35, U.mh(0.57) + 0.03, -0.45), Vector3(0.2, -2.4, 0.95), 1.0],
		[Vector3(-0.5, U.mh(0.62) + 0.05, 0.3), Vector3(-0.15, 1.05, -0.12), 0.85],
	]
	for sk in skulls:
		var g := _skull(bone_mat, hole_mat)
		var rot: Vector3 = sk[1]
		var s: float = sk[2]
		g.transform = Transform3D(U.euler_xyz(rot.x, rot.y, rot.z) * Basis.from_scale(Vector3.ONE * s), sk[0])

	# coals
	var ico := _icosahedron()
	for i in range(16):
		var cm: StandardMaterial3D = U.mat(0x120a06, 0.9)
		cm.emission_enabled = true
		cm.emission = Color("ff4a0c")
		cm.emission_energy_multiplier = 0.0
		var a := randf() * 7.0
		var r := 0.14 + sqrt(randf()) * 0.5
		var s := 0.012 + randf() * 0.02
		var c: MeshInstance3D = U.mi(ico, cm, self)
		c.transform = Transform3D(Basis.from_euler(Vector3(randf() * 3.0, randf() * 3.0, randf() * 3.0)) * Basis.from_scale(Vector3(s * (1.0 + randf()), s, s * (1.0 + randf()))), Vector3(cos(a) * r, U.mh(r) + s * 0.3, sin(a) * r))
		coals.append([cm, 0.12 + randf() * 0.6, 0.8 + randf() * 3.0, randf() * 7.0])


func _skull(bone_mat: Material, hole_mat: Material) -> Node3D:
	var g := Node3D.new()
	add_child(g)
	var parts := [
		[U.sphere(0.075, 22, 16), bone_mat, Vector3(0, 0.025, -0.015), Vector3(1, 0.95, 1.18)],
		[U.sphere(0.05, 18, 12), bone_mat, Vector3(0, -0.022, 0.05), Vector3(1.05, 0.95, 0.9)],
		[U.box(0.07, 0.018, 0.05), bone_mat, Vector3(0, -0.07, 0.045), Vector3.ONE],
	]
	for k in [-1.0, 1.0]:
		parts.append([U.sphere(0.021, 12, 10), hole_mat, Vector3(k * 0.028, -0.002, 0.08), Vector3(1, 0.85, 0.3)])
		parts.append([U.sphere(0.02, 10, 8), bone_mat, Vector3(k * 0.058, -0.03, 0.012), Vector3(1, 0.8, 1.2)])
	for p in parts:
		var m: MeshInstance3D = U.mi(p[0], p[1], g, p[2])
		m.scale = p[3]
	var nose: MeshInstance3D = U.mi(U.cyl(0.0, 0.011, 0.026, 3), hole_mat, g, Vector3(0, -0.034, 0.09))
	nose.rotation.x = PI
	return g


func _icosahedron() -> ArrayMesh:
	var t := (1.0 + sqrt(5.0)) / 2.0
	var v: Array[Vector3] = [
		Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1),
	]
	var f := [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
		3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, f.size(), 3):
		var a: Vector3 = v[f[i]].normalized()
		var b: Vector3 = v[f[i + 1]].normalized()
		var c: Vector3 = v[f[i + 2]].normalized()
		var nrm := (c - a).cross(b - a).normalized()
		if nrm.dot(a + b + c) < 0.0:
			var tmp := b
			b = c
			c = tmp
			nrm = -nrm
		for p in [a, b, c]:
			st.set_normal(nrm)
			st.add_vertex(p)
	return st.commit()


func _build_raven() -> void:
	var stump: MeshInstance3D = U.mi(U.cyl(0.15, 0.2, 0.62, 16), seat_mat, self, Vector3(RavenScript.PSEAT.x, 0.31, RavenScript.PSEAT.z))
	stump.set_instance_shader_parameter("radius", 0.2)
	raven = RavenScript.new()
	add_child(raven)


func _build_trees() -> void:
	var tn := 300
	var trunk_mm := MultiMesh.new()
	trunk_mm.transform_format = MultiMesh.TRANSFORM_3D
	trunk_mm.mesh = U.cyl(0.6, 1.0, 1.0, 7)
	trunk_mm.instance_count = tn
	var needle_mm := MultiMesh.new()
	needle_mm.transform_format = MultiMesh.TRANSFORM_3D
	needle_mm.mesh = U.cyl(0.0, 1.0, 1.0, 10)
	needle_mm.instance_count = tn * 5
	var cap_mm := MultiMesh.new()
	cap_mm.transform_format = MultiMesh.TRANSFORM_3D
	cap_mm.mesh = U.cyl(0.0, 1.0, 1.0, 10, false)
	cap_mm.instance_count = tn * 5
	var ci := 0
	for i in range(tn):
		var x := 0.0
		var z := 0.0
		var tr := 0
		while true:
			var a := U.rnd() * TAU
			var r := 8.5 + pow(U.rnd(), 0.75) * 55.0
			x = cos(a) * r
			z = sin(a) * r
			tr += 1
			if not (absf(x) < 7.5 and tr < 14):
				break
		var y := U.gh(x, z) - 0.4
		var h := 5.0 + U.rnd() * 8.0
		var ey := U.rnd() * 7.0
		var ez := (U.rnd() - 0.5) * 0.04
		var q := U.euler_xyz(0.0, ey, ez)
		var tb := q * Basis.from_scale(Vector3(h * 0.035, h * 0.3, h * 0.035))
		trunk_mm.set_instance_transform(i, Transform3D(tb, Vector3(x, y, z) + tb * Vector3(0, 0.5, 0)))
		for k in range(5):
			var r0 := h * 0.27 * (1.0 - k * 0.17)
			var hh := h * 0.34 * (1.0 - k * 0.07)
			var cy := y + h * 0.22 + k * h * 0.15 + hh / 2.0
			needle_mm.set_instance_transform(ci, Transform3D(q * Basis.from_scale(Vector3(r0, hh, r0)), Vector3(x, cy, z)))
			cap_mm.set_instance_transform(ci, Transform3D(q * Basis.from_scale(Vector3(r0 * 0.93, hh * 0.58, r0 * 0.93)), Vector3(x, cy + hh * 0.2, z)))
			ci += 1
	for pair in [[trunk_mm, U.mat(0x3b2b21, 1.0)], [needle_mm, U.mat(0x163020, 0.95)], [cap_mm, U.mat(0xe2e9f4, 0.85)]]:
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = pair[0]
		mmi.material_override = pair[1]
		add_child(mmi)


func _build_fire() -> void:
	fire_mat = U.shader_mat("res://shaders/fire.gdshader")
	fire = U.mi(U.box(1, 1, 1), fire_mat, self, Vector3(0, 0.75, 0), false)


func _particles(amount: int, lifetime: float, process_shader: String, draw_shader: String, quad: Vector2, aabb: AABB) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.process_material = U.shader_mat(process_shader)
	var qm := QuadMesh.new()
	qm.size = quad
	qm.material = U.shader_mat(draw_shader)
	p.draw_pass_1 = qm
	p.visibility_aabb = aabb
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


func _build_particles() -> void:
	sparks = _particles(300, 3.2, "res://shaders/sparks.gdshader", "res://shaders/spark_draw.gdshader", Vector2(0.022, 0.022), AABB(Vector3(-4, -1, -4), Vector3(8, 12, 8)))
	burst = _particles(160, 3.2, "res://shaders/sparks.gdshader", "res://shaders/spark_draw.gdshader", Vector2(0.022, 0.022), AABB(Vector3(-5, -1, -5), Vector3(10, 14, 10)))
	(burst.process_material as ShaderMaterial).set_shader_parameter("burst", 1.0)
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.emitting = false
	_particles(46, 8.0, "res://shaders/smoke_particles.gdshader", "res://shaders/smoke_draw.gdshader", Vector2(1, 1), AABB(Vector3(-4, 0, -4), Vector3(8, 10, 8)))
	var smoke := get_child(get_child_count() - 1)
	smoke.name = "smoke"
	var snow := _particles(SNOW_FLAKES, 3600.0, "res://shaders/snow_particles.gdshader", "res://shaders/snow_draw.gdshader", Vector2(0.05, 0.05), AABB(Vector3(-18, -1, -18), Vector3(36, 17, 36)))
	snow.explosiveness = 1.0
	snow.name = "snow"
	snow_pm = snow.process_material
	snow_dm = (snow.draw_pass_1 as QuadMesh).material
	var drift := _particles(140, 3600.0, "res://shaders/drift_particles.gdshader", "res://shaders/drift_draw.gdshader", Vector2(1, 1), AABB(Vector3(-25, -2, -25), Vector3(50, 14, 50)))
	drift.explosiveness = 1.0
	drift.name = "drift"
	drift_pm = drift.process_material
	drift_dm = (drift.draw_pass_1 as QuadMesh).material


func _build_overlay() -> void:
	var post_layer := CanvasLayer.new()
	post_layer.layer = 1
	add_child(post_layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = U.shader_mat("res://shaders/post.gdshader")
	post_layer.add_child(rect)
	ui = UiScript.new()
	add_child(ui)
	ui.log_pressed.connect(_drop_log)
	ui.storm_toggled.connect(func(on: bool) -> void: storm.target = 1.0 if on else 0.0)
	ui.sound_toggled.connect(func(on: bool) -> void: storm.set_sound(on))


# ---------------------------------------------------------------- actions

func _drop_log() -> void:
	var r := 0.055 + randf() * 0.025
	var m: MeshInstance3D = U.mi(_log_mesh(0.6 + randf() * 0.3, r), log_mat, self)
	m.set_instance_shader_parameter("radius", r)
	var a := randf() * TAU
	var rr := 0.4 + randf() * 0.12
	m.quaternion = Quaternion(Vector3.UP, Vector3(-sin(a), 0, cos(a)))
	m.position = Vector3(cos(a) * rr, 2.4, sin(a) * rr)
	extra.append([m, 0.0, U.mh(rr) + 0.05, false])
	if extra.size() > 5:
		var old: Array = extra.pop_front()
		(old[0] as Node).queue_free()
	heat = minf(2.4, heat + 0.55)


func _unhandled_input(e: InputEvent) -> void:
	var ke := e as InputEventKey
	if ke and ke.pressed and not ke.echo:
		var k := ke.keycode
		if k == KEY_F11 or (k == KEY_ENTER and ke.alt_pressed):
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif k == KEY_ESCAPE and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		elif k == KEY_F12:
			_screenshot()


func _screenshot() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir() + "/screenshots")
	var path := OS.get_user_data_dir() + "/screenshots/koster_%s.png" % Time.get_datetime_string_from_system().replace(":", "-")
	get_viewport().get_texture().get_image().save_png(path)
	ui.show_toast("Снимок сохранён: " + path)


# ---------------------------------------------------------------- frame

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if shot_path != "":
		dt = 1.0 / 30.0
	time += dt
	var tt := time
	heat = 1.0 + (heat - 1.0) * exp(-dt / 22.0)
	var f := 0.84 + 0.08 * sin(tt * 11.3) + 0.05 * sin(tt * 23.7 + 1.3) + 0.04 * sin(tt * 5.1) + 0.03 * randf()

	fire_light.light_energy = 20.0 / PI * f * (0.7 + 0.3 * heat)
	fire_light.position = Vector3(sin(tt * 3.1) * 0.05, 1.15 + sin(tt * 4.3) * 0.04, cos(tt * 2.7) * 0.05)
	low_light.light_energy = 4.0 / PI * f * heat
	log_mat.set_shader_parameter("glow", 0.6 * f * heat)
	mound_mat.set_shader_parameter("glow", f * (0.6 + 0.4 * heat))
	ash_mat.set_shader_parameter("heat", heat)
	for c in coals:
		var cm: StandardMaterial3D = c[0]
		cm.emission_energy_multiplier = float(c[1]) * (0.55 + 0.45 * sin(tt * float(c[2]) + float(c[3]))) * (0.6 + 0.4 * heat)

	var sy := 1.25 * (0.85 + 0.15 * heat)
	var sx := 0.9 + 0.1 * heat
	fire.scale = Vector3(sx, sy, sx)
	fire.position.y = 0.12 + sy / 2.0
	fire_mat.set_shader_parameter("heat", heat)
	sparks.amount_ratio = clampf(38.0 * heat / (300.0 / 3.2), 0.0, 1.0)

	for e in extra:
		if e[3]:
			continue
		var node: MeshInstance3D = e[0]
		e[1] = float(e[1]) - 9.8 * dt
		node.position.y += float(e[1]) * dt
		if node.position.y <= float(e[2]):
			node.position.y = e[2]
			if absf(e[1]) > 1.2:
				e[1] = -float(e[1]) * 0.22
				burst.restart()
			else:
				e[3] = true

	raven.update(dt)
	stranger.update(dt)
	storm.update(dt)
	_apply_weather(tt, f)

	frame += 1
	if shot_path != "":
		if frame == strike_frame:
			storm.strike()
		if frame == log_frame:
			_drop_log()
		if frame >= shot_frames:
			get_viewport().get_texture().get_image().save_png(shot_path)
			get_tree().quit()


func _apply_weather(tt: float, f: float) -> void:
	var s: float = storm.storm
	var fl: float = storm.flash
	var gust := s * maxf(0.6, 2.4 + 1.6 * sin(tt * 0.37) + 1.1 * sin(tt * 1.13 + 1.0) + 0.6 * sin(tt * 2.9))
	snow_pm.set_shader_parameter("wind", gust)
	snow_pm.set_shader_parameter("wz", s * 0.9 * sin(tt * 0.21))
	snow_pm.set_shader_parameter("fall", 1.0 + s)
	var fe := f * (0.7 + 0.3 * heat)
	snow_dm.set_shader_parameter("fire_e", fe)
	snow_dm.set_shader_parameter("flash", fl)
	snow_dm.set_shader_parameter("moon", 1.0 - 0.65 * s)
	drift_pm.set_shader_parameter("wind", gust)
	drift_dm.set_shader_parameter("storm", s)
	drift_dm.set_shader_parameter("fire_e", fe)
	drift_dm.set_shader_parameter("flash", fl)

	sky_mat.set_shader_parameter("storm", s)
	sky_mat.set_shader_parameter("flash", fl)
	var fd: Vector3 = storm.dir
	sky_mat.set_shader_parameter("flash_dir", Vector3(fd.x, 0.35, fd.z))
	env.fog_light_color = FOG_BASE.lerp(FOG_STORM, s * 0.8).lerp(FOG_FLASH, minf(1.0, fl * 0.6))
	env.fog_depth_end = lerpf(30.0, 21.0, s)
	env.volumetric_fog_density = 0.02 + 0.016 * s
	env.ambient_light_energy = (0.45 + 0.3 * fl) / PI
	env.ambient_light_color = Color("27365a").lerp(Color("9aaee0"), clampf(fl * 0.5, 0.0, 1.0))
	moon.light_energy = 0.55 / PI * (1.0 - 0.65 * s)
