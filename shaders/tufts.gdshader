shader_type canvas_item;
// Standing grass. The wind runs through it in slow gusts, a boot pushes the
// blades apart as it passes, and where people keep walking the tufts sink into
// the ground — the wear texture is written while the camp is played.
//
// Each vertex carries: COLOR.r — how far up its blade it sits (0 at the root),
// COLOR.g — a phase of its own, COLOR.b — the y of the root in this node.
// Those numbers are geometry, not a colour, so the fragment takes the picture
// straight from the atlas (UVs are normalised there) and keeps only the fade.

uniform sampler2D wear_tex : hint_default_black, filter_linear, repeat_disable;
uniform vec4 wear_rect = vec4(-1400.0, -1536.0, 0.015625, 0.015625);
uniform vec2 foot = vec2(-99999.0, -99999.0);
uniform vec2 foot2 = vec2(-99999.0, -99999.0);
uniform float radius = 44.0;
uniform float wind = 1.0;

void vertex() {
	vec4 world = MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0);
	float tip = COLOR.r;
	float phase = COLOR.g * 6.2832;
	float root = COLOR.b;

	// trodden earth: the blade sinks back into it
	float wear = texture(wear_tex, (world.xy - wear_rect.xy) * wear_rect.zw).r;
	VERTEX.y = root + (VERTEX.y - root) * (1.0 - wear * 0.94);

	// wind: a slow gust over the field plus a quick flutter of the blade
	float gust = 0.62 + 0.38 * sin(TIME * 0.47 + phase * 0.3);
	float flutter = sin(TIME * 1.9 + phase) * 0.6 + sin(TIME * 3.3 + phase * 2.7) * 0.4;
	VERTEX.x += (gust + flutter * 0.55) * 1.8 * wind * tip;

	// boots part the grass, the tips sag away from them
	vec2 d = world.xy - foot;
	float near = 1.0 - smoothstep(7.0, radius, length(d));
	float side = d.x >= 0.0 ? 1.0 : -1.0;
	VERTEX.x += side * near * 7.5 * tip;
	VERTEX.y += near * 2.4 * tip * tip;

	// and a second, quieter footfall
	vec2 d2 = world.xy - foot2;
	float near2 = 1.0 - smoothstep(6.0, radius * 0.75, length(d2));
	float side2 = d2.x >= 0.0 ? 1.0 : -1.0;
	VERTEX.x += side2 * near2 * 5.0 * tip;

	COLOR = vec4(1.0, 1.0, 1.0, 1.0 - wear * 0.35);
}

void fragment() {
	COLOR = texture(TEXTURE, UV) * vec4(1.0, 1.0, 1.0, COLOR.a);
}
