shader_type canvas_item;
// Silueta + resplandor de color detrás del personaje, y atenuado opcional.
// Las UV fuera de [0,1] se tratan como transparentes, para que el brillo
// pueda salirse de los límites de la imagen original.
// Encima, los efectos de los estados alterados (status_fx.gdshaderinc), que
// solo se calculan si alguno está puesto.

uniform vec4 glow_color : source_color = vec4(0.776, 0.957, 0.196, 1.0);
uniform float glow_strength = 0.0;   // 0 = sin brillo
uniform float outline_px = 6.0;      // grosor del contorno, en píxeles de textura
uniform float glow_px = 30.0;        // alcance del halo, en píxeles de textura
uniform float halo_gain = 1.0;       // intensidad del halo respecto al contorno
uniform float dim = 0.0;             // 0 = normal, 1 = negro

varying vec4 vertex_modulate;

void vertex() {
	vertex_modulate = COLOR;
}

float fx_inside(vec2 p) {
	return step(0.0, p.x) * step(p.x, 1.0) * step(0.0, p.y) * step(p.y, 1.0);
}

#include "res://src/ui/shaders/status_fx.gdshaderinc"

void fragment() {
	float t = TIME;
	bool fx = fx_total() > 0.001;
	float aspect = TEXTURE_PIXEL_SIZE.y / TEXTURE_PIXEL_SIZE.x;
	vec2 p = vec2(UV.x * aspect, UV.y);   // UV con la proporción de la imagen

	vec4 tex = fx ? fx_sample(TEXTURE, fx_warp(UV, t), t) : texture(TEXTURE, UV) * fx_inside(UV);
	vec3 col = tex.rgb;
	if (fx) {
		col = fx_body(col, tex.a, UV, p, t);
	}
	col *= 1.0 - dim;

	vec3 gcol = mix(glow_color.rgb, vec3(0.55, 0.12, 0.75), clamp(fx_maldicion, 0.0, 1.0));
	float ga = 0.0;
	if (glow_strength > 0.001) {
		float outline = 0.0;
		float halo = 0.0;
		for (int i = 0; i < 16; i++) {
			float ang = 6.2831853 * float(i) / 16.0;
			vec2 dir = vec2(cos(ang), sin(ang)) * TEXTURE_PIXEL_SIZE;
			vec2 q0 = UV + dir * outline_px;
			outline = max(outline, texture(TEXTURE, q0).a * fx_inside(q0));
			for (int r = 1; r <= 3; r++) {
				vec2 q = UV + dir * glow_px * float(r) / 3.0;
				halo += texture(TEXTURE, q).a * fx_inside(q);
			}
		}
		halo /= 48.0;
		ga = clamp(max(outline, halo * 1.4 * halo_gain), 0.0, 1.0) * glow_strength;
	}

	// Premultiplicado: cuerpo, halo por detrás y efectos por encima.
	vec4 pm = vec4(col * tex.a, tex.a);
	pm += vec4(gcol * ga, ga) * (1.0 - pm.a);
	if (fx) {
		vec4 o = fx_over(TEXTURE, UV, p, aspect, t, tex.a);
		pm = pm * (1.0 - o.a) + vec4(o.rgb * o.a, o.a);
	}
	vec3 rgb = pm.a > 0.0001 ? pm.rgb / pm.a : vec3(0.0);
	COLOR = vec4(rgb, pm.a) * vertex_modulate;
}
