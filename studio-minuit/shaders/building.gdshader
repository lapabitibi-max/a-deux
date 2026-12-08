shader_type spatial;
render_mode diffuse_lambert_wrap;
// Façades : grille de fenêtres qui s'allument progressivement la nuit.
// Vue « maquette » : les bâtiments entre la caméra et le studio s'abaissent (cutaway),
// le décor reste ancré dans le monde quelle que soit l'orientation.
uniform float lit = 0.5;
uniform float day = 0.0;
uniform float boost = 0.0;
uniform vec2 cam_dir = vec2(0.7071, 0.7071);   // du centre vers la caméra (plan XZ)
uniform float h0 = 4.0;
uniform float roof_mode = 0.0;                   // 1 = toits (suivent l'abaissement)
varying vec3 wp;
varying vec3 wn;
varying vec3 bcol;
varying float seed;

float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

float cut(vec3 c) {
	float front = dot(c.xz, cam_dir);
	float lat = abs(c.x * cam_dir.y - c.z * cam_dir.x);
	return smoothstep(-h0 * 0.9, -h0 * 0.35, front) * (1.0 - smoothstep(h0 * 1.15, h0 * 1.15 + 2.5, lat));
}

void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	float sy = length(MODEL_MATRIX[1].xyz);
	float f = cut(c);
	if (roof_mode < 0.5) {
		float k = min(1.0, 0.45 / max(sy, 0.01));
		VERTEX.y = mix(VERTEX.y, (VERTEX.y + 0.5) * k - 0.5, f);
	} else {
		float bh = INSTANCE_CUSTOM.y;          // hauteur du bâtiment porteur
		float drop = max(0.0, bh - 0.45) * f;
		VERTEX.y -= drop / max(sy, 0.01);
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	bcol = COLOR.rgb;
	seed = INSTANCE_CUSTOM.x * 97.0;
}

void fragment() {
	vec3 c = bcol;
	if (roof_mode > 0.5) {
		ALBEDO = c;
		ROUGHNESS = 0.8;
	} else {
		float roof = step(0.9, abs(wn.y));
		vec2 g = vec2((abs(wn.x) > 0.5 ? wp.z : wp.x) * 2.4, (wp.y + 0.46) * 2.1);
		vec2 id = floor(g);
		vec2 f = fract(g);
		float win = step(0.2, f.x) * step(f.x, 0.8) * step(0.22, f.y) * step(f.y, 0.78) * (1.0 - roof) * step(1.0, g.y);
		float r = h(id + seed);
		float on = step(r, clamp(lit + boost + 0.06 * sin(TIME * 0.25 + r * 50.0), 0.0, 1.0));
		vec3 glass = mix(vec3(0.3, 0.38, 0.55), vec3(0.62, 0.78, 0.95), day);
		vec3 wc = mix(glass, vec3(1.0, 0.84, 0.55), on * (1.0 - day * 0.7));
		// léger dégradé vertical (occlusion au pied des façades)
		float ao = mix(0.78, 1.0, clamp((wp.y + 0.5) * 0.8, 0.0, 1.0));
		ALBEDO = mix(c * (1.0 - roof * 0.2) * ao, wc, win);
		EMISSION = win * on * vec3(1.0, 0.76, 0.42) * (1.0 - day) * 1.8;
		ROUGHNESS = mix(0.85, 0.2, win);
		SPECULAR = mix(0.3, 0.7, win);
	}
}
