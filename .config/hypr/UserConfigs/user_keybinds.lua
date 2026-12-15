-- User keybind overrides.
-- Add, override, or rebind keybinds here.
--
-- =============================================================================
-- KEYBIND RULES & SYNTAX
-- =============================================================================
-- • bind("MODS", "KEY", action, [options])
-- • unbind("MODS", "KEY")
--
-- Supported modifiers:
--   "SUPER", "SHIFT", "CTRL", "ALT", or combinations like "SUPER SHIFT", "SUPER ALT"
--
-- Actions:
--   • exec_cmd("command")       -> launches a terminal command or script
--   • dispatch("dispatcher", [arg]) -> triggers a Hyprland dispatcher (e.g. killactive, togglefloating)
--
-- =============================================================================
-- EXAMPLES
-- =============================================================================
--
-- NOTE ON LUA REBINDS:
--   Yes — same rule as Hyprlang applies in practice: if a key combo is already bound,
--   unbind("MODS", "KEY") first, then bind(...) it to the new action.
--   This keeps behavior explicit and avoids duplicate/conflicting binds.
--
-- 1. ADDING A BRAND NEW KEYBIND (combo not used by default):
--    bind("SUPER", "Z", exec_cmd("ghostty"), { description = "Launch Ghostty" })
--    bind("SUPER SHIFT", "V", exec_cmd("pavucontrol"), { description = "Audio Control" })
--    bind("SUPER", "X", dispatch("killactive"), { description = "Close active window" })
--
-- 2. OVERRIDING AN EXISTING COMBO WITH A DIFFERENT APP/COMMAND:
--    -- To replace what SUPER+Return opens (default: kitty):
--    unbind("SUPER", "Return")
--    bind("SUPER", "Return", exec_cmd("ghostty"), { description = "Launch Ghostty" })
--
-- 3. REBINDING / MOVING AN ACTION TO A NEW KEY COMBINATION:
--    -- Example: Move File Manager from SUPER+E to SUPER+F, and use SUPER+E for Emacs:
--    unbind("SUPER", "E")       -- unbind default file manager from SUPER+E
--    unbind("SUPER", "F")       -- unbind whatever SUPER+F was doing (default: fake fullscreen)
--    bind("SUPER", "F", exec_cmd("$HOME/.config/hypr/scripts/LaunchFileManager.sh '$files' '$term'"), { description = "File manager" })
--    bind("SUPER", "E", exec_cmd("emacsclient -c -a 'emacs'"), { description = "Launch Emacs" })
--
-- 4. REBINDING COMPOSITOR DISPATCHERS (e.g. workspace, fullscreen, floating):
--    unbind("SUPER", "Q")
--    bind("SUPER", "Q", dispatch("killactive"), { description = "Close active window" })
--    unbind("SUPER", "F") -- default fakefullscreen
--    bind("SUPER SHIFT", "F", dispatch("fullscreen", "0"), { description = "Toggle fullscreen" })
--    bind("SUPER ALT", "W", dispatch("workspace", "special:scratchpad"), { description = "Toggle scratchpad" })
--
-- 5. BIND OPTIONS (locked, repeating):
--    -- locked = true     -> runs even when lockscreen is active (e.g. media keys)
--    -- repeating = true  -> repeats when key is held down (e.g. volume / brightness)
--    bind("CTRL ALT", "bracketright", exec_cmd("$HOME/.config/hypr/scripts/Brightness.sh --inc"), { description = "Brightness up", repeating = true })
--    bind("", "XF86AudioMute", exec_cmd("$HOME/.config/hypr/scripts/Volume.sh --toggle"), { description = "Mute audio", locked = true })
--
-- =============================================================================
local user_keybinds_helper = nil
local submap_helper = nil
do
  local source = (debug.getinfo(1, "S") or {}).source or ""
  local source_path = source:match("^@(.+)$")
  local source_dir = source_path and source_path:match("^(.*)/[^/]+$") or nil
  local home = os.getenv("HOME") or ""

  -- Load a helper module from the first candidate path that defines what we
  -- expect. Each helper is loaded exactly once, so a local copy always wins
  -- over the shipped template and no module is executed twice.
  local function load_helper(file_name, validate)
    local candidate_paths = {
      source_dir and (source_dir .. "/../lua/" .. file_name) or nil,
      home ~= "" and (home .. "/.config/hypr/lua/" .. file_name) or nil,
      home ~= "" and (home .. "/.config/hypr/" .. file_name) or nil,
    }

    local tried_paths = {}
    for _, helper_path in ipairs(candidate_paths) do
      if helper_path then
        table.insert(tried_paths, helper_path)
        local f = io.open(helper_path, "r")
        if f then
          f:close()
          local loaded_ok, loaded_helpers = pcall(dofile, helper_path)
          if loaded_ok and type(loaded_helpers) == "table" and validate(loaded_helpers) then
            return loaded_helpers
          end
        end
      end
    end

    return nil, tried_paths
  end

  local tried_paths
  user_keybinds_helper, tried_paths = load_helper("user_keybinds_helper.lua", function(helpers)
    return helpers.bind ~= nil
  end)
  if not user_keybinds_helper then
    error("Failed to load user_keybinds_helper.lua from: " .. table.concat(tried_paths or {}, ", "))
  end

  -- submap_helper is optional: a missing or broken file must not take down all
  -- user keybinds, so it degrades to a warning and the keybinds below still load.
  submap_helper = load_helper("submap_helper.lua", function(helpers)
    return helpers.submap ~= nil
  end)
