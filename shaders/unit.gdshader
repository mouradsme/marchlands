shader_type spatial;
render_mode unshaded;
#include "lit.gdshaderinc"
// Instance data: x,z movement during this tick, animation + phase, nation + flash
uniform float frac = 0.0;
varying vec3 col;

void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	int part = int(CUSTOM0.w + 0.5);
	vec3 piv = CUSTOM0.xyz;
	float anim = floor(cd.b + 0.001);
	float ph = fract(cd.b) * 6.2832;
	vec3 p = VERTEX; vec3 n = NORMAL;
	float walk = float(anim == 1.0);
	float t = TIME * 9.0 + ph;
	float a = 0.0;
	if (part == 1 || part == 4) a = sin(t) * 0.7 * walk;
	else if (part == 2 || part == 3) a = -sin(t) * 0.7 * walk;
	else if (part == 7) a = sin(t * 1.3) * 0.6 * walk;
	else if (part == 8) a = -sin(t * 1.3) * 0.6 * walk;
	else if (part == 5) a = TIME * 6.0 * walk;
	if (anim == 2.0) {
		float k = fract(TIME * 0.9 + ph);
		float hit = smoothstep(0.0, 0.25, k) * (1.0 - smoothstep(0.25, 0.6, k));
		if (part == 4) a = -1.5 * hit + 0.25;
		if (part == 3) a = -0.5 * hit;
		if (part == 6) a = -0.45 * hit;
	} else if (anim == 3.0) {
		float k = abs(sin(TIME * 4.5 + ph));
		if (part == 4 || part == 3) a = -1.3 * k + 0.2;
	}
	if (part == 9) p.z += sin(TIME * 6.0 + p.x * 9.0 + ph) * 0.09 * (p.x - piv.x);
	else if (a != 0.0) { p = piv + rot_x(p - piv, a); n = rot_x(n, a); }
	if (part == 0 && walk > 0.0) p.y += abs(sin(t)) * 0.025;
	mat3 m = mat3(MODEL_MATRIX);
	float s2 = dot(m[0], m[0]);
	p += (vec3(cd.r, 0.0, cd.g) * frac) * m / s2;
	vec3 wn = normalize(m * n);
	vec3 base = to_lin(COLOR.rgb);
	int team = int(cd.a + 0.01);
	base = mix(base, base * team_cols[team], COLOR.a);
	col = shade(base, wn) + fract(cd.a) * 0.9;
	vec3 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float vis = textureLod(fog_now, wp.xz / map_size, 0.0).r;
	if (fog_on > 0.5 && vis < 0.22) p = vec3(0.0);
	VERTEX = p;
}
void fragment() { ALBEDO = col; }
