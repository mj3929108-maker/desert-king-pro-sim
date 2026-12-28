extends Node
## AI Narrative & Cutscene Director (Missions, Dialogue, Camera3D PathFollow)

var missions: Array = [
	{
		"id": "m1",
		"titleAr": "تحدي الرمال",
		"descriptionAr": "قم بتوصيل الإمدادات عبر الكثبان الرملية العالية دون التغريز.",
		"type": "main",
		"dialogueLines": [
			{
				"speakerAr": "المنظم",
				"textAr": "احذر من الرمال الناعمة، استخدم الدبل الثقيل 4L."
			}
		],
		"cameraWaypoints": [
			[
				100,
				20,
				100
			],
			[
				0,
				5,
				0
			]
		]
	}
]
var active_mission_index: int = 0
var cutscene_playing: bool = false

@onready var path_follow: PathFollow3D = get_node_or_null("CutscenePath/CutsceneFollow")
@onready var cutscene_cam: Camera3D = get_node_or_null("CutscenePath/CutsceneFollow/CutsceneCamera")

func play_active_cutscene() -> void:
	if not path_follow or not cutscene_cam:
		return
	cutscene_playing = true
	cutscene_cam.make_current()
	var tween := create_tween()
	tween.tween_property(path_follow, "progress_ratio", 1.0, 6.0)
	tween.tween_callback(func(): cutscene_playing = false)

func get_current_mission() -> Dictionary:
	if missions.is_empty():
		return {}
	return missions[mini(active_mission_index, missions.size() - 1)]
