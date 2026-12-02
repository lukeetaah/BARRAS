shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform sampler2D puddle_tex : filter_linear_mipmap;
uniform float uv_scale = 0.22;
uniform float puddle_strength : hint_range(0.0, 1.0) = 0.55;
uniform vec4 sky_reflect_tint : source_color = vec4(0.16, 0.28, 0.44, 1.0);
uniform vec4 sodium_reflect_tint : source_color = vec4(0.95, 0.56, 0.20, 1.0);

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 w_uv = v_world_pos.xz * uv_scale;
	vec3 tex_col = texture(albedo_tex, w_uv).rgb;
	vec3 n_map = texture(normal_tex, w_uv).rgb;
	float p_val = texture(puddle_tex, v_world_pos.xz * 0.085).r;
	float puddle = smoothstep(1.0 - puddle_strength - 0.10, 1.0 - puddle_strength + 0.10, p_val);

	// Fast analytical Rockstar-style wet-puddle sheen (zero raymarching, zero FBM loops)
	float fresnel = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	float lamp_prox = exp(-length(v_world_pos.xz - vec2(-4.0, 1.8)) * 0.14);
	vec3 refl_col = mix(sky_reflect_tint.rgb, sodium_reflect_tint.rgb, lamp_prox * 0.78);

	ALBEDO = mix(tex_col, tex_col * 0.42, puddle * 0.70);
	ROUGHNESS = mix(0.80, 0.05, puddle);
	METALLIC = mix(0.02, 0.35, puddle);
	SPECULAR = mix(0.45, 0.95, puddle);
	NORMAL_MAP = mix(n_map, vec3(0.5, 0.5, 1.0), puddle * 0.85);
	EMISSION = refl_col * fresnel * puddle * 0.38;
}
