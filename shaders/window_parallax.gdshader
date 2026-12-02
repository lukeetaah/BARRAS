shader_type spatial;
render_mode cull_back;

uniform vec4 warm_room_color : source_color = vec4(1.0, 0.72, 0.36, 1.0);
uniform vec4 tv_glow_color : source_color = vec4(0.32, 0.74, 1.0, 1.0);
uniform float tv_mix : hint_range(0.0, 1.0) = 0.0;
uniform float blind_density = 18.0;

void fragment() {
	// Fake 3D room depth offset using tangent-space VIEW vector
	vec2 room_uv = UV + VIEW.xy * 0.18;
	vec2 inner = clamp(room_uv, vec2(0.0), vec2(1.0));
	float room_box = 1.0 - smoothstep(0.22, 0.52, max(abs(inner.x - 0.5), abs(inner.y - 0.5)));

	// Venetian blind slats
	float blinds = smoothstep(0.22, 0.45, sin(UV.y * blind_density * 3.14159));
	float flicker = 0.88 + 0.12 * sin(TIME * 7.5 + UV.x * 11.0);
	vec3 interior = mix(warm_room_color.rgb, tv_glow_color.rgb * flicker, tv_mix);

	// Exterior glass fresnel reflection
	float fresnel = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.2);
	vec3 glass_ref = vec3(0.18, 0.32, 0.48) * fresnel;

	vec3 final_col = interior * (0.28 + room_box * 0.72) * mix(0.25, 1.0, blinds);
	ALBEDO = mix(vec3(0.04, 0.06, 0.09), final_col, 0.55) + glass_ref;
	ROUGHNESS = 0.08;
	METALLIC = 0.20;
	EMISSION = final_col * 1.45 + glass_ref * 0.4;
}
