shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
// Ground marks and bars. Instance: x,z movement this tick, kind, value. Kinds: 0 shadow, 1 ring, 2 health bar, 3 square shadow, 4 square outline
uniform float frac = 0.0;
uniform sampler2D fog_now : filter_linear, repeat_disable, hint_default_black;
uniform float map_size = 96.0;
uniform float fog_on = 1.0;
varying vec4 tint;
varying float kind;
varying float val;
uniform float cyc = 0.0; // 1 = color cycling: still picture, moving color table
uniform sampler2D cyc_tex : source_color, filter_nearest, repeat_disable;
vec3 slot(float v, float row) { return texelFetch(cyc_tex, ivec2(int(fract(v) * 16.0), int(row)), 0).rgb; }

void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	kind = floor(cd.b + 0.5); val = cd.a; tint = COLOR;
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + vec3(cd.r, 0.0, cd.g) * frac;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 w;
	if (kind == 2.0) {
		vec3 c = (VIEW_MATRIX * vec4(o + vec3(0.0, MODEL_MATRIX[1].y, 0.0), 1.0)).xyz;
		c.xy += vec2(VERTEX.x * s, VERTEX.y * 0.16 * max(1.0, -c.z / 26.0));
		POSITION = PROJECTION_MATRIX * vec4(c, 1.0);
	} else {
		w = o + vec3(VERTEX.x * s, 0.0, -VERTEX.y * s);
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
	}
	if (fog_on > 0.5 && kind != 1.0 && kind != 4.0 && textureLod(fog_now, o.xz / map_size, 0.0).r < 0.22) POSITION = vec4(0.0, 0.0, 2.0, 1.0);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec4 c = tint;
	if (kind == 0.0) c = vec4(0.02, 0.03, 0.05, 0.42 * smoothstep(1.0, 0.25, r));
	else if (kind == 1.0 && cyc > 0.5 && tint.g >= tint.r) c = vec4(slot(atan(p.y, p.x) / 6.28318 + 0.5, 3.0), step(0.66, r) * step(r, 0.98) * step(0.01, tint.a));
	else if (kind == 1.0) c.a *= smoothstep(0.62, 0.72, r) * smoothstep(1.0, 0.9, r);
	else if (kind == 2.0) {
		float edge = step(abs(p.y), 0.55) * step(abs(p.x), 0.94);
		float f = step(UV.x, 0.03 + val * 0.94);
		vec3 hc = mix(vec3(0.9, 0.15, 0.1), mix(vec3(0.95, 0.8, 0.1), vec3(0.2, 0.85, 0.25), smoothstep(0.5, 0.75, val)), smoothstep(0.2, 0.45, val));
		c = vec4(mix(vec3(0.03), mix(vec3(0.16), hc, f), edge), 0.9);
	} else if (kind == 3.0) {
		vec2 q = smoothstep(vec2(1.0), vec2(0.62), abs(p));
		c = vec4(0.02, 0.03, 0.05, 0.45 * q.x * q.y);
	} else {
		float m = max(abs(p.x), abs(p.y));
		c.a *= smoothstep(0.86, 0.9, m) * (0.55 + 0.45 * step(0.5, fract((p.x + p.y) * 3.0 + TIME)));
	}
	ALBEDO = c.rgb; ALPHA = c.a;
}
