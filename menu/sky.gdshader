shader_type canvas_item;
// De nachtlucht van het startscherm: verloop, sterren, wolken die voorbij drijven, en de gloed achter de bazen

uniform vec2 area = vec2(720.0, 1280.0);
uniform float horizon = 850.0;            // hier begint het water
uniform vec2 glow_at = vec2(360.0, 420.0);
uniform vec4 glow : source_color = vec4(1.0, 0.3, 0.5, 1.0);
uniform float flash = 0.0;                // bliksem

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + 1.0), f.x), f.y);
}

void fragment() {
	vec2 at = UV * area;
	float height = clamp(at.y / horizon, 0.0, 1.0);
	vec3 color = mix(vec3(0.028, 0.016, 0.04), vec3(0.17, 0.04, 0.09), smoothstep(0.0, 0.62, height));
	color = mix(color, vec3(0.86, 0.24, 0.06), smoothstep(0.42, 1.0, height) * 0.85);
	vec2 cell = floor(at / 26.0);
	vec2 star = (vec2(hash(cell), hash(cell + 7.1)) * 0.8 + 0.1) * 26.0;
	float twinkle = 0.55 + 0.45 * sin(TIME * (0.6 + hash(cell + 3.0) * 1.6) + hash(cell) * 40.0);
	color += vec3(0.8, 0.85, 1.0) * step(0.72, hash(cell + 1.7)) * smoothstep(1.7, 0.4, distance(mod(at, 26.0), star)) * twinkle * (1.0 - height);
	vec2 drift = at * vec2(0.0042, 0.0105) + vec2(TIME * 0.022, 0.0);
	float clouds = noise(drift) * 0.62 + noise(drift * 2.3 + 5.0) * 0.38;
	clouds = smoothstep(0.42, 0.85, clouds);
	color = mix(color, vec3(0.27, 0.075, 0.09) + flash * vec3(0.55, 0.55, 0.8), clouds * 0.62);
	float near_glow = clamp(1.0 - length((at - glow_at) / vec2(520.0, 470.0)), 0.0, 1.0);
	color += glow.rgb * near_glow * near_glow * 0.34;
	COLOR = vec4(color + flash * vec3(0.16, 0.17, 0.3), 1.0);
}
