#include "Sim.hpp"
#include "Content.hpp"

#include <cmath>
#include <cstdint>
#include <cstdio>
#include <limits>

namespace tide {
namespace {

constexpr double kPi = 3.14159265358979323846;
constexpr double kM2Freq = 2.0 * kPi / kM2Minutes;
constexpr double kS2Freq = 2.0 * kPi / kS2Minutes;
constexpr double kN2Freq = 2.0 * kPi / kN2Minutes;

int WrapDay(int day) {
  while (day > kDaysPerYear) day -= kDaysPerYear;
  while (day < 1) day += kDaysPerYear;
  return day;
}

// Shared scan used by ComputeTide: finds next low/high in one pass.
// Returns {lowDt, highDt}. Exactly matches the per-wantHigh scan
// (step 4, same thresholds) but halves RawTideHeight calls.
inline std::pair<float, float> ComputeNextPair(double fromAbs, int maxScanMin);

}  // namespace

int AbsoluteDay(const Clock& c) {
  return (c.year - 1) * kDaysPerYear + (c.day - 1);
}

double AbsoluteMinutes(const Clock& c) {
  return static_cast<double>(AbsoluteDay(c)) * kMinutesPerDay + static_cast<double>(c.minute);
}

Season GetSeason(int day) {
  const int d = WrapDay(day);
  if (d <= kDaysPerSeason) return Season::Spring;
  if (d <= kDaysPerSeason * 2) return Season::Summer;
  if (d <= kDaysPerSeason * 3) return Season::Autumn;
  return Season::Winter;
}

const char* SeasonName(Season s) {
  switch (s) {
    case Season::Spring: return "春";
    case Season::Summer: return "夏";
    case Season::Autumn: return "秋";
    case Season::Winter: return "冬";
  }
  return "";
}

const char* SeasonName(int day) { return SeasonName(GetSeason(day)); }

namespace {
int NormalizeMinute(float minute) {
  if (!std::isfinite(minute)) return 0;
  const double wrapped = std::fmod(static_cast<double>(minute), static_cast<double>(kMinutesPerDay));
  int m = static_cast<int>(wrapped);
  if (m < 0) m += kMinutesPerDay;
  return ClampInt(m, 0, kMinutesPerDay - 1);
}
}  // namespace

const char* DayPartName(float minute) {
  const int m = NormalizeMinute(minute);
  if (m < 5 * 60) return "夜里";
  if (m < 8 * 60) return "清晨";
  if (m < 11 * 60) return "上午";
  if (m < 13 * 60) return "正午";
  if (m < 17 * 60) return "午后";
  if (m < 19 * 60) return "傍晚";
  if (m < 22 * 60) return "夜里";
  return "深夜";
}

const char* ShichenName(float minute) {
  static const char* kNames[] = {"子", "丑", "寅", "卯", "辰", "巳",
                                 "午", "未", "申", "酉", "戌", "亥"};
  const int m = NormalizeMinute(minute);
  const int idx = ((m + 60) / 120) % 12;
  return kNames[idx];
}

std::string FormatClock(const Clock& c) {
  const int m = NormalizeMinute(c.minute);
  const int hh = m / 60;
  const int mm = m % 60;
  char buf[96];
  std::snprintf(buf, sizeof(buf), "第%d年 · %s · 第%d日  %s时 %s  %02d:%02d", c.year,
                SeasonName(c.day), ((c.day - 1) % kDaysPerSeason) + 1, ShichenName(c.minute),
                DayPartName(c.minute), hh, mm);
  return buf;
}

std::string FormatClockShort(const Clock& c) {
  const int m = NormalizeMinute(c.minute);
  char buf[48];
  std::snprintf(buf, sizeof(buf), "%s%d日 %02d:%02d", SeasonName(c.day),
                ((c.day - 1) % kDaysPerSeason) + 1, m / 60, m % 60);
  return buf;
}

float RawTideHeight(double absMinutes) {
  // Cache exact last t (saves the duplicate Raw(abs) between ComputeTide
  // and the start of NextExtremum's scan). Frequency form avoids divisions.
  static double lastT = std::numeric_limits<double>::quiet_NaN();
  static float lastH = 0.5f;
  if (absMinutes == lastT) return lastH;
  const double t = absMinutes + kTidePhaseOffset;
  const double m2 = std::sin(t * kM2Freq);
  const double s2 = std::sin(t * kS2Freq);
  const double n2 = std::sin(t * kN2Freq);
  double h = 0.50 + 0.33 * m2 + 0.11 * s2 + 0.06 * n2;
  if (h < 0.02) h = 0.02;
  if (h > 0.98) h = 0.98;
  lastT = absMinutes;
  lastH = static_cast<float>(h);
  return lastH;
}

namespace {
inline std::pair<float, float> ComputeNextPair(double fromAbs, int maxScanMin) {
  float prev = RawTideHeight(fromAbs);
  float prevD = RawTideHeight(fromAbs + 2.0) - prev;
  float nextLow = static_cast<float>(maxScanMin);
  float nextHigh = static_cast<float>(maxScanMin);
  bool foundLow = false, foundHigh = false;
  for (int dt = 4; dt <= maxScanMin; dt += 4) {
    const float h = RawTideHeight(fromAbs + dt);
    const float d = h - RawTideHeight(fromAbs + dt - 2.0);
    if (!foundHigh && prevD > 0 && d <= 0 && prev > 0.55f) {
      nextHigh = static_cast<float>(dt);
      foundHigh = true;
    }
    if (!foundLow && prevD < 0 && d >= 0 && prev < 0.45f) {
      nextLow = static_cast<float>(dt);
      foundLow = true;
    }
    if (foundLow && foundHigh) break;
    prev = h;
    prevD = d;
  }
  return {nextLow, nextHigh};
}
}  // namespace

std::pair<float, bool> NextExtremum(double fromAbs, bool wantHigh, int maxScanMin) {
  // Single-want path: keep exact step-4 semantics, reuse frequency-optimized Raw.
  float prev = RawTideHeight(fromAbs);
  float prevD = RawTideHeight(fromAbs + 2.0) - prev;
  for (int dt = 4; dt <= maxScanMin; dt += 4) {
    const float h = RawTideHeight(fromAbs + dt);
    const float d = h - RawTideHeight(fromAbs + dt - 2.0);
    const bool peak = wantHigh && prevD > 0 && d <= 0 && prev > 0.55f;
    const bool trough = !wantHigh && prevD < 0 && d >= 0 && prev < 0.45f;
    if (peak || trough) return {static_cast<float>(dt), wantHigh};
    prev = h;
    prevD = d;
  }
  return {static_cast<float>(maxScanMin), wantHigh};
}

TideInfo ComputeTide(const Clock& c, Weather weather) {
  const double abs = AbsoluteMinutes(c);
  // Bucket cache: World::Tick calls ComputeTide every frame (~15 frames per
  // integer minute). Reuse the expensive NextExtremum scan when we stay
  // inside the same minute bucket and away from a turning point.
  static int64_t lastBucket = INT64_MIN;
  static Weather lastWeather = Weather::Clear;
  static TideInfo lastInfo{};
  static double lastAbs = 0;
  static bool hasCache = false;
  int64_t bucket = static_cast<int64_t>(std::floor(abs + 1e-9));
  if (hasCache && bucket == lastBucket && weather == lastWeather) {
    double delta = abs - lastAbs;
    float adjLow = lastInfo.minutesToNextLow - static_cast<float>(delta);
    float adjHigh = lastInfo.minutesToNextHigh - static_cast<float>(delta);
    // Near a turning point the quantized dt matters; fall through to exact scan.
    if (adjLow > 6.0f && adjHigh > 6.0f && delta >= 0 && delta < 1.5) {
      const float h = RawTideHeight(abs);
      const float hSoon = RawTideHeight(abs + 8.0);
      TidePhase ph;
      if (hSoon > h + 0.002f) ph = (h > 0.62f) ? TidePhase::High : TidePhase::Rising;
      else if (hSoon < h - 0.002f) ph = (h < 0.38f) ? TidePhase::Low : TidePhase::Falling;
      else ph = (h > 0.5f) ? TidePhase::High : TidePhase::Low;
      TideInfo info = lastInfo;
      info.height = h;
      info.phase = ph;
      info.minutesToNextLow = adjLow;
      info.minutesToNextHigh = adjHigh;
      info.typhoonSurge = (weather == Weather::Typhoon);
      info.flatsWalkable = !info.typhoonSurge && h < 0.47f;
      info.deepExposed = !info.typhoonSurge && h < 0.30f;
      return info;
    }
  }

  TideInfo info;
  const float h = RawTideHeight(abs);
  const float hSoon = RawTideHeight(abs + 8.0);
  info.height = h;
  if (hSoon > h + 0.002f) info.phase = (h > 0.62f) ? TidePhase::High : TidePhase::Rising;
  else if (hSoon < h - 0.002f) info.phase = (h < 0.38f) ? TidePhase::Low : TidePhase::Falling;
  else info.phase = (h > 0.5f) ? TidePhase::High : TidePhase::Low;

  auto pr = ComputeNextPair(abs, 18 * 60);
  info.minutesToNextLow = pr.first;
  info.minutesToNextHigh = pr.second;
  info.typhoonSurge = (weather == Weather::Typhoon);
  info.flatsWalkable = !info.typhoonSurge && h < 0.47f;
  info.deepExposed = !info.typhoonSurge && h < 0.30f;

  lastBucket = bucket;
  lastWeather = weather;
  lastInfo = info;
  lastAbs = abs;
  hasCache = true;
  return info;
}

const char* TidePhaseName(TidePhase p) {
  switch (p) {
    case TidePhase::Rising: return "正在涨潮";
    case TidePhase::High: return "满潮";
    case TidePhase::Falling: return "正在退潮";
    case TidePhase::Low: return "干潮";
  }
  return "";
}

const char* TideHint(const TideInfo& t) {
  if (t.typhoonSurge) return "风浪太大，滩涂去不得";
  if (t.flatsWalkable && t.deepExposed) return "大退潮 · 连深水桩都浅了";
  if (t.flatsWalkable) return "退潮了，可以下滩";
  if (t.phase == TidePhase::Falling) return "潮水正往外走";
  if (t.phase == TidePhase::Rising) return "潮水漫上来了";
  return "滩涂还泡在水里";
}

std::vector<TideLowMark> ForecastLows(const Clock& from, int daysAhead) {
  if (daysAhead < 1) daysAhead = 1;
  if (daysAhead > 7) daysAhead = 7;
  std::vector<TideLowMark> out;
  out.reserve(static_cast<size_t>(daysAhead));
  for (int i = 0; i < daysAhead; ++i) {
    int day = from.day + i;
    int year = from.year;
    while (day > kDaysPerYear) {
      day -= kDaysPerYear;
      year++;
    }
    Clock snap{year, day, 6.f * 60.f};
    const auto nxt = NextExtremum(AbsoluteMinutes(snap), false, 18 * 60);
    int clock = 6 * 60 + static_cast<int>(std::lround(nxt.first));
    while (clock >= kMinutesPerDay) {
      clock -= kMinutesPerDay;
      day++;
      if (day > kDaysPerYear) {
        day = 1;
        year++;
      }
    }
    while (clock < 0) clock += kMinutesPerDay;
    out.push_back(TideLowMark{year, day, clock});
  }
  return out;
}

float TideLowHeight(const TideLowMark& m) {
  Clock snap{m.year, m.day, static_cast<float>(m.minuteOfDay)};
  return RawTideHeight(AbsoluteMinutes(snap));
}

bool IsSpringTideLow(const TideLowMark& m) {
  return TideLowHeight(m) <= kSpringTideLowThreshold;
}

std::string FormatTideLow(const TideLowMark& m) {
  char buf[48];
  std::snprintf(buf, sizeof(buf), "%s%d日 %02d:%02d", SeasonName(m.day),
                ((m.day - 1) % kDaysPerSeason) + 1, m.minuteOfDay / 60, m.minuteOfDay % 60);
  return buf;
}

DayForecast ForecastForDay(uint64_t worldSeed, int year, int day) {
  DayForecast f;
  auto roll = [&](int d) {
    Rng rng(Mix(worldSeed ^ (uint64_t(year) * 10007) ^ (uint64_t(d) * 9176)));
    const Season s = GetSeason(d);
    float r = rng.F01();
    Weather w = Weather::Clear;
    if (s == Season::Spring) {
      if (r < 0.18f) w = Weather::Rain;
      else if (r < 0.40f) w = Weather::Cloudy;
      else if (r < 0.46f) w = Weather::Storm;
    } else if (s == Season::Summer) {
      if (r < 0.08f) w = Weather::Typhoon;
      else if (r < 0.22f) w = Weather::Storm;
      else if (r < 0.40f) w = Weather::Rain;
      else if (r < 0.55f) w = Weather::Cloudy;
    } else if (s == Season::Autumn) {
      if (r < 0.10f) w = Weather::Rain;
      else if (r < 0.28f) w = Weather::Cloudy;
      else if (r < 0.32f) w = Weather::Storm;
    } else {
      if (r < 0.08f) w = Weather::Rain;
      else if (r < 0.48f) w = Weather::Cloudy;
      else if (r < 0.52f) w = Weather::Storm;
    }
    return w;
  };
  f.weather = roll(day);
  f.tomorrow = roll(WrapDay(day + 1));
  f.swallowsLow = (f.weather == Weather::Rain || f.weather == Weather::Storm ||
                   f.weather == Weather::Typhoon);
  f.chenFishes = (f.weather != Weather::Typhoon && f.weather != Weather::Storm);
  if (f.weather == Weather::Clear) f.dawnTone = 0;
  else if (f.weather == Weather::Cloudy) f.dawnTone = 1;
  else if (f.weather == Weather::Rain) f.dawnTone = 2;
  else f.dawnTone = 3;
  return f;
}

const char* WeatherName(Weather w) {
  switch (w) {
    case Weather::Clear: return "晴";
    case Weather::Cloudy: return "阴";
    case Weather::Rain: return "雨";
    case Weather::Storm: return "大风";
    case Weather::Typhoon: return "台风";
  }
  return "";
}

const char* DawnOmenText(const DayForecast& f) {
  switch (f.dawnTone) {
    case 0: return "东边一层薄金，风不会大。";
    case 1: return "云色发白，今天海面闷。";
    case 2: return "天是灰绿的，燕子贴着水飞。";
    default: return "天边一层青紫，像要变天。";
  }
}

int ItemFreshnessDays(ItemId id, int caughtDay, int today) {
  if (!IsSeafood(id)) return 0;
  return std::max(0, today - caughtDay);
}

bool IsSeafood(ItemId id) {
  switch (id) {
    case ItemId::Clam:
    case ItemId::FlowerClam:
    case ItemId::RazorClam:
    case ItemId::Snail:
    case ItemId::Urchin:
    case ItemId::Starfish:
    case ItemId::Octopus:
    case ItemId::Grouper:
    case ItemId::Crab:
    case ItemId::Oyster:
    case ItemId::Seaweed:
    case ItemId::Sandworm:
    case ItemId::Fish:
    case ItemId::RareSpecimen:
      return true;
    default:
      if (IsFishItem(id)) return true;
      return false;
  }
}

ZhenSaleStatus ZhenSaleStatusFor(ItemId id, int caughtDay, int today, int count) {
  if (count <= 0 || id == ItemId::None) return ZhenSaleStatus::Empty;
  if (!IsSeafood(id) || id == ItemId::Sandworm || id == ItemId::Starfish ||
      id == ItemId::RareSpecimen) return ZhenSaleStatus::NotBought;
  return ItemFreshnessDays(id, caughtDay, today) <= 1 ?
      ZhenSaleStatus::Accepted : ZhenSaleStatus::NotFresh;
}

const char* ZhenSaleStatusKey(ZhenSaleStatus status) {
  switch (status) {
    case ZhenSaleStatus::Accepted: return "accepted";
    case ZhenSaleStatus::NotBought: return "not_bought";
    case ZhenSaleStatus::NotFresh: return "not_fresh";
    default: return "empty";
  }
}

const char* ZhenSaleStatusText(ZhenSaleStatus status) {
  switch (status) {
    case ZhenSaleStatus::Accepted: return "这份新鲜渔获符合阿珍的收购条件。";
    case ZhenSaleStatus::NotBought: return "阿珍不收这一类物品。";
    case ZhenSaleStatus::NotFresh: return "这份渔获已不新鲜，阿珍不收。";
    default: return "这一格是空的。";
  }
}

bool ZhenAccepts(ItemId id, int caughtDay, int today) {
  return ZhenSaleStatusFor(id, caughtDay, today) == ZhenSaleStatus::Accepted;
}

bool IsGift(ItemId id) {
  switch (id) {
    case ItemId::RiceWine:
    case ItemId::Tea:
    case ItemId::BoiledClam:
    case ItemId::SteamedCrab:
    case ItemId::GrandmaClam:
    case ItemId::GrandmaCrab:
    case ItemId::RareSpecimen:
    case ItemId::ForeignShell:
    case ItemId::Driftwood:
    case ItemId::Plank:
    case ItemId::FriedEgg:
    case ItemId::FishSoup:
    case ItemId::Fruit:
    case ItemId::AgedWine:
    case ItemId::Pickle:
      return true;
    default:
      return false;
  }
}

bool ShopKeepsItem(ItemId id) {
  if (IsGift(id) || CropFromSeed(id) != CropId::None) return true;
  switch (id) {
    case ItemId::SeedClam:
    case ItemId::OysterSpat:
    case ItemId::SeedVial:
    case ItemId::SeedGreens:
    case ItemId::SeedMelon:
    case ItemId::SeedTaro:
    case ItemId::SeedRadish:
    case ItemId::BirdGift:
    case ItemId::DiaryPage:
    case ItemId::InjuredBird:
    case ItemId::Starfish:
    case ItemId::Bait:
    case ItemId::BaitDeluxe:
    case ItemId::CrabPot:
    case ItemId::HookBarbed:
    case ItemId::HookQuality:
    case ItemId::Keepsake:
    case ItemId::TideFlower:
    case ItemId::WeaponPole:
    case ItemId::GalaxyBlade:
    case ItemId::HolyBlade:
    case ItemId::ObsidianBlade:
    case ItemId::GoldenClockKit:
    case ItemId::JojaCard:
    case ItemId::Walnut:
    case ItemId::LavaKettle:
    case ItemId::ParrotToken:
      return true;
    default:
      return false;
  }
}

}  // namespace tide
