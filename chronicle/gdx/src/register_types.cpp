#include <gdextension_interface.h>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/defs.hpp>
#include <godot_cpp/godot.hpp>
#include "chronicle_gd.h"

using namespace godot;

static void initialize_chronicle(ModuleInitializationLevel p_level) {
    if (p_level != MODULE_INITIALIZATION_LEVEL_SCENE) return;
    GDREGISTER_CLASS(Chronicle);
    GDREGISTER_CLASS(ChronicleView);
}
static void uninitialize_chronicle(ModuleInitializationLevel) {}

extern "C" GDExtensionBool GDE_EXPORT chronicle_init(GDExtensionInterfaceGetProcAddress p_get_proc_address, const GDExtensionClassLibraryPtr p_library,
                                                     GDExtensionInitialization* r_initialization) {
    GDExtensionBinding::InitObject init_obj(p_get_proc_address, p_library, r_initialization);
    init_obj.register_initializer(initialize_chronicle);
    init_obj.register_terminator(uninitialize_chronicle);
    init_obj.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
    return init_obj.init();
}
