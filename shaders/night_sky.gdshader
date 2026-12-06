// The magical night sky. Everything here is drawn with math, no textures:
// gradient, two layers of twinkling stars, a Milky Way band, a big glowing
// moon with a halo, drifting moonlit clouds and shooting stars.
// The moon sits wherever the scene's DirectionalLight (the "Moon" node) points
// from, so rotate that light to move the moon.
shader_type sky;
render_mode disable_fog;

group_uniforms colors;
uniform vec3 zenith_color : source_color = vec3(0.01, 0.015, 0.075);
uniform vec3 horizon_color : source_color = vec3(0.1, 0.11, 0.4);
uniform vec3 ground_color : source_color = vec3(0.02, 0.025, 0.07);

group_uniforms moon;
uniform vec3 moon_color : source_color = vec3(0.82, 0.88, 1.0);
uniform float moon_radius = 0.07; // in radians, the real moon is ~0.0045 lol
uniform float moon_brightness = 3.0;
uniform float halo_strength = 0.9;
uniform vec3 halo_color : source_color = vec3(0.45, 0.55, 1.0);
uniform float moon_face = 0.0; // don't worry about this one

group_uniforms stars;
uniform float star_brightness = 2.2;
uniform vec3 milky_way_color : source_color = vec3(0.3, 0.27, 0.95);
uniform vec3 milky_way_glow : source_color = vec3(0.8, 0.7, 1.0);
uniform vec3 milky_way_normal = vec3(0.55, 0.25, 0.8);
uniform float milky_way_width = 0.22;
uniform float milky_way_strength = 1.0;

group_uniforms clouds;
uniform vec3 cloud_color : source_color = vec3(0.26, 0.29, 0.55);
uniform float cloud_coverage = 0.52;
uniform float cloud_speed = 0.006;
uniform float cloud_scale = 1.4;

group_uniforms shooting_stars;
uniform float shooting_star_chance = 0.55;
uniform float shooting_star_speed = 0.35;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

vec3 hash33(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash13(i), hash13(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(hash13(i + vec3(0.0, 1.0, 0.0)), hash13(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(hash13(i + vec3(0.0, 0.0, 1.0)), hash13(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(hash13(i + vec3(0.0, 1.0, 1.0)), hash13(i + vec3(1.0, 1.0, 1.0)), f.x), f.y),
		f.z);
}

float fbm(vec3 p, int octaves) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < octaves; i++) {
		v += a * noise3(p);
		p = p * 2.03 + vec3(1.7, 9.2, 3.1);
		a *= 0.5;
	}
	return v;
}

// One layer of stars: chop space into cells, maybe put a star in each.
vec3 star_layer(vec3 dir, float density, float threshold, float time) {
	vec3 p = dir * density;
	vec3 cell = floor(p);
	vec3 local = fract(p) - 0.5;
	float h = hash13(cell);
	if (h < threshold) {
		return vec3(0.0);
	}
	vec3 offset = (hash33(cell) - 0.5) * 0.6;
	float d = length(local - offset);
	float size = mix(0.05, 0.16, pow(hash13(cell + 7.0), 6.0));
	float star = smoothstep(size, 0.0, d);
	float twinkle = 0.65 + 0.35 * sin(time * (1.5 + h * 4.0) + h * 80.0);
	vec3 tint = mix(vec3(0.7, 0.8, 1.0), vec3(1.0, 0.9, 0.75), hash13(cell + 3.0));
	return tint * star * twinkle;
}

// Distance from point p to the line segment a-b.
float segment_distance(vec3 p, vec3 a, vec3 b) {
	vec3 ab = b - a;
	float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.000001), 0.0, 1.0);
	return length(p - (a + ab * t));
}

vec3 shooting_stars(vec3 dir, float time) {
	vec3 result = vec3(0.0);
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float t = time * shooting_star_speed + fi * 0.37;
		float seed = floor(t) + fi * 17.0;
		float phase = fract(t);
		if (hash13(vec3(seed, fi, 3.1)) > shooting_star_chance || phase > 0.2) {
			continue;
		}
		float progress = phase / 0.2;
		vec3 r = hash33(vec3(seed, fi, 9.7));
		vec3 start = normalize(vec3(r.x * 2.0 - 1.0, 0.35 + r.y * 0.5, r.z * 2.0 - 1.0));
		vec3 travel = normalize(cross(start, normalize(hash33(vec3(fi, seed, 1.3)) - 0.5)));
		vec3 head = normalize(start + travel * progress * 0.6);
		vec3 tail = normalize(start + travel * max(progress * 0.6 - 0.15, 0.0));
		float d = segment_distance(dir, tail, head);
		float along = clamp(dot(dir - tail, head - tail) / max(dot(head - tail, head - tail), 0.000001), 0.0, 1.0);
		float fade = sin(progress * PI);
		result += vec3(0.85, 0.9, 1.0) * smoothstep(0.0025, 0.0, d) * along * along * fade * 4.0;
	}
	return result;
}

