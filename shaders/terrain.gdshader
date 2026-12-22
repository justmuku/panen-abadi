shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
uniform vec4 grass_tint : source_color;
uniform float snow_amount;
uniform sampler2D splat : filter_linear, repeat_disable; // R jalan, G pasir, B tanah
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float world_size = 350.0;
uniform vec2 world_mid = vec2(-30.0, 35.0);
varying vec3 wpos;
varying vec3 wn;

void vertex() {
	wpos = VERTEX;
	wn = NORMAL;
}

void fragment() {
	float n1 = texture(noise_tex, wpos.xz * 0.013).r;
	float n2 = texture(noise_tex, wpos.xz * 0.11 + 0.3).r;
	float n3 = texture(noise_tex, wpos.xz * 0.47).r;
	vec2 wob = vec2(n2 - 0.5, n3 - 0.5) * 2.4;
	vec4 s = texture(splat, (wpos.xz + wob - world_mid) / world_size + 0.5);
	vec3 grass = grass_tint.rgb * mix(0.72, 1.2, n1) * mix(0.86, 1.12, n2);
	grass = mix(grass, grass * vec3(1.25, 1.12, 0.7), smoothstep(0.55, 0.8, n1) * 0.6);
	vec3 road = mix(vec3(0.36, 0.24, 0.13), vec3(0.5, 0.36, 0.2), n2) * mix(0.85, 1.1, n3);
	vec3 sand = mix(vec3(0.68, 0.54, 0.32), vec3(0.78, 0.65, 0.42), n2);
	vec3 dirt = mix(vec3(0.24, 0.15, 0.08), vec3(0.33, 0.21, 0.11), n3);
	vec3 rock = mix(vec3(0.24, 0.23, 0.23), vec3(0.4, 0.37, 0.34), n2) * mix(0.75, 1.1, n3);
	vec3 col = mix(grass, sand, smoothstep(0.3, 0.6, s.g));
	col = mix(col, rock, smoothstep(0.84, 0.68, wn.y));
	col = mix(col, dirt, smoothstep(0.35, 0.65, s.b));
	col = mix(col, road, smoothstep(0.35, 0.62, s.r));
	float snow = snow_amount * smoothstep(0.55, 0.85, wn.y) * (1.0 - smoothstep(0.3, 0.6, s.g) * 0.55) * (1.0 - smoothstep(0.4, 0.7, s.r) * 0.45);
	ALBEDO = mix(col, vec3(0.8, 0.86, 0.94), snow * mix(0.75, 1.0, n2));
	ROUGHNESS = 1.0;
}
