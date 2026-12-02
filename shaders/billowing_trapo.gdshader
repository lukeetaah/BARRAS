shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform vec4 col_primary : source_color = vec4(0.95, 0.95, 0.96, 1.0);
uniform vec4 col_stripe : source_color = vec4(0.86, 0.15, 0.15, 1.0);
uniform bool diagonal_sash = true;
uniform float wind_speed = 3.2;
uniform float wind_amp = 0.14;

varying vec3 v_world_pos;

void vertex() {
	float pin = clamp(UV.y, 0.0, 1.0);
	float wave = sin(TIME * wind_speed + VERTEX.x * 2.4 + UV.y * 3.8) * 0.65
		+ cos(TIME * (wind_speed * 1.6) + VERTEX.x * 4.5) * 0.35;
	VERTEX.z += wave * wind_amp * (0.25 + pin * 0.75);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float band = 0.0;
	if (diagonal_sash) {
		band = smoothstep(0.18, 0.15, abs((UV.x - UV.y) * 0.9));
	} else {
		band = smoothstep(0.18, 0.15, abs(UV.y - 0.5));
	}
	float border = smoothstep(0.06, 0.03, UV.y) + smoothstep(0.94, 0.97, UV.y);
	float weave = sin(UV.x * 140.0) * sin(UV.y * 90.0) * 0.04;
	vec3 col = mix(col_primary.rgb, col_stripe.rgb, clamp(band, 0.0, 1.0));
	col = mix(col, vec3(0.96, 0.78, 0.18), clamp(border, 0.0, 0.45));
	ALBEDO = col * (0.95 + weave);
	ROUGHNESS = 0.82;
	EMISSION = col * 0.14;
}
