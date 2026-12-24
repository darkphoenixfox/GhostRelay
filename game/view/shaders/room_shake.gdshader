// Shift the image inside a fixed frame. Extend the last texel at each edge
// so impact shake cannot expose the black canvas behind the room.
shader_type canvas_item;

uniform vec2 offset_uv;
varying vec4 modulation;

void vertex() {
	modulation = COLOR;
}

void fragment() {
	vec2 edge = TEXTURE_PIXEL_SIZE * 0.5;
	COLOR = texture(TEXTURE, clamp(UV - offset_uv, edge, 1.0 - edge)) * modulation;
}
