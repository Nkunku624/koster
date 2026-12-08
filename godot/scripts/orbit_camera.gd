extends Camera3D
## Orbit around the fire like OrbitControls: drag to turn, wheel or pinch to zoom, never past the travellers' faces.
## Slow back-and-forth drift when nobody touches it.

var target := Vector3(0, 0.8, 0)
var radius := 4.448
var theta := 0.0  # azimuth from +Z toward +X
var phi := 1.424  # polar angle from +Y
var d_theta := 0.0
var d_phi := 0.0
var min_r := 2.6
var max_r := 8.5
var min_az := -1.0
var max_az := 1.0
var min_pol := PI * 0.2
var max_pol := PI * 0.485
var dragging := false
var idle := 12.0
var auto_dir := -1.0
var touches := {}
var pinch_d := 0.0


func _ready() -> void:
	fov = 48.0
	near = 0.05
	far = 500.0
	_apply()


func _unhandled_input(e: InputEvent) -> void:
	var h := float(get_viewport().get_visible_rect().size.y)
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			dragging = mb.pressed
			idle = 0.0
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			radius *= 0.95
			idle = 0.0
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			radius /= 0.95
			idle = 0.0
	elif e is InputEventMouseMotion and dragging:
		var mm := e as InputEventMouseMotion
		d_theta -= TAU * mm.relative.x / h
		d_phi -= TAU * mm.relative.y / h
		idle = 0.0
	elif e is InputEventScreenTouch:
		var st := e as InputEventScreenTouch
		if st.pressed:
			touches[st.index] = st.position
		else:
			touches.erase(st.index)
		pinch_d = 0.0
		idle = 0.0
	elif e is InputEventScreenDrag:
		var sd := e as InputEventScreenDrag
		touches[sd.index] = sd.position
		if touches.size() >= 2:
			var k: Array = touches.values()
			var d := (k[0] as Vector2).distance_to(k[1])
			if pinch_d > 0.0:
				radius *= pinch_d / maxf(d, 1.0)
			pinch_d = d
		idle = 0.0
	radius = clampf(radius, min_r, max_r)


func _process(dt: float) -> void:
	idle += dt
	if idle > 12.0 and not dragging:
		theta += auto_dir * 0.023 * dt
		if theta < -0.95:
			auto_dir = 1.0
		elif theta > 0.95:
			auto_dir = -1.0
	var k := 1.0 - pow(1.0 - 0.06, dt * 60.0)
	theta += d_theta * k
	phi += d_phi * k
	d_theta *= 1.0 - k
	d_phi *= 1.0 - k
	_apply()


func _apply() -> void:
	theta = clampf(theta, min_az, max_az)
	phi = clampf(phi, min_pol, max_pol)
	var off := Vector3(sin(phi) * sin(theta), cos(phi), sin(phi) * cos(theta)) * radius
	look_at_from_position(target + off, target)
