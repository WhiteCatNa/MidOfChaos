#pragma once

#include "Geometry.hpp"

namespace tide {
struct World;

// For an already decoded, structurally validated candidate only. No file I/O,
// Init/Tick/RNG, collection rebuilding or inventory mutation. NPC positions
// use the owning schedule after switching layout, preserving non-XY NPC state.
// The caller owns save-version validation and must discard the candidate on
// false before committing to live. Successful migration updates layoutId.
// Unknown layouts/reverse transitions reject. Equal Coastal layouts retain all
// legal XY and validate/recover fixed-geometry conflicts without legacy mapping
// or NPC rescheduling. Success reports Loaded with truthful movement counters;
// equal Legacy layouts are a no-op. Transient tide/weather and proximity to
// interactables do not invalidate saved same-layout positions.
bool MigrateWorldLayout(World& candidate, LayoutId from, LayoutId to,
                        LayoutLoadReport* report = nullptr);
}  // namespace tide
