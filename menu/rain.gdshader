shader_type canvas_item;
// Regen in twee lagen: fijn en ver weg, en groter dichtbij

uniform vec2 area = vec2(720.0, 1280.0);

float hash(float n) {
	return fract(sin(n * 78.233) * 43758.5453);
}

float layer(vec2 at, float width, float height, float speed, float amount) {
	at.x += at.y * 0.16;
	float column = floor(at.x / width);
	float fall = at.y / height - TIME * speed * (0.8 + hash(column) * 0.5) + hash(column + 9.0) * 20.0;
	float drop = hash(column + floor(fall) * 17.0);
	float along = fract(fall);
	float across = abs(fract(at.x / width) - 0.2 - 0.6 * hash(column + 4.0)) * width;
	return step(1.0 - amount, drop) * smoothstep(1.3, 0.2, across) * smoothstep(0.72, 0.98, along) * step(along, 0.985);
}

void fragment() {
	vec2 at = UV * area;
	float rain = layer(at, 17.0, 210.0, 3.6, 0.42) * 0.2 + layer(at + 300.0, 47.0, 420.0, 3.1, 0.42) * 0.34;
	COLOR = vec4(0.74, 0.8, 1.0, rain);
}
