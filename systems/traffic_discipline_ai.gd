extends Node3D

## DesertKingProSim Traffic Discipline & Pedestrian AI System
## Controls NPC vehicles and humans to adhere strictly to paths (pavements/roads).

@export_group("AI Settings")
@export var traffic_speed: float = 12.0
@export var pedestrian_speed: float = 1.5
@export var path_finding_interval: float = 0.5
@export var avoidance_radius: float = 3.0

var navigation_map_rid: RID
var vehicle_nodes: Array[Node3D] = []
var pedestrian_nodes: Array[CharacterBody3D] = []

func _ready() -> void:
	# Setup navigation layers for discipline
	# Layer 1: Asphalt (Vehicles Only)
	# Layer 2: Pavements (Pedestrians Only)
	navigation_map_rid = get_world_3d().get_navigation_map()
	_initialize_traffic_network()

func _initialize_traffic_network() -> void:
	# Logic to register all spawned NPCs into the disciplinary loop
	var traffic_group = get_tree().get_nodes_in_group("traffic_ai")
	for node in traffic_group:
		if node is Node3D:
			vehicle_nodes.append(node)
	
	var ped_group = get_tree().get_nodes_in_group("pedestrians")
	for node in ped_group:
		if node is CharacterBody3D:
			pedestrian_nodes.append(node)

func _physics_process(delta: float) -> void:
	_process_vehicle_logic(delta)
	_process_pedestrian_logic(delta)

func _process_vehicle_logic(delta: float) -> void:
	for vehicle in vehicle_nodes:
		if not is_instance_valid(vehicle): continue
		
		var current_pos = vehicle.global_position
		var target_path = vehicle.get_meta("current_path", Vector3.ZERO)
		
		# Ensure vehicle stays strictly on asphalt (Metadata checked against environment geometry)
		if _is_on_pavement(current_pos):
			_force_back_to_road(vehicle)
			continue
		
		# Basic Path following
		if current_pos.distance_to(target_path) < 2.0:
			_find_next_road_waypoint(vehicle)
		
		var direction = (target_path - current_pos).normalized()
		# Steer vehicle wheels visually and move body
		vehicle.look_at(current_pos + direction, Vector3.UP)
		vehicle.global_translate(direction * traffic_speed * delta)

func _process_pedestrian_logic(delta: float) -> void:
	for ped in pedestrian_nodes:
		if not is_instance_valid(ped): continue
		
		# Pedestrian Discipline: Never step off the sidewalk
		if _is_on_road(ped.global_position):
			_return_to_sidewalk(ped)
			continue
		
		var target = ped.get_meta("target_waypoint", ped.global_position)
		if ped.global_position.distance_to(target) < 0.5:
			_find_next_pavement_waypoint(ped)
		
		var direction = (target - ped.global_position).normalized()
		ped.velocity = direction * pedestrian_speed
		ped.move_and_slide()

func _is_on_pavement(pos: Vector3) -> bool:
	# Raycast check down to determine surface type
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(pos + Vector3.UP, pos + Vector3.DOWN * 2.0)
	var result = space_state.intersect_ray(query)
	if result:
		return result.collider.get_meta("surface_type", "") == "pavement"
	return false

func _is_on_road(pos: Vector3) -> bool:
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(pos + Vector3.UP, pos + Vector3.DOWN * 2.0)
	var result = space_state.intersect_ray(query)
	if result:
		return result.collider.get_meta("surface_type", "") == "asphalt"
	return false

func _force_back_to_road(vehicle: Node3D) -> void:
	# Corrective logic for AI vehicles straying off course
	var nearest_road = NavigationServer3D.map_get_closest_point(navigation_map_rid, vehicle.global_position)
	vehicle.global_position = vehicle.global_position.lerp(nearest_road, 0.1)

func _return_to_sidewalk(ped: CharacterBody3D) -> void:
	# Safety trigger for pedestrians wandering onto the street
	var nearest_sidewalk = NavigationServer3D.map_get_closest_point(navigation_map_rid, ped.global_position)
	ped.global_position = ped.global_position.lerp(nearest_sidewalk, 0.2)

func _find_next_road_waypoint(vehicle: Node3D) -> void:
	# Dynamic path selection from City Map grid
	var markers = get_tree().get_nodes_in_group("road_waypoints")
	if markers.size() > 0:
		vehicle.set_meta("current_path", markers.pick_random().global_position)

func _find_next_pavement_waypoint(ped: CharacterBody3D) -> void:
	# Dynamic movement for NPCs limited to Sidewalk markers
	var markers = get_tree().get_nodes_in_group("pavement_waypoints")
	if markers.size() > 0:
		ped.set_meta("target_waypoint", markers.pick_random().global_position)