end

local exec_cmd = user_keybinds_helper.exec_cmd
local dispatch = user_keybinds_helper.dispatch
local bind = user_keybinds_helper.bind
local unbind = user_keybinds_helper.unbind
local submap = submap_helper and submap_helper.submap or nil
if not submap then
  print("[WARN] submap_helper.lua was not found; the submap.* helpers are unavailable. "
    .. "Copy config/hypr/lua/submap_helper.lua to ~/.config/hypr/lua/ to enable them.")
end

-- =============================================================================
-- DISPLAY LAYOUTS
-- =============================================================================
-- SUPER+ALT+D opens the layout menu for the monitor set in front of you.
-- SUPER+ALT+W applies a layout named Work directly, which is also the fallback
-- for when rofi will not start. Both combos were free: SUPER+ALT+H and
-- SUPER+ALT+P are taken by "horizontal scroll right" and the KB-passthrough
-- submap.
bind(
  "SUPER ALT",
  "D",
  exec_cmd("$HOME/.config/hypr/scripts/DisplayProfileMenu.sh"),
  { description = "Display layouts: menu for this monitor set" }
)
bind(
  "SUPER ALT",
  "W",
  -- A bare layout name is the controller's "apply this layout" verb, passed
  -- after -- so a name that looks like an option stays data. Create a layout
  -- called Work (menu -> Edit parameters) and this key applies it.
  exec_cmd("$HOME/.config/hypr/scripts/DisplayProfile.sh -- Work"),
  { description = "Display layouts: apply the layout named Work" }
)

--------------------
-- Potato's Binds --
--------------------

-- Rebinds

unbind(
  "SUPER",
  "D",
  exec_cmd(
    "pkill rofi || true; $HOME/.config/hypr/scripts/RofiFocusedWallpaperLink.sh >/dev/null 2>&1 || true; rofi -show drun -modi drun,filebrowser,run,window -config $HOME/.config/hypr/rofi/config.rasi"
  ),
  { description = "app launcher" }
)

unbind("SUPER", "A", exec_cmd("$HOME/.config/hypr/scripts/OverviewToggle.sh"), { description = "desktop overview" })
unbind("SUPER", "S", exec_cmd("$HOME/.config/hypr/scripts/RofiSearch.sh"), { description = "web search" })

bind(
  "SUPER",
  "A",
  exec_cmd(
    "pkill rofi || true; $HOME/.config/hypr/scripts/RofiFocusedWallpaperLink.sh >/dev/null 2>&1 || true; rofi -show drun -modi drun,filebrowser,run,window -config $HOME/.config/hypr/rofi/config.rasi"
  ),
  { description = "app launcher" }
)

bind("SUPER", "S", exec_cmd("$HOME/.config/hypr/scripts/OverviewToggle.sh"), { description = "desktop overview" })

------------------

unbind("SUPER", "C", exec_cmd("$HOME/.config/hypr/scripts/rofi-ssh-menu.sh"), { description = "SSH session manager" })
bind("SUPER", "C", exec_cmd("$HOME/.config/hypr/UserScripts/RofiCalc.sh"), { description = "calculator" })

