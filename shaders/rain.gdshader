shader_type canvas_item;
// Падающий дождь: три слоя редких косых полос. Рисуется поверх мира, под
// интерфейсом, и тем заметнее, чем больше `wet`.

uniform float wet = 0.0;
uniform float storm = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

// одна полоса: тонкая, короткая, с мягким хвостом
float layer(vec2 uv, float density, float speed, float slant, float width) {
	vec2 p = uv;
	p.x += p.y * slant;
	p.x *= density;
	float id = floor(p.x);
	float off = hash(vec2(id, 3.7));
	float y = fract(p.y * (1.1 + storm * 0.35) - TIME * speed + off);
	float line = 1.0 - smoothstep(0.0, width, abs(fract(p.x) - 0.5));
	float fade = smoothstep(0.0, 0.25, y) * (1.0 - smoothstep(0.35, 0.8, y));
	return line * fade;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float d = layer(uv, 26.0, 1.15, 0.34, 0.055) * 0.9
			+ layer(uv, 44.0, 1.75, 0.30, 0.040) * 0.7
			+ layer(uv, 74.0, 2.55, 0.26, 0.028) * 0.55;
	float a = clamp(d, 0.0, 1.0) * wet * (0.7 + 0.3 * storm) * 0.42;
	COLOR = vec4(vec3(0.80, 0.85, 0.98), a);
}