void sky() {
	vec3 dir = EYEDIR;
	float up = dir.y;

	// Base gradient: deep blue up top, glowing violet at the horizon.
	vec3 col = mix(horizon_color, zenith_color, pow(clamp(up, 0.0, 1.0), 0.45));
	col = mix(col, ground_color, smoothstep(0.0, -0.15, up));

	// The cubemap pass feeds reflections only, so keep it cheap.
	if (AT_CUBEMAP_PASS) {
		COLOR = col;
	} else {
		vec3 moon_dir = LIGHT0_ENABLED ? LIGHT0_DIRECTION : normalize(vec3(0.3, 0.45, -0.84));
		float moon_dot = dot(dir, moon_dir);
		float moon_angle = acos(clamp(moon_dot, -1.0, 1.0));
		float above = smoothstep(-0.02, 0.06, up);

		// Milky Way: a soft band across the sky with darker dust lanes.
		float band_pos = dot(dir, normalize(milky_way_normal));
		float band = exp(-band_pos * band_pos / (milky_way_width * milky_way_width));
		float clumps = fbm(dir * 3.5, 4);
		float dust = fbm(dir * 9.0 + 4.0, 3);
		float milky = band * smoothstep(0.25, 0.85, clumps) * (1.0 - 0.6 * smoothstep(0.45, 0.7, dust));
		float core = exp(-band_pos * band_pos / (milky_way_width * milky_way_width * 0.15)) * clumps;
		col += (milky_way_color * milky * 0.9 + milky_way_glow * core * 0.35) * milky_way_strength * above;

		// Stars: lots of tiny faint ones plus some big bright ones.
		// The Milky Way gets extra.
		vec3 stars = star_layer(dir, 260.0, 0.86 - band * 0.12, TIME) * 0.7;
		stars += star_layer(dir, 90.0, 0.93, TIME) * 1.4;
		col += stars * star_brightness * above;

		// The moon, with craters and a big soft halo.
		vec3 moon_right = normalize(cross(moon_dir, vec3(0.0, 1.0, 0.0)));
		vec3 moon_up = cross(moon_right, moon_dir);
		vec2 muv = vec2(dot(dir, moon_right), dot(dir, moon_up)) / sin(moon_radius);
		float disk = (1.0 - smoothstep(moon_radius * 0.96, moon_radius, moon_angle)) * step(0.0, moon_dot);
		float maria = fbm(vec3(muv * 2.2, 5.0), 4);
		float craters = smoothstep(0.55, 0.75, noise3(vec3(muv * 7.0, 11.0)));
		float limb = sqrt(max(1.0 - dot(muv, muv), 0.0));
		vec3 moon_surface = moon_color * (0.65 + 0.45 * limb) * (1.0 - 0.3 * smoothstep(0.4, 0.65, maria) - 0.12 * craters);

		// Easter egg: stare at the moon long enough and it stares back.
		float eyes = smoothstep(0.13, 0.1, length(muv - vec2(-0.3, 0.2))) + smoothstep(0.13, 0.1, length(muv - vec2(0.3, 0.2)));
		float smile = smoothstep(0.07, 0.04, abs(length(muv - vec2(0.0, 0.1)) - 0.5)) * step(muv.y, -0.05);
		moon_surface *= 1.0 - clamp(eyes + smile, 0.0, 1.0) * moon_face * 0.55;

		float halo = exp(-moon_angle * 10.0) * halo_strength + exp(-moon_angle * 35.0) * halo_strength * 0.8;
		col += halo_color * halo * above;

		// Clouds: noise projected onto a flat layer overhead, drifting slowly.
		if (up > 0.0) {
			vec2 cuv = dir.xz / (up + 0.12) * cloud_scale;
			vec3 cp = vec3(cuv + vec2(TIME * cloud_speed, TIME * cloud_speed * 0.4), TIME * 0.01);
			float shape = fbm(cp, 5);
			float density = smoothstep(cloud_coverage, cloud_coverage + 0.25, shape);
			density *= smoothstep(0.0, 0.18, up) * (1.0 - smoothstep(0.55, 0.95, up) * 0.7);
			float silver = pow(max(moon_dot, 0.0), 12.0) * 1.6 + pow(max(moon_dot, 0.0), 3.0) * 0.4;
			float thickness = smoothstep(cloud_coverage + 0.1, cloud_coverage + 0.45, shape);
			vec3 cloud = cloud_color * (1.0 - thickness * 0.45) + moon_color * silver * (1.0 - thickness * 0.6);
			// The moon peeks through thin clouds.
			col += moon_surface * moon_brightness * disk * (1.0 - density * 0.85);
			col = mix(col, cloud, density * 0.92);
		} else {
			col += moon_surface * moon_brightness * disk;
		}

		col += shooting_stars(dir, TIME) * above;
		COLOR = col;
	}
}
