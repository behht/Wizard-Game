// Pines and the big gnarled trees. The mesh mask (UV2.y) says what part this is:
// 0 bark, 1 needles, 2 glowing fungus, 3 hanging moss.
shader_type spatial;
#include "res://shaders/characters/common.gdshaderinc"

uniform float wind_strength = 0.06;
uniform vec3 fungus_glow : source_color = vec3(0.3, 0.85, 1.0);

varying vec3 obj_pos;
varying float part;

void vertex() {
	obj_pos = VERTEX;
	part = UV2.y;
	// needles and moss sway, more toward the top
	if (part > 0.5 && part < 1.5 || part > 2.5) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float sway = sin(TIME * 1.3 + w.x * 0.3 + w.z * 0.2) + 0.4 * sin(TIME * 3.1 + w.x);
		VERTEX.x += sway * wind_strength * max(VERTEX.y, 0.0) * 0.15;
	}
}

void fragment() {
	vec3 col = albedo_from_color(COLOR);
	float m = part;
	if (m < 0.5) {
		// bark: deep vertical grooves
		float g = vnoise3(obj_pos * vec3(16.0, 2.0, 16.0));
		float fine = vnoise3(obj_pos * vec3(60.0, 8.0, 60.0));
		col *= 0.7 + 0.5 * g;
		ROUGHNESS = 0.95;
		NORMAL = bump_normal(NORMAL, VERTEX, g * 0.03 + fine * 0.008, 1.0);
		EMISSION = vec3(0.0);
	} else if (m < 1.5) {
		// needles: lots of tiny streaks, lighter tips
		float n = vnoise3(obj_pos * 40.0);
		float n2 = vnoise3(obj_pos * vec3(90.0, 20.0, 90.0));
		col *= 0.65 + 0.5 * n * n2 + 0.2;
		ROUGHNESS = 0.8;
		NORMAL = bump_normal(NORMAL, VERTEX, n * 0.02 + n2 * 0.01, 1.2);
		BACKLIGHT = col * 0.6;
		EMISSION = vec3(0.0);
	} else if (m < 2.5) {
		ROUGHNESS = 0.4;
		EMISSION = fungus_glow * 2.5;
	} else {
		float strands = vnoise3(obj_pos * vec3(80.0, 6.0, 80.0));
		col *= 0.6 + 0.6 * strands;
		ROUGHNESS = 1.0;
		BACKLIGHT = col;
		EMISSION = vec3(0.0);
	}
	ALBEDO = col;
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.6;
}
