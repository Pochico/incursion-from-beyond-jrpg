// Efectos de los estados alterados sobre el retrato de una criatura en combate
// (lo incluye character_glow.gdshader; lo controla CharacterSprite.set_statuses).
// Cada estado negativo de SkillDB.STATUSES tiene su intensidad 0..1 (`fx_*`):
//   veneno        burbujas moradas y verdes que suben y revientan dentro del cuerpo
//   corrosion     moco verde que cubre el cuerpo y gotea por debajo
//   acido         manchas amarillas que se comen la superficie
//   sangrado      regueros rojos que bajan
//   aturdido      destellos blancos y estrellas que giran sobre la cabeza
//   interrumpido  cortes horizontales y colores separados (fallo de señal)
//   desactivado   apagado: gris, oscuro, líneas y algún chispazo
//   inmovilizado  anillos cian que lo sujetan
//   deslumbrado   blanco quemado y un destello a la altura de los ojos
//   desorientado  todo se ondula y se ve doble
//   expuesto      rejilla de datos y una barra de escaneo
//   disonancia    ondas violetas que deforman la imagen
//   maldicion     humo oscuro y el contorno se vuelve morado (curse y maldito)
// Las UV de fuera de [0,1] son el margen del halo (ver CharacterSprite._draw_image).

uniform float fx_veneno = 0.0;
uniform float fx_corrosion = 0.0;
uniform float fx_acido = 0.0;
uniform float fx_sangrado = 0.0;
uniform float fx_aturdido = 0.0;
uniform float fx_interrumpido = 0.0;
uniform float fx_desactivado = 0.0;
uniform float fx_inmovilizado = 0.0;
uniform float fx_deslumbrado = 0.0;
uniform float fx_desorientado = 0.0;
uniform float fx_expuesto = 0.0;
uniform float fx_disonancia = 0.0;
uniform float fx_maldicion = 0.0;
uniform vec2 head_uv = vec2(0.5, 0.15);   // coronilla, en UV de la textura

float fx_hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float fx_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = fx_hash(i);
	float b = fx_hash(i + vec2(1.0, 0.0));
	float c = fx_hash(i + vec2(0.0, 1.0));
	float d = fx_hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fx_fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		v += amp * fx_noise(p);
		p *= 2.03;
		amp *= 0.5;
	}
	return v;
}

float fx_total() {
	return fx_veneno + fx_corrosion + fx_acido + fx_sangrado + fx_aturdido + fx_interrumpido
		+ fx_desactivado + fx_inmovilizado + fx_deslumbrado + fx_desorientado + fx_expuesto
		+ fx_disonancia + fx_maldicion;
}

// Deformación de las UV antes de leer la textura.
vec2 fx_warp(vec2 uv, float t) {
	// Desorientado: ondula de lado a lado.
	uv.x += sin(uv.y * 11.0 + t * 3.0) * 0.012 * fx_desorientado;
	// Disonancia: ondas que salen del centro.
	vec2 c = uv - vec2(0.5, 0.55);
	float d = length(c);
	uv += (d > 0.0001 ? c / d : vec2(0.0)) * sin(d * 38.0 - t * 7.0) * 0.007 * fx_disonancia;
	// Interrumpido: franjas que saltan de sitio a ratos.
	if (fx_interrumpido > 0.001) {
		float band = floor(uv.y * 26.0);
		float tick = floor(t * 9.0);
		float h = fx_hash(vec2(band, tick));
		float on = step(0.72, h) * step(0.35, fx_hash(vec2(tick, 3.1)));
		uv.x += (h - 0.86) * 0.25 * on * fx_interrumpido;
	}
	return uv;
}

// Lee la textura con la separación de colores del fallo y la imagen doble.
vec4 fx_sample(sampler2D tex, vec2 uv, float t) {
	vec4 c = texture(tex, uv) * fx_inside(uv);
	if (fx_interrumpido > 0.001) {
		float s = 0.007 * fx_interrumpido * (0.6 + 0.4 * sin(t * 23.0));
		vec2 ur = uv + vec2(s, 0.0);
		vec2 ub = uv - vec2(s, 0.0);
		c.r = texture(tex, ur).r * fx_inside(ur);
		c.b = texture(tex, ub).b * fx_inside(ub);
	}
	if (fx_desorientado > 0.001) {
		vec2 u2 = uv + vec2(sin(t * 1.7) * 0.035, cos(t * 1.3) * 0.01) * fx_desorientado;
		vec4 g = texture(tex, u2) * fx_inside(u2);
		c.rgb = mix(c.rgb, g.rgb, 0.35 * fx_desorientado * g.a);
		c.a = max(c.a, g.a * 0.45 * fx_desorientado);
	}
	return c;
}

