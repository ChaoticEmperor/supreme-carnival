class_name DayNightLight
extends Node3D
## Day and night lighting: one low, warm sun that throws long shadows and turns into
## a dim moon, and a cooler ambient colour that fills the shaded sides
## (docs/ART_DIRECTION.md, "Colour and light").

@export var day_colour: Color = Color(1.0, 0.86, 0.72)
@export var dusk_colour: Color = Color(1.0, 0.55, 0.3)
@export var night_colour: Color = Color(0.35, 0.45, 0.75)
@export_range(0.0, 4.0, 0.05) var day_energy: float = 1.35
@export_range(0.0, 4.0, 0.05) var night_energy: float = 0.45
@export var day_ambient: Color = Color(0.52, 0.5, 0.62)
@export var night_ambient: Color = Color(0.2, 0.24, 0.36)
@export var day_sky: Color = Color(0.45, 0.6, 0.75)
@export var night_sky: Color = Color(0.02, 0.03, 0.07)
## The sun's height above the horizon at midday and at the start and end of the day.
@export_range(5.0, 90.0, 1.0, "degrees") var noon_height: float = 44.0
@export_range(5.0, 90.0, 1.0, "degrees") var low_height: float = 22.0
## Shadows are drawn only this far from the camera. The view shows about 40 metres, so a
## short distance spends the shadow map where it is seen and keeps the edges fine.
@export_range(10.0, 200.0, 1.0, "suffix:m") var shadow_distance: float = 48.0
## How wide the soft edge of a shadow is. 0 is hard.
@export_range(0.0, 4.0, 0.1) var shadow_softness: float = 1.6
## How quickly the light follows a change, so that phases blend instead of jumping.
@export_range(0.1, 20.0, 0.1) var blend_speed: float = 1.5

var sun: DirectionalLight3D
var environment: Environment

var _darkness: float = 0.0
var _warmth: float = 0.0
var _height: float = 44.0


func _ready() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = shadow_distance
	sun.shadow_blur = shadow_softness
	add_child(sun)
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var world: WorldEnvironment = WorldEnvironment.new()
	world.name = "World"
	world.environment = environment
	add_child(world)
	_apply()


func _process(delta: float) -> void:
	var wanted: Vector3 = targets(GameState.phase, GameState.progress())
	var step: float = clampf(blend_speed * delta, 0.0, 1.0)
	_darkness = lerpf(_darkness, wanted.x, step)
	_warmth = lerpf(_warmth, wanted.y, step)
	_height = lerpf(_height, wanted.z, step)
	_apply()


## What the light should be for a phase: x darkness (0 day, 1 night), y warmth
## (1 at dusk and dawn), z the sun's height in degrees.
func targets(phase: int, progress: float) -> Vector3:
	match phase:
		GameState.Phase.DAY:
			return Vector3(0.0, 0.0, lerpf(low_height, noon_height, sin(progress * PI)))
		GameState.Phase.DUSK:
			return Vector3(progress * 0.6, 1.0, low_height)
		GameState.Phase.NIGHT, GameState.Phase.LOST:
			return Vector3(1.0, 0.0, noon_height)
		GameState.Phase.DAWN, GameState.Phase.WON:
			return Vector3(0.3, 1.0, low_height)
	return Vector3(0.0, 0.0, noon_height)


func darkness() -> float:
	return _darkness


func _apply() -> void:
	var lit: Color = day_colour.lerp(dusk_colour, _warmth)
	sun.light_color = lit.lerp(night_colour, _darkness)
	sun.light_energy = lerpf(day_energy, night_energy, _darkness)
	sun.rotation_degrees = Vector3(-_height, 35.0, 0.0)
	environment.ambient_light_color = day_ambient.lerp(night_ambient, _darkness)
	environment.background_color = day_sky.lerp(dusk_colour * 0.6, _warmth * 0.5).lerp(night_sky, _darkness)
