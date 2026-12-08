extends RefCounted
## Shared helpers: terrain height, seeded random (same sequence as the web version), mesh and material shortcuts.

static var _seed: int = 9


## Park-Miller LCG, identical to the browser version so stones, bones and trees land in the same spots.
static func rnd() -> float:
	_seed = (_seed * 16807) % 2147483647
	return float(_seed) / 2147483647.0


## Valley floor height: flat around the camp, rolling snow further out, slopes rising along X.
static func gh(x: float, z: float) -> float:
	var k: float = smoothstep(3.0, 12.0, sqrt(x * x + z * z))
	var ax: float = maxf(0.0, absf(x) - 5.0 - 1.5 * sin(z * 0.05))
	var n: float = 0.35 * sin(x * 0.13) * cos(z * 0.11) + 0.18 * sin(x * 0.41 + z * 0.27) \
		+ 0.08 * sin(z * 0.9 - x * 0.5) + 0.04 * sin(x * 1.7) * sin(z * 1.3) \
		+ 0.24 * maxf(0.0, sin(x * 0.55 + z * 0.21)) * maxf(0.0, cos(z * 0.37 - x * 0.12))
	return k * n + 0.05 * pow(ax, 1.7)


## Ash mound profile.
static func mh(r: float) -> float:
	var q: float = r / 0.78
	return 0.24 * pow(maxf(0.0, 1.0 - q * q), 1.4)


static func col(h: int) -> Color:
	return Color.hex((h << 8) | 0xff)


static func mat(h: int, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col(h)
	m.roughness = rough
	m.metallic = metal
	return m


static func shader_mat(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	return m


static func cyl(top: float, bottom: float, h: float, seg: int = 12, caps: bool = true) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	m.cap_top = caps and top > 0.0
	m.cap_bottom = caps
	return m


static func sphere(r: float, seg: int = 16, rings: int = 10) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = seg
	m.rings = rings
	return m


static func capsule(r: float, length: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = length + 2.0 * r
	m.radial_segments = 12
	m.rings = 4
	return m


static func box(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m


static func mi(mesh: Mesh, material: Material, parent: Node3D, pos := Vector3.ZERO, shadows := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


## Three.js default Euler order (XYZ).
static func euler_xyz(x: float, y: float, z: float) -> Basis:
	return Basis.from_euler(Vector3(x, y, z), EULER_ORDER_XYZ)


## Basis whose +Z (the models' front, as in the web version) points along dir.
static func face(dir: Vector3) -> Basis:
	return Basis.looking_at(-dir.normalized(), Vector3.UP)


## Place a Y-aligned mesh so it spans from a to b.
static func span(node: Node3D, a: Vector3, b: Vector3) -> void:
	var d: Vector3 = b - a
	node.position = a + d * 0.5
	node.quaternion = Quaternion(Vector3.UP, d.normalized())


## Flat polygon in the XZ plane, as THREE.ShapeGeometry rotated by -90 degrees around X.
static func flat_shape(pts: PackedFloat32Array, mirror: bool) -> ArrayMesh:
	var poly := PackedVector2Array()
	for i in range(0, pts.size(), 2):
		poly.append(Vector2(pts[i] * (-1.0 if mirror else 1.0), pts[i + 1]))
	var idx: PackedInt32Array = Geometry2D.triangulate_polygon(poly)
	var verts := PackedVector3Array()
	var nrm := PackedVector3Array()
	for p in poly:
		verts.append(Vector3(p.x, 0.0, -p.y))
		nrm.append(Vector3.UP)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
