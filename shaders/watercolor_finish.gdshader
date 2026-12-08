shader_type canvas_item;
render_mode blend_mix, unshaded;

uniform float strength : hint_range(0.0, 1.0) = 0.70;

void fragment() {
	vec2 cell = floor(UV / (SCREEN_PIXEL_SIZE * 6.0));
	float grain = fract(dot(cell, vec2(0.1031, 0.11369)) * 103.0) - 0.5;
	float vertical_wash = smoothstep(0.04, 0.96, UV.y);
	vec3 cool_paper = vec3(0.22, 0.34, 0.43);
	vec3 warm_paper = vec3(0.64, 0.49, 0.31);
	vec3 pigment = mix(cool_paper, warm_paper, vertical_wash);
	pigment += vec3(grain * 0.055 * strength);
	float wash_alpha = (0.070 + grain * 0.018) * strength;
	COLOR = vec4(clamp(pigment, vec3(0.0), vec3(1.0)), wash_alpha);
}
