shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform vec4 deep_water : source_color = vec4(0.025, 0.045, 0.065, 1.0);
uniform vec4 foam_tint : source_color = vec4(0.14, 0.24, 0.30, 1.0);
uniform vec4 light_reflect : source_color = vec4(0.85, 0.52, 0.20, 1.0);

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world_pos.xz;
	float w1 = sin(p.x * 1.4 + TIME * 1.6) * cos(p.y * 1.1 - TIME * 1.2);
	float w2 = sin((p.x + p.y) * 2.6 - TIME * 2.1) * 0.5;
	float wave = (w1 + w2) * 0.5 + 0.5;
	float fresnel = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);

	ALBEDO = mix(deep_water.rgb, foam_tint.rgb, wave * 0.25);
	ROUGHNESS = 0.08;
	METALLIC = 0.35;
	SPECULAR = 0.90;
	NORMAL_MAP = vec3(0.5 + w1 * 0.14, 0.5 + w2 * 0.14, 1.0);
	EMISSION = light_reflect.rgb * fresnel * (0.16 + wave * 0.14);
}
