shader_type canvas_item;
render_mode unshaded;

uniform sampler2D field_texture : filter_nearest, repeat_disable;
uniform sampler2D color_texture : filter_nearest, repeat_disable;
uniform sampler2D glyph_texture : filter_nearest, repeat_disable;
uniform vec2 grid_size = vec2(160.0, 90.0);
uniform float glyph_count = 128.0;
uniform vec4 background_top : source_color = vec4(0.02, 0.04, 0.08, 1.0);
uniform vec4 background_bottom : source_color = vec4(0.01, 0.02, 0.03, 1.0);

void fragment() {
	vec2 viewport_pixels = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 cell_pixels = viewport_pixels / grid_size;
	vec2 pixel_position = UV * viewport_pixels;
	vec2 cell_position = floor(pixel_position / cell_pixels);
	vec2 cell_uv = (cell_position + vec2(0.5)) / grid_size;
	vec4 field = texture(field_texture, cell_uv);
	vec4 ink = texture(color_texture, cell_uv);
	float glyph_id = floor(field.r * 255.0 + 0.5);
	float glyph_alpha = field.g;

	vec2 glyph_pixel = floor(fract(pixel_position / cell_pixels) * 8.0);
	vec2 glyph_uv = vec2(
		(glyph_pixel.x + 0.5) / 8.0,
		(glyph_id * 8.0 + glyph_pixel.y + 0.5) / (8.0 * glyph_count)
	);
	float glyph_on = texture(glyph_texture, glyph_uv).r;

	vec3 background = mix(background_top.rgb, background_bottom.rgb, UV.y);
	vec3 result = mix(background, ink.rgb, glyph_on * glyph_alpha);
	COLOR = vec4(result, 1.0);
}
