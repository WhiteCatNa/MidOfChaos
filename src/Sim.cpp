#include "Sim.hpp"
#include "Content.hpp"

#include <algorithm>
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

int WrapDay(int day) { return WrapYearDay0(day) + 1; }

// 2-minute phasor-rotation stepper for the 3-constituent tide harmonic.
// Computes 3 sin/cos pairs once at `fromAbs`, then advances each 2-min step
// with pure FMAs (bit-identical dt to repeated RawTideHeight calls).
struct TidePhasor {
  double sm, cm, ss, cs, sn, cn;

  explicit TidePhasor(double fromAbs) {
    const double safeAbs = std::isfinite(fromAbs) ? fromAbs : 0.0;
    const double t0 = safeAbs + kTidePhaseOffset;
    const double am = t0 * kM2Freq;
    const double as = t0 * kS2Freq;
    const double an = t0 * kN2Freq;
    sm = std::sin(am);
    cm = std::cos(am);
    ss = std::sin(as);
    cs = std::cos(as);
    sn = std::sin(an);
    cn = std::cos(an);
  }

  float Height() const {
    double h = 0.50 + 0.33 * sm + 0.11 * ss + 0.06 * sn;
    if (h < 0.02) h = 0.02;
    if (h > 0.98) h = 0.98;
    return static_cast<float>(h);
  }

  void Step2Min() {
    static const double kSinM2 = std::sin(2.0 * kM2Freq);
    static const double kCosM2 = std::cos(2.0 * kM2Freq);
    static const double kSinS2 = std::sin(2.0 * kS2Freq);
    static const double kCosS2 = std::cos(2.0 * kS2Freq);
    static const double kSinN2 = std::sin(2.0 * kN2Freq);
    static const double kCosN2 = std::cos(2.0 * kN2Freq);
    const double nsm = sm * kCosM2 + cm * kSinM2;
    cm = cm * kCosM2 - sm * kSinM2;
    sm = nsm;
    const double nss = ss * kCosS2 + cs * kSinS2;
    cs = cs * kCosS2 - ss * kSinS2;
    ss = nss;
    const double nsn = sn * kCosN2 + cn * kSinN2;
    cn = cn * kCosN2 - sn * kSinN2;
    sn = nsn;
  }
};

struct TideSample {
  float height = 0.5f;
  TidePhase phase = TidePhase::High;
  float minutesToNextLow = 0.f;
  float minutesToNextHigh = 0.f;
};

TidePhase PhaseFromHeights(float h, float hSoon) {
  if (hSoon > h + 0.002f) return (h > 0.62f) ? TidePhase::High : TidePhase::Rising;
  if (hSoon < h - 0.002f) return (h < 0.38f) ? TidePhase::Low : TidePhase::Falling;
  return (h > 0.5f) ? TidePhase::High : TidePhase::Low;
}

// Shared single-pass 2-minute phasor scan used by ComputeTide: computes height
// at `fromAbs`, height at `fromAbs + 8`, and next low/high in one pass (6 trig
// calls total, <= 1 min extremum resolution).
TideSample ComputeTideSample(double fromAbs, int maxScanMin) {
  TidePhasor ph(fromAbs);
  float hPrev = ph.Height();
  const float h0 = hPrev;
  float hSoon = h0;
  bool haveSoon = false;
  float nextLow = static_cast<float>(maxScanMin);
  float nextHigh = static_cast<float>(maxScanMin);
  bool foundLow = false;
  bool foundHigh = false;
  if (maxScanMin >= 4) {
    ph.Step2Min();
    float hCur = ph.Height();
    for (int dt = 2; dt + 2 <= maxScanMin; dt += 2) {
      ph.Step2Min();
      const float hNext = ph.Height();
      if (dt + 2 == 8) {
        hSoon = hNext;
        haveSoon = true;
      }
      if (!foundHigh && hCur > hPrev && hNext <= hCur && hCur > 0.55f) {
        nextHigh = static_cast<float>(dt);
        foundHigh = true;
      }
      if (!foundLow && hCur < hPrev && hNext >= hCur && hCur < 0.45f) {
        nextLow = static_cast<float>(dt);
        foundLow = true;
      }
      if (foundLow && foundHigh && haveSoon) break;
      hPrev = hCur;
      hCur = hNext;
    }
  }
  if (!haveSoon) hSoon = RawTideHeight(fromAbs + 8.0);
  TideSample out;
  out.height = h0;
  out.phase = PhaseFromHeights(h0, hSoon);
  out.minutesToNextLow = nextLow;
  out.minutesToNextHigh = nextHigh;
  return out;
}

}  // namespace

