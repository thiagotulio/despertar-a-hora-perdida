shader_type spatial;
// Pele e rosto: nao recebem sombra (o cabelo nao risca o rosto), como em anime.
render_mode cull_back, shadows_disabled;

#include "res://shaders/toon_core.gdshaderinc"
