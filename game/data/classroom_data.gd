class_name AfterClassClassroomData
extends Resource
## One corridor door, platform layout, and teacher encounter.

enum ProjectileStyle { MATH, MUSIC, LITERATURE, SCIENCE, FRENCH, GERMAN, AUDITORIUM, TEAM_SPORTS, ATHLETICS, SECRETARY, INFIRMARY, CANTEEN, HEADMASTER, JANITOR, ALIEN }
enum Discipline { SCIENCE, ARTS, SPORTS }
enum BossMove { VOLLEY, FALL, GROUND, STOMP, RUSH, RETURNING, SPOTLIGHT }

@export_range(0, 5) var floor_index: int
@export var is_alien := false
@export var reward_type: Discipline
@export var weakness: Discipline
@export var resistance: Discipline
@export var stamp_key: String
@export var subject: String
@export var teacher_name: String
@export var door: Vector2
@export var accent: Color
@export var background: Texture2D
@export var teacher_sprite: Texture2D
@export var music: AudioStream
@export var platforms: Array[Rect2]
@export var world_width: float = 4640.0
@export var student_spawn := Vector2(335, 413)
@export var teacher_feet := Vector2(4420, 416)
@export var mid_checkpoint_platform: int = 2
@export var arena_platform: int = 4
## Pupil patrol centers in traversal order: two before the midpoint and two after.
@export var pupil_stations := PackedFloat32Array([1660, 2082, 3172, 3664])
@export var theme: ProjectileStyle
@export var boss_moves := PackedInt32Array([BossMove.VOLLEY, BossMove.FALL, BossMove.GROUND])
@export var attack_names := PackedStringArray(["Volley", "Falling shots", "Ground attack"])
@export var attack_interval: float = 2.55
@export var volley_spread: float = 0.16
@export var volley_speed: float = 170.0
@export var volley_gravity: float
@export var fall_spacing: float = 62.0
@export var fall_drift: float
@export var fall_speed: float = 205.0
@export var ground_speed: float = 205.0
@export var ground_bounce: float
