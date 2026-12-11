extends Node3D

const TOON = preload("res://shaders/toon.gdshader")
var drone: CharacterBody3D
var camera: Camera3D
var hud: Label
var health_bar: ProgressBar
var route_bar: ProgressBar
var status_label: Label
var threat_label: Label
var threat_bar: ProgressBar
var damage_flash: ColorRect
var goal_beacon: Node3D
var bird: Node3D
var bird_wings: Array[MeshInstance3D] = []
var bird_attack_clock := 5.0
var bird_attack_interval := 6.0
var bird_warning_window := 1.2
var bird_disabled_time := 0.0
var ammo := 0
var max_ammo := 3
var block_pressed := false
var counter_pressed := false
var health := 100
var hit_cooldown := 0.0
var damage_message_time := 0.0
var finished := false
var goal := Vector3(0, 8, -160)
var route_total_distance := 1.0
var heading := 0.0
var flight_speed := 12.0
var turn_bank := 0.0

func material(color: Color) -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.shader = TOON
	result.set_shader_parameter("base_color", color)
	return result

func box(parent: Node3D, size: Vector3, location: Vector3, color: Color, solid: bool) -> void:
	var body := StaticBody3D.new()
	body.position = location
	parent.add_child(body)
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	mesh.material_override = material(color)
	body.add_child(mesh)
	if solid:
		var collision := CollisionShape3D.new()
		var bounds := BoxShape3D.new()
		bounds.size = size
		collision.shape = bounds
		body.add_child(collision)

func create_bird() -> void:
	bird = Node3D.new()
	add_child(bird)
	var body := MeshInstance3D.new()
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.75
	body_mesh.height = 1.5
	body.mesh = body_mesh
	body.material_override = material(Color("e35d72"))
	bird.add_child(body)
	for side in [-1.0, 1.0]:
		var wing := MeshInstance3D.new()
		var wing_mesh := BoxMesh.new()
		wing_mesh.size = Vector3(1.7, 0.12, 0.65)
		wing.mesh = wing_mesh
		wing.position = Vector3(side * 1.05, 0.05, 0.0)
		wing.material_override = material(Color("ffb164"))
		bird.add_child(wing)
		bird_wings.append(wing)
	bird.position = Vector3(11, 13, -55)

func _ready() -> void:
	var sunlight := DirectionalLight3D.new()
	sunlight.rotation_degrees = Vector3(-45, -30, 0)
	add_child(sunlight)
	var environment := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color("82bedf")
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("9fb9d0")
	settings.ambient_light_energy = 0.45
	environment.environment = settings
	add_child(environment)
	box(self, Vector3(160, 2, 240), Vector3(0, -2, -80), Color("334b62"), true)
	route_total_distance = Vector3(0, 8, 8).distance_to(goal)
	var random := RandomNumberGenerator.new()
	random.seed = 773
	for row in range(12):
		for side in [-1, 1]:
			for lane in range(3):
				var height := random.randf_range(10, 38)
				box(self, Vector3(8, height, 9), Vector3(side * (14 + lane * 13), height / 2.0, -row * 16), Color.from_hsv(random.randf_range(0.52, 0.67), 0.35, 0.8), true)
	for index in range(5):
		box(self, Vector3(9, 12, 6), Vector3(5 if index % 2 == 0 else -5, 6, -28 - index * 25), Color("d08b65"), true)
	create_bird()
	var landing_ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 3.5
	ring_mesh.outer_radius = 4.2
	landing_ring.mesh = ring_mesh
	landing_ring.position = goal
	landing_ring.material_override = material(Color("66ffd0"))
	add_child(landing_ring)
	goal_beacon = Node3D.new()
	goal_beacon.position = goal
	add_child(goal_beacon)
	for height in [2.0, 5.0, 8.0]:
		var beam := MeshInstance3D.new()
		var beam_mesh := CylinderMesh.new()
		beam_mesh.top_radius = 0.08
		beam_mesh.bottom_radius = 0.08
		beam_mesh.height = 2.0
		beam.mesh = beam_mesh
		beam.position.y = height
		beam.material_override = material(Color("78ffe1"))
		goal_beacon.add_child(beam)
	drone = CharacterBody3D.new()
	drone.position = Vector3(0, 8, 8)
	add_child(drone)
	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.8
	collision.shape = sphere
	drone.add_child(collision)
	box(drone, Vector3(1.4, 0.5, 1.8), Vector3.ZERO, Color("ffe28a"), false)
	for x in [-1, 1]:
		for z in [-1, 1]:
			box(drone, Vector3(0.9, 0.12, 0.9), Vector3(x, 0, z), Color("1b3248"), false)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 70
	add_child(camera)
	camera.position = drone.position + Vector3(0, 5, 11)
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var panel := PanelContainer.new()
	panel.position = Vector2(20, 18)
	panel.custom_minimum_size = Vector2(430, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.07, 0.12, 0.86)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)
	canvas.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 7)
	panel.add_child(layout)
	hud = Label.new()
	hud.add_theme_font_size_override("font_size", 18)
	layout.add_child(hud)
	health_bar = ProgressBar.new()
	health_bar.custom_minimum_size.y = 20
	health_bar.max_value = 100
	health_bar.value = health
	health_bar.show_percentage = false
	var health_background := StyleBoxFlat.new()
	health_background.bg_color = Color("27384a")
	health_background.set_corner_radius_all(5)
	health_bar.add_theme_stylebox_override("background", health_background)
	var health_fill := StyleBoxFlat.new()
	health_fill.bg_color = Color("62e6ad")
	health_fill.set_corner_radius_all(5)
	health_bar.add_theme_stylebox_override("fill", health_fill)
	layout.add_child(health_bar)
	var route_title := Label.new()
	route_title.text = "DELIVERY ROUTE"
	route_title.add_theme_font_size_override("font_size", 12)
	layout.add_child(route_title)
	route_bar = ProgressBar.new()
	route_bar.custom_minimum_size.y = 14
	route_bar.max_value = 100
	route_bar.show_percentage = false
	var route_background := StyleBoxFlat.new()
	route_background.bg_color = Color("27384a")
	route_background.set_corner_radius_all(5)
	route_bar.add_theme_stylebox_override("background", route_background)
	var route_fill := StyleBoxFlat.new()
	route_fill.bg_color = Color("66cfff")
	route_fill.set_corner_radius_all(5)
	route_bar.add_theme_stylebox_override("fill", route_fill)
	layout.add_child(route_bar)
	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", 16)
	layout.add_child(status_label)
	threat_label = Label.new()
	threat_label.add_theme_font_size_override("font_size", 15)
	layout.add_child(threat_label)
	threat_bar = ProgressBar.new()
	threat_bar.custom_minimum_size.y = 12
	threat_bar.max_value = 100
	threat_bar.show_percentage = false
	var threat_background := StyleBoxFlat.new()
	threat_background.bg_color = Color("27384a")
	threat_background.set_corner_radius_all(5)
	threat_bar.add_theme_stylebox_override("background", threat_background)
	var threat_fill := StyleBoxFlat.new()
	threat_fill.bg_color = Color("ff9c70")
	threat_fill.set_corner_radius_all(5)
	threat_bar.add_theme_stylebox_override("fill", threat_fill)
	layout.add_child(threat_bar)
	damage_flash = ColorRect.new()
	damage_flash.color = Color(1, 0.12, 0.12, 0)
	damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	damage_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(damage_flash)

