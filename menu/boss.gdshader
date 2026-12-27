shader_type canvas_item;
// Een baas op het startscherm. lit = 0: alleen een donker silhouet, lit = 1: in het volle licht.
// Naar onderen verdwijnt hij in de nevel boven de stad.

uniform float lit = 1.0;
uniform float flash = 0.0;
uniform sampler2D blood : source_color, filter_linear;
uniform vec3 blood_place = vec3(1.0, 0.0, 0.0);   // gespiegeld of niet, en de verschuiving
uniform float fade_from = 0.74;
uniform vec4 haze : source_color = vec4(0.1, 0.07, 0.2, 1.0);

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	vec2 at = vec2((UV.x - 0.5) * blood_place.x + 0.5, UV.y) + blood_place.yz;
	vec4 stain = textureLod(blood, at, 0.0);
	if (at.x > 0.0 && at.x < 1.0 && at.y > 0.0 && at.y < 1.0) {
		color.rgb = mix(color.rgb, stain.rgb, stain.a * 0.92);
	}
	float light = dot(color.rgb, vec3(0.3, 0.59, 0.11));
	vec3 dark = mix(haze.rgb, haze.rgb * 2.6, light) * 0.42;
	color.rgb = mix(dark, color.rgb, clamp(lit + flash * 0.5, 0.0, 1.0));
	color.rgb = mix(color.rgb, haze.rgb, smoothstep(fade_from - 0.16, fade_from + 0.1, UV.y) * 0.75);
	color.rgb += flash * 0.1 * color.a;
	color.a *= 1.0 - smoothstep(fade_from, 0.98, UV.y);
	// Schouders die buiten het plaatje vallen, lopen zacht weg
	color.a *= smoothstep(0.0, 0.14, UV.x) * smoothstep(1.0, 0.86, UV.x);
	COLOR = color;
}
