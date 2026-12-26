shader_type spatial;
// Kilat laras: dua bidang samping dan satu bidang depan, menempel pada laras selama dua tiga bingkai.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, ambient_light_disabled;
uniform sampler2D lembar : source_color, filter_linear_mipmap, repeat_disable;
uniform float sel = 0.0;
uniform float kuat = 0.0;
varying float tampak;

void vertex() {
	// bidang yang dilihat dari tepi memudar supaya tidak tampak sebagai garis
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 d = normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	tampak = smoothstep(0.08, 0.5, abs(dot(n, d)));
}

void fragment() {
	float i = sel + (UV2.x > 0.5 ? 4.0 : 0.0);
	vec2 uv = (vec2(i, 0.0) + clamp(UV, vec2(0.008), vec2(0.992))) / vec2(8.0, 4.0);
	ALBEDO = texture(lembar, uv).rgb * kuat;
	ALPHA = tampak;
}
