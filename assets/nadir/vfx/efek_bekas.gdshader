shader_type spatial;
// Bekas tembakan, noda, retakan, dan riak air pada permukaan.
// Matriks instans: [0] arah normal * ukuran akhir, [1] lahir umur ukuran_awal/akhir, [2] arah kanan, [3] asal.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, ambient_light_disabled, skip_vertex_transform;
#include "efek_umum.gdshaderinc"

uniform sampler2D lembar : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D arah_muka : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;

varying vec3 pw;
varying vec3 nw;
varying vec3 kw;
varying flat vec3 isi;                      // sel, umur 0..1, jenis (0 bekas, 1 riak)
varying vec4 warna;

void vertex() {
	mat4 m = MODEL_MATRIX;
	float uk = max(length(m[0].xyz), 0.0001);
	vec3 n = m[0].xyz / uk;
	vec3 kn = m[2].xyz;
	vec3 at = cross(kn, n);
	float t = waktu - m[1].x;
	float umur = max(m[1].y, 0.001);
	bool hidup = t >= 0.0;
	if (INSTANCE_CUSTOM.w > 0.0) {
		t = mod(t, INSTANCE_CUSTOM.w);
	}
	hidup = hidup && t < umur;
	float u = clamp(t / umur, 0.0, 1.0);
	float jenis = INSTANCE_CUSTOM.y;
	float muai = jenis > 0.5 ? 1.0 : mix(m[1].z, 1.0, 1.0 - exp(-t * INSTANCE_CUSTOM.z));
	pw = m[3].xyz + (kn * VERTEX.x + at * VERTEX.y) * uk * muai + n * 0.004;
	nw = n;
	kw = kn;
	vec4 c = VIEW_MATRIX * vec4(pw, 1.0);
	// geser kedalaman sedikit agar tidak berkedip dengan permukaannya
	vec4 ck = PROJECTION_MATRIX * c;
	vec4 cd = PROJECTION_MATRIX * vec4(c.xyz * (1.0 - 0.004), 1.0);
	ck.z = cd.z / cd.w * ck.w;
	POSITION = hidup ? ck : vec4(3.0, 3.0, 3.0, 1.0);
	isi = vec3(INSTANCE_CUSTOM.x, u, jenis);
	warna = COLOR;
	warna.rgb *= exp(-kabut * -c.z);
	warna.a *= jenis > 0.5 ? 1.0 : 1.0 - smoothstep(0.80, 1.0, u);
}

void fragment() {
	vec3 lihat = normalize(CAMERA_POSITION_WORLD - pw);
	if (isi.z > 0.5) {                      // riak: gelang tipis yang melebar, hanya memantulkan cahaya
		vec2 d = (UV - 0.5) * 2.0;
		float r = length(d);
		float r0 = 0.10 + 0.82 * (1.0 - pow(1.0 - isi.y, 1.6));
		float lebar = 0.045 + 0.05 * isi.y;
		float x = (r - r0) / lebar, x2 = (r - r0 * 0.68) / lebar;
		float lereng = -x * exp(-x * x) - 0.55 * x2 * exp(-x2 * x2);
		vec3 at = cross(kw, nw);
		vec3 rad = (kw * d.x + at * (-d.y)) / max(r, 0.001);
		vec3 n = normalize(nw + rad * lereng * 1.6);
		float kilap = pow(clamp(dot(n, normalize(lihat + vec3(0.2, 1.0, 0.1))), 0.0, 1.0), 24.0);
		float kuat = abs(lereng) * (1.0 - smoothstep(0.45, 1.0, isi.y)) * smoothstep(1.0, 0.9, r);
		vec3 c = cahaya_titik(pw, n, 0.55);
		ALBEDO = c * warna.rgb * kuat * (0.55 + 1.2 * kilap) * warna.a;
		ALPHA = clamp(kuat * 0.22, 0.0, 1.0) * warna.a;
	} else {
		vec2 uv = (vec2(mod(isi.x, 4.0), floor(isi.x / 4.0 + 0.001)) + clamp(UV, vec2(0.01), vec2(0.99))) / 4.0;
		vec4 w = texture(lembar, uv);
		vec2 q = texture(arah_muka, uv).xy * 2.0 - 1.0;
		vec3 at = cross(kw, nw);
		vec3 n = normalize(nw + (kw * q.x + at * q.y) * 1.25);
		vec3 c = cahaya_titik(pw, n, 0.18);
		vec3 sd = normalize(senter_a.xyz - pw);
		float basah = clamp((isi.x - 5.5) * 0.5, 0.0, 1.0) * clamp((12.5 - isi.x), 0.0, 1.0);
		float kilap = pow(clamp(dot(n, normalize(lihat + sd)), 0.0, 1.0), 48.0) * senter_a.w * 0.16
				* smoothstep(senter_b.w, mix(senter_b.w, 1.0, 0.55), dot(-sd, senter_b.xyz)) * basah;
		ALBEDO = (w.rgb * warna.rgb * c + vec3(kilap)) * w.a * warna.a;
		ALPHA = w.a * warna.a;
	}
}
