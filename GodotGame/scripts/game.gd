extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/enemy.gd")

var player: CharacterBody3D
var camera: Camera3D
var hud_label: Label
var health_label: Label
var touch_stick: TouchStick
var touch_id := -1
var stick_center := Vector2(105, 0)
var rng := RandomNumberGenerator.new()
var island_radius := 23.0

class TouchStick extends Control:
	var knob := Vector2.ZERO
	var pressed := false
	func _draw() -> void:
		draw_circle(Vector2(82, 82), 70, Color(0.04, 0.09, 0.15, 0.42))
		draw_arc(Vector2(82, 82), 70, 0, TAU, 48, Color(0.78, 0.91, 1, 0.7), 3)
		draw_circle(Vector2(82, 82) + knob * 48.0, 27, Color(0.55, 0.83, 1, 0.78))
		draw_arc(Vector2(82, 82) + knob * 48.0, 27, 0, TAU, 32, Color.WHITE, 2)

func _ready() -> void:
	rng.randomize()
	_setup_input()
	_build_environment()
	_build_island()
	_build_decor()
	_spawn_player()
	_spawn_enemies()
	_build_hud()

func _setup_input() -> void:
	_add_key_action("move_forward", KEY_W)
	_add_key_action("move_back", KEY_S)
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_right", KEY_D)
	_add_key_action("jump", KEY_SPACE)
	_add_key_action("attack", KEY_F)

func _add_key_action(action: String, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	InputMap.action_add_event(action, event)

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.12, 0.36, 0.67)
	sky_mat.sky_horizon_color = Color(0.65, 0.83, 0.94)
	sky_mat.ground_bottom_color = Color(0.12, 0.2, 0.19)
	sky_mat.ground_horizon_color = Color(0.48, 0.58, 0.48)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.58, 0.76, 0.84)
	env.fog_density = 0.0015
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55.0
	add_child(sun)
	camera = Camera3D.new()
	camera.name = "ThirdPersonCamera"
	camera.fov = 70
	camera.position = Vector3(0, 7, 15)
	camera.current = true
	camera.add_to_group("game_camera")
	add_child(camera)

func _make_texture(base: Color, variation: float, seed_value: int) -> ImageTexture:
	var image := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	var local_rng := RandomNumberGenerator.new()
	local_rng.seed = seed_value
	for y in range(96):
		for x in range(96):
			var n := local_rng.randf_range(-variation, variation)
			var grain := 0.025 * sin(float(x) * 0.7 + float(y) * 0.31)
			var color := Color(
				clampf(base.r + n + grain, 0, 1),
				clampf(base.g + n + grain, 0, 1),
				clampf(base.b + n + grain, 0, 1),
				1.0
			)
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)

func _material(base: Color, texture: Texture2D = null, roughness := 0.9) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = base
	material.roughness = roughness
	if texture != null:
		material.albedo_texture = texture
		material.uv1_scale = Vector3(7, 7, 1)
	return material

func _mesh(parent: Node3D, mesh_data: Mesh, material: Material, at: Vector3, scale_value := Vector3.ONE) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh_data
	item.material_override = material
	item.position = at
	item.scale = scale_value
	parent.add_child(item)
	return item

