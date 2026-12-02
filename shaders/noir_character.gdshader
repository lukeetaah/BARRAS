shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.08, 0.45, 0.42, 1.0);
uniform vec4 rim_color : source_color = vec4(0.32, 0.85, 1.0, 1.0);
uniform float roughness_val : hint_range(0.05, 1.0) = 0.62;
uniform float metallic_val : hint_range(0.0, 1.0) = 0.05;
uniform float rim_strength : hint_range(0.0, 2.5) = 0.85;
uniform float halftone_strength : hint_range(0.0, 1.0) = 0.28;
uniform vec4 flash_color : source_color = vec4(1.0, 0.3, 0.2, 1.0);
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float stealth_amount : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;

float cloth_weave(vec2 p) {
	float a = sin(p.x * 110.0) * sin(p.y * 110.0);
	float b = sin((p.x + p.y) * 52.0);
	return a * 0.035 + b * 0.025;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 albedo = base_color.rgb;
	float weave = cloth_weave(UV);
	albedo *= (1.0 + weave);

	// Baked subtle vertex AO from MeshSculptor if present
	albedo *= mix(0.68, 1.08, COLOR.r);

	// Graphic-novel screen-space halftone micro-texture in darker crevices
	vec2 rot_fc = vec2(
		FRAGCOORD.x * 0.866 - FRAGCOORD.y * 0.5,
		FRAGCOORD.x * 0.5 + FRAGCOORD.y * 0.866
	);
	vec2 cell = fract(rot_fc * 0.16) - 0.5;
	float dot_mask = smoothstep(0.32, 0.18, length(cell));
	albedo = mix(albedo, albedo * 0.78, dot_mask * (1.0 - COLOR.r) * halftone_strength);

	if (stealth_amount > 0.01) {
		float lum = dot(albedo, vec3(0.299, 0.587, 0.114));
		vec3 dark_col = mix(vec3(lum * 0.42), vec3(0.11, 0.17, 0.24), 0.48);
		albedo = mix(albedo, dark_col, stealth_amount);
	}

	float fresnel = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	vec3 rim = rim_color.rgb * fresnel * rim_strength * (1.0 - stealth_amount * 0.7);
	vec3 flash_emit = flash_color.rgb * flash_amount * 1.45;

	ALBEDO = mix(albedo, flash_color.rgb, flash_amount * 0.65);
	ROUGHNESS = clamp(roughness_val - weave * 0.5, 0.08, 0.96);
	METALLIC = metallic_val;
	EMISSION = rim * 0.55 + flash_emit;
}

void light() {
	float ndotl = dot(NORMAL, LIGHT);
	float step_a = smoothstep(-0.10, 0.04, ndotl);
	float step_b = smoothstep(0.28, 0.44, ndotl);
	float cel = step_a * 0.58 + step_b * 0.42;
	float atten = smoothstep(0.06, 0.55, ATTENUATION);
	float shade = cel * atten;

	vec3 shadow_tint = ALBEDO * vec3(0.22, 0.28, 0.42);
	vec3 lit_col = mix(shadow_tint, ALBEDO * (0.48 + shade * 0.72), clamp(shade * 1.15, 0.0, 1.0));
	DIFFUSE_LIGHT += lit_col * LIGHT_COLOR * 0.92;

	vec3 h_vec = normalize(LIGHT + VIEW);
	float sp = pow(max(dot(NORMAL, h_vec), 0.0), mix(14.0, 56.0, 1.0 - ROUGHNESS));
	float crisp_sp = smoothstep(0.42, 0.56, sp) * (1.0 - ROUGHNESS * 0.75);
	SPECULAR_LIGHT += LIGHT_COLOR * crisp_sp * atten * 0.52;
}
