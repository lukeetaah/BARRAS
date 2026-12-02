shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled;

uniform vec4 core_color : source_color = vec4(1.0, 0.96, 0.72, 1.0);
uniform vec4 mid_color : source_color = vec4(1.0, 0.44, 0.08, 1.0);
uniform vec4 tip_color : source_color = vec4(0.85, 0.10, 0.04, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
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

void vertex() {
	float sway = sin(TIME * 11.0 + VERTEX.y * 6.5) * 0.055 * clamp(1.0 - UV.y, 0.0, 1.0);
	VERTEX.x += sway;
	VERTEX.z += cos(TIME * 9.5 + VERTEX.y * 5.0) * 0.04 * clamp(1.0 - UV.y, 0.0, 1.0);
}

void fragment() {
	float h = 1.0 - UV.y;
	vec2 n_uv = vec2(UV.x * 3.5, h * 3.0 - TIME * 3.8);
	float n = vnoise(n_uv) * 0.65 + vnoise(n_uv * 2.3) * 0.35;
	float edge_x = 1.0 - abs(UV.x - 0.5) * 2.0;
	float shape = edge_x * (1.0 - h * 0.75) + (n - 0.48) * 0.65;
	float alpha = smoothstep(0.18, 0.42, shape) * (1.0 - smoothstep(0.78, 1.0, h));

	vec3 col = mix(core_color.rgb, mid_color.rgb, smoothstep(0.12, 0.58, h));
	col = mix(col, tip_color.rgb, smoothstep(0.58, 0.95, h));

	ALBEDO = col * 2.2;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
