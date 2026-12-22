extends Node3D

var player: CharacterBody3D
var camera: Camera3D
var car: StaticBody3D
var hud: Label
var message_label: Label

var touch_direction := Vector2.ZERO
var in_car := false
var money := 2500
var health := 100
var save_path := "user://flux_core_save.json"

var player_speed := 5.0
var car_speed := 9.0

func _ready() -> void:
	create_world()
	create_player()
	create_car()
	create_camera()
	create_ui()
	load_game()

func _process(delta: float) -> void:
	update_player(delta)
	update_camera(delta)
	update_hud()

func create_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	return material

func create_box(parent: Node3D, position: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var object := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	object.mesh = mesh
	object.position = position
	object.material_override = create_material(color)
	parent.add_child(object)
	return object

func create_world() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#071329")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9bb9d8")
	env.ambient_light_energy = 0.55
	environment.environment = env
	add_child(environment)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, -25, 0)
	light.light_energy = 1.1
	light.shadow_enabled = true
	add_child(light)

	create_box(self, Vector3(0, -0.25, 0), Vector3(60, 0.5, 60), Color("#263653"))
	create_box(self, Vector3(0, 0.02, 0), Vector3(60, 0.05, 7), Color("#18243b"))
	create_box(self, Vector3(0, 0.03, 0), Vector3(7, 0.06, 60), Color("#18243b"))

	for x in [-22, -14, 14, 22]:
		for z in [-20, -10, 10, 20]:
			var height := 3.0 + abs(x + z) * 0.04
			create_box(
				self,
				Vector3(x, height / 2.0, z),
				Vector3(6, height, 6),
				Color("#263f68")
			)

	create_box(self, Vector3(-22, 1.5, 23), Vector3(12, 3, 7), Color("#17465b"))
	create_box(self, Vector3(22, 1.5, 23), Vector3(12, 3, 7), Color("#44366d"))

func create_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 1, 8)
	add_child(player)

	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.height = 1.8
	capsule.radius = 0.38
	body.mesh = capsule
	body.material_override = create_material(Color("#20d5d0"))
	body.position.y = 0.9
	player.add_child(body)

	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.height = 1.8
	shape.radius = 0.38
	collision.shape = shape
	collision.position.y = 0.9
	player.add_child(collision)

func create_car() -> void:
	car = StaticBody3D.new()
	car.name = "TestVehicle"
	car.position = Vector3(7, 0.55, 8)
	add_child(car)

	create_box(car, Vector3.ZERO, Vector3(2.4, 0.75, 4.2), Color("#244c91"))
	create_box(car, Vector3(0, 0.48, -0.25), Vector3(1.8, 0.45, 1.7), Color("#59b9d0"))

	for x in [-0.95, 0.95]:
		for z in [-1.35, 1.35]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.32
			cylinder.bottom_radius = 0.32
			cylinder.height = 0.22
			wheel.mesh = cylinder
			wheel.rotation_degrees = Vector3(0, 0, 90)
			wheel.position = Vector3(x, -0.35, z)
			wheel.material_override = create_material(Color("#111827"))
			car.add_child(wheel)

func create_camera() -> void:
	camera = Camera3D.new()
	camera.current = true
	camera.position = Vector3(0, 5, 8)
	add_child(camera)

func update_player(delta: float) -> void:
	var direction := Vector3.ZERO

	if Input.is_key_pressed(KEY_A):
		direction.x -= 1
	if Input.is_key_pressed(KEY_D):
		direction.x += 1
	if Input.is_key_pressed(KEY_W):
		direction.z -= 1
	if Input.is_key_pressed(KEY_S):
		direction.z += 1

	if touch_direction.length() > 0.01:
		direction = Vector3(touch_direction.x, 0, touch_direction.y)

	if direction.length() > 0:
		direction = direction.normalized()
		var speed := car_speed if in_car else player_speed
		player.velocity.x = direction.x * speed
		player.velocity.z = direction.z * speed
		player.look_at(player.global_position + direction, Vector3.UP)
	else:
		player.velocity.x = move_toward(player.velocity.x, 0, 20 * delta)
		player.velocity.z = move_toward(player.velocity.z, 0, 20 * delta)

	player.velocity.y = 0
	player.move_and_slide()
	player.position.x = clamp(player.position.x, -28.0, 28.0)
	player.position.z = clamp(player.position.z, -28.0, 28.0)

	if in_car:
		car.position = player.position + Vector3(0, -0.45, 0)