func update_bird_attack(delta: float, block_just_pressed: bool, counter_just_pressed: bool) -> void:
	if bird_disabled_time > 0.0:
		bird_disabled_time = maxf(0.0, bird_disabled_time - delta)
		threat_label.text = "BIRD STUNNED  |  P2 COUNTER: L   Ammo: %d/%d" % [ammo, max_ammo]
		threat_bar.value = 0.0
		return
	if counter_just_pressed and ammo > 0:
		ammo -= 1
		bird_disabled_time = 2.5
		bird_attack_clock = bird_attack_interval
		bird.position = drone.position + Vector3(18, 13, -40)
		threat_label.text = "COUNTER SHOT!  |  Bird stunned"
		threat_bar.value = 0.0
		status_label.text = "P2 COUNTER HIT!"
		status_label.modulate = Color("8ee7ff")
		damage_message_time = 0.8
		return

	bird_attack_clock = maxf(0.0, bird_attack_clock - delta)
	bird.position = bird.position.lerp(drone.position + Vector3(12, 6, -32), 1.0 - exp(-0.35 * delta))
	bird.position.y += sin(Time.get_ticks_msec() * 0.006) * 0.01
	for index in bird_wings.size():
		bird_wings[index].rotation.z = sin(Time.get_ticks_msec() * 0.018 + index * PI) * 0.18

	var warning := bird_attack_clock <= bird_warning_window
	if warning:
		threat_label.text = "INCOMING!  P2 BLOCK: K   COUNTER: L (%d)" % ammo
		threat_bar.value = (1.0 - bird_attack_clock / bird_warning_window) * 100.0
		if block_just_pressed:
			ammo = mini(max_ammo, ammo + 1)
			bird_attack_clock = bird_attack_interval
			threat_label.text = "PERFECT BLOCK!  Ammo: %d/%d" % [ammo, max_ammo]
			threat_bar.value = 0.0
			status_label.text = "P2 PERFECT BLOCK!"
			status_label.modulate = Color("83f4d3")
			damage_flash.color.a = 0.12
			var block_flash := create_tween()
			block_flash.tween_property(damage_flash, "color:a", 0.0, 0.25)
			damage_message_time = 0.8
			return
	else:
		threat_label.text = "P2 SUPPORT  |  K block   L counter   Ammo: %d/%d" % [ammo, max_ammo]
		threat_bar.value = 0.0
	if bird_attack_clock <= 0.0:
		bird_attack_hits()

