uniform float phase;

float flare(float time) {
	float t = time + phase;
	float age = mod(t, 6.8 + phase * 0.6);
	float flicker = 0.12 + 0.045*sin(t*9.0) + 0.03*sin(t*15.0);
	return flicker + smoothstep(0.0,0.11,age) * exp(-max(age-0.11,0.0)*3.2);
}
