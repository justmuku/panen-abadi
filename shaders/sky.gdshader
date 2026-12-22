shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled, shadows_disabled;
uniform vec4 top : source_color = vec4(0.25, 0.5, 0.85, 1.0);
uniform vec4 horizon : source_color = vec4(0.7, 0.85, 0.95, 1.0);
uniform vec4 cloud_col : source_color = vec4(1.0);
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform vec4 sun_col : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform float stars = 0.0;
uniform float cover = 0.45;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 dir;

void vertex() { dir = VERTEX; }

void fragment() {
	vec3 d = normalize(dir);
	float h = max(d.y, 0.0);
	vec3 col = mix(horizon.rgb, top.rgb, pow(clamp(h * 1.35, 0.0, 1.0), 0.65));
	float sd = max(dot(d, normalize(sun_dir)), 0.0);
	col += sun_col.rgb * (pow(sd, 12.0) * 0.16 + smoothstep(0.9975, 0.9988, sd));
	if (d.y > 0.02) {
		vec2 uv = d.xz / (d.y + 0.28);
		float n = texture(noise_tex, uv * 0.17 + TIME * 0.0016).r * 0.62 + texture(noise_tex, uv * 0.42 - TIME * 0.0011).r * 0.38;
		float c = smoothstep(1.0 - cover, 1.0 - cover + 0.17, n) * smoothstep(0.02, 0.2, d.y);
		col = mix(col, cloud_col.rgb * mix(0.86, 1.06, n), c * 0.88);
		vec2 cell = floor(uv * 60.0);
		float r = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
		vec2 f = fract(uv * 60.0) - 0.5;
		col += vec3(0.9, 0.95, 1.0) * step(0.982, r) * smoothstep(0.24, 0.0, length(f)) * stars * (1.0 - c) * (0.6 + 0.4 * sin(TIME * 2.0 + r * 90.0));
	}
	ALBEDO = col;
}
