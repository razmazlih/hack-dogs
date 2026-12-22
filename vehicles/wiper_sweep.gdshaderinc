// The arc runs in windscreen coordinates (across the pane, up the rake).
// Both the blade mesh and the water film use the same phase and pivots.
uniform vec4 windscreen; // base Z, depth, lower half-width, upper half-width
uniform float phase = 0.0;
const float SWEEP_TIME = 1.66;
const float PERIOD = 2.58;
const float REST_ANGLE = 0.036;
const float TRAVEL = 1.50;

float span(float t) {
	return mix(windscreen.z, windscreen.w, t) + 0.021 * sin(PI * t);
}

vec2 spindle(float side) {
	return vec2(-0.86 + 0.87 * side, 0.071);
}
