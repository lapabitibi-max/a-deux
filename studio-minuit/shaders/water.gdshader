shader_type spatial;
// Eau animée : vaguelettes, reflets et écume légère.
uniform vec4 col : source_color = vec4(0.18, 0.55, 0.82, 1.0);
uniform float day = 1.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float w = sin(wp.x * 2.3 + TIME * 1.3) * sin(wp.z * 1.7 - TIME * 0.9);
	float w2 = sin((wp.x * 0.7 + wp.z) * 1.6 - TIME * 1.4);
	vec3 c = col.rgb * mix(0.45, 1.0, day);
	c += vec3(0.08, 0.1, 0.12) * w + vec3(0.9, 0.95, 1.0) * smoothstep(0.9, 1.0, w2) * 0.18;
	ALBEDO = c;
	ROUGHNESS = 0.35;
	SPECULAR = 0.5;
}
