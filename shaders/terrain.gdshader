shader_type spatial;
render_mode unshaded;
#include "lit.gdshaderinc"
uniform sampler2D borders : filter_linear, repeat_disable, hint_default_transparent;
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
varying vec3 col;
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
	c = mix(c, b.rgb, (b.a < 0.2 ? b.a : 0.1 + 0.85 * smoothstep(0.38, 0.6, b.a)) * step(wpos.y, 0.5));
	if (fog_on > 0.5) {
		float seen = texture(fog_seen, wuv).r;
		float vis = texture(fog_now, wuv).r;
		c *= mix(0.42, 1.0, smoothstep(0.15, 0.6, vis));
		c = mix(vec3(0.012, 0.02, 0.03), c, smoothstep(0.05, 0.45, seen));
	}
	ALBEDO = c;
}
