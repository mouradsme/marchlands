shader_type canvas_item;
render_mode unshaded;
// Last step of the color-cycling style: big pixels, 256 colors, ordered dithering.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D lut : filter_nearest, repeat_disable; // red + 32 * blue across, green down
uniform float px = 2.0;
uniform float dither = 0.035;

float bayer2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
void fragment() {
	vec2 cell = floor(FRAGCOORD.xy / px);
	vec3 c = textureLod(screen, (cell + 0.5) * px * SCREEN_PIXEL_SIZE, 0.0).rgb;
	float d = bayer2(cell * 0.5) * 0.25 + bayer2(cell) - 0.469;
	ivec3 i = ivec3(clamp(c + d * dither, 0.0, 1.0) * 31.0 + 0.5);
	COLOR = vec4(texelFetch(lut, ivec2(i.r + 32 * i.b, i.g), 0).rgb, 1.0);
}