func _build_island() -> void:
	var grass_tex := _make_texture(Color(0.19, 0.43, 0.19), 0.12, 12)
	var sand_tex := _make_texture(Color(0.76, 0.63, 0.38), 0.10, 22)
	var rock_tex := _make_texture(Color(0.34, 0.39, 0.42), 0.13, 32)
	var grass := _material(Color.WHITE, grass_tex)
	var sand := _material(Color.WHITE, sand_tex)
	var rock := _material(Color.WHITE, rock_tex)
	var ocean_mat := StandardMaterial3D.new()
	ocean_mat.albedo_color = Color(0.035, 0.34, 0.52)
	ocean_mat.metallic = 0.22
	ocean_mat.roughness = 0.23
	var ocean := PlaneMesh.new()
	ocean.size = Vector2(320, 320)
	ocean.subdivide_width = 80
	ocean.subdivide_depth = 80
	var water_shader := Shader.new()
	water_shader.code = "shader_type spatial;\nrender_mode cull_back;\nuniform vec4 water_tint : source_color = vec4(0.035,0.34,0.52,1.0);\nvoid vertex(){ VERTEX.y += sin(VERTEX.x*0.12+TIME*0.8)*0.10 + cos(VERTEX.z*0.16+TIME*0.65)*0.08; }\nvoid fragment(){ ALBEDO=water_tint.rgb; METALLIC=0.22; ROUGHNESS=0.24; }"
	var water_mat := ShaderMaterial.new()
	water_mat.shader = water_shader
	_mesh(self, ocean, water_mat, Vector3(0, -0.22, 0))
	var base := CylinderMesh.new()
	base.top_radius = 20.5
	base.bottom_radius = 24.0
	base.height = 2.2
	base.radial_segments = 64
	_mesh(self, base, rock, Vector3(0, -1.18, 0))
	var beach := CylinderMesh.new()
	beach.top_radius = 22.4
	beach.bottom_radius = 22.4
	beach.height = 0.18
	beach.radial_segments = 64
	_mesh(self, beach, sand, Vector3(0, -0.04, 0))
	var top := CylinderMesh.new()
	top.top_radius = 20.3
	top.bottom_radius = 20.3
	top.height = 0.16
	top.radial_segments = 64
	_mesh(self, top, grass, Vector3(0, 0.08, 0))
	# Real collision surface so the player and enemies can walk on the island.
	var island_body := StaticBody3D.new()
	island_body.position = Vector3(0, -0.94, 0)
	add_child(island_body)
	var island_collision := CollisionShape3D.new()
	var island_shape := CylinderShape3D.new()
	island_shape.radius = 21.0
	island_shape.height = 2.2
	island_collision.shape = island_shape
	island_body.add_child(island_collision)
	# Curved sandy path leading from the beach to the village.
	var path_mat := _material(Color(0.83, 0.70, 0.47), _make_texture(Color(0.83, 0.70, 0.47), 0.05, 88))
	for i in range(9):
		var path_piece := BoxMesh.new()
		path_piece.size = Vector3(2.5, 0.04, 2.2)
		_mesh(self, path_piece, path_mat, Vector3(0, 0.19, 15.0 - i * 2.1))
	for i in range(11):
		var angle := TAU * float(i) / 11.0
		_spawn_rock(Vector3(cos(angle) * 20.0, 0.35, sin(angle) * 20.0), 1.3 + float(i % 3) * 0.25, rock)

func _spawn_rock(at: Vector3, size_value: float, material: Material) -> void:
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 0.8
	rock_mesh.height = 1.2
	var rock := _mesh(self, rock_mesh, material, at, Vector3(size_value, size_value * 0.72, size_value * 0.85))
	rock.rotation_degrees = Vector3(rng.randf_range(-15, 15), rng.randf_range(0, 360), rng.randf_range(-15, 15))

func _spawn_tree(at: Vector3, size_value := 1.0) -> void:
	var tree := Node3D.new()
	tree.position = at
	tree.scale = Vector3.ONE * size_value
	add_child(tree)
	var bark := _material(Color(0.34, 0.18, 0.09), _make_texture(Color(0.34, 0.18, 0.09), 0.07, rng.randi()))
	var leaves := _material(Color(0.10, 0.38, 0.18), _make_texture(Color(0.10, 0.38, 0.18), 0.09, rng.randi()))
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.18
	trunk.bottom_radius = 0.34
	trunk.height = 4.0
	_mesh(tree, trunk, bark, Vector3(0, 2, 0))
	for i in range(6):
		var angle := TAU * float(i) / 6.0
		var leaf_mesh := SphereMesh.new()
		leaf_mesh.radius = 1.1
		leaf_mesh.height = 1.3
		var leaf_item := _mesh(tree, leaf_mesh, leaves, Vector3(cos(angle) * 0.85, 4.05, sin(angle) * 0.85), Vector3(1.2, 0.45, 0.58))
		leaf_item.rotation.y = angle
	var crown := SphereMesh.new()
	crown.radius = 1.0
	crown.height = 1.5
	_mesh(tree, crown, leaves, Vector3(0, 4.15, 0), Vector3(1.0, 0.75, 1.0))

