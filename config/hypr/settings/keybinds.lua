-- Keybindings (Hyprland 0.57 Lua API)
local mainMod = "SUPER"

-- Launchers / apps
hl.bind(mainMod .. " + K",            hl.dsp.exec_cmd("kitty"))
hl.bind(mainMod .. " + Z",            hl.dsp.exec_cmd("zeditor"))
hl.bind(mainMod .. " + B",            hl.dsp.exec_cmd("librewolf"))
hl.bind(mainMod .. " + T",            hl.dsp.exec_cmd("thunar"))
hl.bind(mainMod .. " + M",            hl.dsp.exec_cmd("kitty micro"))
hl.bind(mainMod .. " + V",            hl.dsp.exec_cmd("mpv --idle=yes"))
hl.bind(mainMod .. " + D",            hl.dsp.exec_cmd("hyprlauncher"))
hl.bind(mainMod .. " + SHIFT + S",    hl.dsp.exec_cmd("hyprshutdown"))
hl.bind(mainMod .. " + Y",            hl.dsp.exec_cmd("kitty yazi"))

-- Window management
hl.bind(mainMod .. " + Q",            hl.dsp.window.close())
hl.bind(mainMod .. " + F",            hl.dsp.window.fullscreen())
hl.bind(mainMod .. " + SPACE",        hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + X",            hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + SHIFT + H",    hl.dsp.focus({ workspace = "previous" }))   -- previous workspace

-- System
hl.bind(mainMod .. " + SHIFT + Q",    hl.dsp.exec_cmd("hyprlock"))
hl.bind(mainMod .. " + L",            hl.dsp.exec_cmd("hyprlock"))                       -- lock screen
hl.bind(mainMod .. " + SHIFT + V",    hl.dsp.exec_cmd("hyprpwcenter"))                   -- pipewire control center
hl.bind("Print",                      hl.dsp.exec_cmd("hyprshot -m output"))            -- screenshot fullscreen
hl.bind("SHIFT + Print",              hl.dsp.exec_cmd("hyprshot -m region"))             -- screenshot region

-- Move focus with mainMod + arrow keys
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))

-- Switch / move workspaces with mainMod + [0-9] / SHIFT + [0-9]
for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Special scratchpad workspace
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + M", hl.dsp.window.move({ workspace = "special:magic" }))

-- Media / brightness keys
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown",hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true })
