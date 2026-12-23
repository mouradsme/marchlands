shader_type canvas_item;
uniform sampler2D borders : filter_linear;
uniform sampler2D fog_now : filter_linear;
uniform sampler2D fog_seen : filter_linear;
uniform float fog_on = 1.0;
void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	vec4 b = texture(borders, UV);
	c = mix(c, b.rgb, clamp(b.a * 3.5, 0.0, 0.75));
	float seen = max(smoothstep(0.05, 0.3, texture(fog_seen, UV).r), 1.0 - fog_on);
	float now = max(smoothstep(0.05, 0.3, texture(fog_now, UV).r), 1.0 - fog_on);
	COLOR = vec4(c * mix(0.0, mix(0.5, 1.0, now), seen), 1.0);
}
