shader_type canvas_item;
render_mode blend_mix, unshaded;

uniform float strength : hint_range(0.0, 1.0) = 0.18;

void fragment() {
	vec2 cell = floor(UV / (SCREEN_PIXEL_SIZE * 6.0));
	float grain = fract(dot(cell, vec2(0.1031, 0.11369)) * 103.0) - 0.5;
	float vertical_wash = smoothstep(0.04, 0.96, UV.y);
	// A recovered sensory memory: a trace of paper grain, with the real scene's
	// colors left intact. The place, lamps and weather provide the color.
	float pigment_trace = grain * 0.012 * strength + (vertical_wash - 0.5) * 0.0015 * strength;
	COLOR = vec4(vec3(0.46 + pigment_trace), 0.022 * strength);
}
