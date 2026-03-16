extends Node3D

@onready var shooter = $Shooter
@onready var viewer = $Viewer
@onready var target_indicator = $TargetIndicator

var npcs = []
var locked_target = null

var mouse_sensitivity = 0.002
var viewer_pitch = 0.0

var shooter_yaw = 0.0
var shooter_pitch = 0.0

var spawn_timer = 0.0

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	shooter.role = shooter.Role.SHOOTER
	shooter.setup_role()
	shooter_yaw = shooter.rotation.y
	
	viewer.role = viewer.Role.VIEWER
	viewer.setup_role()
	
	for n in get_children():
		if n.name.begins_with("NPC"):
			n.role = n.Role.NPC
			n.setup_role()
			npcs.append(n)

func _input(event):
	if event.is_action_pressed("fire") and not Input.is_action_pressed("viewer_mode"):
		if locked_target:
			npcs.erase(locked_target)
			locked_target.queue_free()
			locked_target = null
			target_indicator.visible = false

	if event.is_action_pressed("align_camera"):
		var offset = Vector3(0, 0, 4.0).rotated(Vector3.UP, shooter_yaw)
		viewer.global_position = shooter.global_position + offset
		
		# Give it a slight height bump so it falls naturally and doesn't clip into the floor
		viewer.global_position.y = max(viewer.global_position.y, 1.0)
		
		# Set viewer rotation exactly to shooter yaw
		viewer.rotation.y = shooter_yaw
		viewer_pitch = shooter_pitch
		if viewer.cam:
			viewer.cam.rotation.x = viewer_pitch

	if Input.is_action_pressed("viewer_mode"):
		if event is InputEventMouseMotion:
			viewer.rotate_y(-event.relative.x * mouse_sensitivity)
			viewer_pitch -= event.relative.y * mouse_sensitivity
			viewer_pitch = clamp(viewer_pitch, -1.5, 1.5)
			if viewer.cam:
				viewer.cam.rotation.x = viewer_pitch
	else:
		if event is InputEventMouseMotion:
			shooter_yaw -= event.relative.x * mouse_sensitivity
			shooter_pitch -= event.relative.y * mouse_sensitivity
			shooter_pitch = clamp(shooter_pitch, -1.5, 1.5)

func _physics_process(delta):
	var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var move_vec = Vector3(input_dir.x, 0, input_dir.y)
	var is_viewer_mode = Input.is_action_pressed("viewer_mode")
	
	spawn_timer -= delta
	if spawn_timer <= 0:
		spawn_timer = randf_range(3.0, 5.0)
		spawn_npc()
	
	if is_viewer_mode:
		var global_dir = (viewer.transform.basis * move_vec).normalized()
		global_dir.y = 0
		viewer.move(global_dir.normalized() if global_dir.length() > 0 else Vector3.ZERO)
		shooter.move(Vector3.ZERO)
		target_indicator.visible = false
	else:
		var global_dir = (viewer.transform.basis * move_vec).normalized()
		global_dir.y = 0
		shooter.move(global_dir.normalized() if global_dir.length() > 0 else Vector3.ZERO)
		
		# Auto Camera Follow
		var target_pos = shooter.global_position + viewer.transform.basis.z * 4.0
		var offset = target_pos - viewer.global_position
		offset.y = 0
		if offset.length() > 0.1:
			viewer.velocity.x = offset.x * 5.0
			viewer.velocity.z = offset.z * 5.0
		else:
			viewer.velocity.x = move_toward(viewer.velocity.x, 0, 5.0)
			viewer.velocity.z = move_toward(viewer.velocity.z, 0, 5.0)
		if not viewer.is_on_floor():
			viewer.velocity.y -= 9.8 * delta
		viewer.move_and_slide()
		
		# Aiming logic
		var aim_basis = Basis()
		aim_basis = aim_basis.rotated(Vector3.UP, shooter_yaw)
		aim_basis = aim_basis.rotated(aim_basis.x, shooter_pitch)
		var ray_normal = -aim_basis.z
		
		var ray_origin = shooter.weapon_mesh.global_position if shooter.weapon_mesh else shooter.global_position
		
		var closest_npc = null
		var min_dist = 2.0
		
		for npc in npcs:
			var to_npc = npc.global_position + Vector3(0, 0.2, 0) - ray_origin
			var forward_dist = to_npc.dot(ray_normal)
			if forward_dist > 0 and forward_dist < 50.0:
				var perp_dist = to_npc.cross(ray_normal).length()
				if perp_dist < min_dist:
					min_dist = perp_dist
					closest_npc = npc
					
		locked_target = closest_npc
		
		if locked_target:
			var target_center = locked_target.global_position + Vector3(0, 0.2, 0)
			target_indicator.visible = true
			target_indicator.global_position = locked_target.global_position + Vector3(0, 0.4, 0)
			shooter.aim_at(target_center)
		else:
			target_indicator.visible = false
			shooter.rotation.y = shooter_yaw
			if shooter.weapon_mesh:
				shooter.weapon_mesh.rotation = Vector3(shooter_pitch, 0, 0)

func spawn_npc():
	var person_scene = load("res://scenes/person.tscn")
	if person_scene:
		var new_npc = person_scene.instantiate()
		add_child(new_npc)
		
		# Random position between -90 and 90 (keeping them within the 200x200 arena)
		new_npc.global_position = Vector3(randf_range(-90, 90), 1.0, randf_range(-90, 90))
		
		new_npc.role = new_npc.Role.NPC
		new_npc.setup_role()
		npcs.append(new_npc)