// Cambia el color del cuerpo (`a` = opacidad de la textura en ese punto).
vec3 fx_body(vec3 col, float a, vec2 uv, vec2 p, float t) {
	float lum = dot(col, vec3(0.299, 0.587, 0.114));

	// Desactivado: apagado.
	if (fx_desactivado > 0.001) {
		float k = fx_desactivado;
		col = mix(col, vec3(lum * 0.42), 0.85 * k);
		col *= 1.0 - 0.18 * k * step(0.5, fract(uv.y * 140.0));
		float spark = step(0.93, fx_hash(vec2(floor(t * 7.0), 1.7)));
		col += vec3(0.25, 0.32, 0.4) * spark * k * step(0.6, fx_noise(p * 30.0 + t));
	}

	// Maldición: oscuro con humo morado que sube.
	if (fx_maldicion > 0.001) {
		float smoke = fx_fbm(p * 5.0 + vec2(0.0, t * 0.5));
		float low = smoothstep(0.2, 1.0, uv.y);
		col = mix(col, col * 0.45, 0.6 * fx_maldicion);
		col = mix(col, vec3(0.32, 0.05, 0.42), smoothstep(0.45, 0.8, smoke) * (0.4 + 0.6 * low) * 0.8 * fx_maldicion);
	}

	// Veneno: tinte morado y burbujas verdes que suben y revientan.
	if (fx_veneno > 0.001) {
		col = mix(col, vec3(0.5, 0.22, 0.65) * (0.5 + lum), 0.28 * fx_veneno);
		vec2 g = p * 9.0 + vec2(0.0, t * 0.9);
		vec2 cell = floor(g);
		vec2 f = fract(g) - 0.5;
		float h = fx_hash(cell);
		vec2 o = (vec2(fx_hash(cell + 7.1), fx_hash(cell + 3.3)) - 0.5) * 0.5;
		float life = fract(t * 0.55 + h * 4.0);
		float r = (0.14 + 0.2 * h) * smoothstep(0.0, 0.8, life);
		float d = length(f - o);
		float pop = 1.0 - smoothstep(0.85, 1.0, life);
		float ring = smoothstep(0.05, 0.0, abs(d - r)) * pop;
		float fill = smoothstep(r, r * 0.4, d) * 0.25 * pop;
		float shine = smoothstep(r * 0.35, 0.0, length(f - o + vec2(r * 0.35, r * 0.35))) * pop;
		float bub = (ring + fill + shine) * step(0.35, h);
		col = mix(col, vec3(0.62, 1.0, 0.35), clamp(bub, 0.0, 1.0) * fx_veneno);
	}

	// Corrosión: moco verde a manchas que resbala hacia abajo.
	if (fx_corrosion > 0.001) {
		float n = fx_fbm(vec2(p.x * 7.0, p.y * 4.0 - t * 0.25) + fx_noise(p * 3.0) * 2.0);
		float slime = smoothstep(0.46, 0.56, n);
		float gloss = smoothstep(0.66, 0.72, n) * 0.55;
		vec3 goo = vec3(0.4, 0.85, 0.12) * (0.65 + 0.5 * n) + gloss;
		col = mix(col, goo, slime * 0.85 * fx_corrosion);
	}

	// Ácido: manchas amarillas con el borde quemado.
	if (fx_acido > 0.001) {
		float n = fx_noise(p * 14.0 + vec2(t * 0.35, -t * 0.2));
		float spot = smoothstep(0.66, 0.72, n);
		float rim = smoothstep(0.58, 0.66, n) - spot;
		float fizz = 0.8 + 0.2 * sin(t * 18.0 + n * 30.0);
		col = mix(col, col * 0.35, rim * fx_acido);
		col = mix(col, vec3(0.9, 0.95, 0.25) * fizz, spot * 0.9 * fx_acido);
	}

	// Sangrado: regueros rojos que bajan desde puntos al azar.
	if (fx_sangrado > 0.001) {
		float colw = 18.0;
		float id = floor(p.x * colw);
		float h = fx_hash(vec2(id, 9.0));
		float x = fract(p.x * colw) - 0.5;
		float y0 = 0.15 + 0.5 * fx_hash(vec2(id, 2.0));
		float len = 0.35 * fract(t * 0.18 + h);
		float w = 0.16 + 0.12 * fx_hash(vec2(id, 5.0));
		float run = step(y0, uv.y) * step(uv.y, y0 + len) * smoothstep(w, w * 0.4, abs(x));
		float drop = smoothstep(w * 1.7, w * 0.9, length(vec2(x, (uv.y - y0 - len) * 18.0)));
		float blood = max(run, drop) * step(0.55, h);
		col = mix(col, vec3(0.72, 0.02, 0.05) * (0.8 + 0.4 * smoothstep(w, 0.0, abs(x + w * 0.4))), blood * a * fx_sangrado);
		col = mix(col, vec3(0.6, 0.05, 0.05), 0.12 * fx_sangrado);
	}

	// Inmovilizado: tres anillos cian que lo sujetan.
	if (fx_inmovilizado > 0.001) {
		float band = 0.0;
		for (int i = 0; i < 3; i++) {
			float y = 0.32 + 0.2 * float(i) + sin(t * 1.3 + float(i)) * 0.01;
			band = max(band, smoothstep(0.014, 0.004, abs(uv.y - y)));
		}
		float zap = 0.7 + 0.3 * fx_noise(vec2(p.x * 60.0, t * 12.0));
		col = mix(col, vec3(0.4, 0.95, 1.0) * zap * 1.3, band * fx_inmovilizado);
		col += vec3(0.05, 0.2, 0.25) * fx_inmovilizado;
	}

	// Expuesto: rejilla de datos y una barra que lo recorre.
	if (fx_expuesto > 0.001) {
		vec2 gp = fract(p / 0.035);
		float grid = max(step(gp.x, 0.07), step(gp.y, 0.07));
		float scan = smoothstep(0.035, 0.0, abs(uv.y - fract(t * 0.45)));
		float bits = step(0.8, fx_hash(floor(p / 0.035) + floor(t * 4.0)));
		col = mix(col, vec3(0.3, 1.0, 0.75), (grid * 0.35 + bits * 0.25 + scan * 0.7) * fx_expuesto);
	}

	// Disonancia: tinte violeta que late.
	if (fx_disonancia > 0.001) {
		float pulse = 0.5 + 0.5 * sin(t * 5.0 - length(uv - vec2(0.5, 0.55)) * 30.0);
		col = mix(col, vec3(0.62, 0.36, 0.94) * (0.6 + lum), 0.35 * pulse * fx_disonancia);
	}

	// Aturdido: destellos blancos.
	if (fx_aturdido > 0.001) {
		float w = pow(0.5 + 0.5 * sin(t * 6.0), 3.0);
		col = mix(col, vec3(1.0), 0.45 * w * fx_aturdido);
	}

	// Deslumbrado: blanco quemado.
	if (fx_deslumbrado > 0.001) {
		float f = 0.75 + 0.25 * sin(t * 9.0);
		col = mix(col, vec3(1.0, 0.98, 0.9), 0.6 * f * fx_deslumbrado);
	}
	return col;
}

