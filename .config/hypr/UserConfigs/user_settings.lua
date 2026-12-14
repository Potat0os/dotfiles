-- ==================================================
--  KoolDots (2026)
--  Project URL: https://github.com/LinuxBeginnings
--  License: GNU GPLv3
--  SPDX-License-Identifier: GPL-3.0-or-later
-- ==================================================
-- User settings overrides template.
-- Add your personal hl.config(...) values here.

-- Example:
-- hl.config({
--   general = {
--     gaps_in = 4,
--     gaps_out = 8,
--     border_size = 1,
--   },
-- })
--

-- Disable cursor being centered when swap workspaces
--
 hl.config({
	cursor = {
		no_warps = true,
		warp_on_change_workspace = 0,
        hide_on_key_press = false,
	},
})

hl.config({
  input = {
    kb_layout = "us,ara",
    kb_variant = "",
    kb_model = "pc105+inet",
    kb_options = "",
    kb_rules = "",
    accel_profile = "flat",
    repeat_rate = 50,
    repeat_delay = 300,
    sensitivity = -0.4,
    numlock_by_default = true,
    left_handed = false,
    follow_mouse = 1,
    float_switch_override_focus = false,
    touchpad = {
      disable_while_typing = true,
      natural_scroll = false,
      clickfinger_behavior = false,
      middle_button_emulation = false,
      tap_to_click = true,
      drag_lock = false,
    },
    touchdevice = {
      enabled = true,
    },
    tablet = {
      transform = 0,
      left_handed = false,
    },
  },
})
