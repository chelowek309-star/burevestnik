shader_type canvas_item;
// Trees, bushes and tents sway in the breeze. The foot stays where it is, the
// crown leans; gusts run across the camp from west to east, so the pines lean
// one after another instead of all together.

uniform float strength = 1.0;
uniform float rain = 0.0;          // 0..1: a heavier, slower shove before a storm

void vertex() {
	vec2 origin = MODEL_MATRIX[3].xy;
	float height = 1.0 / TEXTURE_PIXEL_SIZE.y;
	float phase = origin.x * 0.006 + origin.y * 0.011;
	// a gust is a slow wave travelling over the field
	float wave = sin(TIME * 0.37 - origin.x * 0.0016 + origin.y * 0.0004);
	float gust = 0.6 + 0.4 * wave;
	float bend = 1.0 - UV.y;
	float flutter = sin(TIME * 1.3 + phase) + 0.35 * sin(TIME * 3.1 + phase * 2.3);
	float shove = sin(TIME * 0.22 + phase * 0.4) * rain * 1.6;
	VERTEX.x += (flutter * gust + shove) * height * 0.009 * bend * bend * strength;
	VERTEX.y += sin(TIME * 0.9 + phase * 1.7) * height * 0.0016 * bend * strength;
}
