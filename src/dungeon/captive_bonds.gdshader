shader_type spatial;
// Ataduras doradas de la criatura capturada (material_overlay sobre cada malla
// del modelo, ver DungeonBuilder._bind_captive): una red de cables que la
// envuelve siguiendo su forma. La capa se hincha un poco por la normal para
// quedar justo por encima de la superficie y dibuja tres familias de líneas en
// el espacio del modelo (dos hélices que se cruzan alrededor del eje vertical y
// anillos ondulados), con nudos más brillantes en los cruces, un destello que
// recorre los cables y brillo de borde (fresnel) para que parezca metal.
// `center` y `height` son la caja de la malla en su propio espacio (para que
// la red tenga el mismo tamaño en criaturas grandes y pequeñas).
render_mode blend_mix, unshaded, depth_draw_never, cull_back, fog_disabled;

uniform vec4 gold : source_color = vec4(1.0, 0.76, 0.28, 1.0);
uniform vec4 glint : source_color = vec4(1.0, 0.96, 0.78, 1.0);
uniform vec3 center = vec3(0.0, 1.0, 0.0);
uniform float height = 2.0;        // alto de la malla (unidades de la malla)
uniform float inflate = 0.012;     // separación de la superficie (× height)
uniform float turns = 5.0;         // cables de cada hélice
uniform float twist = 1.6;         // vueltas de la hélice por alto del modelo
uniform float rings = 5.0;         // anillos a lo alto
uniform float thickness = 0.04;    // grosor de cada cable (0..0.5 de su celda)
uniform float flow_speed = 0.35;   // velocidad del destello
uniform float strength = 1.0;      // 0..1: para hacerlas aparecer o desaparecer

varying vec3 lpos;

void vertex() {
	VERTEX += NORMAL * inflate * height;
	lpos = (VERTEX - center) / height;
}

// 1 sobre la línea (fracción entera de `v`), 0 fuera, con antialiasing.
float cable(float v, float w) {
	float d = abs(fract(v) - 0.5);
	float aa = fwidth(v) * 1.2;
	return smoothstep(0.5 - w - aa, 0.5 - w + aa, d);
}

void fragment() {
	float ang = atan(lpos.x, lpos.z) / TAU;      // -0.5..0.5 alrededor del eje Y
	float y = lpos.y;
	// Dos hélices en sentidos contrarios: una red de rombos.
	float h1 = ang * turns + y * twist * turns * 0.5;
	float h2 = ang * turns - y * twist * turns * 0.5;
	// Anillos que ondulan un poco con el ángulo, como cables tensos.
	float r = y * rings + sin(ang * TAU * 3.0) * 0.12;
	float c1 = cable(h1, thickness);
	float c2 = cable(h2, thickness);
	float c3 = cable(r, thickness * 0.8);
	float net = max(max(c1, c2), c3 * 0.85);
	// Nudos: donde se cruzan dos cables.
	float knots = clamp(c1 * c2 + (c1 + c2) * c3, 0.0, 1.0);
	// Destello que sube por los cables.
	float flow = pow(0.5 + 0.5 * sin((y * 3.0 + ang * 2.0 - TIME * flow_speed) * TAU), 8.0);
	// Metal: más claro de canto y con un pulso lento.
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float breathe = 0.85 + 0.15 * sin(TIME * 1.7);
	vec3 col = gold.rgb * (0.75 + 0.5 * fres) * breathe;
	col = mix(col, glint.rgb, clamp(knots * 0.8 + flow * 0.7 + fres * 0.25, 0.0, 1.0));
	ALBEDO = col * (1.0 + knots * 0.6);
	ALPHA = clamp(net + knots, 0.0, 1.0) * strength;
}
