shader_type canvas_item;
// Een brandend dak: vlammen onderaan en een rookpluim die met de wind meegaat

uniform float seed = 0.0;
uniform float smoke = 1.0;       // 0 = alleen vlammen
uniform float power = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + 1.0), f.x), f.y);
}

void fragment() {
	float up = 1.0 - UV.y;
	float lean = up * up * 0.22;
	float x = (UV.x - 0.5 - lean) * 2.0;
	vec2 at = vec2(UV.x * 7.0, UV.y * 9.0 + TIME * 2.6) + seed;
	float n = noise(at) * 0.65 + noise(at * 2.2) * 0.35;
	float flame = (1.0 - abs(x) * 1.7) - up * 2.9 + (n - 0.3) * 1.5 * smoothstep(0.0, 0.12, up);
	// Vlakke kleuren met een harde rand, zoals de rest van de tekeningen
	vec4 color = vec4(0.0);
	vec2 drift = vec2(UV.x * 4.0 - lean * 6.0, UV.y * 5.0 + TIME * 0.7) + seed * 3.0;
	float cloud = noise(drift) * 0.6 + noise(drift * 2.1) * 0.4;
	float plume = smoothstep(0.32, 0.6, cloud + 0.25 - abs(x) * (1.05 - up * 0.5)) * smoothstep(1.0, 0.55, up) * smoothstep(0.02, 0.2, up);
	color = vec4(mix(vec3(0.42, 0.13, 0.08), vec3(0.07, 0.05, 0.1), smoothstep(0.1, 0.5, up)), plume * 0.8 * smoke);
	color = mix(color, vec4(0.78, 0.12, 0.05, 1.0), smoothstep(0.02, 0.07, flame));
	color = mix(color, vec4(1.0, 0.45, 0.08, 1.0), smoothstep(0.24, 0.29, flame));
	color = mix(color, vec4(1.0, 0.85, 0.36, 1.0), smoothstep(0.52, 0.57, flame));
	COLOR = vec4(color.rgb, color.a * power);
}
