extends CharacterBody3D

var move_speed := 6.2
var dash_speed := 12.0
var jump_velocity := 9.0
var touch_move := Vector2.ZERO
var attack_requested := false
var jump_requested := false
var dash_requested := false
var health := 100
var coins := 0
var invulnerable := 0.0
var attack_timer := 0.0
var anim_time := 0.0
var camera_ref: Camera3D
var left_leg: Node3D
var right_leg: Node3D
var left_arm: Node3D
var right_arm: Node3D
var body_mesh: MeshInstance3D

func _ready() -> void:
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.9
	collider.shape = capsule
	collider.position.y = 0.95
	add_child(collider)
	_build_character()

func _material(color: Color, roughness := 0.78) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

func _part(parent: Node3D, mesh: Mesh, color: Color, at: Vector3) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = _material(color)
	item.position = at
	parent.add_child(item)
	return item

func _build_character() -> void:
	var outfit := _material(Color(0.08, 0.34, 0.86))
	var skin := Color(1.0, 0.72, 0.55)
	var hair := Color(0.075, 0.055, 0.12)
	var torso := _part(self, CapsuleMesh.new(), Color(0.08, 0.28, 0.72), Vector3(0, 1.18, 0))
	torso.scale = Vector3(0.72, 0.82, 0.55)
	body_mesh = torso
	_part(self, SphereMesh.new(), skin, Vector3(0, 2.02, 0)).scale = Vector3(0.48, 0.52, 0.46)
	var hair_cap := _part(self, SphereMesh.new(), hair, Vector3(0, 2.27, -0.04))
	hair_cap.scale = Vector3(0.51, 0.28, 0.5)
	for i in range(5):
		var spike := _part(self, CylinderMesh.new(), hair, Vector3(-0.34 + i * 0.17, 2.48 + (i % 2) * 0.08, -0.02))
		spike.scale = Vector3(0.42, 0.55, 0.38)
	for side in [-1, 1]:
		var eye := _part(self, SphereMesh.new(), Color(0.04, 0.04, 0.07), Vector3(side * 0.17, 2.08, 0.405))
		eye.scale = Vector3(0.055, 0.075, 0.035)
		var leg := Node3D.new()
		leg.position = Vector3(side * 0.22, 0.72, 0)
		add_child(leg)
		_part(leg, CapsuleMesh.new(), Color(0.12, 0.14, 0.2), Vector3(0, -0.32, 0)).scale = Vector3(0.48, 0.7, 0.48)
		if side == -1: left_leg = leg
		else: right_leg = leg
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.48, 1.48, 0)
		add_child(arm)
		_part(arm, CapsuleMesh.new(), skin, Vector3(0, -0.3, 0)).scale = Vector3(0.36, 0.72, 0.36)
		if side == -1: left_arm = arm
		else: right_arm = arm
	var scarf := _part(self, BoxMesh.new(), Color(0.95, 0.16, 0.22), Vector3(0, 1.66, -0.1))
	scarf.scale = Vector3(0.95, 0.12, 0.65)

func _physics_process(delta: float) -> void:
	invulnerable = maxf(0.0, invulnerable - delta)
	attack_timer = maxf(0.0, attack_timer - delta)
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if touch_move.length() > 0.12:
		input_dir = touch_move
	var forward := -global_transform.basis.z
	var right := global_transform.basis.x
	if camera_ref != null:
		forward = -camera_ref.global_transform.basis.z
		right = camera_ref.global_transform.basis.x
	forward.y = 0
	right.y = 0
	forward = forward.normalized()
	right = right.normalized()
	var direction := (right * input_dir.x + forward * -input_dir.y).normalized()
	var speed := move_speed
	if dash_requested:
		speed = dash_speed
		dash_requested = false
	if direction.length() > 0.05:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		rotation.y = atan2(-direction.x, -direction.z)
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * 5.0 * delta)
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	elif Input.is_action_just_pressed("jump") or jump_requested:
		velocity.y = jump_velocity
	jump_requested = false
	move_and_slide()
	if Input.is_action_just_pressed("attack") or attack_requested:
		attack_requested = false
		_do_attack()
	anim_time += delta * (9.0 if direction.length() > 0.05 else 2.0)
	var swing := sin(anim_time) * 0.65 if direction.length() > 0.05 else 0.0
	left_leg.rotation.x = swing
	right_leg.rotation.x = -swing
	left_arm.rotation.x = -swing * 0.7
	right_arm.rotation.x = swing * 0.7
	if attack_timer > 0.0:
		right_arm.rotation.x = -1.9

func _do_attack() -> void:
	if attack_timer > 0.0:
		return
	attack_timer = 0.48
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if global_position.distance_to(enemy.global_position) < 3.4:
			enemy.take_damage(1)
			coins += 2
			break

func take_damage(amount: int) -> void:
	if invulnerable > 0.0:
		return
	health = maxi(0, health - amount)
	invulnerable = 0.65

func heal(amount: int) -> void:
	health = mini(100, health + amount)

func jump_now() -> void:
	jump_requested = true

func dash_now() -> void:
	dash_requested = true

func attack_now() -> void:
	attack_requested = true