func _spawn_hut(at: Vector3, wall_color: Color) -> void:
	var hut := Node3D.new()
	hut.position = at
	add_child(hut)
	var wall := _material(wall_color, _make_texture(wall_color, 0.045, rng.randi()))
	var wood := _material(Color(0.28, 0.15, 0.08))
	var roof_mat := _material(Color(0.35, 0.12, 0.1), _make_texture(Color(0.35, 0.12, 0.1), 0.06, rng.randi()))
	_mesh(hut, BoxMesh.new(), wall, Vector3(0, 1.2, 0), Vector3(3.2, 2.4, 2.6))
	_mesh(hut, BoxMesh.new(), wood, Vector3(0, 0.72, 1.32), Vector3(0.75, 1.45, 0.08))
	var roof := PrismMesh.new()
	roof.size = Vector3(4.0, 1.2, 3.4)
	_mesh(hut, roof, roof_mat, Vector3(0, 2.9, 0))
	for x in [-1.05, 1.05]:
		_mesh(hut, BoxMesh.new(), wood, Vector3(x, 1.0, 1.39), Vector3(0.12, 1.95, 0.1))

func _build_decor() -> void:
	for i in range(20):
		var angle := TAU * float(i) / 20.0
		var radius := rng.randf_range(15.0, 18.2)
		_spawn_tree(Vector3(cos(angle) * radius, 0.16, sin(angle) * radius), rng.randf_range(0.72, 1.12))
	_spawn_hut(Vector3(-7.0, 0.18, -4.5), Color(0.76, 0.56, 0.31))
	_spawn_hut(Vector3(7.0, 0.18, -4.0), Color(0.66, 0.47, 0.3))
	_spawn_hut(Vector3(-7.0, 0.18, 3.5), Color(0.77, 0.66, 0.45))
	var tower_mat := _material(Color(0.4, 0.46, 0.5), _make_texture(Color(0.4, 0.46, 0.5), 0.06, 99))
	var tower := CylinderMesh.new()
	tower.top_radius = 1.5
	tower.bottom_radius = 2.0
	tower.height = 7.0
	_mesh(self, tower, tower_mat, Vector3(0, 3.65, -10))
	var roof := CylinderMesh.new()
	roof.radius = 2.0
	roof.height = 2.2
	_mesh(self, roof, _material(Color(0.23, 0.16, 0.25)), Vector3(0, 8.2, -10))
	# Wooden pier and moored boat.
	var wood := _material(Color(0.34, 0.19, 0.09), _make_texture(Color(0.34, 0.19, 0.09), 0.06, 51))
	for i in range(7):
		_mesh(self, BoxMesh.new(), wood, Vector3(0, -0.02, 19.5 + i * 1.15), Vector3(3.4, 0.18, 1.05))
	for x in [-1.45, 1.45]:
		for i in range(4):
			_mesh(self, CylinderMesh.new(), wood, Vector3(x, -0.05, 19.5 + i * 2.1), Vector3(0.12, 1, 0.12))
	var boat := _mesh(self, BoxMesh.new(), _material(Color(0.42, 0.18, 0.08)), Vector3(4.7, -0.08, 24.0), Vector3(1.8, 0.42, 3.1))
	boat.rotation.y = -0.25
	# Grass tufts and glowing flowers.
	for i in range(34):
		var x := rng.randf_range(-16, 16)
		var z := rng.randf_range(-15, 15)
		if Vector2(x, z).length() > 5.5:
			var flower := _mesh(self, SphereMesh.new(), _material(Color(1.0, 0.72, 0.18), null, 0.45), Vector3(x, 0.42, z), Vector3(0.12, 0.12, 0.12))
			flower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _spawn_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Hero"
	player.set_script(PlayerScript)
	player.position = Vector3(0, 0.22, 9)
	add_child(player)
	player.set("camera_ref", camera)

