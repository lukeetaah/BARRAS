shader_type sky;

uniform vec3 zenith_color : source_color = vec3(0.025, 0.042, 0.088);
uniform vec3 horizon_color : source_color = vec3(0.115, 0.165, 0.255);
uniform vec3 city_glow_color : source_color = vec3(0.75, 0.36, 0.14);
uniform vec3 stadium_glow_color : source_color = vec3(0.24, 0.62, 0.95);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise2(p);
		p = p * 2.05 + vec2(13.7, 7.3);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = clamp(dir.y, 0.0, 1.0);
	vec3 col = mix(horizon_color, zenith_color, pow(h, 0.52));

	// Warm sodium city glow band near horizon + stadium electric beams
	float horizon_band = exp(-abs(dir.y) * 9.0);
	float az = atan(dir.z, dir.x);
	float stadium_beam_a = exp(-abs(az + 1.15) * 4.5) * smoothstep(0.02, 0.42, dir.y) * exp(-dir.y * 2.2);
	float stadium_beam_b = exp(-abs(az - 0.85) * 5.0) * smoothstep(0.02, 0.38, dir.y) * exp(-dir.y * 2.4);
	col += city_glow_color * horizon_band * 0.42;
	col += stadium_glow_color * (stadium_beam_a + stadium_beam_b) * 0.48;

	// Moving storm clouds lit from below
	if (dir.y > 0.01) {
		vec2 cloud_uv = dir.xz / (dir.y + 0.28) * 1.45 + vec2(TIME * 0.018, TIME * 0.008);
		float n = fbm(cloud_uv);
		float n2 = fbm(cloud_uv * 2.1 - vec2(TIME * 0.025, 0.0));
		float cloud = smoothstep(0.38, 0.78, n * 0.72 + n2 * 0.28);
		float underlit = smoothstep(0.42, 0.10, dir.y);
		vec3 cloud_dark = vec3(0.035, 0.052, 0.095);
		vec3 cloud_rim = mix(stadium_glow_color * 0.55, city_glow_color * 0.65, 0.5 + 0.5 * sin(az * 2.0));
		float lightning = pow(max(0.0, sin(TIME * 1.37) * sin(TIME * 4.91) * sin(TIME * 0.43)), 14.0);
		col = mix(col, mix(cloud_dark, cloud_rim, underlit * 0.55 + lightning * 0.65), cloud * 0.82);
	}

	// Distant skyline silhouette at eye level
	float sky_bins = floor((az + 3.14159) * 14.0);
	float b_height = 0.015 + hash21(vec2(sky_bins, 4.0)) * 0.065;
	if (dir.y >= -0.02 && dir.y < b_height) {
		col = vec3(0.022, 0.032, 0.052);
		float win_grid = step(0.84, hash21(vec2(floor(az * 140.0), floor(dir.y * 160.0))));
		col += vec3(0.95, 0.68, 0.28) * win_grid * 0.45 * step(0.004, dir.y);
	}

	COLOR = col;
}
