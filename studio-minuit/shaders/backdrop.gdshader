shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Fond du studio : dégradé nocturne, halo derrière le diorama et bokeh flou.
uniform vec3 top_col : source_color = vec3(0.07, 0.04, 0.16);
uniform vec3 bot_col : source_color = vec3(0.24, 0.12, 0.40);
uniform vec3 halo_col : source_color = vec3(0.62, 0.32, 0.86);
uniform float bokeh = 1.0;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = mix(top_col, bot_col, smoothstep(0.0, 1.0, uv.y));
	float d = length((uv - vec2(0.5, 0.47)) * vec2(1.0, 1.25));
	c += halo_col * 0.45 * smoothstep(0.75, 0.0, d);
	for (int l = 0; l < 2; l++) {
		vec2 g = uv * vec2(6.0, 11.0) * (1.0 + float(l) * 0.7) + float(l) * 3.7;
		vec2 id = floor(g);
		vec2 f = fract(g) - 0.5;
		float r = h(id + float(l) * 9.1);
		if (r > 0.8) {
			vec2 o = vec2(h(id + 3.1), h(id + 7.7)) - 0.5;
			float rad = 0.07 + 0.09 * h(id + 5.3);
			float b = smoothstep(rad, rad * 0.75, length(f - o * 0.5));
			vec3 bc = mix(vec3(1.0, 0.55, 0.85), vec3(0.55, 0.7, 1.0), h(id + 1.3));
			bc = mix(bc, vec3(1.0, 0.8, 0.5), step(0.8, h(id + 2.2)));
			c += bc * b * (0.09 - float(l) * 0.035) * bokeh;
		}
	}
	ALBEDO = c;
}
