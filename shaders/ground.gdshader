shader_type canvas_item;
// The whole ground of the camp, painted on the fly so that it stays sharp at
// any zoom. ctl_a: path distance, water depth, camp clearing. ctl_c: trampled
// earth, sand beach, shadows (all baked by tools/make_world.py). Grass and
// earth are the painted tiles made seamless by tools/ground_tex.py; every
// other colour is mixed from the colours of the art skill. Grass is the dull
// green of the painted tile.

uniform sampler2D ctl_a : filter_linear, repeat_disable;
uniform sampler2D ctl_c : filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D wear_tex : hint_default_black, filter_linear, repeat_disable;
uniform vec4 wear_rect = vec4(-1400.0, -1536.0, 0.015625, 0.015625);
uniform sampler2D grass_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D path_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 bounds;              // world x, y, width, height
uniform vec4 square_rect;         // tile rectangles: x0, y0, x1, y1
uniform vec4 court_rect;
uniform vec4 field_rect;
uniform vec2 statue;
uniform vec2 fires[4];
uniform int fire_count;
uniform vec4 decks[8];            // dance floor, pier, bridges, boardwalk
uniform float deck_along[8];      // 1 = boards run along x
uniform int deck_count;
uniform vec4 swamp;               // world centre and radii
uniform float wet = 0.0;          // 0 dry .. 1 in the middle of a downpour
uniform float wet_offset = 0.0;

const vec3 INK = vec3(18.0, 14.0, 24.0) / 255.0;
const vec3 LAV = vec3(154.0, 146.0, 206.0) / 255.0;
const vec3 PALE = vec3(238.0, 226.0, 242.0) / 255.0;
const vec3 CRIMSON = vec3(182.0, 16.0, 62.0) / 255.0;
const vec3 SAND = vec3(176.0, 134.0, 114.0) / 255.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec3 rgb(float r, float g, float b) {
	return vec3(r, g, b) / 255.0;
}

float sm(float e0, float e1, float x) {
	return smoothstep(e0, e1, x);
}

// three independent value noises with `cell` world pixels per step
vec3 vn(vec2 p, float cell) {
	return textureLod(noise, p * vec2(1.0, 2.0) / (cell * 64.0), 0.0).rgb;
}

float inside_rect(vec2 t, vec4 r) {
	return min(min(t.x - r.x, r.z - t.x), min(t.y - r.y, r.w - t.y));
}

// pen strokes: 1 on a thin hand-drawn line of a family with the given slant
float hatch(vec2 p, vec2 slant, float period, float wobble) {
	float q = dot(p, slant) + wobble * 3.0;
	return 1.0 - sm(0.11, 0.2, abs(fract(q / period) - 0.5));
}

float field_lines(vec2 t, vec4 r, float circle_r) {
	vec4 in_r = vec4(r.xy + 0.5, r.zw - 0.5);
	float reg = inside_rect(t, in_r);
	float white = 1.0 - sm(0.035, 0.07, abs(reg));
	float middle = (r.x + r.z) * 0.5;
	white = max(white, (1.0 - sm(0.03, 0.065, abs(t.x - middle))) * step(0.0, reg));
	if (circle_r > 0.0) {
		float ring = abs(distance(t, (r.xy + r.zw) * 0.5) - circle_r);
		white = max(white, 1.0 - sm(0.035, 0.07, ring));
	}
	return reg > -0.6 ? white : 0.0;
}

