// 全自动流程测试 - 验证AI能否正常运行多天

#include "../src/World.hpp"
#include "../src/Auto.hpp"

#include <cstdio>

using namespace tide;

int main() {
  World w;
  w.Init(12345);

  // 给玩家一些初始资源
  w.money = 500;
  w.AddItem(ItemId::SeedGreens, 10, 0);  // 10个青菜种子
  w.AddItem(ItemId::Bait, 20, 0);  // 20个鱼饵
  w.stamina = 100.f;
  w.hp = 100.f;

  std::printf("=== 全自动流程测试 ===\n");
  std::printf("初始状态：\n");
  std::printf("  金钱: %d\n", w.money);
  std::printf("  种子: %d个青菜种子\n", w.CountItem(ItemId::SeedGreens));
  std::printf("  体力: %.0f\n", w.stamina);
  std::printf("\n");

  AutoMem mem;
  AutoRunStats stats;
  std::string log;

  // 运行7天自动模式
  const int wantDays = 7;
  const int maxSteps = 5000;

  std::printf("开始全自动运行 %d 天...\n\n", wantDays);

  const int steps = AutoRun(w, mem, maxSteps, wantDays, &stats, &log);

  std::printf("=== 运行结果 ===\n");
  std::printf("执行步数: %d / %d\n", steps, maxSteps);
  std::printf("运行天数: %d 天\n", stats.days);
  std::printf("行动次数: %d\n", stats.acts);
  std::printf("睡觉次数: %d\n", stats.sleeps);
  std::printf("对话次数: %d\n", stats.talks);
  std::printf("最后行动: %s\n", stats.lastWhy ? stats.lastWhy : "无");
  std::printf("\n");

  std::printf("=== 最终状态 ===\n");
  std::printf("金钱: %d (变化: %+d)\n", w.money, w.money - 500);
  std::printf("体力: %.0f\n", w.stamina);
  std::printf("HP: %.0f\n", w.hp);
  std::printf("采集物: %d -> %d\n", stats.forage0, w.forageCount);
  std::printf("背包物品种类: %d\n", [&]() {
    int count = 0;
    for (const auto& s : w.inv)
      if (s.count > 0) count++;
    return count;
  }());

  // 检查是否有种田活动
  int tilledCount = 0, plantedCount = 0, harvestedCount = 0;
  for (const auto& t : w.farm) {
    if (t.tilled) tilledCount++;
    if (t.crop != CropId::None) plantedCount++;
    if (t.stage >= 3) harvestedCount++;
  }
  std::printf("\n=== 农田状态 ===\n");
  std::printf("已锄地: %d 格\n", tilledCount);
  std::printf("已种植: %d 格\n", plantedCount);
  std::printf("可收获: %d 格\n", harvestedCount);

  // 检查NPC交互
  int talkedNpcs = 0;
  for (const auto& n : w.npcs) {
    if (n.lastTalkDay >= 0) talkedNpcs++;
  }
  std::printf("\n=== 社交状态 ===\n");
  std::printf("交谈过的NPC: %d / %d\n", talkedNpcs, (int)w.npcs.size());

  std::printf("\n");

  // 验证条件
  bool success = true;
  std::string errors;

  if (stats.days < wantDays) {
    errors += "❌ 未能运行完整天数\n";
    success = false;
  }

  if (steps >= maxSteps) {
    errors += "❌ 达到最大步数限制，可能卡住了\n";
    success = false;
  }

  if (stats.acts < 50) {
    errors += "❌ 行动次数过少，AI可能不活跃\n";
    success = false;
  }

  if (stats.sleeps < wantDays - 1) {
    errors += "❌ 睡觉次数不足，时间管理有问题\n";
    success = false;
  }

  if (tilledCount == 0) {
    errors += "⚠️  警告：完全没有锄地活动\n";
  }

  if (plantedCount == 0) {
    errors += "⚠️  警告：完全没有种植活动\n";
  }

  if (w.stamina <= 0) {
    errors += "❌ 体力耗尽，能量管理有问题\n";
    success = false;
  }

  if (!errors.empty()) {
    std::printf("%s\n", errors.c_str());
  }

  if (success) {
    std::printf("✅ 全自动流程测试通过！\n");
    std::printf("\n");
    std::printf("AI能够：\n");
    std::printf("  ✓ 完整运行 %d 天\n", stats.days);
    std::printf("  ✓ 执行 %d 次行动\n", stats.acts);
    std::printf("  ✓ 正常睡眠作息\n");
    std::printf("  ✓ 管理体力和时间\n");
    if (tilledCount > 0) std::printf("  ✓ 锄地 %d 格\n", tilledCount);
    if (plantedCount > 0) std::printf("  ✓ 种植 %d 格\n", plantedCount);
    if (talkedNpcs > 0) std::printf("  ✓ 与 %d 位NPC交谈\n", talkedNpcs);
    return 0;
  } else {
    std::printf("❌ 全自动流程测试失败\n");
    return 1;
  }
}
