#include "Path.hpp"

#include <algorithm>
#include <climits>
#include <cmath>
#include <cstdint>
#include <cstdlib>
#include <limits>
#include <utility>
#include <vector>

namespace tide {
namespace {

constexpr int kCostOrth = 1000;
constexpr int kCostDiag = 1414;

struct HeapNode {
  int f;
  int g;
  int idx;
};

int CellOf(float v) { return int(std::floor(v / float(kTile))); }

Vec2 CellCenter(int cx, int cy) {
  return {(float(cx) + 0.5f) * float(kTile), (float(cy) + 0.5f) * float(kTile)};
}

int GridW(const World& w) {
  if (w.scene != Scene::Overworld) return int(kRoomW / float(kTile)) + 2;
  return int(kWorldW / float(kTile)) + 2;
}

int GridH(const World& w) {
  if (w.scene != Scene::Overworld) return int(kRoomH / float(kTile)) + 2;
  return int(kWorldH / float(kTile)) + 2;
}

}  // namespace

std::vector<Vec2> FindPath(const World& w, Vec2 from, Vec2 goal, float arrive) {
  if (!std::isfinite(from.x) || !std::isfinite(from.y) || !std::isfinite(goal.x) ||
      !std::isfinite(goal.y) || !std::isfinite(arrive)) {
    return {};
  }
  if (arrive < 0.f) arrive = 0.f;

  // Straight-line fast path when close (or within arrive) and directly traversable.
  const float dxFG = goal.x - from.x;
  const float dyFG = goal.y - from.y;
  const float distSqFG = dxFG * dxFG + dyFG * dyFG;
  const float fastLimit = std::min(std::max(arrive, 128.f), 2048.f);
  if (distSqFG <= fastLimit * fastLimit && w.CanTraverse(from, goal)) return {goal};

  const int W = GridW(w);
  const int H = GridH(w);
  const int N = W * H;

  // Guard coordinates before CellOf to prevent int overflow UB on huge finite floats.
  const float maxX = float(W) * float(kTile);
  const float maxY = float(H) * float(kTile);
  if (from.x < 0.f || from.y < 0.f || from.x >= maxX || from.y >= maxY) return {};
  if (goal.x < -64.f || goal.y < -64.f || goal.x > maxX + 64.f || goal.y > maxY + 64.f) {
    return {};
  }

  const int sx = CellOf(from.x), sy = CellOf(from.y);
  int gx = CellOf(goal.x), gy = CellOf(goal.y);
  if (sx < 0 || sy < 0 || sx >= W || sy >= H) return {};

  static thread_local std::vector<int> prev;
  static thread_local std::vector<int> gStamp;
  static thread_local std::vector<int> gScore;
  static thread_local std::vector<int> closedStamp;
  static thread_local std::vector<int> walkStamp;
  static thread_local std::vector<uint8_t> walkVal;
  static thread_local std::vector<HeapNode> heap;
  static thread_local std::vector<int> stack;
  static thread_local int curGen = 1;

  if (static_cast<int>(prev.size()) < N) {
    const size_t sz = static_cast<size_t>(N);
    prev.resize(sz);
    gStamp.assign(sz, 0);
    gScore.resize(sz);
    closedStamp.assign(sz, 0);
    walkStamp.assign(sz, 0);
    walkVal.resize(sz);
    heap.reserve(sz);
    stack.reserve(sz);
  }
  if (curGen == INT_MAX) {
    std::fill(gStamp.begin(), gStamp.end(), 0);
    std::fill(closedStamp.begin(), closedStamp.end(), 0);
    std::fill(walkStamp.begin(), walkStamp.end(), 0);
    curGen = 1;
  }
  const int gen = ++curGen;

  auto idx = [W](int x, int y) { return y * W + x; };
  auto cellWalk = [&](int x, int y) -> bool {
    const size_t i = static_cast<size_t>(idx(x, y));
    if (walkStamp[i] != gen) {
      walkStamp[i] = gen;
      walkVal[i] = w.CanWalk(CellCenter(x, y)) ? 1u : 0u;
    }
    return walkVal[i] != 0u;
  };

  const int origGx = gx, origGy = gy;
  const bool goalCellOpen = (gx >= 0 && gy >= 0 && gx < W && gy < H && cellWalk(gx, gy));
  const bool goalWalkable = goalCellOpen ? true : w.CanWalk(goal);
  if (!goalCellOpen) {
    float bestTrav2 = std::numeric_limits<float>::max();
    float bestTravFrom2 = std::numeric_limits<float>::max();
    bool foundTrav = false;
    int tx = gx, ty = gy;
    float best2 = std::numeric_limits<float>::max();
    float bestFrom2 = std::numeric_limits<float>::max();
    bool foundGoal = false;
    int bx = gx, by = gy;
    for (int dy = -5; dy <= 5; ++dy) {
      const int ny = origGy + dy;
      if (ny < 0 || ny >= H) continue;
      const float py = (float(ny) + 0.5f) * float(kTile);
      const float ddy = py - goal.y;
      const float ddy2 = ddy * ddy;
      const float limit2 = goalWalkable ? std::max(best2, bestTrav2) : best2;
      if (ddy2 > limit2 + 1e-3f) continue;
      for (int dx = -5; dx <= 5; ++dx) {
        const int nx = origGx + dx;
        if (nx < 0 || nx >= W) continue;
        const float px = (float(nx) + 0.5f) * float(kTile);
        const float ddx = px - goal.x;
        const float d2 = ddx * ddx + ddy2;
        if (d2 > best2 + 1e-3f && (!goalWalkable || d2 > bestTrav2 + 1e-3f)) continue;
        if (!cellWalk(nx, ny)) continue;
        const float fx = px - from.x;
        const float fy = py - from.y;
        const float from2 = fx * fx + fy * fy;
        if (d2 + 1e-3f < best2 || (std::fabs(d2 - best2) <= 1e-3f && from2 < bestFrom2)) {
          best2 = d2;
          bestFrom2 = from2;
          bx = nx;
          by = ny;
          foundGoal = true;
        }
        if (goalWalkable &&
            (d2 + 1e-3f < bestTrav2 ||
             (std::fabs(d2 - bestTrav2) <= 1e-3f && from2 < bestTravFrom2)) &&
            w.CanTraverse({px, py}, goal)) {
          bestTrav2 = d2;
          bestTravFrom2 = from2;
          tx = nx;
          ty = ny;
          foundTrav = true;
        }
      }
    }
    if (!foundTrav && !foundGoal) return {};
    gx = foundTrav ? tx : bx;
    gy = foundTrav ? ty : by;
  }

  if (sx == gx && sy == gy) {
    std::vector<Vec2> one;
    if (w.CanTraverse(from, goal))
      one.push_back(goal);
    else if (w.CanTraverse(from, CellCenter(gx, gy)))
      one.push_back(CellCenter(gx, gy));
    return one;
  }

  const int sIdx = idx(sx, sy);
  const int gIdx = idx(gx, gy);

  auto octile = [gx, gy](int x, int y) -> int {
    const int dx = std::abs(x - gx);
    const int dy = std::abs(y - gy);
    const int mn = dx < dy ? dx : dy;
    const int mx = dx > dy ? dx : dy;
    return kCostOrth * mx + (kCostDiag - kCostOrth) * mn;
  };
  auto better = [](const HeapNode& a, const HeapNode& b) {
    return a.f != b.f ? a.f < b.f : a.g > b.g;
  };
  auto heapPush = [&](HeapNode node) {
    size_t pos = heap.size();
    heap.push_back(node);
    while (pos > 0) {
      const size_t parent = (pos - 1) >> 1;
      if (!better(heap[pos], heap[parent])) break;
      std::swap(heap[pos], heap[parent]);
      pos = parent;
    }
  };
  auto heapPop = [&]() -> HeapNode {
    const HeapNode top = heap[0];
    const HeapNode last = heap.back();
    heap.pop_back();
    if (!heap.empty()) {
      size_t pos = 0;
      const size_t sz = heap.size();
      while (true) {
        const size_t left = (pos << 1) + 1;
        if (left >= sz) break;
        size_t best = left;
        const size_t right = left + 1;
        if (right < sz && better(heap[right], heap[left])) best = right;
        if (!better(heap[best], last)) break;
        heap[pos] = heap[best];
        pos = best;
      }
      heap[pos] = last;
    }
    return top;
  };

  gStamp[static_cast<size_t>(sIdx)] = gen;
  gScore[static_cast<size_t>(sIdx)] = 0;
  prev[static_cast<size_t>(sIdx)] = -1;
  heap.clear();
  heapPush({octile(sx, sy), 0, sIdx});

  static constexpr int kDirs[8][2] = {
      {1, 0}, {-1, 0}, {0, 1}, {0, -1}, {1, 1}, {1, -1}, {-1, 1}, {-1, -1}};

  const bool startCellOpen = cellWalk(sx, sy);
  const float arriveSq = arrive * arrive;
  int found = -1;
  int bestNearIdx = -1;
  float bestNearD2 = std::numeric_limits<float>::max();
  int bestBoxIdx = -1;
  float bestBoxD2 = std::numeric_limits<float>::max();
  float bestBoxFrom2 = std::numeric_limits<float>::max();
  while (!heap.empty()) {
    const HeapNode curNode = heapPop();
    const int cur = curNode.idx;
    if (closedStamp[static_cast<size_t>(cur)] == gen) continue;
    closedStamp[static_cast<size_t>(cur)] = gen;
    if (cur == gIdx) {
      found = cur;
      break;
    }
    const int cx = cur % W, cy = cur / W;
    if (cur != sIdx) {
      const bool inSnapBox = !goalWalkable && std::abs(cx - origGx) <= 5 &&
                             std::abs(cy - origGy) <= 5;
      if (arrive > 0.f || inSnapBox) {
        const Vec2 cp = CellCenter(cx, cy);
        const float cdx = cp.x - goal.x;
        const float cdy = cp.y - goal.y;
        const float cd2 = cdx * cdx + cdy * cdy;
        if (arrive > 0.f && cd2 <= arriveSq) {
          if (!goalWalkable) {
            found = cur;
            break;
          }
          if (cd2 < bestNearD2) {
            bestNearD2 = cd2;
            bestNearIdx = cur;
          }
        }
        if (inSnapBox) {
          const float fx = cp.x - from.x;
          const float fy = cp.y - from.y;
          const float from2 = fx * fx + fy * fy;
          if (cd2 + 1e-3f < bestBoxD2 ||
              (std::fabs(cd2 - bestBoxD2) <= 1e-3f && from2 < bestBoxFrom2)) {
            bestBoxD2 = cd2;
            bestBoxFrom2 = from2;
            bestBoxIdx = cur;
          }
        }
      }
    }
    const Vec2 origin = (cur == sIdx) ? from : CellCenter(cx, cy);
    for (const auto& d : kDirs) {
      const int nx = cx + d[0], ny = cy + d[1];
      if (nx < 0 || ny < 0 || nx >= W || ny >= H) continue;
      const int nIdx = idx(nx, ny);
      if (closedStamp[static_cast<size_t>(nIdx)] == gen) continue;
      const bool diag = (d[0] != 0 && d[1] != 0);
      const int ng = curNode.g + (diag ? kCostDiag : kCostOrth);
      if (gStamp[static_cast<size_t>(nIdx)] == gen &&
          ng >= gScore[static_cast<size_t>(nIdx)]) {
        continue;
      }
      if (!cellWalk(nx, ny)) continue;
      if (diag && (cur != sIdx || startCellOpen)) {
        if (!cellWalk(cx + d[0], cy) || !cellWalk(cx, cy + d[1])) continue;
      }
      if (!w.CanTraverse(origin, CellCenter(nx, ny))) continue;
      gStamp[static_cast<size_t>(nIdx)] = gen;
      gScore[static_cast<size_t>(nIdx)] = ng;
      prev[static_cast<size_t>(nIdx)] = cur;
      heapPush({ng + octile(nx, ny), ng, nIdx});
    }
  }
  if (found < 0) found = (bestNearIdx >= 0) ? bestNearIdx : bestBoxIdx;
  if (found < 0) return {};

  stack.clear();
  for (int c = found; c >= 0; c = prev[static_cast<size_t>(c)]) {
    stack.push_back(c);
    if (c == sIdx) break;
  }
  std::reverse(stack.begin(), stack.end());
  std::vector<Vec2> out;
  out.reserve(stack.size() + 1);
  for (size_t i = 1; i < stack.size(); ++i) {
    const int c = stack[i];
    out.push_back(CellCenter(c % W, c / W));
  }
  if (!out.empty()) {
    const Vec2 last = out.back();
    const float edx = last.x - goal.x;
    const float edy = last.y - goal.y;
    const float endDistSq = edx * edx + edy * edy;
    if (endDistSq < float(kTile * 2) * float(kTile * 2) && w.CanTraverse(last, goal)) {
      if (endDistSq > 4.f) {
        out.push_back(goal);
      } else if (w.CanTraverse(out.size() > 1 ? out[out.size() - 2] : from, goal)) {
        out.back() = goal;
      } else {
        out.push_back(goal);
      }
    }
  }
  return out;
}

}  // namespace tide
