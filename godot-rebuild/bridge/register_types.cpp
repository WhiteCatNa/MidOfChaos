#include "tide_game_bridge.hpp"
#include <godot_cpp/godot.hpp>
#include <godot_cpp/core/class_db.hpp>
using namespace godot;
void initialize_tide(ModuleInitializationLevel level){if(level==MODULE_INITIALIZATION_LEVEL_SCENE)ClassDB::register_class<TideGameBridge>();}
void uninitialize_tide(ModuleInitializationLevel){}
extern "C" {
GDExtensionBool GDE_EXPORT tide_library_init(GDExtensionInterfaceGetProcAddress address,GDExtensionClassLibraryPtr library,GDExtensionInitialization* initialization){
  GDExtensionBinding::InitObject init(address,library,initialization);
  init.register_initializer(initialize_tide);init.register_terminator(uninitialize_tide);init.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);return init.init();
}}
