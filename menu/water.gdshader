shader_type canvas_item;
// Het water voor de stad: een donker, golvend spiegelbeeld van de voorste rij huizen

uniform sampler2D city : source_color, repeat_enable, filter_linear;
uniform vec2 area = vec2(720.0, 430.0);
uniform vec2 city_size = vec2(1440.0, 430.0);
uniform float city_left = -360.0;
uniform float flash = 0.0;

void fragment() {
	vec2 at = UV * area;
	float depth = at.y;
	float wave = sin(depth * 0.42 - TIME * 2.1) * 1.2 + sin(depth * 0.13 + TIME * 1.3 + at.x * 0.012) * 4.5;
	vec2 from = vec2(at.x - city_left + wave * (0.4 + depth * 0.009), city_size.y - 30.0 - depth * 1.12 - sin(depth * 0.9 + at.x * 0.05 + TIME * 3.0) * 1.6);
	vec4 seen = from.y > 0.0 ? textureLod(city, from / city_size, 0.0) : vec4(0.0);
	vec3 deep = mix(vec3(0.075, 0.06, 0.16), vec3(0.018, 0.018, 0.05), smoothstep(0.0, 330.0, depth));
	vec3 color = deep + seen.rgb * seen.a * mix(0.62, 0.16, smoothstep(0.0, 300.0, depth));
	float glint = smoothstep(0.985, 1.0, sin(at.x * 0.031 + sin(depth * 0.7) * 3.0 + TIME * 0.7) * sin(depth * 0.55 - TIME * 0.9));
	color += vec3(0.3, 0.3, 0.5) * glint * 0.35;
	COLOR = vec4(color + flash * vec3(0.06, 0.06, 0.12), 1.0);
}
