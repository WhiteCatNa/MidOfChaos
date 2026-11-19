#pragma once

#include "Sim.hpp"
#include "Geometry.hpp"

#include <array>
#include <string>
#include <vector>

namespace tide {

struct ItemInfo {
  ItemId id;
  const char* name;
  const char* desc;
  int sellPrice;
};

struct Recipe {
  ItemId result;
  const char* name;
  const char* desc;
  std::array<ItemId, 3> need{};
  std::array<int, 3> qty{};
  bool grandma = false;
  Season season = Season::Spring;
  bool anySeason = true;
  BuffId buff = BuffId::None;
  int buffMin = 0;
  bool plated = false;
};

struct CraftRecipe {
  ItemId result;
  const char* name;
  const char* desc;
  std::array<ItemId, 3> need{};
  std::array<int, 3> qty{};
};

struct JournalPage {
  const char* title;
  const char* body;
  Flag unlock = Flag::FirstForage;
  bool startUnlocked = false;
};

struct Place {
  const char* name;
  Vec2 pos;
  float radius;
};

struct FishSpotDef {
  Scene scene;
  Place place;
  FishSpotKind water;
};

// Interaction, simulation, rendering and automation share these landmarks.
const std::vector<FishSpotDef>& FishSpots(LayoutId layout = kCurrentLayoutId);
FishSpotKind FishWaterAt(Scene scene, Vec2 pos, LayoutId layout = kCurrentLayoutId);

const ItemInfo& GetItem(ItemId id);
const char* ItemName(ItemId id);
int SellPrice(ItemId id, int freshnessDays, int quality = 0);

const Recipe* Recipes(int* count);
const CraftRecipe* CraftRecipes(int* count);
const JournalPage* JournalPages(int* count);

const char* NpcName(NpcId id);
const char* NpcRole(NpcId id);
Vec2 NpcHome(NpcId id, LayoutId layout = kCurrentLayoutId);
Vec2 NpcPlaceAt(NpcId id, const Clock& c, const DayForecast& f, bool lowTide, uint64_t flags, LayoutId layout = kCurrentLayoutId);
bool NpcInTown(NpcId id, Season season);

struct Line {
  const char* speaker;
  const char* text;
};

std::vector<Line> TalkLines(NpcId id, const Clock& c, const DayForecast& f, int relation,
                            uint64_t flags, bool giftedJustNow, ItemId gift);
ItemId PreferredGift(NpcId id);
int GiftRelationBoost(NpcId id, ItemId gift);

Place ShopRect(LayoutId layout = kCurrentLayoutId);
Place HomeRect(LayoutId layout = kCurrentLayoutId);
Place RestaurantRect(LayoutId layout = kCurrentLayoutId);
Place BoatyardRect(LayoutId layout = kCurrentLayoutId);
Place LabRect(LayoutId layout = kCurrentLayoutId);
Place DikeSit(LayoutId layout = kCurrentLayoutId);
Place ShellBed(LayoutId layout = kCurrentLayoutId);
Place StovePlace(LayoutId layout = kCurrentLayoutId);
Place BedPlace(LayoutId layout = kCurrentLayoutId);
Place JournalPlace(LayoutId layout = kCurrentLayoutId);
Place StrangePlantSpot(LayoutId layout = kCurrentLayoutId);
Place QuestBoardPlace(LayoutId layout = kCurrentLayoutId);
Place ShippingBinPlace(LayoutId layout = kCurrentLayoutId);
Place FestivalStallPlace(LayoutId layout = kCurrentLayoutId);
Place BoatDock(LayoutId layout = kCurrentLayoutId);
Place MineEntrance(LayoutId layout = kCurrentLayoutId);
Place CoopRect(LayoutId layout = kCurrentLayoutId);
Place BarnRect(LayoutId layout = kCurrentLayoutId);
Place SmithRect(LayoutId layout = kCurrentLayoutId);
Place CarpenterRect(LayoutId layout = kCurrentLayoutId);
Place SaloonRect(LayoutId layout = kCurrentLayoutId);
Place HallRect(LayoutId layout = kCurrentLayoutId);
Place MuseumRect(LayoutId layout = kCurrentLayoutId);
Place GreenhouseRect(LayoutId layout = kCurrentLayoutId);
Place FishSpotPlace(LayoutId layout = kCurrentLayoutId);
Place FishPondPlace(LayoutId layout = kCurrentLayoutId);
Place TravelCartPlace(LayoutId layout = kCurrentLayoutId);
Place HorsePlace(LayoutId layout = kCurrentLayoutId);
Place ScarecrowPlace(LayoutId layout = kCurrentLayoutId);
Place HutchRect(LayoutId layout = kCurrentLayoutId);
Place InteriorBed();
Place InteriorStove();
Place InteriorJournal();
Place InteriorDoor();
Place InteriorCounter();
Place InteriorCraft();
Place InteriorChest();
Place InteriorPet();
Place InteriorChild();
Place InteriorAnvil();
Place InteriorDesk();
Place InteriorWoodPile();
Place InteriorBar();
Place InteriorBundle();
Place InteriorMuseum();
Place InteriorMuseumMineral();
Place InteriorLadder();
Place InteriorCellarDoor();
Place InteriorHutchPen();
Place InteriorCask(int i);
Vec2 InteriorSpawn(Scene s);
Vec2 FarmCellPos(int col, int row, LayoutId layout = kCurrentLayoutId);
Vec2 GhCellPos(int col, int row);
// Island plots: 4x3 in the lower-left of the island room, clear of the NPCs,
// the fire-reef door, the walnut bush and the exit.
Vec2 IslandFarmCellPos(int i);
Vec2 FruitTreePos(int i, LayoutId layout = kCurrentLayoutId);
int HeartsOf(int relation);
Season CropSeasonOf(CropId c);
ItemId CropSeedOf(CropId c);
ItemId CropHarvestOf(CropId c);
CropId CropFromSeed(ItemId id);
const char* CropName(CropId c);
const char* QuestKindName(QuestKind k);
const char* ProfessionName(SkillId id, bool ten, int branch);
const char* HeartEventText(NpcId id, int hearts);

bool CanMarry(NpcId id);
bool NpcIsMale(NpcId id);
int NpcBirthdayDay(NpcId id);
GiftTaste GiftTasteOf(NpcId id, ItemId gift);
bool CropAnySeason(CropId c);
bool CropCanGiant(CropId c);
int SeasonalCropCount();
const char* AnimalName(AnimalKind k);
const char* AchievementName(int id);
const char* LostBookTitle(int i);
const char* LostBookReadingTitle(int i);
const char* LostBookReadingText(int i);
const char* SecretNoteHint(int i);
const char* SecretNoteReadingTitle(int i);
const char* SecretNoteReadingText(int i);
const char* SecretNoteReadingObservation(int i);
const char* FurnitureName(int i);
const char* FarmLayoutName(FarmLayout l);
FishSpotKind FishSpotOfPlace(int place);
int FishSpeciesCount();
ItemId FishItem(int species);
const char* FishName(int species);
bool FishIsLegend(int species);
Season FishSeason(int species);
int FishHourMin(int species);
int FishHourMax(int species);
bool FishNeedsRain(int species);
bool FishNeedsSun(int species);
FishSpotKind FishLocation(int species);
int FishDifficulty(int species);
int LegendIndex(int species);
void FillGeneratedItem(ItemId id, ItemInfo& out);
bool IsArtifact(ItemId id);
bool IsMineral(ItemId id);
bool IsFishItem(ItemId id);
bool IsArtisan(ItemId id);
bool IsAnimalProduct(ItemId id);
bool IsCropHarvest(ItemId id);
bool IsCookFood(ItemId id);
WeaponKind WeaponKindOf(ItemId id);
int ExtraRecipeCount();
const Recipe* ExtraRecipes();
const ItemInfo& LookupNamedExtra(ItemId id);

void AllContentStrings(std::vector<const char*>& out);

const char* IntroLetter();
const char* MobName(MobKind kind);
constexpr int kMineStoryCount = 8;
const char* MineStoryTitle(int chapter);
const char* MineStoryText(int chapter);
const char* TitlePoem();

}  // namespace tide
