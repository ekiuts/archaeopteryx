-- Blur / dim layer rules + window rules (Hyprland 0.57 Lua API)

-- Waybar: blur it and ignore transparent pixels
hl.layer_rule({ match = { namespace = "waybar" }, blur = true })
hl.layer_rule({ match = { namespace = "waybar" }, ignore_alpha = 0.5 })

-- nwg launchers (gtk-layer-shell): blur + dim the background (Garuda signature look)
hl.layer_rule({ match = { namespace = "gtk-layer-shell" }, blur = true })
hl.layer_rule({ match = { namespace = "gtk-layer-shell" }, dim_around = true })

-- wlogout (power menu): blur + dim the background
hl.layer_rule({ match = { namespace = "logout_dialog" }, blur = true })
hl.layer_rule({ match = { namespace = "logout_dialog" }, dim_around = true })

-- hyprlauncher (hyprtoolkit layer shell): blur + dim the background
hl.layer_rule({ match = { namespace = "hyprlauncher" }, blur = true })
hl.layer_rule({ match = { namespace = "hyprlauncher" }, dim_around = true })

-- Floating app windows
hl.window_rule({ match = { class = "^(pavucontrol)$" },       float = true })
hl.window_rule({ match = { class = "^(nm-connection-editor)$" }, float = true })