int AbsoluteDay(const Clock& c) {
  return (c.year - 1) * kDaysPerYear + (c.day - 1);
}

double AbsoluteMinutes(const Clock& c) {
  const double absDays = (static_cast<double>(c.year) - 1.0) * static_cast<double>(kDaysPerYear) +
                         (static_cast<double>(c.day) - 1.0);
  return absDays * static_cast<double>(kMinutesPerDay) + static_cast<double>(c.minute);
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
  const double wrapped =
      std::fmod(static_cast<double>(minute), static_cast<double>(kMinutesPerDay));
  int m = static_cast<int>(std::floor(wrapped));
  if (m < 0) m += kMinutesPerDay;
  return ClampInt(m, 0, kMinutesPerDay - 1);
}

const char* DayPartNameNormalized(int m) {
  if (m < 5 * 60) return "夜里";
  if (m < 8 * 60) return "清晨";
  if (m < 11 * 60) return "上午";
  if (m < 13 * 60) return "正午";
  if (m < 17 * 60) return "午后";
  if (m < 19 * 60) return "傍晚";
  if (m < 22 * 60) return "夜里";
  return "深夜";
}

const char* ShichenNameNormalized(int m) {
  static const char* kNames[] = {"子", "丑", "寅", "卯", "辰", "巳",
                                 "午", "未", "申", "酉", "戌", "亥"};
  const int idx = ((m + 60) / 120) % 12;
  return kNames[idx];
}
}  // namespace

const char* DayPartName(float minute) {
  return DayPartNameNormalized(NormalizeMinute(minute));
}

const char* ShichenName(float minute) {
  return ShichenNameNormalized(NormalizeMinute(minute));
}

std::string FormatClock(const Clock& c) {
  const int m = NormalizeMinute(c.minute);
  const int d = WrapDay(c.day);
  const int hh = m / 60;
  const int mm = m % 60;
  char buf[96];
  std::snprintf(buf, sizeof(buf), "第%d年 · %s · 第%d日  %s时 %s  %02d:%02d", c.year,
                SeasonName(d), ((d - 1) % kDaysPerSeason) + 1, ShichenNameNormalized(m),
                DayPartNameNormalized(m), hh, mm);
  return buf;
}

std::string FormatClockShort(const Clock& c) {
  const int m = NormalizeMinute(c.minute);
  const int d = WrapDay(c.day);
  char buf[48];
  std::snprintf(buf, sizeof(buf), "%s%d日 %02d:%02d", SeasonName(d),
                ((d - 1) % kDaysPerSeason) + 1, m / 60, m % 60);
  return buf;
}

float RawTideHeight(double absMinutes) {
  if (!std::isfinite(absMinutes)) return 0.5f;
  const double t = absMinutes + kTidePhaseOffset;
  const double m2 = std::sin(t * kM2Freq);
  const double s2 = std::sin(t * kS2Freq);
  const double n2 = std::sin(t * kN2Freq);
  double h = 0.50 + 0.33 * m2 + 0.11 * s2 + 0.06 * n2;
  if (h < 0.02) h = 0.02;
  if (h > 0.98) h = 0.98;
  return static_cast<float>(h);
}

std::pair<float, bool> NextExtremum(double fromAbs, bool wantHigh, int maxScanMin) {
  if (maxScanMin < 0) maxScanMin = 0;
  if (!std::isfinite(fromAbs)) fromAbs = 0.0;
  if (maxScanMin < 4) return {static_cast<float>(maxScanMin), wantHigh};
  TidePhasor ph(fromAbs);
  float hPrev = ph.Height();
  ph.Step2Min();
  float hCur = ph.Height();
  for (int dt = 2; dt + 2 <= maxScanMin; dt += 2) {
    ph.Step2Min();
    const float hNext = ph.Height();
    const bool peak = wantHigh && hCur > hPrev && hNext <= hCur && hCur > 0.55f;
    const bool trough = !wantHigh && hCur < hPrev && hNext >= hCur && hCur < 0.45f;
    if (peak || trough) return {static_cast<float>(dt), wantHigh};
    hPrev = hCur;
    hCur = hNext;
  }
  return {static_cast<float>(maxScanMin), wantHigh};
}

