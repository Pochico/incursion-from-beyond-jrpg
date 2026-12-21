shader_type spatial;
render_mode cull_disabled;
// Material de los modelos de fondo sin textura (DecorDB `file`): mole oscura que
// se aclara con la altura y ventanas encendidas al azar en las caras verticales.
// Va en el espacio del modelo, así que las ventanas escalan con él.

uniform vec3 base_color : source_color = vec3(0.13, 0.15, 0.15);
uniform vec3 lit_color : source_color = vec3(0.62, 0.92, 0.42);
uniform vec3 warm_color : source_color = vec3(1.0, 0.68, 0.3);
uniform float window_size = 0.32;   // m del modelo (sin escalar) por ventana
uniform float lit_ratio = 0.07;     // parte de ventanas encendidas
uniform float glow = 1.8;
uniform float top = 16.0;           // altura del modelo, para el degradado

varying vec3 opos;
varying vec3 onrm;

void vertex() {
	opos = VERTEX;
	onrm = NORMAL;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec3 n = normalize(onrm);
	float h = clamp(opos.y / top, 0.0, 1.0);
	vec3 col = base_color * mix(0.45, 1.15, h);
	// Chorretones verticales: la mole gastada.
	vec2 side = abs(n.x) > abs(n.z) ? opos.zy : opos.xy;
	col *= mix(0.82, 1.08, hash(vec2(floor(side.x / 0.9), 3.1)));
	ALBEDO = col;
	ROUGHNESS = 0.85;
	METALLIC = 0.25;
	if (abs(n.y) < 0.35 && opos.y > 0.6) {
		vec2 g = side / window_size;
		vec2 id = floor(g);
		vec2 f = fract(g);
		float win = step(0.28, f.x) * step(f.x, 0.72) * step(0.32, f.y) * step(f.y, 0.68);
		float r = hash(id + floor(opos.xz * 0.1));
		if (r < lit_ratio) {
			vec3 c = r < lit_ratio * 0.3 ? warm_color : lit_color;
			EMISSION = c * glow * win;
			ALBEDO = mix(ALBEDO, c * 0.25, win);
		}
	}
}