// Lo que se pinta por encima (también fuera del cuerpo): goteo de la corrosión,
// estrellas del aturdido y destello del deslumbrado. rgb + alfa (no premultiplicado).
vec4 fx_over(sampler2D tex, vec2 uv, vec2 p, float aspect, float t, float body_a) {
	vec3 rgb = vec3(0.0);
	float a = 0.0;

	// Corrosión: gotas que cuelgan por debajo del cuerpo.
	if (fx_corrosion > 0.001 && body_a < 0.5) {
		float colw = 34.0;
		float id = floor(p.x * colw);
		float h = fx_hash(vec2(id, 4.0));
		float x = fract(p.x * colw) - 0.5;
		float len = (0.02 + 0.07 * h) * (0.6 + 0.4 * sin(t * 0.9 + h * 6.0));
		float w = 0.18 + 0.12 * fx_hash(vec2(id, 8.0));
		float drip = 0.0;
		// ¿Hay cuerpo justo encima, a menos de `len`?
		for (int i = 1; i <= 4; i++) {
			vec2 q = uv - vec2(0.0, len * float(i) / 4.0);
			float above = texture(tex, q).a * fx_inside(q);
			float taper = 1.0 - float(i - 1) / 4.0;
			drip = max(drip, above * smoothstep(w * taper, w * taper * 0.5, abs(x)));
		}
		drip *= step(0.45, h);
		rgb = mix(rgb, vec3(0.42, 0.88, 0.15), drip);
		a = max(a, drip * fx_corrosion);
	}

	// Aturdido: tres estrellas blancas girando sobre la cabeza.
	if (fx_aturdido > 0.001) {
		vec2 hp = vec2(head_uv.x * aspect, head_uv.y - 0.02);
		for (int i = 0; i < 3; i++) {
			float ang = t * 2.6 + float(i) * 2.0944;
			vec2 sp = hp + vec2(cos(ang) * 0.17, sin(ang) * 0.045);
			vec2 d = p - sp;
			float size = 0.8 + 0.25 * sin(ang);
			float core = smoothstep(0.022 * size, 0.008 * size, length(d));
			float rays = smoothstep(0.007, 0.002, abs(d.x)) * smoothstep(0.055 * size, 0.0, abs(d.y))
				+ smoothstep(0.007, 0.002, abs(d.y)) * smoothstep(0.055 * size, 0.0, abs(d.x));
			float s = clamp(core + rays, 0.0, 1.0) * (0.55 + 0.45 * sin(ang));
			rgb = mix(rgb, vec3(1.0, 1.0, 0.92), s);
			a = max(a, s * fx_aturdido);
		}
	}

	// Deslumbrado: destello horizontal a la altura de los ojos.
	if (fx_deslumbrado > 0.001) {
		vec2 hp = vec2(head_uv.x * aspect, head_uv.y + 0.07);
		vec2 d = p - hp;
		float streak = smoothstep(0.012, 0.0, abs(d.y)) * smoothstep(0.35, 0.0, abs(d.x));
		float core = smoothstep(0.05, 0.0, length(d));
		float f = (streak + core) * (0.7 + 0.3 * sin(t * 9.0));
		rgb = mix(rgb, vec3(1.0), clamp(f, 0.0, 1.0));
		a = max(a, clamp(f, 0.0, 1.0) * fx_deslumbrado);
	}
	return vec4(rgb, a);
}
