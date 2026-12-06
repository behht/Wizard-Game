// Shared bits for the sculpted characters.
// The meshes carry their rest-pose position in UV (x, y) and UV2.x (z), so
// detail noise sticks to the skin/cloth while the skeleton moves it.
// UV2.y is a per-mesh mask (gold trim, metal, glow...). COLOR.rgb is the
// albedo, gamma encoded (8-bit vertex colours band in linear), COLOR.a is
// baked ambient occlusion.

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float vnoise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash13(i), hash13(i + vec3(1, 0, 0)), u.x),
				mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), u.x), u.y),
			mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), u.x),
				mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), u.x), u.y), u.z);
}

float fbm3(vec3 p) {
	return vnoise3(p) * 0.6 + vnoise3(p * 2.03 + 7.1) * 0.3 + vnoise3(p * 4.1 + 3.3) * 0.1;
}

vec3 albedo_from_color(vec4 c) {
	return pow(c.rgb, vec3(2.2));
}

// Bump the shading normal with a height field h(rest_pos). Works in view space
// with screen derivatives, so it needs no tangents.
vec3 bump_normal(vec3 n, vec3 view_pos, float h, float strength) {
	vec3 dpx = dFdx(view_pos);
	vec3 dpy = dFdy(view_pos);
	float dhx = dFdx(h);
	float dhy = dFdy(h);
	vec3 r1 = cross(dpy, n);
	vec3 r2 = cross(n, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dhx * r1 + dhy * r2);
	return normalize(abs(det) * n - strength * grad);
}
