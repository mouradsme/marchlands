shader_type spatial;
render_mode unshaded;
#include "lit.gdshaderinc"
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform vec3 deep = vec3(0.05, 0.22, 0.38);
uniform vec3 shallow = vec3(0.16, 0.5, 0.6);
uniform sampler2D shore : filter_linear, repeat_disable;
varying vec3 wpos;
uniform float cyc = 0.0; // 1 = color cycling: still picture, moving color table
uniform sampler2D cyc_tex : source_color, filter_nearest, repeat_disable;
vec3 slot(float v, float row) { return texelFetch(cyc_tex, ivec2(int(fract(v) * 16.0), int(row)), 0).rgb; }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wpos.xz;
	vec2 wuv = p / map_size;
	float s = texture(shore, wuv).r;
	vec3 c;
	if (cyc > 0.5) { // bands of color numbers, bent by noise; nothing here uses TIME
		float n1 = texture(detail, p * 0.045).r; float n2 = texture(detail, p * vec2(0.09, 0.2) + 0.37).r;
		c = slot(dot(p, vec2(0.10, 0.21)) + n1 * 1.5 + n2 * 0.7, 0.0);
		c = mix(c, shallow, smoothstep(0.05, 0.6, s) * 0.45);
		if (s + (n2 - 0.5) * 0.12 > 0.3) c = slot(s * 2.6 + n1 * 0.5, 1.0);
	} else {
	float a = texture(detail, p * 0.06 + TIME * vec2(0.012, 0.007)).r;
	float b = texture(detail, p * 0.11 - TIME * vec2(0.009, 0.014)).r;
	float w = a * b;
	c = mix(deep, shallow, smoothstep(0.1, 0.6, w) * 0.35 + s * 1.1);
	c += vec3(0.9, 0.95, 1.0) * smoothstep(0.40, 0.46, w) * 0.10;
	c = mix(c, vec3(0.85, 0.95, 0.97), smoothstep(0.62, 0.72, s + (a - 0.5) * 0.35 + sin(TIME * 1.3 + s * 9.0) * 0.04) * 0.75);
	}
	if (fog_on > 0.5) {
		c *= mix(0.42, 1.0, smoothstep(0.15, 0.6, texture(fog_now, wuv).r));
		c = mix(vec3(0.012, 0.02, 0.03), c, smoothstep(0.05, 0.45, texture(fog_seen, wuv).r));
	}
	ALBEDO = c;
}
