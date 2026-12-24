shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
// Shots, puffs and ground pings, animated entirely here.
// Custom: x, z travel, birth second, birth fraction. Colour: kind/8, life/8, arc/8, palette/16
uniform float now_s = 0.0;
uniform float now_f = 0.0;
uniform sampler2D fog_now : filter_linear, repeat_disable, hint_default_black;
uniform float map_size = 96.0;
uniform float fog_on = 1.0;
uniform vec4 pal[12] : source_color;
varying float kind;
varying float k;
varying vec4 tint;
varying float fire;
varying float seed;
uniform float cyc = 0.0; // 1 = color cycling: still picture, moving color table
uniform sampler2D cyc_tex : source_color, filter_nearest, repeat_disable;
vec3 slot(float v, float row) { return texelFetch(cyc_tex, ivec2(int(fract(v) * 16.0), int(row)), 0).rgb; }

void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	kind = floor(COLOR.r * 8.0 + 0.5);
	float life = COLOR.g * 8.0; float arc = COLOR.b * 8.0;
	tint = pal[int(COLOR.a * 16.0 + 0.5)]; seed = fract(MODEL_MATRIX[3].x * 7.3) * 6.28; fire = float(abs(COLOR.a * 16.0 - 5.0) < 0.5);
	float ds = now_s - cd.b; if (ds < -0.5) ds += 1024.0;
	float age = ds + now_f - cd.a;
	k = age / life;
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 d = vec3(cd.r, 0.0, cd.g);
	vec3 pos = o + d * k + vec3(0.0, arc * 4.0 * k * (1.0 - k), 0.0);
	if (kind == 0.0) {
		vec3 vel = d + vec3(0.0, arc * 4.0 * (1.0 - 2.0 * k), 0.0);
		vec3 c = (VIEW_MATRIX * vec4(pos, 1.0)).xyz;
		vec2 dir = (VIEW_MATRIX * vec4(vel, 0.0)).xy;
		dir = length(dir) > 0.0001 ? normalize(dir) : vec2(1.0, 0.0);
		c.xy += dir * VERTEX.x * s * 5.0 + vec2(-dir.y, dir.x) * VERTEX.y * s;
		POSITION = PROJECTION_MATRIX * vec4(c, 1.0);
	} else if (kind == 1.0) {
		pos = o + d * k + vec3(0.0, arc * k, 0.0);
		vec3 c = (VIEW_MATRIX * vec4(pos, 1.0)).xyz;
		c.xy += VERTEX.xy * s * (0.55 + 1.1 * sqrt(max(k, 0.0)));
		c *= 0.88; // same place on screen, but in front of the building it rises from
		POSITION = PROJECTION_MATRIX * vec4(c, 1.0);
	} else {
		float g = s * (0.3 + 0.9 * sqrt(max(k, 0.0)));
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o + vec3(VERTEX.x * g, 0.06, -VERTEX.y * g), 1.0);
	}
	if (k < 0.0 || k > 1.0 || (fog_on > 0.5 && kind != 2.0 && textureLod(fog_now, pos.xz / map_size, 0.0).r < 0.22)) POSITION = vec4(0.0, 0.0, 2.0, 1.0);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; vec3 col = tint.rgb;
	float a;
	if (kind == 0.0) a = smoothstep(1.0, 0.3, abs(p.y)) * smoothstep(-1.0, 0.6, p.x) * step(abs(p.x), 1.0);
	else if (kind == 1.0) a = smoothstep(1.0, 0.35, length(p)) * (1.0 - k) * (1.0 - k);
	else { float r = length(p); a = smoothstep(0.7, 0.8, r) * smoothstep(1.0, 0.92, r) * (1.0 - k); }
	if (cyc > 0.5 && fire > 0.5 && kind == 1.0) { // a flame that holds still: tongues cut from a fixed shape, colors climbing through it
		float h = 0.5 - p.y * 0.5; float w = abs(p.x + sin(h * 9.0 + seed) * 0.13 * h);
		float edge = 0.62 * sqrt(max(1.0 - h * (1.0 + 0.35 * abs(sin(p.x * 9.0 + seed))), 0.0)) * smoothstep(-0.12, 0.2, h);
		col = slot(h * 0.75 + w * 0.5, 2.0); a = step(w, edge) * step(k, 0.9);
	}
	ALBEDO = col; ALPHA = a * tint.a;
}
