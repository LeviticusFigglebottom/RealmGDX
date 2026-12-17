#include <gdextension_interface.h>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/defs.hpp>
#include <godot_cpp/godot.hpp>
#include "voxel_volume.h"
#include "web_view.h"
#include "voxel_liquid.h"
#include "voxel_conditions.h"
#include "matter_sim.h"
#include "voxel_world.h"
#include "realm_threads.h"
#include "matter_remesh.h"
#include "voxel_mover.h"
#include "voxel_jobs.h"
#include "terrain_streamer.h"
#include "nav/voxel_nav.h"
#include "region/region_kernel.h"

using namespace godot;

static void initialize_realm(ModuleInitializationLevel p_level) {
	if (p_level != MODULE_INITIALIZATION_LEVEL_SCENE) return;
	GDREGISTER_CLASS(VoxelVolume);
	GDREGISTER_CLASS(VoxelLiquid);
	GDREGISTER_CLASS(VoxelConditions);
	GDREGISTER_CLASS(WebView);
	GDREGISTER_CLASS(MatterSim);
	GDREGISTER_CLASS(VoxelWorld);
	GDREGISTER_CLASS(RealmThreads);
	GDREGISTER_CLASS(MatterRemesher);
	GDREGISTER_CLASS(VoxelMover);
	GDREGISTER_CLASS(VoxelCollisionJob);
	GDREGISTER_CLASS(TerrainStreamer);
	GDREGISTER_CLASS(PrefabCache);
	GDREGISTER_CLASS(VoxelNav);
	GDREGISTER_CLASS(RegionKernel);
}
static void uninitialize_realm(ModuleInitializationLevel p_level) {}

extern "C" GDExtensionBool GDE_EXPORT realm_voxel_init(GDExtensionInterfaceGetProcAddress p_get_proc_address, const GDExtensionClassLibraryPtr p_library, GDExtensionInitialization *r_initialization) {
	GDExtensionBinding::InitObject init_obj(p_get_proc_address, p_library, r_initialization);
	init_obj.register_initializer(initialize_realm);
	init_obj.register_terminator(uninitialize_realm);
	init_obj.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return init_obj.init();
}
