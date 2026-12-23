// Shared by every model: lighting done per vertex, fog of war, nation colours.
uniform vec3 team_cols[8];
uniform sampler2D fog_now : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D fog_seen : filter_linear, repeat_disable, hint_default_black;
uniform float map_size = 96.0;
uniform float fog_on = 1.0;
uniform vec3 sun_col = vec3(1.0, 0.93, 0.8);
uniform vec3 sky_col = vec3(0.74, 0.79, 0.90);
uniform vec3 ground_col = vec3(0.60, 0.53, 0.46);
const vec3 SUN = vec3(-0.50, 0.74, 0.45);

vec3 shade(vec3 base, vec3 n) {
	float d = max(dot(n, SUN), 0.0);
	float rim = pow(1.0 - max(n.z * 0.6 + n.y * 0.5, 0.0), 3.0) * 0.06;
	return base * (mix(ground_col, sky_col, n.y * 0.5 + 0.5) + sun_col * d * 0.82) + rim;
}
vec3 to_lin(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }
vec3 rot_x(vec3 p, float a) { float c = cos(a), s = sin(a); return vec3(p.x, p.y * c - p.z * s, p.y * s + p.z * c); }
vec3 rot_z(vec3 p, float a) { float c = cos(a), s = sin(a); return vec3(p.x * c - p.y * s, p.x * s + p.y * c, p.z); }
