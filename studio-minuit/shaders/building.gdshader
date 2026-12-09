shader_type spatial;
render_mode diffuse_burley;
// Façades V5 : rez-de-chaussée commerçant (vitrine, porte, store rayé, enseigne),
// étages selon une famille architecturale par immeuble (INSTANCE_CUSTOM.z) :
//   0 fenêtres percées · 1 mur-rideau vitré · 2 haussmannien (balcons filants) · 3 bandeaux modernes.
// Vue « maquette » : les bâtiments entre la caméra et le studio s'abaissent (cutaway)
// et ne gardent que leur rez-de-chaussée ; le décor reste ancré dans le monde.
uniform float lit = 0.5;
uniform float day = 0.0;
uniform float boost = 0.0;
uniform float wet = 0.0;                         // pluie : façades plus sombres et brillantes
uniform vec2 cam_dir = vec2(0.7071, 0.7071);   // du centre vers la caméra (plan XZ)
uniform float h0 = 4.0;
uniform float roof_mode = 0.0;                   // 1 = toits / équipements (suivent l'abaissement)
varying vec3 wp;
varying vec3 wn;
varying vec3 bcol;
varying float seed;
varying float sty;
varying float topy;

float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

float cut(vec3 c) {
	float front = dot(c.xz, cam_dir);
	float lat = abs(c.x * cam_dir.y - c.z * cam_dir.x);
	return smoothstep(-h0 * 0.9, -h0 * 0.35, front) * (1.0 - smoothstep(h0 * 1.15, h0 * 1.15 + 2.5, lat));
}

float bx(vec2 f, vec4 r) { return step(r.x, f.x) * step(f.x, r.z) * step(r.y, f.y) * step(f.y, r.w); }

void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	float sy = length(MODEL_MATRIX[1].xyz);
	float f = cut(c);
	topy = 0.0;
	if (roof_mode < 0.5) {
		float k = min(1.0, 0.45 / max(sy, 0.01));
		VERTEX.y = mix(VERTEX.y, (VERTEX.y + 0.5) * k - 0.5, f);
		topy = c.y + sy * mix(0.5, k - 0.5, f);
	} else {
		float bh = INSTANCE_CUSTOM.y;          // hauteur du bâtiment porteur
		float drop = max(0.0, bh - 0.45) * f;
		VERTEX.y -= drop / max(sy, 0.01);
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	bcol = COLOR.rgb;
	seed = INSTANCE_CUSTOM.x * 97.0;
	sty = INSTANCE_CUSTOM.z * 4.0;
}

