#include "Path.hpp"

#include <algorithm>
#include <climits>
#include <cmath>

namespace tide {
namespace {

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
  if (Dist(from, goal) <= arrive && w.CanTraverse(from,goal)) return {goal};

  const int W = GridW(w);
  const int H = GridH(w);
  const int N = W * H;
  int sx = CellOf(from.x), sy = CellOf(from.y);
  int gx = CellOf(goal.x), gy = CellOf(goal.y);
  if (gx < 0 || gy < 0 || gx >= W || gy >= H || !w.CanWalk(CellCenter(gx, gy))) {
    float best = 1e9f;
    int bx = gx, by = gy;
    for (int dy = -5; dy <= 5; ++dy)
      for (int dx = -5; dx <= 5; ++dx) {
        const int nx = gx + dx, ny = gy + dy;
        if (nx < 0 || ny < 0 || nx >= W || ny >= H) continue;
        const Vec2 p = CellCenter(nx, ny);
        if (!w.CanWalk(p)) continue;
        const float d = Dist(p, goal);
        if (d < best) {
          best = d;
          bx = nx;
          by = ny;
        }
      }
    gx = bx;
    gy = by;
  }
  if (sx < 0 || sy < 0 || sx >= W || sy >= H) return {};
  if (gx < 0 || gy < 0 || gx >= W || gy >= H) return {};
  if (sx == gx && sy == gy) {
    std::vector<Vec2> one;
    if (w.CanTraverse(from,goal) && Dist(from, goal) <= arrive + float(kTile))
      one.push_back(goal);
    else if(w.CanTraverse(from,CellCenter(gx,gy)))
      one.push_back(CellCenter(gx, gy));
    return one;
  }

  static thread_local std::vector<int> prev;
  static thread_local std::vector<int> seen;
  static thread_local std::vector<int> qbuf;
  static thread_local std::vector<int> stack;
  static thread_local int curGen = 1;
  if ((int)prev.size() != N) {
    prev.assign(N, -2);
    seen.assign(N, 0);
    qbuf.resize(static_cast<size_t>(N));
    stack.reserve(static_cast<size_t>(N));
  }
  if (curGen == INT_MAX) {
    std::fill(seen.begin(), seen.end(), 0);
    curGen = 1;
  }
  const int gen = ++curGen;
  auto idx = [&](int x, int y) { return y * W + x; };
  const int sIdx = idx(sx, sy);
  const int gIdx = idx(gx, gy);
  int qhead = 0, qtail = 0;
  qbuf[static_cast<size_t>(qtail++)] = sIdx;
  seen[static_cast<size_t>(sIdx)] = gen;
  prev[static_cast<size_t>(sIdx)] = -1;
  const int dirs[8][2] = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}, {1, 1}, {1, -1}, {-1, 1}, {-1, -1}};
  int found = -1;
  while (qhead < qtail) {
    const int cur = qbuf[static_cast<size_t>(qhead++)];
    if (cur == gIdx) {
      found = cur;
      break;
    }
    const int cx = cur % W, cy = cur / W;
    for (const auto& d : dirs) {
      const int nx = cx + d[0], ny = cy + d[1];
      if (nx < 0 || ny < 0 || nx >= W || ny >= H) continue;
      const int nIdx = idx(nx, ny);
      if (seen[static_cast<size_t>(nIdx)] == gen) continue;
      if (d[0] != 0 && d[1] != 0) {
        if (!w.CanWalk(CellCenter(cx + d[0], cy)) || !w.CanWalk(CellCenter(cx, cy + d[1])))
          continue;
      }
      const Vec2 origin=cur==sIdx?from:CellCenter(cx,cy);
      if (nIdx != sIdx && !w.CanTraverse(origin,CellCenter(nx,ny))) continue;
      seen[static_cast<size_t>(nIdx)] = gen;
      prev[static_cast<size_t>(nIdx)] = cur;
      if (nIdx == gIdx) {
        found = nIdx;
        qhead = qtail;
        break;
      }
      qbuf[static_cast<size_t>(qtail++)] = nIdx;
    }
  }
  if (found < 0) return {};
  stack.clear();
  for (int c = found; c >= 0; c = prev[static_cast<size_t>(c)]) {
    stack.push_back(c);
    if (c == sIdx) break;
  }
  std::reverse(stack.begin(), stack.end());
  std::vector<Vec2> out;
  out.reserve(stack.size());
  for (size_t i = 1; i < stack.size(); ++i) {
    const int c = stack[i];
    out.push_back(CellCenter(c % W, c / W));
  }
  if (w.CanTraverse(out.empty()?from:out.back(),goal) && (out.empty() || Dist(out.back(), goal) < float(kTile) * 2.f)) {
    if (out.empty() || Dist(out.back(), goal) > 2.f) out.push_back(goal);
    else if(w.CanTraverse(out.size()>1?out[out.size()-2]:from,goal))
      out.back() = goal;
    else
      out.push_back(goal);
  }
  return out;
}

}  // namespace tide
