shader_type spatial;
// 6.0: kabin üst gövdesi (iç mekânlı araçlar): direkler/tavan boya, camlar saydam
render_mode blend_mix, depth_draw_always, cull_disabled;
#define GLASS_PASS
#include "res://shaders/car_paint.gdshaderinc"
