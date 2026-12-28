extends Node3D

## BeamNG-style Softbody Damage and Deformation System
## Handles mesh vertex deformation and part detachment on high-impulse collisions

@export_group("Damage Physics")
@export var deformation_factor: float = 0.05
@export var damage_threshold: float = 250.0
@export var max_deformation: float = 0.8
@export var breakable_parts: Array[NodePath] = []

var mesh_instance: MeshInstance3D
var original_mesh: ArrayMesh
var dynamic_mesh: ArrayMesh
var mdt: MeshDataTool = MeshDataTool.new()

func _ready():
	var parent = get_parent()
	if parent is VehicleBody3D:
		parent.body_entered.connect(_on_vehicle_collision)
	
	mesh_instance = get_node("../BodyMesh") # Assumes BodyMesh exists
	if mesh_instance and mesh_instance.mesh is ArrayMesh:
		original_mesh = mesh_instance.mesh
		_initialize_mesh_data()

func _initialize_mesh_data():
	dynamic_mesh = original_mesh.duplicate()
	mdt.create_from_surface(dynamic_mesh, 0)

func _on_vehicle_collision(body: Node):
	var vehicle = get_parent() as VehicleBody3D
	if not vehicle: return
	
	var impact_velocity = vehicle.linear_velocity.length()
	var collision_pos = vehicle.to_local(vehicle.get_contact_monitor())
	
	if impact_velocity > damage_threshold / 10.0:
		_deform_mesh(collision_pos, impact_velocity)
		_check_part_detachment(impact_velocity)

func _deform_mesh(local_impact_point: Vector3, force: float):
	var impact_radius = (force / 100.0) * deformation_factor
	var changed = false
	
	for i in range(mdt.get_vertex_count()):
		var vertex_pos = mdt.get_vertex(i)
		var dist = vertex_pos.distance_to(local_impact_point)
		
		if dist < impact_radius:
			var deform_dir = (vertex_pos - local_impact_point).normalized()
			var strength = (1.0 - (dist / impact_radius)) * (force * deformation_factor)
			var new_pos = vertex_pos + (deform_dir * strength)
			
			# Clamp deformation to prevent extreme spikes
			if new_pos.distance_to(mdt.get_vertex(i)) > max_deformation:
				new_pos = vertex_pos + (deform_dir * max_deformation)
			
			mdt.set_vertex(i, new_pos)
			changed = true
	
	if changed:
		dynamic_mesh.clear_surfaces()
		mdt.commit_to_surface(dynamic_mesh)
		mesh_instance.mesh = dynamic_mesh

func _check_part_detachment(force: float):
	if force > damage_threshold * 2.0:
		for path in breakable_parts:
			var part = get_node_or_null(path)
			if part and part.get_parent():
				# Logic for detaching bumper/doors
				var global_pos = part.global_position
				var global_rot = part.global_rotation
				part.get_parent().remove_child(part)
				get_tree().root.add_child(part)
				part.global_position = global_pos
				part.global_rotation = global_rot
				
				if part is RigidBody3D:
					part.freeze = false
					part.apply_central_impulse(Vector3.DOWN * 5.0)