func bird_attack_hits() -> void:
	health = maxi(0, health - 15)
	hit_cooldown = 1.0
	damage_flash.color.a = 0.38
	var bird_hit_flash := create_tween()
	bird_hit_flash.tween_property(damage_flash, "color:a", 0.0, 0.4)
	status_label.text = "BIRD HIT! HULL -15"
	status_label.modulate = Color("ff746f")
	damage_message_time = 1.0
	bird_attack_clock = bird_attack_interval
	threat_label.text = "P2 SUPPORT  |  K block   L counter   Ammo: %d/%d" % [ammo, max_ammo]
	threat_bar.value = 0.0

func _physics_process(delta: float) -> void:
	if Input.is_physical_key_pressed(KEY_R):
		get_tree().reload_current_scene()
		return
	var block_just_pressed := Input.is_physical_key_pressed(KEY_K) and not block_pressed
	var counter_just_pressed := Input.is_physical_key_pressed(KEY_L) and not counter_pressed
	block_pressed = Input.is_physical_key_pressed(KEY_K)
	counter_pressed = Input.is_physical_key_pressed(KEY_L)
	if not finished:
		var throttle := float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
		var steering := float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
		heading += steering * 1.2 * delta
		var target_speed := 18.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 12.0
		if throttle < 0.0:
			target_speed = 5.0
		elif throttle == 0.0:
			target_speed = 10.0
		flight_speed = move_toward(flight_speed, target_speed, 14.0 * delta)
		var climb := float(Input.is_physical_key_pressed(KEY_SPACE)) - float(Input.is_physical_key_pressed(KEY_C)) - float(Input.is_physical_key_pressed(KEY_CTRL))
		var forward := Vector3(-sin(heading), 0.0, -cos(heading))
		var right := Vector3(cos(heading), 0.0, -sin(heading))
		drone.velocity = forward * flight_speed + right * steering * 7.0 + Vector3.UP * climb * 8.0
		drone.move_and_slide()
		drone.position.y = clampf(drone.position.y, 1, 48)
		drone.position.x = clampf(drone.position.x, -65, 65)
		turn_bank = lerpf(turn_bank, -steering * 0.38, 1.0 - exp(-5.0 * delta))
		drone.rotation.y = heading
		drone.rotation.z = turn_bank
		drone.rotation.x = clampf(-throttle * 0.08, -0.12, 0.12)
		hit_cooldown = maxf(0, hit_cooldown - delta)
		if drone.get_slide_collision_count() > 0 and hit_cooldown <= 0:
			health = maxi(0, health - 10)
			hit_cooldown = 1.0
			damage_flash.color.a = 0.32
			var tween := create_tween()
			tween.tween_property(damage_flash, "color:a", 0.0, 0.35)
			status_label.text = "IMPACT! Hull -10"
			status_label.modulate = Color("ff9385")
			damage_message_time = 1.0
			var status_tween := create_tween()
			status_tween.tween_property(status_label, "modulate", Color.WHITE, 0.8)
		if health == 0 or drone.position.distance_to(goal) < 4:
			finished = true
		if damage_message_time > 0:
			damage_message_time = maxf(0.0, damage_message_time - delta)
			if damage_message_time == 0 and health > 0:
				status_label.modulate = Color.WHITE
		goal_beacon.position.y = goal.y + 0.45 + sin(Time.get_ticks_msec() * 0.003) * 0.35
		if not finished:
			update_bird_attack(delta, block_just_pressed, counter_just_pressed)
	var remaining := drone.position.distance_to(goal)
	var route_progress := clampf(1.0 - remaining / route_total_distance, 0.0, 1.0)
	health_bar.value = health
	route_bar.value = route_progress * 100.0
	hud.text = "DRONE DELIVERY  /  ORDER #01\n%s   |   SPEED %02d m/s   |   HEADING %03d°" % ["BOOST" if Input.is_physical_key_pressed(KEY_SHIFT) else "CRUISE", int(flight_speed), int(rad_to_deg(heading)) % 360]
	if finished:
		status_label.text = "DELIVERY COMPLETE" if health > 0 else "DRONE DESTROYED"
		status_label.modulate = Color("79ffd0") if health > 0 else Color("ff746f")
	elif damage_message_time <= 0:
		status_label.text = "HULL  %d / 100     ROUTE  %d%%" % [health, int(route_progress * 100)]
		status_label.modulate = Color.WHITE
	var camera_offset := Vector3(sin(heading) * 13.0, 6.0, cos(heading) * 13.0)
	camera.position = camera.position.lerp(drone.position + camera_offset, 1.0 - exp(-3.0 * delta))
	camera.look_at(drone.position + Vector3(-sin(heading) * 6.0, 0.0, -cos(heading) * 6.0))
