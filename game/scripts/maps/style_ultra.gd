class_name StyleUltra
extends RefCounted
## The extra effects for the PC version (decision 32): what the Forward+ renderer can do
## and the phone's renderer cannot. Used by style_stage.gd when `ultra` is on.
## Every number here is a starting point judged from renders, not from a real PC.

const AO_RADIUS: float = 1.2
const AO_INTENSITY: float = 2.6
const BOUNCE_RADIUS: float = 6.0
const BOUNCE_INTENSITY: float = 1.4
const GLOW_INTENSITY: float = 0.5
const GLOW_BLOOM: float = 0.08
const SUN_SIZE_DEGREES: float = 2.0


static func apply(environment: Environment, sun: DirectionalLight3D) -> void:
	# Shading where surfaces meet: under eaves, between stones, at the foot of walls.
	environment.ssao_enabled = true
	environment.ssao_radius = AO_RADIUS
	environment.ssao_intensity = AO_INTENSITY
	environment.ssao_power = 1.4
	# Light bounced from one surface onto the next, in the first surface's colour.
	environment.ssil_enabled = true
	environment.ssil_radius = BOUNCE_RADIUS
	environment.ssil_intensity = BOUNCE_INTENSITY
	environment.glow_enabled = true
	environment.glow_intensity = GLOW_INTENSITY
	environment.glow_bloom = GLOW_BLOOM
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	# Shadows that are sharp where they start and soft further away.
	sun.light_angular_distance = SUN_SIZE_DEGREES
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
