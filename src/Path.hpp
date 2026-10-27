#pragma once

#include "World.hpp"

#include <vector>

namespace tide {

// 8-direction grid path on kTile cells. Empty if no route.
// `arrive` lets the last cell sit near an interactable that itself is blocked.
std::vector<Vec2> FindPath(const World& w, Vec2 from, Vec2 goal, float arrive = 8.f);

}  // namespace tide
