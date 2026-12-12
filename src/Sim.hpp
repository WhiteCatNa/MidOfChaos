#pragma once

#include "Types.hpp"

#include <string>
#include <utility>
#include <vector>

namespace tide {

struct Clock {
  int year = 1;
  int day = 1;       // 1..kDaysPerYear
  float minute = 6 * 60.f;
};

int AbsoluteDay(const Clock& c);
double AbsoluteMinutes(const Clock& c);
Season GetSeason(int day);
const char* SeasonName(Season s);
const char* SeasonName(int day);
const char* DayPartName(float minute);
const char* ShichenName(float minute);
std::string FormatClock(const Clock& c);
std::string FormatClockShort(const Clock& c);

struct TideInfo {
  float height = 0.5f;  // 0 dry flats .. 1 full flood
  TidePhase phase = TidePhase::High;
  float minutesToNextLow = 0;
  float minutesToNextHigh = 0;
  bool flatsWalkable = false;
  bool deepExposed = false;
  bool typhoonSurge = false;
};

float RawTideHeight(double absMinutes);
TideInfo ComputeTide(const Clock& c, Weather weather);
const char* TidePhaseName(TidePhase p);
const char* TideHint(const TideInfo& t);

// Next low after 06:00 on each of the next `daysAhead` calendar days
// (promoted to that day's deepest spring-tide low if one occurs outside 06:00+).
struct TideLowMark {
  int year = 1;
  int day = 1;
  int minuteOfDay = 0;
};
constexpr float kSpringTideLowThreshold = 0.085f;
std::vector<TideLowMark> ForecastLows(const Clock& from, int daysAhead = 3);
float TideLowHeight(const TideLowMark& m);
bool IsSpringTideLow(const TideLowMark& m);
std::string FormatTideLow(const TideLowMark& m);

struct DayForecast {
  Weather weather = Weather::Clear;
  Weather tomorrow = Weather::Clear;
  bool swallowsLow = false;
  bool chenFishes = true;
  int dawnTone = 0;  // 0 gold, 1 pale, 2 gray-green, 3 bruise-purple
  int luck = 0;      // -2 .. +2
};

DayForecast ForecastForDay(uint64_t worldSeed, int year, int day);
const char* WeatherName(Weather w);
const char* DawnOmenText(const DayForecast& f);

std::pair<float, bool> NextExtremum(double fromAbs, bool wantHigh, int maxScanMin = 18 * 60);

int ItemFreshnessDays(ItemId id, int caughtDay, int today);
enum class ZhenSaleStatus { Empty, Accepted, NotBought, NotFresh };
ZhenSaleStatus ZhenSaleStatusFor(ItemId id, int caughtDay, int today, int count = 1);
const char* ZhenSaleStatusKey(ZhenSaleStatus status);
const char* ZhenSaleStatusText(ZhenSaleStatus status);
bool ZhenAccepts(ItemId id, int caughtDay, int today);
bool IsSeafood(ItemId id);
bool IsFishItem(ItemId id);
bool IsGift(ItemId id);
bool ShopKeepsItem(ItemId id);

}  // namespace tide