void fragment() {
	vec3 c = bcol;
	if (roof_mode > 0.5) {
		ALBEDO = c * (1.0 - wet * 0.15);
		ROUGHNESS = mix(0.8, 0.35, wet);
	} else {
		float roof = step(0.9, abs(wn.y));
		float side = 1.0 - roof;
		float u = abs(wn.x) > 0.5 ? wp.z : wp.x;
		float s = floor(sty + 0.5);
		float gy = wp.y + 0.5;                      // hauteur depuis le sol
		float night = 1.0 - day;
		vec3 glass = mix(vec3(0.24, 0.3, 0.46), vec3(0.42, 0.56, 0.74), day);
		vec3 warm = vec3(1.0, 0.84, 0.55);
		vec3 alb = c;
		vec3 emi = vec3(0.0);
		float rough = 0.85;
		float spec = 0.3;
		if (gy < 0.46) {
			// ---- rez-de-chaussée : boutiques
			float cell = floor(u * 0.8);
			float fx = fract(u * 0.8);
			float hs = h(vec2(cell, seed));
			vec3 awc = 0.55 + 0.42 * cos(6.2831 * (hs + vec3(0.0, 0.33, 0.67)));
			awc = mix(awc, vec3(dot(awc, vec3(0.33))), 0.35) * 0.9;   // stores moins criards
			float shop = bx(vec2(fx, gy), vec4(0.07, 0.05, 0.93, 0.33));
			float door = bx(vec2(fx, gy), vec4(0.44, 0.0, 0.58, 0.31));
			float mull = step(0.48, fract(fx * 3.0)) * step(fract(fx * 3.0), 0.52);
			float awning = step(0.335, gy) * step(gy, 0.415);
			float stripe = step(0.5, fract(u * 4.0)) * step(0.5, hs);
			float signb = bx(vec2(fx, gy), vec4(0.2, 0.415, 0.8, 0.455));
			alb = c * 0.78;
			// vitrine : reflet du ciel le jour, intérieur chaud et étagères colorées la nuit
			float shelf = step(0.6, fract(gy * 18.0)) * step(0.1, gy) * h(vec2(floor(u * 9.0), floor(gy * 18.0)));
			vec3 disp = mix(glass * 0.95, warm * 0.9, night * 0.9) + shelf * awc * 0.25;
			alb = mix(alb, disp, shop * (1.0 - mull));
			alb = mix(alb, vec3(0.16, 0.14, 0.17), shop * mull);
			alb = mix(alb, mix(vec3(0.22, 0.2, 0.24), glass * 0.7, 0.5), door);
			alb = mix(alb, mix(awc, vec3(0.97, 0.95, 0.9), stripe * 0.85), awning * side);
			alb = mix(alb, awc * 0.35 + vec3(0.05), signb * side);
			emi = (shop * (1.0 - mull) * (1.0 - door * 0.6) * warm * 1.25 + signb * (awc + 0.3) * 1.1) * night * side;
			rough = mix(0.85, 0.12, shop * side);
			spec = mix(0.3, 0.75, shop * side);
		} else {
			// ---- étages
			vec2 g = vec2(u * 2.4, (gy - 0.46) * 2.1);
			vec2 id = floor(g);
			vec2 f = fract(g);
			float r = h(id + seed);
			float on = step(r, clamp(lit + boost + 0.06 * sin(TIME * 0.25 + r * 50.0), 0.0, 1.0));
			vec3 light = warm;
			float win = 0.0;
			vec3 frame = c;
			if (s < 0.5) {
				// fenêtres percées + appuis
				win = bx(f, vec4(0.27, 0.28, 0.73, 0.74));
				float sill = bx(f, vec4(0.24, 0.22, 0.76, 0.28));
				frame = mix(c, c * 1.15 + 0.05, sill);
			} else if (s < 1.5) {
				// mur-rideau : verre presque continu, allèges sombres, éclairage de bureau
				win = bx(f, vec4(0.05, 0.12, 0.95, 0.97));
				frame = mix(c * 0.55, vec3(0.2, 0.22, 0.26), 0.5);
				glass = mix(vec3(0.2, 0.28, 0.4), vec3(0.48, 0.64, 0.82), day) + vec3(0.0, 0.03, 0.06) * f.y;
				light = vec3(0.86, 0.92, 1.0);
			} else if (s < 2.5) {
				// haussmannien : hautes fenêtres, balcon filant en fer forgé, refends
				win = bx(f, vec4(0.32, 0.18, 0.68, 0.9));
				float rail = bx(f, vec4(0.2, 0.06, 0.8, 0.2)) * step(0.5, fract(f.x * 14.0));
				float slab = bx(f, vec4(0.2, 0.03, 0.8, 0.07));
				float joint = step(f.y, 0.03);
				frame = c;
				frame = mix(frame, c * 0.82, joint);
				frame = mix(frame, c * 0.7, slab);
				frame = mix(frame, vec3(0.14, 0.14, 0.17), rail);
			} else {
				// bandeaux : fenêtres en ruban, dalles de balcon claires et ombre portée
				win = bx(f, vec4(0.0, 0.34, 1.0, 0.82)) * (1.0 - step(0.95, f.x));
				float slab = step(f.y, 0.2);
				float shade = step(0.2, f.y) * step(f.y, 0.3);
				frame = mix(c, c * 1.12 + 0.06, slab);
				frame = mix(frame, c * 0.62, shade);
			}
			vec3 wc = mix(glass, light, on * night * 0.9);
			alb = mix(frame, wc, win * side);
			emi = win * side * on * light * vec3(1.0, 0.9, 0.8) * night * (s > 0.5 && s < 1.5 ? 1.2 : 1.8);
			rough = mix(0.85, 0.15, win * side);
			spec = mix(0.3, 0.7, win * side);
			// corniche au sommet des immeubles non abaissés
			float corn = step(topy - 0.07, wp.y) * step(0.45, topy) * side;
			alb = mix(alb, c * 0.66, corn);
			emi *= 1.0 - corn;
		}
		// toit : plus sombre
		alb = mix(alb, c * 0.74, roof);
		// léger dégradé vertical (occlusion au pied des façades)
		float ao = mix(0.78, 1.0, clamp(gy * 0.8, 0.0, 1.0));
		ALBEDO = alb * ao * (1.0 - wet * 0.18);
		EMISSION = emi;
		ROUGHNESS = mix(rough, rough * 0.45, wet);
		SPECULAR = spec;
	}
}
