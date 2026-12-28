extends CharacterBody3D

var target: Node3D
var health := 4
var move_speed := 2.3
var attack_cooldown := 0.0
var bob_time := 0.0
var is_boss := false
var base_color := Color(0.82, 0.22, 0.2)
var body: MeshInstance3D

func setup(player: Node3D, boss := false) -> void:
	target = player
	is_boss = boss
	health = 18 if boss else 4
	move_speed = 1.55 if boss else 2.35
	base_color = Color(0.42, 0.13, 0.72) if boss else Color(0.78, 0.2, 0.18)

func _ready() -> void:
	add_to_group("enemies")
	var collider := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.58 if is_boss else 0.38
	shape.height = 2.1 if is_boss else 1.5
	collider.shape = shape
	collider.position.y = shape.height * 0.5
	add_child(collider)
	_build_enemy()

func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	return m

func _piece(mesh: Mesh, color: Color, at: Vector3, scale_value := Vector3.ONE) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = _mat(color)
	item.position = at
	item.scale = scale_value
	add_child(item)
	return item

func _build_enemy() -> void:
	var s := 1.35 if is_boss else 1.0
	body = _piece(CapsuleMesh.new(), base_color, Vector3(0, 0.88 * s, 0), Vector3(0.8 * s, 0.9 * s, 0.7 * s))
	_piece(SphereMesh.new(), Color(0.96, 0.77, 0.57), Vector3(0, 1.8 * s, 0), Vector3(0.42 * s, 0.46 * s, 0.4 * s))
	for side in [-1, 1]:
		_piece(SphereMesh.new(), Color(1, 0.88, 0.18), Vector3(side * 0.16 * s, 1.84 * s, 0.34 * s), Vector3(0.08, 0.1, 0.045))
		var horn := _piece(CylinderMesh.new(), Color(0.18, 0.08, 0.12), Vector3(side * 0.29 * s, 2.22 * s, 0), Vector3(0.45, 0.65, 0.45))
		horn.rotation.z = side * -0.35
	if is_boss:
		_piece(BoxMesh.new(), Color(0.95, 0.68, 0.12), Vector3(0, 2.2, 0), Vector3(1.2, 0.12, 0.2))

func _physics_process(delta: float) -> void:
	if target == null or health <= 0:
		return
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	bob_time += delta * 4.0
	if body != null:
		body.position.y = (0.88 if not is_boss else 1.18) + sin(bob_time) * 0.06
	var distance := global_position.distance_to(target.global_position)
	if distance > 2.0 and distance < 24.0:
		var dir := (target.global_position - global_position).normalized()
		dir.y = 0
		velocity.x = dir.x * move_speed
		velocity.z = dir.z * move_speed
		rotation.y = atan2(-dir.x, -dir.z)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
		if distance < 2.5 and attack_cooldown <= 0.0:
			target.take_damage(12 if is_boss else 6)
			attack_cooldown = 1.4 if is_boss else 1.8
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	move_and_slide()

func take_damage(amount: int) -> void:
	health -= amount
	if health <= 0:
		if target != null and target.has_method("heal"):
			target.coins += 12 if is_boss else 4
			target.heal(8 if is_boss else 3)
		queue_free()
	else:
		if body != null:
			body.scale *= Vector3(0.97, 1.04, 0.97)
