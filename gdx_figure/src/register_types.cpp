#include <gdextension_interface.h>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/defs.hpp>
#include <godot_cpp/godot.hpp>
#include "figure_bones.h"
#include "figure_cloth.h"
#include "figure_sculptor.h"

using namespace godot;

static void init_figure(ModuleInitializationLevel p_level) {
	if (p_level == MODULE_INITIALIZATION_LEVEL_SCENE) {
		GDREGISTER_CLASS(FigureSculptor);
		GDREGISTER_CLASS(FigureCloth);
		GDREGISTER_CLASS(FigureBones);
	}
}
static void done_figure(ModuleInitializationLevel p_level) {}

extern "C" GDExtensionBool GDE_EXPORT realm_figure_init(GDExtensionInterfaceGetProcAddress p_get_proc_address, const GDExtensionClassLibraryPtr p_library, GDExtensionInitialization *r_initialization) {
	GDExtensionBinding::InitObject init_obj(p_get_proc_address, p_library, r_initialization);
	init_obj.register_initializer(init_figure);
	init_obj.register_terminator(done_figure);
	init_obj.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return init_obj.init();
}