func _spawn_enemies() -> void:
	_spawn_enemy(Vector3(-3.5, 0.2, -1.0), false)
	_spawn_enemy(Vector3(4.0, 0.2, -2.0), false)
	_spawn_enemy(Vector3(2.5, 0.2, -8.0), false)
	_spawn_enemy(Vector3(0, 0.2, -14.0), true)

func _spawn_enemy(at: Vector3, boss: bool) -> void:
	var enemy := CharacterBody3D.new()
	enemy.set_script(EnemyScript)
	enemy.call("setup", player, boss)
	enemy.position = at
	add_child(enemy)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	hud_label = Label.new()
	hud_label.position = Vector2(18, 14)
	hud_label.add_theme_font_size_override("font_size", 19)
	hud_label.add_theme_color_override("font_color", Color.WHITE)
	hud_label.text = "ANIME WORLD ADVENTURE  |  BEGINNER ISLAND"
	root.add_child(hud_label)
	health_label = Label.new()
	health_label.position = Vector2(18, 44)
	health_label.add_theme_font_size_override("font_size", 16)
	health_label.add_theme_color_override("font_color", Color(0.8, 1.0, 0.86))
	root.add_child(health_label)
	var hint := Label.new()
	hint.text = "WASD: Move   SPACE: Jump   F: Attack"
	hint.position = Vector2(18, 72)
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.9, 0.95, 1))
	root.add_child(hint)
	touch_stick = TouchStick.new()
	touch_stick.position = Vector2(22, get_viewport().get_visible_rect().size.y - 190)
	touch_stick.size = Vector2(164, 164)
	touch_stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(touch_stick)
	_add_action_button(root, "JUMP", Vector2(-92, -205), func(): player.call("jump_now"))
	_add_action_button(root, "DASH", Vector2(-92, -125), func(): player.call("dash_now"))
	_add_action_button(root, "ATTACK", Vector2(-190, -125), func(): player.call("attack_now"))

func _add_action_button(parent: Control, title: String, offset: Vector2, callback: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.size = Vector2(82, 68)
	button.anchor_left = 1.0
	button.anchor_right = 1.0
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.offset_left = offset.x - 82
	button.offset_right = offset.x
	button.offset_top = offset.y - 68
	button.offset_bottom = offset.y
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.pressed.connect(callback)
	parent.add_child(button)

func _input(event: InputEvent) -> void:
	var screen := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x < screen.x * 0.48 and touch_id == -1:
			touch_id = event.index
			_update_touch_stick(event.position, screen)
		elif not event.pressed and event.index == touch_id:
			touch_id = -1
			player.set("touch_move", Vector2.ZERO)
			touch_stick.knob = Vector2.ZERO
			touch_stick.queue_redraw()
	elif event is InputEventScreenDrag and event.index == touch_id:
		_update_touch_stick(event.position, screen)

func _update_touch_stick(position: Vector2, screen: Vector2) -> void:
	var center := Vector2(104, screen.y - 108)
	var delta := position - center
	var normalized := delta / 70.0
	if normalized.length() > 1.0:
		normalized = normalized.normalized()
	player.set("touch_move", normalized)
	touch_stick.knob = normalized
	touch_stick.queue_redraw()

func _process(delta: float) -> void:
	if player == null or camera == null:
		return
	var focus := player.global_position + Vector3(0, 1.35, 0)
	var desired := player.global_position + Vector3(0, 6.2, 10.5)
	camera.global_position = camera.global_position.lerp(desired, minf(1.0, delta * 4.0))
	camera.look_at(focus, Vector3.UP)
	if hud_label != null:
		hud_label.text = "ANIME WORLD ADVENTURE  |  BEGINNER ISLAND"
		health_label.text = "HP %d / 100     COINS %d     ENEMIES %d" % [player.get("health"), player.get("coins"), get_tree().get_nodes_in_group("enemies").size()]
