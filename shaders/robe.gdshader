// Velvet robe: soft fabric sheen, vertical folds, and a gold rune band at the hem.
// hem_height is in the mesh's own space (so it works on the skirt mesh).
shader_type spatial;

uniform vec3 robe_color : source_color = vec3(0.22, 0.08, 0.48);
uniform vec3 sheen_color : source_color = vec3(0.65, 0.45, 1.0);
uniform vec3 trim_color : source_color = vec3(0.85, 0.65, 0.25);
uniform float folds = 11.0;
uniform float hem_height = -0.3;
uniform bool show_hem = true;

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	float angle = atan(local_pos.x, local_pos.z);
	float fold = 0.5 + 0.5 * sin(angle * folds + local_pos.y * 3.0 + sin(angle * 3.0) * 1.5);
	vec3 col = robe_color * (0.65 + 0.45 * fold);
	float hem = show_hem ? step(local_pos.y, hem_height) : 0.0;
	float runes = step(0.5, fract(angle * 6.0)) * step(0.3, fract(local_pos.y * 25.0));
	col = mix(col, trim_color * (0.7 + 0.3 * runes), hem);
	ALBEDO = col;
	ROUGHNESS = mix(0.75, 0.35, hem);
	METALLIC = hem * 0.5;
	// Velvet: edges catch the light.
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = sheen_color * rim * 0.25 + trim_color * hem * runes * 0.3;
}
