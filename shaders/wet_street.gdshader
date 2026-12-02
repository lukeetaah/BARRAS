shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// 0 = wet asphalt, 1 = cobblestone alley, 2 = sidewalk tiles
uniform int surface_mode = 0;
uniform vec4 dry_color : source_color = vec4(0.16, 0.18, 0.21, 1.0);
uniform vec4 damp_color : source_color = vec4(0.06, 0.08, 0.11, 1.0);
uniform vec4 neon_bounce : source_color = vec4(0.18, 0.48, 0.75, 1.0);
uniform float puddle_level : hint_range(0.0, 1.0) = 0.56;
uniform float rain_intensity : hint_range(0.0, 1.0) = 0.85;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	v += 0.55 * vnoise(p);
	v += 0.28 * vnoise(p * 2.13 + vec2(7.1, 3.4));
	v += 0.17 * vnoise(p * 4.41 + vec2(1.9, 9.2));
	return v;
}

vec2 rain_ripple_normal(vec2 wp, float t) {
	vec2 cell = floor(wp * 2.6);
	vec2 f = fract(wp * 2.6) - 0.5;
	vec2 rnd = vec2(hash21(cell), hash21(cell + vec2(17.3, 41.9)));
	vec2 center = (rnd - 0.5) * 0.45;
	float phase = fract(t * 1.15 + rnd.x * 6.28);
	float d = length(f - center);
	float ring_r = phase * 0.42;
	float ring = sin((d - ring_r) * 48.0) * exp(-abs(d - ring_r) * 26.0) * (1.0 - phase);
	vec2 dir = normalize(f - center + vec2(0.0001));
	return dir * ring * 0.38;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	float macro_n = fbm(wp * 0.38);
	float fine_n = vnoise(wp * 14.0);
	float puddle_noise = fbm(wp * 0.52 + vec2(2.4, -1.7));
	float puddle = smoothstep(1.0 - puddle_level - 0.08, 1.0 - puddle_level + 0.08, puddle_noise);

	vec3 col = dry_color.rgb;
	vec2 slope = vec2(0.0);
	float rough = 0.84;

	if (surface_mode == 1) {
		// Staggered Buenos Aires granite cobblestones
		vec2 st = wp * vec2(2.6, 3.8);
		float row = floor(st.y);
		st.x += mod(row, 2.0) * 0.5;
		vec2 cid = floor(st);
		vec2 f = fract(st);
		float rnd = hash21(cid);
		float ex = min(f.x, 1.0 - f.x);
		float ey = min(f.y, 1.0 - f.y);
		float bevel = smoothstep(0.04, 0.16, min(ex, ey));
		vec3 stone_col = mix(vec3(0.08, 0.09, 0.11), dry_color.rgb * (0.85 + rnd * 0.35), bevel);
		col = stone_col + (fine_n - 0.5) * 0.04;
		slope = vec2(smoothstep(0.0, 0.18, f.x) - smoothstep(0.82, 1.0, f.x), smoothstep(0.0, 0.18, f.y) - smoothstep(0.82, 1.0, f.y)) * 0.25;
		rough = mix(0.88, 0.42 - rnd * 0.12, bevel);
	} else if (surface_mode == 2) {
		// Porteño tiled sidewalk (baldosas)
		vec2 st = wp * 2.2;
		vec2 cid = floor(st);
		vec2 f = fract(st);
		float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
		float grout = smoothstep(0.02, 0.055, edge);
		float diag = smoothstep(0.02, 0.045, abs(f.x - f.y)) * smoothstep(0.02, 0.045, abs(f.x + f.y - 1.0));
		float tile = grout * mix(0.65, 1.0, diag);
		float stain = hash21(cid) * 0.10;
		col = mix(vec3(0.11, 0.11, 0.12), dry_color.rgb * (0.94 - stain), tile) + (fine_n - 0.5) * 0.035;
		rough = mix(0.90, 0.58, tile);
		puddle *= 0.45;
	} else {
		// Cracked wet urban asphalt
		float crack = smoothstep(0.035, 0.0, abs(fbm(wp * 1.8) - 0.5));
		col = mix(dry_color.rgb * (0.85 + macro_n * 0.3), vec3(0.05, 0.06, 0.07), crack) + (fine_n - 0.5) * 0.05;
		slope = vec2(fine_n - 0.5, vnoise(wp * 14.0 + vec2(4.2, 1.1)) - 0.5) * 0.14;
		rough = mix(0.78, 0.92, crack);
	}

	// Dynamic rain puddles with concentric water ripples
	vec2 rip = rain_ripple_normal(wp, TIME) * rain_intensity;
	slope = mix(slope, rip, puddle);
	col = mix(col, damp_color.rgb + neon_bounce.rgb * 0.12 * macro_n, puddle * 0.72);
	rough = mix(rough, 0.035, puddle);

	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = mix(0.02, 0.24, puddle);
	NORMAL_MAP = vec3(clamp(slope.x * 0.5 + 0.5, 0.0, 1.0), clamp(slope.y * 0.5 + 0.5, 0.0, 1.0), 1.0);
	NORMAL_MAP_DEPTH = mix(0.8, 1.4, puddle);
}
