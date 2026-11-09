shader_type spatial;
render_mode cull_disabled;

uniform vec4 asphalt : source_color = vec4(0.19, 0.23, 0.31, 1.0);
varying vec2 track_position;

void vertex() {
	track_position = VERTEX.xz;
}

void fragment() {
	vec2 grain_position = track_position * 52.0;
	float grain = fract(sin(dot(floor(grain_position), vec2(12.9898, 78.233))) * 43758.5453);
	float contrast = 1.0 - smoothstep(0.35, 1.0, length(fwidth(grain_position)));
	ALBEDO = asphalt.rgb * (1.0 + (grain - 0.5) * 0.16 * contrast);
	ROUGHNESS = 0.96;
	SPECULAR = 0.12;
}
