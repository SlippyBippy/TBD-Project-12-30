class_name PlaceholderSounds
extends RefCounted
## PLACEHOLDER sounds, synthesized in code. Real recorded sounds replace these (docs/PC_TODO.md).

const RATE := 32000


static func shot() -> AudioStreamWAV:
	return _render(0.34, func(t: float, noise: float, low: float) -> float:
		var crack := noise * exp(-t * 70.0) * 0.9
		var body := low * exp(-t * 16.0) * 1.6
		var thump := sin(TAU * (48.0 * t + 5.5 * (1.0 - exp(-t * 28.0)))) * exp(-t * 15.0) * 0.9
		return tanh((crack + body + thump) * 1.8))


static func flesh_hit() -> AudioStreamWAV:
	return _render(0.12, func(t: float, _noise: float, low: float) -> float:
		return tanh((low * 2.2 + sin(TAU * 140.0 * t) * 0.4) * exp(-t * 45.0) * 1.5))


static func weak_hit() -> AudioStreamWAV:
	return _render(0.14, func(t: float, noise: float, low: float) -> float:
		return tanh((low * 1.6 + noise * 0.3 + sin(TAU * 520.0 * t) * 0.35) * exp(-t * 38.0) * 1.6))


static func kill() -> AudioStreamWAV:
	return _render(0.3, func(t: float, noise: float, low: float) -> float:
		return tanh((low * 2.4 + noise * 0.15 + sin(TAU * (120.0 - 170.0 * t) * t) * 0.6) * exp(-t * 14.0) * 1.4))


static func world_hit() -> AudioStreamWAV:
	return _render(0.1, func(t: float, noise: float, low: float) -> float:
		return (noise * 0.4 + low) * exp(-t * 60.0))


static func click() -> AudioStreamWAV:
	return _render(0.05, func(t: float, noise: float, _low: float) -> float:
		return (noise * 0.5 + sin(TAU * 1900.0 * t) * 0.4) * exp(-t * 130.0))


static func hurt() -> AudioStreamWAV:
	return _render(0.25, func(t: float, _noise: float, low: float) -> float:
		return tanh((sin(TAU * 75.0 * t) + low * 1.5) * exp(-t * 18.0) * 1.6))


static func screech() -> AudioStreamWAV:
	return _render(0.3, func(t: float, noise: float, _low: float) -> float:
		var pitch := 620.0 + sin(t * 95.0) * 110.0
		return (sin(TAU * pitch * t) * 0.4 + noise * 0.25) * sin(PI * minf(t / 0.3, 1.0)) * 0.7)


static func _render(seconds: float, sample: Callable) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var frames := int(seconds * RATE)
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	var low := 0.0
	for i in frames:
		var noise := rng.randf_range(-1.0, 1.0)
		low += (noise - low) * 0.12
		var value: float = sample.call(float(i) / RATE, noise, low)
		bytes.encode_s16(i * 2, int(clampf(value, -1.0, 1.0) * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	return stream
