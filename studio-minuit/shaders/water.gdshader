shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
// Eau stylisée propre : vagues douces basse fréquence, reflets légers, écume au bord.
// Coordonnées monde (pas d'UV étirées), aucune haute fréquence => pas de lignes ni de scintillement.
uniform vec4 col : source_color = vec4(0.18, 0.55, 0.82, 1.0);
uniform vec4 deep : source_color = vec4(0.08, 0.3, 0.55, 1.0);
uniform float day = 1.0;
uniform float shore_z = 6.0;
uniform float island_r = 15.0;
uniform vec4 sky_col : source_color = vec4(0.75, 0.88, 0.96, 1.0);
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

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += (sin(wp.x * 0.9 + TIME * 0.8) + sin(wp.z * 0.7 - TIME * 0.6)) * 0.004;
}

void fragment() {
	vec2 p = wp.xz * 0.45;
	float a = n2(p + vec2(TIME * 0.08, TIME * 0.05));
	float b = n2(p * 1.7 - vec2(TIME * 0.06, -TIME * 0.04));
	float w = a * 0.6 + b * 0.4;
	float dist = wp.z - shore_z;
	vec3 c = mix(col.rgb, deep.rgb, smoothstep(0.0, 9.0, dist));
	c *= mix(0.5, 1.0, day);
	// reflets doux (taches claires arrondies)
	float glint = smoothstep(0.72, 0.8, w) * 0.22;
	// écume le long du quai
	float foam = (1.0 - smoothstep(0.0, 0.45 + 0.15 * sin(wp.x * 1.3 + TIME), dist)) * 0.55;
	// reflet du ciel (plus fort en rasant) + reflets des lumières de la ville la nuit
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	c = mix(c, sky_col.rgb, clamp(0.1 + fr * 0.5, 0.0, 0.4));
	float st = smoothstep(0.86, 0.97, n2(vec2(wp.x * 3.2, wp.z * 0.5 - TIME * 0.12)));
	float nearq = 1.0 - smoothstep(0.0, 7.0, dist);
	EMISSION = (1.0 - day) * st * nearq * vec3(1.0, 0.7, 0.36) * 0.45;
	ALBEDO = c + vec3(glint) + vec3(foam);
	ROUGHNESS = 0.28;
	SPECULAR = 0.45;
	if (length(wp.xz) > island_r) { discard; }
}
