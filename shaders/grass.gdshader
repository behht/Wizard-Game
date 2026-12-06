// Grass blades that sway in the wind, with gusts rolling across the field.
// Dark at the root, moonlit and slightly see-through at the tip.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 root_color : source_color = vec3(0.02, 0.06, 0.05);
uniform vec3 tip_color : source_color = vec3(0.17, 0.33, 0.26);
uniform vec3 dry_color : source_color = vec3(0.3, 0.3, 0.2);
uniform float wind_strength = 0.14;
uniform float wind_speed = 1.6;

varying float blade_height;
varying vec3 instance_tint;
varying float dry;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	blade_height = UV.y;
	instance_tint = COLOR.rgb;
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dry = step(0.85, hash(floor(origin.xz * 0.5)));
	float gust = smoothstep(0.3, 1.0, sin(TIME * 0.6 + world.x * 0.08 + world.z * 0.05)) * 1.6;
	float wind = sin(TIME * wind_speed + world.x * 0.35 + world.z * 0.25)
		+ 0.5 * sin(TIME * wind_speed * 1.8 + world.x * 0.9 - world.z * 0.4);
	float bend = blade_height * blade_height * wind_strength * (1.0 + gust);
	VERTEX.x += (wind + gust) * bend;
	VERTEX.z += (wind + gust * 0.5) * bend * 0.6;
	NORMAL = normalize(mix(vec3(0.0, 1.0, 0.0), NORMAL, 0.3));
}

void fragment() {
	vec3 tip = mix(tip_color * instance_tint, dry_color, dry * 0.6);
	vec3 col = mix(root_color, tip, smoothstep(0.0, 1.0, blade_height));
	ALBEDO = col;
	AO = mix(0.35, 1.0, blade_height);
	ROUGHNESS = 0.75;
	SPECULAR = 0.35;
	BACKLIGHT = col * 0.8 * blade_height;
}
