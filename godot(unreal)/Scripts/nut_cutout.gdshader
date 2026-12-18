shader_type canvas_item;

void fragment() {
	vec4 source = texture(TEXTURE, UV) * COLOR;
	// The sourced studio photo has a blue-green background; key it out at render time
	// so the untouched photograph can be used as a nut sprite.
	float background = step(source.r, 0.46) * step(0.37, source.g) * step(0.37, source.b);
	source.a *= 1.0 - background;
	COLOR = source;
}
