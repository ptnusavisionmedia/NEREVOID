shader_type spatial;
// Tanda serangan bos di lantai: urat yang merambat keluar, tepi tegas, isi menebal sampai pukulan jatuh.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, ambient_light_disabled;
uniform float maju : hint_range(0.0, 1.0) = 0.0;
uniform float jam = 0.0;
uniform bool lingkar = true;
uniform vec2 ukuran = vec2(4.6, 4.6);
uniform sampler2D derau : filter_linear_mipmap, repeat_enable;

void fragment() {
	vec2 p = (UV - 0.5) * ukuran;                                 // meter
	float dt = lingkar ? ukuran.x * 0.5 - length(p) : min(ukuran.x * 0.5 - abs(p.x), ukuran.y * 0.5 - abs(p.y));
	float mj = lingkar ? 1.0 - dt / (ukuran.x * 0.5) : UV.y;       // 0 pusat atau pangkal, 1 tepi luar
	float n1 = texture(derau, p * 0.16 + 0.3).r, n2 = texture(derau, p * 0.41 + vec2(0.0, jam * 0.02)).r;
	float urat = pow(clamp(1.0 - abs(n1 - 0.5) * 9.0, 0.0, 1.0), 1.5) + 0.6 * pow(clamp(1.0 - abs(n2 - 0.5) * 7.0, 0.0, 1.0), 2.0);
	float dalam = smoothstep(0.0, 0.05, dt);
	float tepi = smoothstep(0.0, 0.03, dt) * (1.0 - smoothstep(0.05, 0.16, dt));
	float muka = smoothstep(maju + 0.02, maju - 0.12, mj);
	float garis = exp(-pow((mj - maju) * 14.0, 2.0));
	float denyut = 0.85 + 0.15 * sin(jam * (6.0 + 10.0 * maju));
	float a = dalam * (0.07 + muka * (0.13 + 0.40 * urat) + garis * 0.35 * (0.4 + n2)) + tepi * 0.70;
	ALBEDO = mix(vec3(0.95, 0.30, 0.05), vec3(1.0, 0.09, 0.03), maju) * denyut;
	ALPHA = clamp(a, 0.0, 0.82) * smoothstep(0.0, 0.06, maju + 0.02);
}
