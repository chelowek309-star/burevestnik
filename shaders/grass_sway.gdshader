shader_type canvas_item;
// Patch of small ground details (grass and flowers part; pebbles stay). The
// blades lean away from the boots and spring back, and the same gust that runs
// through the trees runs through them: every vertex carries how far up its
// blade it sits in COLOR.r and a phase in COLOR.g.

uniform vec2 foot = vec2(0.0);
uniform float radius = 52.0;
uniform float wind = 1.0;

void vertex() {
	float tip = COLOR.r;                       // 0 at the root, 1 at the tip
	float phase = COLOR.g * 6.2832;
	vec4 world = MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0);
	float gust = 0.62 + 0.38 * sin(TIME * 0.37 - world.x * 0.0016 + world.y * 0.0004);
	float flutter = sin(TIME * 1.7 + phase) * 0.6 + sin(TIME * 2.9 + phase * 2.1) * 0.4;
	VERTEX.x += (gust + flutter * 0.5) * 1.6 * wind * tip;

	// the boots push the tuft aside, the tip sags towards the ground
	vec2 d = world.xy - foot;
	float dist = length(d);
	float k = 1.0 - smoothstep(3.0, radius, dist);
	float side = d.x >= 0.0 ? 1.0 : -1.0;
	VERTEX.x += side * (5.5 * k) * tip;
	VERTEX.y += k * tip * 2.5;
	COLOR = vec4(1.0);
}
