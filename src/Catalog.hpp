#pragma once

#include "Content.hpp"

namespace tide {

struct CropDef {
  CropId id = CropId::None;
  Season season = Season::Spring;
  bool anySeason = false;
  bool giant = false;
  int days = 4;
  ItemId seed = ItemId::None;
  ItemId harvest = ItemId::None;
  int sell = 0;
  const char* name = "";
};

const ItemInfo& CatalogItem(ItemId id);
int CropCount();
int CropsInSeason(Season s);
bool CropGrowsIn(CropId c, Season s);
bool CropCanGiant(CropId c);
int CropDays(CropId c);
const CropDef& GetCropDef(CropId c);

bool NpcCanMarry(NpcId id);
int NpcBirthdayDay(NpcId id);
GiftTaste TasteOf(NpcId id, ItemId gift);
int FurnitureCount();
int RecipeTargetCount();

bool IsCropHarvestItem(ItemId id);
bool IsAnimalProductItem(ItemId id);
bool IsArtisanItem(ItemId id);
bool IsFishItem(ItemId id);
bool IsMetalBarItem(ItemId id);
bool IsArtifactItem(ItemId id);
bool IsMineralItem(ItemId id);

struct FishDef {
  const char* name = "";
  Season season = Season::Spring;
  bool anySeason = false;
  int index = 0;
  int hour0 = 0;
  int hour1 = 24;
  int t0 = 0;
  int t1 = 1440;
  int weatherMask = 0x1f;
  FishSpotKind spot = FishSpotKind::Ocean;
  int difficulty = 20;
  int behavior = 0;
  bool legendary = false;
  bool rainOnly = false;
  bool sunOnly = false;
};

const FishDef& FishOf(int index);
bool FishAvailable(int index, const Clock& c, Weather w, FishSpotKind spot);
bool FishAvailable(const FishDef& f, Season s, float minute, Weather w, FishSpotKind spot);
int LegendFishIndex(int n);

void AppendGeneratedRecipes(std::vector<Recipe>& out);
void AppendGeneratedJournal(std::vector<JournalPage>& out);

const char* RodTierDisplay(int toolTier);

int SprinklerReach(int tier);
void SprinklerOffsets(int tier, int* dx, int* dy, int* n);
int FestivalDayCount();
int PlantableCropCount();
ItemId ProcessKeg(ItemId in);
ItemId ProcessJar(ItemId in);
bool IsFruitOrBerry(ItemId in);
Season FruitTreeSeason(int index);
ItemId SapOfTree(int sapKind);
int FarmLayoutTillable(FarmLayout layout);
bool FarmLayoutAllowsSprinkler(FarmLayout layout);
bool FarmLayoutNightMonsters(FarmLayout layout);
int FarmLayoutFishBonus(FarmLayout layout);
int FarmLayoutForageBonus(FarmLayout layout);
int FarmLayoutOreBonus(FarmLayout layout);
bool CropIsFlower(CropId c);
const char* MovieTitle(Season s);
int AnimalMoodDelta(bool fed, bool petted, bool grazed);
ItemId HoneyForFlower(bool hasFlower);
ItemId AnimalProductOf(AnimalKind k, int mood);
int NamedItemCount();
int GiftBoostForTaste(GiftTaste t, bool birthday);
int LegendFishCount();
int FishCount();
int CatalogRecipeCount();
float WeaponSpeedMul(ItemId id);
float WeaponRangeMul(ItemId id);

}  // namespace tide
