// Grass blades that sway in the wind. Darker at the root, moonlit at the tip.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 root_color : source_color = vec3(0.03, 0.08, 0.07);
uniform vec3 tip_color : source_color = vec3(0.16, 0.32, 0.26);
uniform float wind_strength = 0.12;
uniform float wind_speed = 1.6;

varying float blade_height;
varying vec3 instance_tint;

void vertex() {
	blade_height = UV.y;
	instance_tint = COLOR.rgb;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wind = sin(TIME * wind_speed + world.x * 0.35 + world.z * 0.25)
		+ 0.5 * sin(TIME * wind_speed * 1.8 + world.x * 0.9 - world.z * 0.4);
	float bend = blade_height * blade_height * wind_strength;
	VERTEX.x += wind * bend;
	VERTEX.z += wind * bend * 0.6;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	ALBEDO = mix(root_color, tip_color * instance_tint, blade_height);
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
