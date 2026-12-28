extends Node

## Sand Bogging and Deep Desert Friction Solver
## Simulates wheel sinking (Taghreez) based on tire pressure and torque

@export var sand_sink_rate: float = 0.45
@export var recovery_torque_threshold: float = 1200.0
@export var low_range_multiplier: float = 2.5

var vehicle: VehicleBody3D
var wheels: Array[VehicleWheel3D] = []
var sink_depth: Dictionary = {}

func _ready():
	vehicle = get_parent()
	for child in vehicle.get_children():
		if child is VehicleWheel3D:
			wheels.append(child)
			sink_depth[child.get_instance_id()] = 0.0

func _physics_process(delta):
	if not vehicle: return
	
	var is_4L = vehicle.get("drive_mode") == "4L"
	
	for wheel in wheels:
		if wheel.is_in_contact():
			var collider = wheel.get_contact_body()
			if collider and collider.is_in_group("sand"):
				_apply_sand_physics(wheel, is_4L, delta)
			else:
				# Reset sink depth on asphalt
				sink_depth[wheel.get_instance_id()] = lerp(sink_depth[wheel.get_instance_id()], 0.0, delta * 2.0)

func _apply_sand_physics(wheel: VehicleWheel3D, is_4L: bool, delta: float):
	var id = wheel.get_instance_id()
	var slip = wheel.get_skidinfo()
	var rpm = abs(wheel.get_rpm())
	
	# Increase sink depth if wheel is spinning fast without moving
	if rpm > 200.0 and slip < 0.3:
		sink_depth[id] += sand_sink_rate * delta
	
	# Clamp sinking
	sink_depth[id] = clamp(sink_depth[id], 0.0, 0.4)
	
	# Apply physics penalty: Higher sink = lower engine force efficiency
	var penalty = 1.0 - (sink_depth[id] * 2.0)
	if is_4L:
		penalty = clamp(penalty * low_range_multiplier, 0.1, 1.0)
	
	wheel.engine_force *= penalty
	
	# Visually lower the wheel connection to simulate sinking
	wheel.position.y = -sink_depth[id]
	
	# Particle effect for sand spray if sinking
	if sink_depth[id] > 0.1 and rpm > 50.0:
		_emit_sand_dust(wheel)

func _emit_sand_dust(wheel: VehicleWheel3D):
	var dust = wheel.get_node_or_null("SandParticles")
	if dust and dust is GPUParticles3D:
		dust.emitting = true