unbind(
  "SUPER",
  "T",
  exec_cmd("$HOME/.config/hypr/scripts/ThemeChanger.sh"),
  { description = "Global theme switcher using Wallust" }
)
-- A keybind to toggle turning off and on
hl.device({
    name = "elan0710:00-04f3:30ed-touchpad",
    enabled = false,
})
-- this ^ is place holder

unbind("SUPER ALT", "V", exec_cmd("$HOME/.config/hypr/scripts/ClipManager.sh"), { description = "clipboard manager" })
bind("SUPER", "V", exec_cmd("$HOME/.config/hypr/scripts/ClipManager.sh"), { description = "clipboard manager" })


unbind(
  "SUPER CTRL",
  "W",
  exec_cmd("$HOME/.config/hypr/scripts/RofiWlogoutTheme.sh"),
  { description = "wlogout theme selector" }
)
bind("SUPER CTRL", "W", exec_cmd("$HOME/.config/hypr/scripts/WallpaperSelect.sh"), { description = "select wallpaper" })

unbind("SUPER", "W", exec_cmd("$HOME/.config/hypr/scripts/WallpaperSelect.sh"), { description = "select wallpaper" })
unbind("SUPER", "SPACE", dispatch("togglefloating", ""), { description = "Float current window" })
bind("SUPER", "w", dispatch("togglefloating", ""), { description = "Float current window" })

unbind(
  "SUPER",
  "N",
  exec_cmd("$HOME/.config/hypr/scripts/Hyprsunset.sh toggle"),
  { description = "Toggle Hyprsunset - night light" }
)
bind(
  "SUPER CTRL",
  "N",
  exec_cmd("$HOME/.config/hypr/scripts/Hyprsunset.sh toggle"),
  { description = "Toggle Hyprsunset - night light" }
)

unbind("SUPER", "k", function()
  layout_cycle("previous")
end, { description = "cycle previous (layout-aware)" })
unbind(
  "ALT",
  "Shift_L",
  exec_cmd("$HOME/.config/hypr/scripts/KeyboardLayout.sh switch"),
  { description = "switch keyboard layout globally", locked = true }
)

bind(
  "SUPER",
  "K",
  exec_cmd("$HOME/.config/hypr/scripts/KeyboardLayout.sh switch"),
  { description = "switch keyboard layout globally", locked = true }
)

unbind("CTRL ALT", "L", exec_cmd("$HOME/.config/hypr/scripts/LockScreen.sh"), { description = "lock screen" })
bind("SUPER", "L", exec_cmd("$HOME/.config/hypr/scripts/LockScreen.sh"), { description = "lock screen" })

unbind("SUPER SHIFT", "N", exec_cmd("swaync-client -t -sw"), { description = "notification panel" })
bind("SUPER", "N", exec_cmd("swaync-client -t -sw"), { description = "notification panel" })

unbind("SUPER", "j", function()
  layout_cycle("next")
end, { description = "cycle next (layout-aware)" })
unbind("SUPER SHIFT", "I", dispatch("layoutmsg", "togglesplit"), { description = "toggle split (dwindle)" })
bind("SUPER", "J", dispatch("layoutmsg", "togglesplit"), { description = "toggle split (dwindle)" })


unbind("SUPER", "M", hl.dsp.layout("splitratio 0.3"), { description = "set split ratio 0.3" })
unbind("SUPER SHIFT", "M", exec_cmd("$HOME/.config/hypr/UserScripts/RofiBeats.sh"), { description = "online music" })
bind("SUPER", "M", exec_cmd("$HOME/.config/hypr/UserScripts/RofiBeats.sh"), { description = "online music" })

-- Newbinds
bind("SUPER SHIFT", "T", exec_cmd("thunar"), { description = "opens thunar" })

