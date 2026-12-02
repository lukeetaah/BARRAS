shader_type sky;

uniform vec3 zenith_color : source_color = vec3(0.032, 0.052, 0.098);
uniform vec3 horizon_color : source_color = vec3(0.14, 0.19, 0.28);
uniform vec3 city_glow_color : source_color = vec3(0.78, 0.42, 0.18);
uniform vec3 stadium_glow_color : source_color = vec3(0.30, 0.65, 0.95);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = clamp(dir.y, 0.0, 1.0);
	vec3 col = mix(horizon_color, zenith_color, pow(h, 0.55));

	float horizon_band = exp(-abs(dir.y) * 8.5);
	float az = atan(dir.z, dir.x);
	float stadium_beam = exp(-abs(az + 1.1) * 4.2) * smoothstep(0.02, 0.40, dir.y) * exp(-dir.y * 2.2);
	col += city_glow_color * horizon_band * 0.44;
	col += stadium_glow_color * stadium_beam * 0.42;

	// Fast 2-octave clouds for low-end GPU performance
	if (dir.y > 0.02) {
		vec2 cuv = dir.xz / (dir.y + 0.32) * 1.3 + vec2(TIME * 0.014, TIME * 0.006);
		float cloud = smoothstep(0.42, 0.78, noise2(cuv) * 0.68 + noise2(cuv * 2.1) * 0.32);
		float underlit = smoothstep(0.45, 0.08, dir.y);
		col = mix(col, mix(vec3(0.04, 0.06, 0.11), horizon_color * 1.15, underlit * 0.6), cloud * 0.75);
	}

	COLOR = col;
}
