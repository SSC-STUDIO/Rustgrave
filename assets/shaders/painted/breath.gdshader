shader_type canvas_item;
// Free fabric edges move, the pivot and crossbar are fixed.
uniform float cycle;
void vertex() {
    VERTEX.x += (sin(TIME*1.52+UV.y*4.+cycle)+.42*sin(TIME*2.66+cycle))*UV.y*UV.y*12.;
}
