shader_type canvas_item;

// Degradê em faixas duras para o preenchimento do ArcadeLabel. Só o
// preenchimento (pintado em branco puro pelo LabelSettings) recebe o degradê;
// contorno e sombra mantêm a cor deles. As faixas mudam só entre linhas de
// pixel da fonte, então a borda entre cores é sempre reta e nítida.

uniform vec4 band_0 : source_color = vec4(1.0);
uniform vec4 band_1 : source_color = vec4(1.0);
uniform vec4 band_2 : source_color = vec4(1.0);
uniform vec4 band_3 : source_color = vec4(1.0);
// Fim das faixas 0, 1 e 2, em fração da altura da maiúscula.
uniform vec3 band_ends = vec3(1.0, 1.0, 1.0);

// Medidas em px locais do Label (preenchidas pelo ArcadeLabel).
uniform float cap_top = 0.0;
uniform float cap_height = 32.0;
uniform float row_height = 4.0;
uniform float line_stride = 0.0;

varying float local_y;

void vertex() {
	local_y = VERTEX.y;
}

void fragment() {
	if (COLOR.r > 0.99 && COLOR.g > 0.99 && COLOR.b > 0.99) {
		float y = local_y - cap_top;
		if (line_stride > 0.0) {
			// Texto em várias linhas: cada linha recomeça o degradê.
			float above = (line_stride - cap_height) * 0.5;
			y = mod(y + above, line_stride) - above;
		}
		float rows = max(floor(cap_height / row_height + 0.5), 1.0);
		float t = clamp((floor(y / row_height) + 0.5) / rows, 0.0, 1.0);
		vec3 color = band_0.rgb;
		if (t >= band_ends.x) color = band_1.rgb;
		if (t >= band_ends.y) color = band_2.rgb;
		if (t >= band_ends.z) color = band_3.rgb;
		COLOR = vec4(color, COLOR.a);
	}
}
