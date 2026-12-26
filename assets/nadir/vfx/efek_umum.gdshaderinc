// Gerak tanpa keadaan: posisi dihitung dari waktu lahir, jadi CPU hanya menulis sekali saat partikel dibuat.
// Matriks instans bukan transform: [0] laju, [1] lahir umur ukuran_awal, [2] ukuran_akhir gravitasi hambat, [3] asal.
uniform float waktu = 0.0;
uniform vec4 senter_a = vec4(0.0);          // posisi, kuat
uniform vec4 senter_b = vec4(0.0, 0.0, -1.0, 0.8);   // arah, cos sudut
uniform float senter_jauh = 15.0;
uniform vec4 lampu_p[4];                    // posisi, jangkau
uniform vec3 lampu_w[4];
uniform vec3 ambien = vec3(0.045, 0.060, 0.075);
uniform float kabut = 0.012;

vec3 cahaya_titik(vec3 p, vec3 n, float bungkus) {
	vec3 c = ambien;
	for (int i = 0; i < 4; i++) {
		vec3 d = lampu_p[i].xyz - p;
		float j = length(d);
		float a = clamp(1.0 - pow(j / max(lampu_p[i].w, 0.01), 2.0), 0.0, 1.0);
		float l = mix(clamp(dot(n, d / max(j, 0.001)), 0.0, 1.0), 1.0, bungkus);
		c += lampu_w[i] * a * a * l / (1.0 + j);
	}
	vec3 s = p - senter_a.xyz;
	float j = length(s);
	vec3 sd = s / max(j, 0.001);
	float kerucut = smoothstep(senter_b.w, mix(senter_b.w, 1.0, 0.55), dot(sd, senter_b.xyz));
	float jatuh = clamp(1.0 - j / senter_jauh, 0.0, 1.0);
	float ls = mix(clamp(dot(n, -sd), 0.0, 1.0), 1.0, bungkus);
	c += vec3(1.0, 0.97, 0.90) * senter_a.w * kerucut * jatuh * jatuh * ls * smoothstep(0.0, 1.2, j + 0.35);
	return min(c, vec3(1.15));
}

// posisi dan laju pada umur t dengan hambatan udara
void gerak(vec3 v, float g, float k, float t, out vec3 geser, out vec3 laju) {
	if (k > 0.01) {
		float e = (1.0 - exp(-k * t)) / k;
		geser = v * e - vec3(0.0, g * (t - e) / k, 0.0);
		laju = v * exp(-k * t) - vec3(0.0, g * e, 0.0);
	} else {
		geser = v * t - vec3(0.0, 0.5 * g * t * t, 0.0);
		laju = v - vec3(0.0, g * t, 0.0);
	}
}