TideInfo ComputeTide(const Clock& c, Weather weather) {
  double abs = AbsoluteMinutes(c);
  if (!std::isfinite(abs)) abs = 0.0;
  // Thread-local exact-abs weather-independent cache (zero drift, 100% deterministic).
  static thread_local double lastAbs = std::numeric_limits<double>::quiet_NaN();
  static thread_local TideSample lastSample{};
  static thread_local bool hasCache = false;
  TideSample sample;
  if (hasCache && abs == lastAbs) {
    sample = lastSample;
  } else {
    sample = ComputeTideSample(abs, 18 * 60);
    lastAbs = abs;
    lastSample = sample;
    hasCache = true;
  }

  TideInfo info;
  info.height = sample.height;
  info.phase = sample.phase;
  info.minutesToNextLow = sample.minutesToNextLow;
  info.minutesToNextHigh = sample.minutesToNextHigh;
  info.typhoonSurge = (weather == Weather::Typhoon);
  info.flatsWalkable = !info.typhoonSurge && sample.height < 0.47f;
  info.deepExposed = !info.typhoonSurge && sample.height < 0.30f;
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
    int64_t day64 = static_cast<int64_t>(from.day) + static_cast<int64_t>(i);
    int64_t year64 = static_cast<int64_t>(from.year);
    if (day64 > kDaysPerYear || day64 < 1) {
      const int64_t zeroBased = day64 - 1;
      int64_t yearShift = zeroBased / kDaysPerYear;
      int64_t rem = zeroBased % kDaysPerYear;
      if (rem < 0) {
        rem += kDaysPerYear;
        --yearShift;
      }
      year64 += yearShift;
      day64 = rem + 1;
    }
    const int64_t minInt = static_cast<int64_t>(std::numeric_limits<int>::min());
    const int64_t maxInt = static_cast<int64_t>(std::numeric_limits<int>::max());
    int year = static_cast<int>(std::clamp(year64, minInt, maxInt));
    int day = static_cast<int>(day64);
    const double dayStart = AbsoluteMinutes(Clock{year, day, 0.f});
    // Single-pass 24h 2-minute phasor scan starting 2 min before midnight to
    // capture every trough in [00:00, 24:00) using only 6 trig calls per day.
    TidePhasor ph(dayStart - 2.0);
    float hPrev = ph.Height();
    ph.Step2Min();
    float hCur = ph.Height();
    int primaryM = -1;
    float primaryH = 1.f;
    int springM = -1;
    float springH = 1.f;
    for (int m = 0; m < kMinutesPerDay; m += 2) {
      ph.Step2Min();
      const float hNext = ph.Height();
      if (hCur < hPrev && hNext >= hCur && hCur < 0.45f) {
        if (primaryM < 0 && m >= 6 * 60 + 2) {
          primaryM = m;
          primaryH = hCur;
        }
        if (hCur <= kSpringTideLowThreshold && hCur < springH) {
          springM = m;
          springH = hCur;
        }
      }
      hPrev = hCur;
      hCur = hNext;
    }
    int clock = primaryM;
    if (clock >= 0) {
      // Promote to the deepest spring-tide low of this calendar day if the
      // daytime 06:00-anchored low is normal while another low today is spring.
      if (primaryH > kSpringTideLowThreshold && springM >= 0) {
        clock = springM;
      }
    } else {
      Clock snap{year, day, 6.f * 60.f};
      const auto nxt = NextExtremum(AbsoluteMinutes(snap), false, 18 * 60);
      clock = 6 * 60 + static_cast<int>(std::lround(nxt.first));
      while (clock >= kMinutesPerDay) {
        clock -= kMinutesPerDay;
        day++;
        if (day > kDaysPerYear) {
          day = 1;
          year++;
        }
      }
      while (clock < 0) clock += kMinutesPerDay;
    }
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
  const int d = WrapDay(m.day);
  int minOfDay = m.minuteOfDay % kMinutesPerDay;
  if (minOfDay < 0) minOfDay += kMinutesPerDay;
  char buf[48];
  std::snprintf(buf, sizeof(buf), "%s%d日 %02d:%02d", SeasonName(d),
                ((d - 1) % kDaysPerSeason) + 1, minOfDay / 60, minOfDay % 60);
  return buf;
}

