shader_type spatial;
render_mode cull_back, diffuse_lambert_wrap, specular_disabled;
// Dipakai semua model: warna dari vertex, UV.x = jenis permukaan, UV.y = kekuatan angin.
// UV.x: 0 biasa, 1 daun musiman, 2 lampu/jendela (menyala malam), 3 selalu bercahaya
global uniform vec4 leaf_tint : source_color;
global uniform float snow_amount;
global uniform float night_glow;
global uniform float wind_power;
uniform float snow_mul = 1.0;
varying vec3 w_normal;
varying vec2 info;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = UV.y * wind_power;
	float t = TIME * 1.7 + w.x * 0.35 + w.z * 0.28;
	VERTEX.x += (sin(t) + sin(t * 2.3) * 0.35) * 0.11 * s;
	VERTEX.z += cos(t * 0.8) * 0.07 * s;
	w_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	info = UV;
}

void fragment() {
	vec3 col = pow(COLOR.rgb, vec3(2.2));
	float leaf = step(0.5, info.x) * step(info.x, 1.5);
	float lamp = step(1.5, info.x) * step(info.x, 2.5);
	float glow = step(2.5, info.x);
	float lum = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, leaf_tint.rgb * (lum * 3.6) + (col - lum) * 0.35, leaf);
	float cap = smoothstep(0.35, 0.8, w_normal.y) * snow_amount * snow_mul * (1.0 - lamp) * (1.0 - glow);
	ALBEDO = mix(col, vec3(0.86, 0.91, 0.97), cap);
	ROUGHNESS = 0.7;
	EMISSION = col * (lamp * night_glow * 1.5 + glow * 0.7);
}
