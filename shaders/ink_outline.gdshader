shader_type spatial;
render_mode cull_front, unshaded;

uniform vec4 ink_color : source_color = vec4(0.035, 0.042, 0.068, 1.0);
uniform float outline_width = 1.05;

void vertex() {
	vec3 view_pos = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float dist_scale = clamp(length(view_pos) * 0.11, 0.42, 2.15);
	VERTEX += normalize(NORMAL) * (outline_width * 0.0085 * dist_scale);
}

void fragment() {
	ALBEDO = ink_color.rgb;
}