-- Unbinds
unbind("SUPER ALT", "C", exec_cmd("$HOME/.config/hypr/UserScripts/RofiCalc.sh"), { description = "calculator" })
unbind("SUPER", "H", exec_cmd("$HOME/.config/hypr/scripts/KeyHints.sh"), { description = "help / cheat sheet" })
unbind("SUPER ALT", "E", exec_cmd("$HOME/.config/hypr/scripts/RofiEmoji.sh"), { description = "emoji menu" })
unbind(
  "SUPER CTRL",
  "K",
  exec_cmd("$HOME/.config/hypr/scripts/Kitty_themes.sh"),
  { description = "Kitty theme selector" }
)
unbind(
  "SUPER CTRL",
  "R",
  exec_cmd("$HOME/.config/hypr/scripts/RofiThemeSelector.sh"),
  { description = "rofi theme selector" }
)
unbind(
  "SUPER CTRL SHIFT",
  "R",
  exec_cmd("pkill rofi || true && $HOME/.config/hypr/scripts/RofiThemeSelector-modified.sh"),
  { description = "rofi theme selector (modified)" }
)
unbind(
  "SUPER CTRL",
  "G",
  exec_cmd("$HOME/.config/hypr/scripts/Ghostty_themes.sh"),
  { description = "Ghostty theme selector" }
)
unbind(
  "SUPER SHIFT",
  "B",
  exec_cmd("$HOME/.config/hypr/UserScripts/RainbowBorders-low-cpu.sh  --run-once"),
  { description = "Set static Rainbow Border" }
)
unbind(
  "ALT SHIFT",
  "S",
  exec_cmd("$HOME/.config/hypr/scripts/hyprshot.sh -m region -o $HOME/Pictures/Screenshots"),
  { description = "Hyprshot Screen Capture" }
)
unbind(
  "SUPER ALT",
  "SPACE",
  exec_cmd("$HOME/.config/hypr/scripts/Float-all-Windows.sh"),
  { description = "Float all windows" }
)
unbind("SUPER CTRL", "SPACE", function()
  local actions = rawget(_G, "KOOLDOTS_WINDOW_ACTIONS")
  if actions and actions.same_size_floating then
    actions.same_size_floating()
  end
end, { description = "Float all windows same size" })
unbind("SUPER ALT", "mouse_down", function()
  local factor = (hl and hl.get_config and (hl.get_config("cursor.zoom_factor") or hl.get_config("cursor:zoom_factor")))
    or 1.0
  if factor < 1.0 then
    factor = 1.0
  end
  local new_factor = factor * 1.5
  if new_factor > 16.0 then
    new_factor = 16.0
  end
  if hl and hl.config then
    hl.config({ cursor = { zoom_factor = new_factor } })
  end
end, { description = "zoom in" })
unbind("SUPER ALT", "mouse_up", function()
  local factor = (hl and hl.get_config and (hl.get_config("cursor.zoom_factor") or hl.get_config("cursor:zoom_factor")))
    or 1.0
  local new_factor = factor / 1.5
  if new_factor < 1.0 then
    new_factor = 1.0
  end
  if hl and hl.config then
    hl.config({ cursor = { zoom_factor = new_factor } })
  end
end, { description = "zoom out" })
unbind("SUPER CTRL", "B", exec_cmd("$HOME/.config/hypr/scripts/WaybarStyles.sh"), { description = "waybar styles menu" })
unbind("SUPER ALT", "B", exec_cmd("$HOME/.config/hypr/scripts/WaybarLayout.sh"), { description = "waybar layout menu" })
unbind(
  "SUPER SHIFT",
  "W",
  exec_cmd("$HOME/.config/hypr/scripts/WallpaperEffects.sh"),
  { description = "wallpaper effects" }
)
unbind(
  "CTRL ALT",
  "W",
  exec_cmd("$HOME/.config/hypr/UserScripts/WallpaperRandom.sh"),
  { description = "random wallpaper" }
)
unbind("SUPER SHIFT", "A", exec_cmd("$HOME/.config/hypr/scripts/Animations.sh"), { description = "animations menu" })
unbind(
  "SHIFT",
  "Alt_L",
  exec_cmd("$HOME/.config/hypr/scripts/Tak0-Per-Window-Switch.sh"),
  { description = "switch keyboard layout per-window", locked = true }
)
unbind(
  "SHIFT",
  "Alt_R",
  exec_cmd("$HOME/.config/hypr/scripts/Tak0-Per-Window-Switch.sh"),
  { description = "switch keyboard layout per-window", locked = true }
)
unbind(
  "SUPER SHIFT",
  "O",
  exec_cmd("$HOME/.config/hypr/scripts/ZshChangeTheme.sh"),
  { description = "change oh-my-zsh theme" }
)
unbind("SUPER CTRL", "D", dispatch("layoutmsg", "removemaster"), { description = "remove master" })
unbind("SUPER", "I", dispatch("layoutmsg", "addmaster"), { description = "add master" })
unbind("SUPER CTRL", "Return", dispatch("layoutmsg", "swapwithmaster"), { description = "swap with master" })
unbind("SUPER", "P", dispatch("pseudo", ""), { description = "toggle pseudo (dwindle)" })

