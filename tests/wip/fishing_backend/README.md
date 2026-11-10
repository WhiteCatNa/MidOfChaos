# Fishing backend integration drafts — not registered or verified

These are unfinished cross-module test drafts preserved at the user's end-of-day request. They were prepared against a still-developing fishing session API and have not been compiled or run. They are not part of the test suite and must not be treated as evidence of behavior.

The current branch `codex/fishing-backend-20261108` is a partial backend integration based on ab96b05, including NPC2, supply, and the pasture text conversion. Fishing session Core/Bridge and the cross-module active/paused purchase and movement gates are not integrated. A fresh ABI rebuild, finalized API alignment, explicit Core and Bridge guards, successful tests, and integration review are required before this branch can be merged to main.

The C++ draft sketches phase-only busy checks and controlled counterfactual quality checks; the Godot draft sketches public cast, paused save/load, transaction rejection, cart purchase and another cast. Neither has been validated against the final Core source. Confirm ownership and freeze state before resuming.
