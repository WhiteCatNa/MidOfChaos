#pragma once
#include "World.hpp"
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/vector2.hpp>
#include <godot_cpp/variant/array.hpp>

class TideGameBridge : public godot::RefCounted {
  GDCLASS(TideGameBridge, godot::RefCounted)
  tide::World world_;
  std::string save_path_;
  bool owns_save_ = false;
  std::string owned_save_contents_;
  std::string pending_save_contents_;
  int64_t save_request_sequence_ = 0;
  int64_t pending_save_token_ = 0;
  int active_npc_ = -1;
  bool trade_open_ = false;
  int museum_cabinet_ = -1;
  int64_t museum_selected_item_ = -1;
  bool geode_open_ = false;
  int64_t museum_revision_sequence_ = 0, museum_revision_ = 0;
  std::array<tide::InvSlot, tide::kInvSlots> museum_inventory_{};
  std::array<tide::ItemId, tide::kMuseumSlots> museum_items_{};
  int museum_count_ = 0;
  bool museum_fingerprint_valid_ = false;
  bool museum_context_valid() const;
  bool museum_fingerprint_matches() const;
  bool museum_refresh_revision();
  int trade_kind_ = -1;
  int64_t fishing_token_sequence_ = 0, fishing_token_ = 0, fishing_epoch_ = 0;
  bool fishing_busy() const;
  godot::Dictionary fishing_response(const tide::FishingResult& value) const;
  godot::Dictionary fishing_error(tide::FishingCode code, const char* message) const;
  bool fishing_token_valid(int64_t token) const;
  int64_t animal_epoch_ = 0;
  int selected_animal_area_ = -1;
  int selected_animal_index_ = -1;
  bool supported_scene(tide::Scene scene) const;
  bool npc_near(int index) const;
  bool npc_visible(int index) const;
  tide::Interactable query(tide::Vec2 position) const;
  godot::Dictionary dialog_for(int index, const std::vector<tide::Line>& lines);
  godot::Dictionary social_data(int index) const;
  godot::Dictionary result(bool ok, const std::string& message) const;
  int item_icon(tide::ItemId id) const;
  float movement_speed() const;
  bool can_traverse(godot::Vector2 from, godot::Vector2 to) const;
  void move_step(godot::Vector2 step, godot::Vector2 facing);
  godot::Dictionary commit_save();
 protected:
  static void _bind_methods();
 public:
  TideGameBridge();
  void new_game(int64_t seed);
  void set_save_path(const godot::String& path);
  void tick(double delta);
  bool can_walk(godot::Vector2 at) const;
  void move(godot::Vector2 direction, double delta);
  double move_towards(godot::Vector2 target, double delta);
  godot::Dictionary snapshot() const;
  godot::Dictionary interact();
  godot::Dictionary museum_data(int64_t selected_item_id);
  godot::Dictionary museum_donate(int64_t item_id, int64_t revision);
  void museum_close();
  godot::Dictionary geode_data() const;
  godot::Dictionary open_geode();
  godot::Dictionary fishing_data() const;
  godot::Dictionary fishing_begin(int64_t spot_index);
  godot::Dictionary fishing_step(int64_t session_id, int64_t axis, double delta);
  godot::Dictionary fishing_confirm(int64_t session_id);
  godot::Dictionary fishing_cancel(int64_t session_id);
  godot::Dictionary fishing_pause(int64_t session_id);
  godot::Dictionary fishing_resume(int64_t session_id);
  godot::Dictionary husbandry_data() const;
  godot::Dictionary pet_animal(int64_t index);
  godot::Dictionary let_out_animals();
  godot::Dictionary bring_in_animals();
  godot::Dictionary nearby_animal_targets(int64_t offset, int64_t limit) const;
  godot::Dictionary animal_select(int64_t area, int64_t index, int64_t epoch);
  godot::Dictionary animal_action(int64_t area, int64_t index, int64_t epoch, const godot::String& action);
  godot::Array path_to(godot::Vector2 at) const;
  godot::Dictionary query_at(godot::Vector2 at) const;
  godot::Array recipe_list() const;
  godot::Dictionary cook(int64_t index);
  godot::Array craft_list() const;
  godot::Dictionary craft(int64_t index);
  godot::Dictionary seed_cart() const;
  godot::Dictionary buy_seed();
  godot::Dictionary fishing_supply_offers() const;
  godot::Dictionary buy_fishing_supply(int64_t offer_id, int64_t revision);
  godot::Dictionary elevator_data() const;
  godot::Dictionary take_elevator(int64_t floor);
  godot::Dictionary equip_slot(int64_t slot);
  godot::Array quest_list() const;
  godot::Dictionary journal_data() const;
  godot::Dictionary quest_action(int64_t index);
  godot::Dictionary select_hotbar(int64_t slot);
  godot::Dictionary swap_slot(int64_t slot);
  godot::Dictionary sell(int64_t kind);
  godot::Dictionary gift(int64_t npc);
  godot::Dictionary date(int64_t npc);
  godot::Dictionary propose(int64_t npc);
  godot::Dictionary claim_festival();
  godot::Dictionary sleep_preview(int64_t kind) const;
  godot::Dictionary sleep(int64_t kind);
  godot::Dictionary save_game();
  godot::Dictionary confirm_save(int64_t token);
  void cancel_pending_save();
  godot::Dictionary load_game();
  void close_interaction();
};
