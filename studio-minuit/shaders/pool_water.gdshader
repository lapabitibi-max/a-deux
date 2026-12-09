shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_disabled;
// Eau de piscine : turquoise clair, caustiques douces basse fréquence, bord plus clair.
// Distincte de l'eau de mer (plus claire, translucide, motif de caustiques).
uniform vec4 shallow : source_color = vec4(0.55, 0.88, 0.95, 1.0);
uniform vec4 deep : source_color = vec4(0.22, 0.68, 0.86, 1.0);
varying vec3 wp;

float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5);
	float b = fract(sin(dot(i + vec2(1, 0), vec2(127.1, 311.7))) * 43758.5);
	float c = fract(sin(dot(i + vec2(0, 1), vec2(127.1, 311.7))) * 43758.5);
	float d = fract(sin(dot(i + vec2(1, 1), vec2(127.1, 311.7))) * 43758.5);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = wp.xz * 2.6;
	float a = n2(p + vec2(TIME * 0.25, TIME * 0.18));
	float b = n2(p * 1.4 - vec2(TIME * 0.2, -TIME * 0.12));
	float ca = 1.0 - abs(a - b) * 2.2;
	float caust = smoothstep(0.72, 0.95, ca) * 0.28;
	vec2 e = min(UV, 1.0 - UV);
	float edge = 1.0 - smoothstep(0.0, 0.12, min(e.x, e.y));
	vec3 c = mix(deep.rgb, shallow.rgb, edge * 0.7);
	ALBEDO = c + vec3(caust);
	ALPHA = 0.86;
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
}
