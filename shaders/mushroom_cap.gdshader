// Glowing spotted mushroom caps. Each mushroom's color comes from its
// MultiMesh instance color, and the glow slowly pulses.
shader_type spatial;

uniform float glow = 2.2;
uniform float spot_glow = 2.6;
uniform float spot_scale = 14.0;
uniform float pulse_speed = 1.6;

varying vec3 local_pos;
varying vec3 tint;

vec3 hash33(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

void vertex() {
	local_pos = VERTEX;
	tint = COLOR.rgb;
}

void fragment() {
	vec3 p = local_pos * spot_scale;
	vec3 cell = floor(p);
	vec3 offset = hash33(cell) * 0.5 + 0.25;
	float d = length(fract(p) - offset);
	float spot = smoothstep(0.3, 0.22, d) * step(0.3, local_pos.y);
	float pulse = 0.75 + 0.25 * sin(TIME * pulse_speed + tint.r * 13.0 + tint.b * 7.0);
	ALBEDO = mix(tint * 0.5, vec3(1.0), spot);
	EMISSION = tint * glow * pulse * (1.0 - spot) + vec3(1.0, 0.95, 1.0) * spot_glow * pulse * spot;
	ROUGHNESS = 0.45;
}
