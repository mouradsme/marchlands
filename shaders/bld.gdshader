shader_type spatial;
render_mode unshaded;
#include "lit.gdshaderinc"
// Instance data: height shown so far (construction), damage 0-1, ghost tint, nation
varying vec3 col;
varying float hy;
varying float cut;
varying float ghost;

void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	int part = int(CUSTOM0.w + 0.5);
	vec3 piv = CUSTOM0.xyz;
	vec3 p = VERTEX; vec3 n = NORMAL;
	if (part == 9) p.z += sin(TIME * 5.0 + p.x * 8.0) * 0.1 * (p.x - piv.x);
	else if (part == 10) { p = piv + rot_z(p - piv, TIME * 5.0); n = rot_z(n, TIME * 5.0); }
	else if (part == 11) { float a = sin(TIME * 2.0) * 0.3; p = piv + rot_x(p - piv, a); n = rot_x(n, a); }
	else if (part == 5) { }
	mat3 m = mat3(MODEL_MATRIX);
	vec3 wn = normalize(m * n);
	vec3 base = to_lin(COLOR.rgb);
	int team = int(cd.a + 0.01);
	base = mix(base, base * mix(vec3(dot(team_cols[team], vec3(0.33))), team_cols[team], 0.88), COLOR.a);
	base = mix(base, vec3(dot(base, vec3(0.3)) * 0.35), cd.g * 0.7 * step(0.25, fract(p.x * 3.1 + p.y * 2.3 + p.z * 1.7)));
	col = shade(base, wn);
	vec3 wp = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	vec2 uv = wp.xz / map_size;
	float seen = textureLod(fog_seen, uv, 0.0).r;
	float vis = textureLod(fog_now, uv, 0.0).r;
	if (fog_on > 0.5) {
		col *= mix(0.42, 1.0, smoothstep(0.15, 0.6, vis));
		if (seen < 0.2) p = vec3(0.0);
	}
	ghost = cd.b;
	if (ghost > 0.0) col = mix(vec3(dot(col, vec3(0.33))), ghost > 1.5 ? vec3(1.0, 0.25, 0.2) : vec3(0.4, 1.0, 0.5), 0.55);
	hy = p.y; cut = cd.r;
	VERTEX = p;
}
void fragment() {
	if (hy > cut) discard;
	if (ghost > 0.0 && fract((FRAGCOORD.x + FRAGCOORD.y) * 0.25) < 0.5) discard;
	ALBEDO = col;
}