void fragment() {
	vec2 uv = (world - bounds.xy) / bounds.zw;
	vec3 a = texture(ctl_a, uv).rgb;
	vec3 c = texture(ctl_c, uv).rgb;
	vec2 t = vec2(world.x / 32.0 + world.y / 16.0, world.y / 16.0 - world.x / 32.0) * 0.5;

	vec3 n1 = vn(world, 160.0);
	vec3 n2 = vn(world + vec2(411.0, 137.0), 52.0);
	vec3 n3 = vn(world + vec2(97.0, 303.0), 14.0);
	vec3 n5 = vn(world + vec2(19.0, 401.0), 5.0);
	vec2 speck = textureLod(noise, world / 144.0, 0.0).rb;
	float fine = speck.x;
	float grain = speck.y;

	float n_big = n1.r;
	float n_mid = n2.r * 0.68 + n3.g * 0.32;
	float n_small = n3.r * 0.72 + n5.g * 0.28;
	float camp = a.b;
	float forest = 1.0 - camp;

	// grass: the painted tile, with dry and shaded patches over it
	vec3 turf = texture(grass_tex, world / 512.0).rgb * 0.94;   // the style book: darker than life
	vec3 col = turf;
	col = mix(col, turf * vec3(1.13, 1.06, 0.92), sm(0.54, 0.76, n_big * 0.7 + n_mid * 0.3));
	col = mix(col, turf * vec3(0.80, 0.85, 0.85), sm(0.52, 0.76, n_mid * 0.6 + n_small * 0.4) * 0.8);
	// forest floor: the same grass in deep shade, browned by fallen needles
	vec3 wild = texture(grass_tex, world / 431.0 + vec2(0.37, 0.71)).rgb;
	col = mix(col, wild * vec3(0.47, 0.51, 0.54), forest * 0.9);
	col = mix(col, wild * vec3(0.70, 0.56, 0.52), forest * sm(0.52, 0.74, n2.b) * 0.6);

	// paths: earth tile with an ink line along the trodden edge
	vec3 earth_tex = texture(path_tex, world / 512.0).rgb;
	float pd = (a.r - 0.5) * 2.0 + (n_small - 0.5) * 0.42 + (n_mid - 0.5) * 0.3;
	float path_m = 1.0 - sm(-0.04, 0.06, pd);
	float rim = (1.0 - sm(0.08, 0.24, pd)) * (1.0 - path_m);
	col = mix(col, col * 0.7, rim);
	vec3 soil = mix(earth_tex, earth_tex * vec3(0.84, 0.82, 0.9), sm(0.5, 0.75, n_mid));
	soil = mix(soil, earth_tex * vec3(1.1, 1.08, 1.05), sm(0.6, 0.8, n1.b) * 0.7);
	col = mix(col, soil, path_m);
	float edge = (1.0 - sm(0.012, 0.05, abs(pd - 0.012))) * sm(0.3, 0.5, n3.b);
	col = mix(col, INK, edge * 0.8);

	// trampled ground of the sports field and yards
	float fm = sm(0.3, 0.7, c.r + (n_small - 0.5) * 0.5);
	vec3 earth = mix(earth_tex * vec3(0.84, 0.84, 0.9), col, sm(0.48, 0.72, n_mid) * 0.55);
	col = mix(col, earth, fm);

	// volleyball court
	float cm = sm(-0.15, 0.15, inside_rect(t, court_rect) + (n_small - 0.5) * 0.35);
	col = mix(col, earth_tex * mix(vec3(1.02, 0.96, 0.94), vec3(0.86, 0.82, 0.86), sm(0.45, 0.75, n_mid)), cm);

	// ash around the fires
	for (int i = 0; i < fire_count; i++) {
		float f = distance(t, fires[i]) + (n_small - 0.5) * 0.7;
		col = mix(col, mix(SAND, LAV, 0.35) * 0.55, 1.0 - sm(1.5, 2.3, f));
		col = mix(col, mix(INK, LAV, 0.2), 1.0 - sm(0.65, 1.1, f));
	}

	// river and ponds with their banks
	float d = (a.g - 0.5) * 256.0 + (n3.b - 0.5) * 5.0;
	float beach = c.g;
	float marsh = 1.0 - sm(0.8, 1.15, length((world - swamp.xy) / swamp.zw));
	float mud = max(marsh, 1.0 - sm(0.2, 0.7, camp));
	float water = sm(-1.0, 1.5, d);
	float sand = max(sm(-34.0, -24.0, d), beach) * (1.0 - water);
	col = mix(col, mix(earth_tex * vec3(1.02, 0.98, 0.96), mix(INK, SAND, 0.38), mud), sand);
	col = mix(col, mix(SAND, PALE, 0.25), sand * beach * sm(0.58, 0.6, n_mid) * 0.45);
	col = mix(col, mix(SAND * 0.62, mix(INK, LAV, 0.14), mud), sand * sm(-10.0, -2.0, d));
	if (water > 0.0) {
		float flow = textureLod(noise, (world * vec2(0.45, 3.0) + vec2(TIME * 6.0, 0.0)) / 640.0, 0.0).g;
		vec3 wat = mix(mix(INK, LAV, 0.52), mix(INK, LAV, 0.27), sm(12.0, 95.0, d));
		wat = mix(wat, mix(mix(INK, LAV, 0.26), INK * 1.3, sm(8.0, 60.0, d)), marsh);
		// flat cel ripples
		wat = mix(wat, LAV * 0.86, sm(0.69, 0.715, flow) * 0.42 * (1.0 - marsh * 0.7));
		wat = mix(wat, PALE, sm(0.835, 0.85, flow) * 0.3 * (1.0 - marsh));
		wat = mix(wat, SAND * 0.6, marsh * sm(0.6, 0.66, n2.g * 0.6 + n5.r * 0.4) * 0.8);
		col = mix(col, wat, water);
	}
	col = mix(col, INK, sm(-2.5, 0.0, d) * (1.0 - sm(1.5, 4.0, d)));

	// the parade square: concrete slabs, curb and two white lines
	float inner = inside_rect(t, square_rect);
	if (inner > -0.3) {
		vec2 local = t - square_rect.xy;
		vec2 slab = floor(local);
		ivec2 at = ivec2(int(mod(slab.x * 8.0 + 16.0, 512.0)), int(mod(slab.y * 8.0 + 40.0, 512.0)));
		float tint = (texelFetch(noise, at, 0).r - 0.5) * 18.0;
		vec3 concrete = mix(INK, LAV, 0.74) * 0.86 + (tint + (n_small - 0.5) * 22.0 + (n_mid - 0.5) * 14.0) / 255.0;
		concrete = mix(concrete, concrete * vec3(1.14, 1.04, 0.98), 0.5);
		vec2 f = fract(local);
		// pen shading along two sides of every slab, then the inked joint
		float shade = max(sm(0.76, 0.96, f.x), sm(0.76, 0.96, f.y));
		concrete = mix(concrete, INK, hatch(world, vec2(0.75, 1.5), 5.0, n_small) * shade * 0.6);
		float joint = max(sm(0.462, 0.49, abs(f.x - 0.5 + (n3.g - 0.5) * 0.02)),
				sm(0.462, 0.49, abs(f.y - 0.5 + (n3.b - 0.5) * 0.02)));
		concrete = mix(concrete, INK, joint * 0.9);
		concrete = mix(concrete, INK, sm(0.76, 0.83, fine) * 0.35);
		float moss = vn(world + vec2(7.0, 5.0), 24.0).g;
		concrete = mix(concrete, SAND * 0.7, joint * sm(0.55, 0.7, moss));
		col = mix(col, concrete, sm(-0.02, 0.02, inner));
		float curb = sm(-0.16, -0.12, inner) * (1.0 - sm(0.06, 0.1, inner));
		col = mix(col, mix(LAV, PALE, 0.45) * 0.9, curb);
		col = mix(col, INK, 1.0 - sm(0.018, 0.045, abs(inner + 0.15)));
		col = mix(col, INK, (1.0 - sm(0.015, 0.04, abs(inner - 0.09))) * 0.85);
		float line = min(abs(t.x - square_rect.x - 1.7), abs(t.x - square_rect.z + 1.7));
		float paint = (1.0 - sm(0.02, 0.05, line)) * step(square_rect.y + 0.9, t.y) * step(t.y, square_rect.w - 0.9);
		col = mix(col, PALE, paint * sm(0.3, 0.55, n_small) * 0.8);
	}

	// flower bed around the statue
	float bed = distance(t, statue);
	col = mix(col, INK, 1.0 - sm(1.50, 1.54, bed));
	col = mix(col, mix(LAV, PALE, 0.45) * 0.9, 1.0 - sm(1.45, 1.48, bed));
	col = mix(col, mix(INK, SAND, 0.32) + (n_small - 0.5) * 0.08, 1.0 - sm(1.22, 1.25, bed));

	// painted lines of the court and the football field
	float white = max(field_lines(t, court_rect, 0.0), field_lines(t, field_rect, 2.1));
	col = mix(col, PALE, white * sm(0.22, 0.5, n_small) * 0.8);

	// wooden decks, with a shadow on the water
	for (int i = 0; i < deck_count; i++) {
		vec4 r = decks[i];
		float region = inside_rect(t, r);
		if (region > -1.2) {
			float under = sm(-0.06, 0.06, inside_rect(t, vec4(r.x + 0.3, r.y - 0.05, r.z + 0.42, r.w + 0.42)));
			col = mix(col, INK, under * water * 0.65);
			bool along = deck_along[i] > 0.5;
			float across = along ? t.y : t.x;
			float run = along ? t.x : t.y;
			float idx = floor(across / 0.28);
			float tone = (mod(idx * 37.7, 7.0) - 3.0) * 3.4;
			float knot = textureLod(noise, vec2(run * 0.11, idx * 0.173), 0.0).r;
			vec3 wood = SAND * 0.78 + (tone + (n_small - 0.5) * 18.0 + (n_mid - 0.5) * 22.0) / 255.0;
			wood = mix(wood, mix(INK, SAND, 0.45), sm(0.7, 0.8, knot) * 0.6);
			// grain strokes along the board
			float grain_line = 1.0 - sm(0.05, 0.11, abs(fract(across / 0.28 * 3.0 + knot * 1.4) - 0.5));
			wood = mix(wood, INK, grain_line * sm(0.52, 0.66, n3.g) * 0.55);
			float seam = sm(0.40, 0.48, abs(fract(across / 0.28) - 0.5));
			wood = mix(wood, INK, seam * 0.9);
			float butt = (1.0 - sm(0.012, 0.03, abs(mod(run + idx * 0.83, 2.3) - 1.15))) * (1.0 - seam);
			wood = mix(wood, INK, butt * 0.8);
			col = mix(col, wood, sm(-0.015, 0.015, region));
			col = mix(col, INK, 1.0 - sm(0.025, 0.05, abs(region)));
		}
	}

	// the tracks the camp wears into its lawns: bare earth under the boots
	float trodden = texture(wear_tex, (world - wear_rect.xy) * wear_rect.zw).r;
	float worn = smoothstep(0.25, 0.85, trodden);
	vec3 track = mix(earth_tex * vec3(0.94, 0.9, 0.88), col, 0.18);
	col = mix(col, track, worn * 0.92);
	col = mix(col, col * 0.72, (1.0 - sm(0.01, 0.06, abs(trodden - 0.3))) * 0.5);
	col = mix(col, INK, hatch(world, vec2(0.75, 1.5), 6.5, n_small) * worn * 0.3);

	// shadows: violet wash with cross-hatching, denser towards the middle
	float shadow = c.b;
	float pen = hatch(world, vec2(0.75, 1.5), 6.0, n_small) * sm(0.08, 0.4, shadow);
	pen = max(pen, hatch(world, vec2(-0.75, 1.5), 6.0, n_mid) * sm(0.45, 0.85, shadow));
	col = mix(col, mix(INK, LAV, 0.12), shadow * 0.6);
	col = mix(col, INK, pen * 0.62);
	col += (grain - 0.5) * 11.0 / 255.0 + (fine - 0.5) * 5.0 / 255.0;

	// Rain: the ground darkens, and in the hollows stand puddles that hold the
	// grey of the sky. Both fade in with `wet`, so a dry camp costs nothing.
	if (wet > 0.01) {
		float pud = texture(noise, world * 0.0016 + vec2(wet_offset, wet_offset * 0.5)).r;
		float low = texture(noise, world * 0.00055).g;
		float puddle = sm(0.56, 0.74, pud * 0.55 + low * 0.45) * wet;
		puddle *= 1.0 - sm(0.55, 0.8, trodden) * 0.45;      // tracks hold water too
		vec3 sky = vec3(0.24, 0.27, 0.36);
		col = mix(col, col * 0.82, wet * 0.6);
		col = mix(col, mix(col * 0.66, sky, 0.5), puddle * 0.62);
		col += vec3(0.04, 0.05, 0.08) * puddle * (0.6 + 0.4 * n_small);
	}
	COLOR = vec4(col, 1.0);
}
