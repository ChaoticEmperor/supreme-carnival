shader_type spatial;
// Stylized water that is cheap on phones: it reads no depth or screen texture.
// Each corner of the water's mesh carries how far it is from the shore (COLOR.r, 0 at
// the shore, 1 far out), worked out once when the level is built. From that alone come
// the turquoise-to-deep colour, the white foam at the shoreline and a second foam line
// that drifts out. Sun glints are a moving pattern added to the light the water gives off.
render_mode cull_back, shadows_disabled;

uniform vec3 shallow_colour : source_color = vec3(0.31, 0.80, 0.77);
uniform vec3 deep_colour : source_color = vec3(0.07, 0.31, 0.46);
uniform vec3 foam_colour : source_color = vec3(0.96, 0.98, 0.97);
// How far out (as a share of the shore distance stored in the mesh) the first foam band reaches.
uniform float foam_width : hint_range(0.0, 0.5) = 0.07;
uniform float foam_wobble : hint_range(0.0, 0.2) = 0.025;
// The drifting foam line: how often it leaves the shore and how thin it is.
uniform float drift_speed : hint_range(0.0, 1.0) = 0.12;
uniform float drift_width : hint_range(0.0, 0.1) = 0.012;
uniform float glint_strength : hint_range(0.0, 2.0) = 0.55;

varying float shore;
varying vec3 world_position;

void vertex() {
	shore = COLOR.r;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float ripple = sin(TIME * 1.3 + world_position.x * 0.9 + world_position.z * 0.7);
	float edge = shore + foam_wobble * ripple;
	vec3 colour = mix(shallow_colour, deep_colour, smoothstep(0.0, 0.75, shore));
	// The band of foam that lies against the shore.
	float foam = 1.0 - step(foam_width, edge);
	// A thin line that leaves the shore, drifts out and fades.
	float phase = fract(TIME * drift_speed);
	float line_at = foam_width + phase * 0.3;
	foam = max(foam, (1.0 - step(drift_width, abs(edge - line_at))) * (1.0 - phase));
	colour = mix(colour, foam_colour, foam);
	// Sparkles: three wave patterns that cross at odd angles; a glint shows only where
	// all three peak together, so they are scattered, not in rows.
	float glint = sin(world_position.x * 1.7 + world_position.z * 0.9 + TIME * 0.8)
		* sin(world_position.x * -0.6 + world_position.z * 2.3 - TIME * 1.1)
		* sin(world_position.x * 0.43 + world_position.z * 0.61 + 1.7);
	glint = pow(max(glint, 0.0), 9.0) * glint_strength * smoothstep(0.15, 0.6, shore);
	ALBEDO = colour;
	ROUGHNESS = 0.25;
	SPECULAR = 0.6;
	EMISSION = vec3(glint);
}
