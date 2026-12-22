shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
global uniform float snow_amount;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec2 flow = vec2(0.0, 1.0);
uniform float is_sea = 0.0;
varying vec3 wpos;
varying float edge;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	edge = COLOR.r; // 1 = dekat tepi
	VERTEX.y += (sin(TIME * 1.1 + wpos.x * 0.25) + cos(TIME * 0.9 + wpos.z * 0.3)) * 0.05 * (0.6 + is_sea);
}

void fragment() {
	vec2 f = flow * TIME * 0.035;
	float a = texture(noise_tex, wpos.xz * 0.05 - f).r;
	float b = texture(noise_tex, wpos.xz * 0.085 - f * 1.7 + 0.4).r;
	float w = a * 0.6 + b * 0.4;
	vec3 deep = mix(vec3(0.02, 0.2, 0.3), vec3(0.01, 0.16, 0.3), is_sea);
	vec3 shallow = vec3(0.09, 0.45, 0.5);
	vec3 col = mix(deep, shallow, clamp(w * 0.8 + edge * 0.75 - 0.1, 0.0, 1.0));
	float spark = smoothstep(0.62, 0.68, w);
	float foam = smoothstep(0.55, 0.95, edge + (w - 0.5) * 0.9 + sin(TIME * 0.9 + wpos.x * 0.2) * 0.1 * is_sea);
	col = mix(col, vec3(0.75, 0.9, 0.95), clamp(spark * 0.35 + foam * 0.8, 0.0, 1.0));
	ALBEDO = mix(col, vec3(0.6, 0.75, 0.85), snow_amount * 0.35);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3((a - 0.5) * 0.7, 1.0, (b - 0.5) * 0.7)), 0.0)).xyz);
	ROUGHNESS = 0.18;
	SPECULAR = 0.6;
	ALPHA = mix(0.9, 0.78, edge);
}
