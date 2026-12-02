shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// 0 = brick, 1 = weathered plaster, 2 = corrugated shutter, 3 = club mural
uniform int facade_mode = 0;
uniform vec4 primary_color : source_color = vec4(0.46, 0.23, 0.19, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.23, 0.21, 0.20, 1.0);
uniform float metallic_val : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_norm;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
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

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Triplanar-style wall coordinates using world x+z horizontally and y vertically
	float u_coord = (abs(v_world_norm.z) > abs(v_world_norm.x)) ? v_world_pos.x : v_world_pos.z;
	vec2 wall_uv = vec2(u_coord, v_world_pos.y);

	vec3 col = primary_color.rgb;
	float rough = 0.84;
	vec2 bump = vec2(0.0);
	float metal = metallic_val;

	// Rising porteño dampness near ground
	float damp = smoothstep(0.0, 1.35, v_world_pos.y);
	float grime = vnoise(wall_uv * 2.4);

	if (facade_mode == 0) {
		// Brick + mortar + subtle peeling stucco
		vec2 b_uv = wall_uv * vec2(2.8, 5.6);
		float row = floor(b_uv.y);
		b_uv.x += mod(row, 2.0) * 0.5;
		vec2 bf = fract(b_uv);
		float brick_rnd = hash21(floor(b_uv));
		float mortar = smoothstep(0.04, 0.12, bf.x) * smoothstep(0.04, 0.12, 1.0 - bf.x) * smoothstep(0.06, 0.16, bf.y) * smoothstep(0.06, 0.16, 1.0 - bf.y);
		col = mix(secondary_color.rgb, primary_color.rgb * (0.82 + brick_rnd * 0.34), mortar);
		bump = vec2(bf.x - 0.5, bf.y - 0.5) * mortar * 0.35;
		rough = mix(0.95, 0.78, mortar);
	} else if (facade_mode == 1) {
		// Cracked stucco plaster + exposed brick patches
		float patch_n = vnoise(wall_uv * 1.35) * 0.6 + vnoise(wall_uv * 4.5) * 0.4;
		float peel = smoothstep(0.62, 0.74, patch_n);
		col = mix(primary_color.rgb * (0.88 + grime * 0.24), secondary_color.rgb, peel);
		bump = vec2(vnoise(wall_uv * 9.0) - 0.5, vnoise(wall_uv * 9.0 + vec2(3.1, 7.2)) - 0.5) * 0.22;
		rough = mix(0.86, 0.94, peel);
	} else if (facade_mode == 2) {
		// Corrugated steel shutter with horizontal ribs + rust
		float rib = sin(v_world_pos.y * 42.0);
		float rust = smoothstep(0.64, 0.82, vnoise(wall_uv * 3.8));
		col = mix(primary_color.rgb * (0.72 + rib * 0.28), vec3(0.42, 0.19, 0.11), rust * 0.55);
		bump = vec2(0.0, cos(v_world_pos.y * 42.0) * 0.55);
		rough = mix(0.36, 0.82, rust);
		metal = mix(0.68, 0.18, rust);
	} else {
		// Club mural "EL RELAMPAGO" with geometric stripes & crest
		float s1 = smoothstep(0.30, 0.34, UV.y) - smoothstep(0.66, 0.70, UV.y);
		float gold_band = smoothstep(0.43, 0.46, UV.y) - smoothstep(0.54, 0.57, UV.y);
		float crest = smoothstep(0.18, 0.15, abs(UV.x - 0.5) + abs(UV.y - 0.5));
		col = mix(primary_color.rgb, vec3(0.92, 0.88, 0.76), s1);
		col = mix(col, secondary_color.rgb, gold_band);
		col = mix(col, vec3(0.86, 0.16, 0.16), crest);
		col *= (0.90 + grime * 0.15);
		rough = 0.76;
	}

	col *= mix(0.62, 1.0, damp);
	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = metal;
	NORMAL_MAP = vec3(clamp(bump.x * 0.5 + 0.5, 0.0, 1.0), clamp(bump.y * 0.5 + 0.5, 0.0, 1.0), 1.0);
}

void light() {
	float ndotl = dot(NORMAL, LIGHT);
	float cel = smoothstep(-0.12, 0.08, ndotl) * 0.60 + smoothstep(0.30, 0.52, ndotl) * 0.40;
	float atten = smoothstep(0.05, 0.65, ATTENUATION);
	vec3 shadow_col = ALBEDO * vec3(0.24, 0.30, 0.44);
	DIFFUSE_LIGHT += mix(shadow_col, ALBEDO * (0.45 + cel * 0.70), clamp(cel * atten * 1.1, 0.0, 1.0)) * LIGHT_COLOR * 0.88;
}
