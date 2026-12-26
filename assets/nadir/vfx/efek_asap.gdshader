shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, ambient_light_disabled, skip_vertex_transform;
#include "efek_umum.gdshaderinc"

uniform sampler2D lembar : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 petak = vec2(8.0, 8.0);
uniform vec3 ruang_a = vec3(0.0);           // kotak ruang untuk debu udara
uniform vec3 ruang_b = vec3(0.0);
uniform float redam = 1.0;
// sel 0..43 asap, uap, debu: isinya hanya mengisi sebagian petak dan tipis, jadi dibesarkan dan dipertebal
uniform float asap_besar = 1.45;
uniform float asap_tebal = 2.1;
uniform float asap_terang = 1.45;
varying flat float tebal;

varying flat vec3 bingkai;                  // sel a, sel b, campur
varying vec4 warna;

void vertex() {
	mat4 m = MODEL_MATRIX;
	vec3 v = m[0].xyz;
	float umur = max(m[1].y, 0.001), s0 = m[1].z, s1 = m[2].x, g = m[2].y, k = m[2].z;
	vec3 p = m[3].xyz;
	float t = waktu - m[1].x;
	float putaran = INSTANCE_CUSTOM.w;
	float acak = fract(float(INSTANCE_ID) * 0.61803);
	bool hidup = true;
	if (putaran > 0.0) {
		hidup = t >= 0.0;
		t = mod(t, putaran);
	}
	hidup = hidup && t >= 0.0 && t < umur;
	float u = clamp(t / umur, 0.0, 1.0);
	vec3 geser, laju;
	gerak(v, g, k, t, geser, laju);
	if (putaran < 0.0) {                    // debu udara: melayang di kotak sekitar kamera, dibatasi dinding ruang
		vec3 kotak = vec3(9.0, 4.0, 9.0);
		vec3 q = p + v * waktu + 0.10 * sin(waktu * vec3(0.31, 0.23, 0.27) + acak * 40.0);
		p = CAMERA_POSITION_WORLD + mod(q - CAMERA_POSITION_WORLD, kotak) - kotak * 0.5;
		vec3 batas = smoothstep(ruang_a, ruang_a + 0.3, p) * (1.0 - smoothstep(ruang_b - 0.3, ruang_b, p));
		vec3 tepi = 1.0 - smoothstep(kotak * 0.36, kotak * 0.5, abs(p - CAMERA_POSITION_WORLD));
		u = 0.5;
		COLOR.a *= batas.x * batas.y * batas.z * tepi.x * tepi.y * tepi.z * (0.55 + 0.45 * sin(waktu * 0.9 + acak * 60.0));
		hidup = COLOR.a > 0.004;
		geser = vec3(0.0);
		laju = vec3(0.0, -0.01, 0.0);
	}
	p += geser;
	float s = mix(s0, s1, 1.0 - (1.0 - u) * (1.0 - u));
	float sudut = mod(INSTANCE_CUSTOM.y, 8.0);
	float redup = floor(INSTANCE_CUSTOM.y / 8.0 + 0.001);
	float tarik = INSTANCE_CUSTOM.z;
	vec3 c = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	vec2 kn = vec2(1.0, 0.0), at = vec2(0.0, 1.0);
	float panjang = 1.0;
	if (tarik != 0.0) {                     // memanjang searah laju; tanda minus = atas gambar searah laju
		vec2 lv = (mat3(VIEW_MATRIX) * laju).xy;
		float pj = length(lv);
		at = -(lv + vec2(0.0001, 0.0)) / (pj + 0.0001);
		panjang = 1.0 + abs(tarik) * pj;
		if (tarik < 0.0) {
			at = -at;
			panjang = 1.0;
		}
		kn = vec2(at.y, -at.x);
	} else {
		float a = sudut + (acak - 0.5) * 0.9 * u * step(0.01, sudut);
		kn = vec2(cos(a), sin(a));
		at = vec2(-kn.y, kn.x);
	}
	float gumpal = 1.0 - step(44.0, mod(INSTANCE_CUSTOM.x, 64.0));
	tebal = mix(1.0, asap_tebal, gumpal);
	s *= mix(1.0, asap_besar, gumpal);
	vec3 vp = c + vec3((kn * VERTEX.x + at * VERTEX.y * panjang) * s, 0.0);
	vec4 ck = PROJECTION_MATRIX * vec4(vp, 1.0);
	// kedalaman ditarik ke arah kamera supaya tepi kotak tidak memotong dinding
	float maju = min(s * 0.45, max(-c.z - 0.08, 0.0) * 0.6) / max(-c.z, 0.01);
	vec4 cd = PROJECTION_MATRIX * vec4(vp * (1.0 - maju), 1.0);
	ck.z = cd.z / cd.w * ck.w;
	POSITION = hidup ? ck : vec4(3.0, 3.0, 3.0, 1.0);
	float a = 1.0;
	if (redup < 0.5) {
		a = smoothstep(0.0, 0.05, u) * pow(1.0 - u, 1.15);
	} else if (redup < 1.5) {
		a = pow(1.0 - u, 0.8);
	} else if (redup < 2.5) {
		a = 1.0 - smoothstep(0.82, 1.0, u);
	} else {
		a = sin(u * PI);
	}
	warna = COLOR;
	warna.a *= a * mix(1.0, smoothstep(0.12, 0.65, -c.z), step(0.05, s));
	warna.rgb *= exp(-kabut * -c.z * 2.0);
	warna.rgb *= cahaya_titik(p + (INV_VIEW_MATRIX * vec4(vp - c, 0.0)).xyz * 0.5, vec3(0.0, 1.0, 0.0), 1.0) * mix(1.0, asap_terang, gumpal);
	float kode = INSTANCE_CUSTOM.x;
	float n = max(floor(kode / 64.0 + 0.001), 1.0);
	float f = u * (n - 1.0);
	float awal = mod(kode, 64.0);
	bingkai = vec3(awal + floor(f), awal + min(floor(f) + 1.0, n - 1.0), fract(f));
	UV = clamp(UV, vec2(0.008), vec2(0.992));
}

vec2 sel(float i, vec2 uv) {
	return (vec2(mod(i, petak.x), floor(i / petak.x + 0.001)) + uv) / petak;
}

void fragment() {
	vec4 a = texture(lembar, sel(bingkai.x, UV));
	vec4 b = texture(lembar, sel(bingkai.y, UV));
	a.rgb *= a.a;
	b.rgb *= b.a;
	vec4 c = mix(a, b, bingkai.z);
	c *= min(tebal, 1.0 / max(c.a, 0.004)) * warna.a;      // dipertebal tanpa melewati alfa 1
	ALBEDO = c.rgb * warna.rgb;
	ALPHA = c.a;
}