DayForecast ForecastForDay(uint64_t worldSeed, int year, int day) {
  DayForecast f;
  auto roll = [&](int y, int d) {
    Rng rng(Mix(worldSeed ^ (uint64_t(y) * 10007) ^ (uint64_t(d) * 9176)));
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
  const int curDay = WrapDay(day);
  const int nextYear = (curDay == kDaysPerYear) ? year + 1 : year;
  const int nextDay = (curDay == kDaysPerYear) ? 1 : curDay + 1;
  f.weather = roll(year, curDay);
  f.tomorrow = roll(nextYear, nextDay);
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
  const int64_t diff = static_cast<int64_t>(today) - static_cast<int64_t>(caughtDay);
  if (diff <= 0) return 0;
  if (diff >= static_cast<int64_t>(std::numeric_limits<int>::max())) {
    return std::numeric_limits<int>::max();
  }
  return static_cast<int>(diff);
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
    case ItemId::BoiledFlowerClam:
    case ItemId::GreensEgg:
    case ItemId::RoeCongee:
    case ItemId::Fruit:
    case ItemId::AgedWine:
    case ItemId::Pickle:
      return true;
    default:
      return false;
  }
}

bool ShopKeepsItem(ItemId id) {
  if (IsGift(id)) return true;
  const int raw = static_cast<int>(id);
  if (raw >= static_cast<int>(ItemId::BookFirst) && raw < static_cast<int>(ItemId::FoodFirst)) {
    return true;
  }
  switch (id) {
    case ItemId::SeedClam:
    case ItemId::OysterSpat:
    case ItemId::SeedVial:
    case ItemId::BirdGift:
    case ItemId::DiaryPage:
    case ItemId::InjuredBird:
    case ItemId::Starfish:
    case ItemId::Sandworm:
    case ItemId::Bait:
    case ItemId::BaitDeluxe:
    case ItemId::CrabPot:
    case ItemId::HookBarbed:
    case ItemId::HookQuality:
    case ItemId::Keepsake:
    case ItemId::TideFlower:
    case ItemId::Geode:
    case ItemId::PrismShard:
    case ItemId::Fertilizer:
    case ItemId::FertilizerFine:
    case ItemId::FertilizerBest:
    case ItemId::SpeedGro:
    case ItemId::SprinklerKit:
    case ItemId::SprinklerFine:
    case ItemId::SprinklerBest:
    case ItemId::ScarecrowKit:
    case ItemId::ChestKit:
    case ItemId::HiveKit:
    case ItemId::TapperKit:
    case ItemId::KegKit:
    case ItemId::JarKit:
    case ItemId::MushroomBoxKit:
    case ItemId::IncubatorKit:
    case ItemId::AutoFeedKit:
    case ItemId::AutoCollectKit:
    case ItemId::RecycleKit:
    case ItemId::WeaponPole:
    case ItemId::Sword:
    case ItemId::Dagger:
    case ItemId::Hammer:
    case ItemId::Sling:
    case ItemId::WeaponCopper:
    case ItemId::WeaponIron:
    case ItemId::WeaponGold:
    case ItemId::WeaponIrid:
    case ItemId::GalaxyBlade:
    case ItemId::HolyBlade:
    case ItemId::ObsidianBlade:
    case ItemId::ShoeLeather:
    case ItemId::ShoeTide:
    case ItemId::ShoeMine:
    case ItemId::RingAtk:
    case ItemId::RingDef:
    case ItemId::RingMagnet:
    case ItemId::RingGlow:
    case ItemId::HatStraw:
    case ItemId::GoldenClockKit:
    case ItemId::JojaCard:
    case ItemId::Walnut:
    case ItemId::LavaKettle:
    case ItemId::ParrotToken:
      return true;
    default:
      return CropFromSeed(id) != CropId::None;
  }
}

}  // namespace tide
