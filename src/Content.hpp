#pragma once

#include "Sim.hpp"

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
const std::vector<FishSpotDef>& FishSpots();
FishSpotKind FishWaterAt(Scene scene, Vec2 pos);

const ItemInfo& GetItem(ItemId id);
const char* ItemName(ItemId id);
int SellPrice(ItemId id, int freshnessDays, int quality = 0);

const Recipe* Recipes(int* count);
const CraftRecipe* CraftRecipes(int* count);
const JournalPage* JournalPages(int* count);

const char* NpcName(NpcId id);
const char* NpcRole(NpcId id);
Vec2 NpcHome(NpcId id);
Vec2 NpcPlaceAt(NpcId id, const Clock& c, const DayForecast& f, bool lowTide, uint64_t flags);
bool NpcInTown(NpcId id, Season season);

struct Line {
  const char* speaker;
  const char* text;
};

std::vector<Line> TalkLines(NpcId id, const Clock& c, const DayForecast& f, int relation,
                            uint64_t flags, bool giftedJustNow, ItemId gift);
ItemId PreferredGift(NpcId id);
int GiftRelationBoost(NpcId id, ItemId gift);

Place ShopRect();
Place HomeRect();
Place RestaurantRect();
Place BoatyardRect();
Place LabRect();
Place DikeSit();
Place ShellBed();
Place StovePlace();
Place BedPlace();
Place JournalPlace();
Place StrangePlantSpot();
Place QuestBoardPlace();
Place ShippingBinPlace();
Place FestivalStallPlace();
Place BoatDock();
Place MineEntrance();
Place CoopRect();
Place BarnRect();
Place SmithRect();
Place CarpenterRect();
Place SaloonRect();
Place HallRect();
Place MuseumRect();
Place GreenhouseRect();
Place FishSpotPlace();
Place FishPondPlace();
Place TravelCartPlace();
Place HorsePlace();
Place ScarecrowPlace();
Place HutchRect();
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
Vec2 FarmCellPos(int col, int row);
Vec2 GhCellPos(int col, int row);
// Island plots: 4x3 in the lower-left of the island room, clear of the NPCs,
// the fire-reef door, the walnut bush and the exit.
Vec2 IslandFarmCellPos(int i);
Vec2 FruitTreePos(int i);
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
