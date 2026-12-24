shader_type spatial;
render_mode unshaded;
#include "lit.gdshaderinc"
uniform sampler2D borders : filter_linear, repeat_disable, hint_default_transparent;
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
varying vec3 col;
uniform float cyc = 0.0; // 1 = color cycling: still picture, moving color table
uniform sampler2D cyc_tex : source_color, filter_nearest, repeat_disable;
vec3 slot(float v, float row) { return texelFetch(cyc_tex, ivec2(int(fract(v) * 16.0), int(row)), 0).rgb; }
uniform vec3 hue[8];
varying vec2 wuv;
varying vec3 wpos;

void vertex() {
	col = shade(to_lin(COLOR.rgb), normalize(NORMAL));
	wpos = VERTEX;
	wuv = VERTEX.xz / map_size;
}
void fragment() {
	vec3 c = col * (0.9 + 0.2 * texture(detail, wpos.xz * 0.23).r) * (0.94 + 0.12 * texture(detail, wpos.xz * 0.031 + 0.4).r);
	vec4 b = texture(borders, wuv);
	if (cyc > 0.5 && b.a > 0.3) { // marching border lights: find whose border this is, then read that nation's table
		vec3 h = normalize(b.rgb + 0.0001); int w = 0; float best = -1.0;
		for (int i = 0; i < 8; i++) { float m = dot(h, hue[i]); if (m > best) { best = m; w = i; } }
		b.rgb = slot(wpos.x * 0.31 + wpos.z * 0.19, 4.0 + float(w));
	}
	c = mix(c, b.rgb, (b.a < 0.2 ? b.a : 0.1 + 0.85 * smoothstep(0.38, 0.6, b.a)) * step(wpos.y, 0.5));
	if (fog_on > 0.5) {
		float seen = texture(fog_seen, wuv).r;
		float vis = texture(fog_now, wuv).r;
		c *= mix(0.42, 1.0, smoothstep(0.15, 0.6, vis));
		c = mix(vec3(0.012, 0.02, 0.03), c, smoothstep(0.05, 0.45, seen));
	}
	ALBEDO = c;
}
