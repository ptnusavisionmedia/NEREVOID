shader_type spatial;
// Selongsong, pecahan, potongan daging: jatuh, memantul sekali, lalu diam di lantai.
// Matriks instans: [0] laju, [1] lahir umur ukuran, [2] jarak lantai, varian, putaran; [3] asal.
render_mode unshaded, cull_back, shadows_disabled, fog_disabled, ambient_light_disabled, skip_vertex_transform;
#include "efek_umum.gdshaderinc"

varying vec3 pw;
varying vec3 nw;
varying vec4 warna;

mat3 putar(vec3 s, float a) {
	float c = cos(a), d = sin(a), o = 1.0 - c;
	return mat3(vec3(o * s.x * s.x + c, o * s.x * s.y + d * s.z, o * s.x * s.z - d * s.y),
			vec3(o * s.x * s.y - d * s.z, o * s.y * s.y + c, o * s.y * s.z + d * s.x),
			vec3(o * s.x * s.z + d * s.y, o * s.y * s.z - d * s.x, o * s.z * s.z + c));
}

void vertex() {
	mat4 m = MODEL_MATRIX;
	vec3 v = m[0].xyz, p = m[3].xyz;
	float umur = max(m[1].y, 0.001), s = m[1].z, lantai = m[2].x, putaran = m[2].z;
	float t = waktu - m[1].x;
	bool hidup = t >= 0.0 && t < umur && abs(UV2.x - m[2].y) < 0.5;
	const float G = 9.8;
	float t1 = (v.y + sqrt(max(v.y * v.y + 2.0 * G * lantai, 0.0))) / G;      // sentuhan pertama
	float vy2 = 0.34 * (G * t1 - v.y);
	float t2 = 2.0 * vy2 / G;
	float a = min(t, t1), b = clamp(t - t1, 0.0, t2);
	vec3 q = p + vec3(v.x, 0.0, v.z) * (a + 0.45 * b);
	q.y = t < t1 ? p.y + v.y * t - 0.5 * G * t * t : p.y - lantai + max(vy2 * b - 0.5 * G * b * b, 0.0);
	vec3 h = fract(vec3(float(INSTANCE_ID)) * vec3(0.61803, 0.75488, 0.56984)) * 2.0 - 1.0;
	vec3 sumbu = normalize(h + vec3(0.01, 0.0, 0.0));
	float diam = clamp((t - t1) / max(t2, 0.02), 0.0, 1.0);
	mat3 r1 = putar(sumbu, putaran * (a + b * 0.5));
	mat3 r2 = putar(vec3(0.0, 1.0, 0.0), h.x * 3.14);
	mat3 r = mat3(normalize(mix(r1[0], r2[0], diam) + 0.0001), vec3(0.0), vec3(0.0));
	vec3 y0 = mix(r1[1], r2[1], diam);
	r[2] = normalize(cross(r[0], y0) + 0.0001);
	r[1] = cross(r[2], r[0]);
	s *= 1.0 - smoothstep(0.92, 1.0, t / umur);
	nw = r * NORMAL;
	pw = q + r * VERTEX * s + vec3(0.0, INSTANCE_CUSTOM.x * s * diam, 0.0);
	warna = COLOR;
	POSITION = hidup ? PROJECTION_MATRIX * (VIEW_MATRIX * vec4(pw, 1.0)) : vec4(3.0, 3.0, 3.0, 1.0);
}

void fragment() {
	vec3 n = normalize(nw);
	vec3 lihat = normalize(CAMERA_POSITION_WORLD - pw);
	vec3 c = cahaya_titik(pw, n, 0.25);
	vec3 sd = normalize(senter_a.xyz - pw);
	float kilap = pow(clamp(dot(n, normalize(lihat + sd)), 0.0, 1.0), 26.0) * (0.25 + 1.1 * warna.a);
	vec3 terang = cahaya_titik(pw, n, 1.0);
	ALBEDO = (warna.rgb * c * 1.15 + mix(vec3(0.5), warna.rgb, warna.a) * terang * kilap) * exp(-kabut * distance(pw, CAMERA_POSITION_WORLD));
}
