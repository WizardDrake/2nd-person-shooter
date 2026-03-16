extends CharacterBody3D

enum Role { NPC, SHOOTER, VIEWER }
@export var role: Role = Role.NPC

const SPEED = 5.0
var weapon_mesh: MeshInstance3D = null
var cam: Camera3D = null

var wandering_time = 0.0
var wander_dir = Vector3.ZERO

func _ready():
	setup_role()

func setup_role():
	if role == Role.SHOOTER:
		if weapon_mesh == null:
			weapon_mesh = MeshInstance3D.new()
			var box = BoxMesh.new()
			box.size = Vector3(0.1, 0.1, 0.5)
			weapon_mesh.mesh = box
			add_child(weapon_mesh)
			weapon_mesh.position = Vector3(0.3, 0.0, -0.4)
			
			var handle_mesh = MeshInstance3D.new()
			var handle_box = BoxMesh.new()
			handle_box.size = Vector3(0.1, 0.2, 0.1)
			handle_mesh.mesh = handle_box
			handle_mesh.position = Vector3(0.0, -0.15, 0.1)
			weapon_mesh.add_child(handle_mesh)
	elif role == Role.VIEWER:
		if cam == null:
			cam = Camera3D.new()
			add_child(cam)
			cam.position = Vector3(0, 0.5, 0)
			cam.current = true

func _physics_process(delta):
	if role == Role.NPC:
		wandering_time -= delta
		if wandering_time <= 0:
			wandering_time = randf_range(1.0, 3.0)
			var angle = randf() * TAU
			wander_dir = Vector3(cos(angle), 0, sin(angle)) * randf_range(0.2, 0.6)
			
		move(wander_dir)
		if wander_dir.length() > 0.01:
			var horizontal_target = global_position + wander_dir
			look_at(horizontal_target, Vector3.UP)

func move(direction: Vector3):
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)
	
	if not is_on_floor():
		velocity.y -= 9.8 * get_physics_process_delta_time()
		
	move_and_slide()

func aim_at(target_point: Vector3):
	var horizontal_target = Vector3(target_point.x, global_position.y, target_point.z)
	if global_position.distance_to(horizontal_target) > 0.01:
		look_at(horizontal_target, Vector3.UP)
		
	if weapon_mesh != null:
		var dir = (target_point - weapon_mesh.global_position).normalized()
		if dir.length() > 0.01:
			var up = Vector3.UP
			if abs(dir.y) > 0.99:
				up = Vector3.RIGHT
			weapon_mesh.global_transform.basis = Basis.looking_at(dir, up)
