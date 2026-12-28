extends Node3D

## Interior IK Driver System
## Connects driver hands to steering wheel and feet to pedals

@export var skeleton_path: NodePath
@export var steering_wheel_path: NodePath
@export var accelerator_pedal_path: NodePath
@export var brake_pedal_path: NodePath

@onready var skeleton: Skeleton3D = get_node(skeleton_path)
@onready var steering_wheel: Node3D = get_node(steering_wheel_path)

# Target nodes for SkeletonIK3D
var left_hand_ik: SkeletonIK3D
var right_hand_ik: SkeletonIK3D

func _ready():
	if not skeleton: return
	
	# Setup IK for hands
	left_hand_ik = SkeletonIK3D.new()
	right_hand_ik = SkeletonIK3D.new()
	
	skeleton.add_child(left_hand_ik)
	skeleton.add_child(right_hand_ik)
	
	left_hand_ik.root_bone = "Shoulder.L"
	left_hand_ik.tip_bone = "Hand.L"
	right_hand_ik.root_bone = "Shoulder.R"
	right_hand_ik.tip_bone = "Hand.R"
	
	# Connect to steering wheel markers (assumed children of steering wheel)
	left_hand_ik.target_node = steering_wheel.get_node("L_Grip").get_path()
	right_hand_ik.target_node = steering_wheel.get_node("R_Grip").get_path()
	
	left_hand_ik.start()
	right_hand_ik.start()

func _process(_delta):
	if not skeleton: return
	
	var vehicle = get_parent() # Driver is child of Vehicle
	if vehicle is VehicleBody3D:
		_animate_pedals(vehicle.engine_force, vehicle.brake)
		_animate_steering(vehicle.steering)

func _animate_pedals(throttle: float, brake: float):
	var accel_pedal = get_node_or_null(accelerator_pedal_path)
	var brake_pedal = get_node_or_null(brake_pedal_path)
	
	if accel_pedal:
		accel_pedal.rotation.x = lerp(0.0, -0.4, clamp(throttle / 1000.0, 0, 1))
	if brake_pedal:
		brake_pedal.rotation.x = lerp(0.0, -0.4, clamp(brake / 100.0, 0, 1))

func _animate_steering(steer_value: float):
	# Rotate wheel model
	# Steer value is in radians, usually -0.5 to 0.5
	steering_wheel.rotation.z = steer_value * 2.5 # Multiplier for visual rotation
	
	# The IK Hands will follow because their targets are children of the steering wheel