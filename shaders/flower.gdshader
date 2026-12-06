// Flowers. UV.x tells the shader which part it's drawing:
// 0 = stem, 0.5 = middle, 1 = petals (petals use the instance color).
// Set glow above 0 for magic flowers.
shader_type spatial;
render_mode cull_disabled;

uniform float glow = 0.0;
uniform vec3 stem_color : source_color = vec3(0.07, 0.2, 0.1);
uniform vec3 center_color : source_color = vec3(1.0, 0.82, 0.25);

varying vec3 tint;
varying float part;

void vertex() {
	tint = COLOR.rgb;
	part = UV.x;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += sin(TIME * 1.4 + world.x * 0.5 + world.z * 0.3) * 0.03 * UV.y;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec3 col = tint;
	if (part < 0.25) {
		col = stem_color;
	} else if (part < 0.75) {
		col = center_color;
	}
	ALBEDO = col;
	float pulse = 0.7 + 0.3 * sin(TIME * 2.3 + tint.g * 31.0 + tint.r * 11.0);
	EMISSION = part > 0.25 ? col * glow * pulse : vec3(0.0);
	ROUGHNESS = 0.7;
}
