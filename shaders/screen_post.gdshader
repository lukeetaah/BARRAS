shader_type canvas_item;
render_mode blend_mix;

uniform float impact_pulse : hint_range(0.0, 1.0) = 0.0;
uniform vec4 pulse_color : source_color = vec4(1.0, 0.72, 0.22, 1.0);

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered * vec2(1.45, 1.0));

	// Crisp subtle edge framing vignette (never darkens playfield center)
	float vig = smoothstep(0.58, 0.98, dist) * 0.24;

	// Dynamic Contra x Street Fighter radial comic speed-lines on heavy hits / parry / AVALANCHA
	float lines = 0.0;
	if (impact_pulse > 0.01) {
		float ang = atan(centered.y, centered.x);
		float streak = pow(max(0.0, sin(ang * 36.0 + TIME * 22.0) * 0.5 + 0.5), 5.0);
		float radial_mask = smoothstep(0.32, 0.78, dist);
		lines = streak * radial_mask * impact_pulse * 0.48;
	}

	vec3 col = mix(vec3(0.02, 0.03, 0.06), pulse_color.rgb, clamp(lines * 2.2, 0.0, 1.0));
	float alpha = clamp(vig + lines, 0.0, 0.72);
	COLOR = vec4(col, alpha);
}
