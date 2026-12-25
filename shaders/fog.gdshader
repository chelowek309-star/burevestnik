shader_type canvas_item;
render_mode unshaded;
// Night mist: thick over the river and the swamp, thin among the trees.
// Drawn on one rectangle that follows the camera.

uniform sampler2D ctl_a : filter_linear, repeat_disable;   // g: water depth, b: camp
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec4 bounds;            // world x, y, width, height
uniform vec4 swamp;             // world centre and radii
uniform float strength = 0.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec3 a = texture(ctl_a, (world - bounds.xy) / bounds.zw).rgb;
	float depth = (a.g - 0.5) * 256.0;
	float water = smoothstep(-110.0, 10.0, depth);
	float marsh = 1.0 - smoothstep(0.7, 1.6, length((world - swamp.xy) / swamp.zw));
	float forest = 1.0 - a.b;
	float slow = textureLod(noise, world * vec2(1.0, 2.0) / 2600.0 + vec2(TIME * 0.004, 0.0), 0.0).r;
	float fast = textureLod(noise, world * vec2(1.0, 2.0) / 900.0 - vec2(TIME * 0.013, TIME * 0.004), 0.0).g;
	float cloud = smoothstep(0.36, 0.74, slow * 0.6 + fast * 0.4);
	float amount = max(max(water * 0.55, marsh * 0.8), forest * 0.26);
	COLOR = vec4(0.36, 0.40, 0.58, amount * cloud * strength);
}
