shader_type spatial;
// Instanced enemy. Vertex color red marks legs, green marks the glowing weak point.
// INSTANCE_CUSTOM: x = stride phase, y = hit flash, z = attack wind-up.

varying float glow;
varying float flash;

void vertex() {
	float leg = COLOR.r;
	// Legs in front and behind, left and right, swing in opposite phase.
	float side = sign(VERTEX.x) * sign(VERTEX.z);
	float swing = sin(INSTANCE_CUSTOM.x * TAU + (side > 0.0 ? 0.0 : PI));
	float reach = clamp((0.6 - VERTEX.y) / 0.6, 0.0, 1.0) * leg;
	VERTEX.z += swing * 0.3 * reach;
	VERTEX.y += max(cos(INSTANCE_CUSTOM.x * TAU + (side > 0.0 ? 0.0 : PI)), 0.0) * 0.12 * reach;
	VERTEX.y += abs(sin(INSTANCE_CUSTOM.x * TAU)) * 0.05 * (1.0 - leg);
	// Rear up before striking, as a readable warning.
	VERTEX.y += INSTANCE_CUSTOM.z * 0.35 * clamp(0.3 - VERTEX.z, 0.0, 1.0);
	glow = COLOR.g;
	flash = INSTANCE_CUSTOM.y;
}

void fragment() {
	ALBEDO = mix(COLOR.b * vec3(0.46, 0.37, 0.31), vec3(0.85, 0.32, 0.1), glow);
	ROUGHNESS = 0.55;
	SPECULAR = 0.4;
	EMISSION = vec3(1.0, 0.35, 0.08) * glow * 1.4 + vec3(1.0, 0.85, 0.7) * flash * 0.8;
}
