# White chicken motion v1

Original accepted deterministic derivative copied byte-for-byte from art-staging-chicken-motion-20261108/derived. PNG SHA256 ecad77c127e50fddfeb6eb2fb472e843d47f7eb226c9e957029eaa89b5d86464. The existing regions.json is copied unchanged, including original imagegen and user-authorized pixel-reuse provenance. No static livestock-v1 files replaced.

SampleArt.chicken_motion_frame(state, frame) accepts only idle with local frame0..1 or walk with local frame0..3. It returns the existing24x20 frame texture with no recrop/rescale/recenter; walk maps to atlas slots2..5. Invalid state/index or bad resource returns null; consumer must fall back to original static animal. No auto modulo, no movement rules or invented walking. Only south-facing white chicken is represented.

chicken_motion_metadata(): native_canvas=(24,20), native_feet=(12,19) pixel index, feet=(12,20) bottom boundary for renderer placement, world_pixel_size=0.5, direction=south, idle_count=2, walk_count=4. Invalid resource returns empty metadata. chicken_motion_status() exposes ok/error without log spam; data is lazy loaded once per SampleArt instance.

Reader validates fixed metadata, exact PNG identity declared in contract, and imported decoded RGBA SHA256 (transparent RGB normalized) against the accepted atlas. It does not require raw PNG access in exported packs; uses Texture2D.get_image, so imported/compressed runtime resources remain supported. Changed visible pixels, sequence, rectangles, anchors or invalid source are rejected rather than shown as the wrong frame. Tests are owned by this reader task; actual WorldView/Core motion integration, window and full App/PCK checks are separate gates.