func update_camera(_delta: float) -> void:
	if not is_instance_valid(player):
		return

	var target := player.global_position + Vector3(0, 1.0, 0)
	var desired := player.global_position + Vector3(0, 6.5, 8.5)
	camera.global_position = camera.global_position.lerp(desired, 0.12)
	camera.look_at(target, Vector3.UP)

func create_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var panel := ColorRect.new()
	panel.position = Vector2(20, 20)
	panel.size = Vector2(390, 125)
	panel.color = Color(0.02, 0.07, 0.14, 0.9)
	layer.add_child(panel)

	hud = Label.new()
	hud.position = Vector2(38, 32)
	hud.add_theme_font_size_override("font_size", 20)
	hud.add_theme_color_override("font_color", Color("#d7f7ff"))
	layer.add_child(hud)

	var title := Label.new()
	title.text = "FLUX-CORE RP  |  3D ALPHA 0.1"
	title.position = Vector2(20, 160)
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color("#20d5d0"))
	layer.add_child(title)

	message_label = Label.new()
	message_label.position = Vector2(20, 650)
	message_label.add_theme_font_size_override("font_size", 16)
	message_label.add_theme_color_override("font_color", Color("#9debf1"))
	layer.add_child(message_label)

	make_button(layer, "▲", Vector2(115, 475), Vector2.UP)
	make_button(layer, "◀", Vector2(55, 535), Vector2.LEFT)
	make_button(layer, "▶", Vector2(175, 535), Vector2.RIGHT)
	make_button(layer, "▼", Vector2(115, 595), Vector2.DOWN)

	var car_button := Button.new()
	car_button.text = "МАШИНА"
	car_button.position = Vector2(1080, 300)
	car_button.size = Vector2(150, 58)
	car_button.add_theme_font_size_override("font_size", 17)
	car_button.pressed.connect(interact_car)
	layer.add_child(car_button)

	var save_button := Button.new()
	save_button.text = "СОХРАНИТЬ"
	save_button.position = Vector2(1080, 375)
	save_button.size = Vector2(150, 50)
	save_button.pressed.connect(save_game)
	layer.add_child(save_button)

func make_button(layer: CanvasLayer, text_value: String, position: Vector2, direction: Vector2) -> void:
	var button := Button.new()
	button.text = text_value
	button.position = position
	button.size = Vector2(55, 55)
	button.add_theme_font_size_override("font_size", 23)

	button.button_down.connect(func() -> void:
		touch_direction = direction
	)

	button.button_up.connect(func() -> void:
		touch_direction = Vector2.ZERO
	)

	layer.add_child(button)

func interact_car() -> void:
	if in_car:
		in_car = false
		message_label.text = "Вы вышли из автомобиля"
		player.position += Vector3(2, 0, 0)
		return

	if player.global_position.distance_to(car.global_position) < 4.0:
		in_car = true
		message_label.text = "Вы сели в автомобиль"
	else:
		message_label.text = "Подойдите ближе к автомобилю"

func update_hud() -> void:
	if not is_instance_valid(hud):
		return

	var state := "в автомобиле" if in_car else "пешком"
	hud.text = "Игрок: Алексей Волков\nРубли: %d\nЗдоровье: %d\nСтатус: %s" % [
		money,
		health,
		state
	]

func save_game() -> void:
	var data := {
		"x": player.position.x,
		"y": player.position.y,
		"z": player.position.z,
		"money": money,
		"health": health
	}

	var file := FileAccess.open(save_path, FileAccess.WRITE)

	if file:
		file.store_string(JSON.stringify(data))
		file.close()
		message_label.text = "Прогресс сохранён"

func load_game() -> void:
	if not FileAccess.file_exists(save_path):
		message_label.text = "Новая игра"
		return

	var file := FileAccess.open(save_path, FileAccess.READ)

	if not file:
		return

	var data = JSON.parse_string(file.get_as_text())
	file.close()

	if data is Dictionary:
		player.position = Vector3(
			float(data.get("x", 0)),
			float(data.get("y", 1)),
			float(data.get("z", 8))
		)
		money = int(data.get("money", 2500))
		health = int(data.get("health", 100))
		message_label.text = "Сохранение загружено"
