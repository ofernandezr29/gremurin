-- Default programs. Override any of these in local.lua.
local function has(bin) return os.execute("command -v " .. bin .. " >/dev/null 2>&1") == true end
local function first(list) for _, b in ipairs(list) do if has(b) then return b end end return list[#list] end

GREM_CFG    = os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")
GREM_BIN    = GREM_CFG .. "/gremurin/bin/"
terminal    = first({ "kitty", "alacritty", "foot" })
-- kitty en una sola instancia: cada ventana nueva no arranca otro proceso (~150 MB menos por ventana)
if terminal == "kitty" then terminal = "kitty -1" end
fileManager = first({ "thunar", "nautilus", "dolphin", "pcmanfm-qt" })
browser     = first({ "zen-browser", "epiphany", "firefox", "chromium" })
launcher    = GREM_BIN .. "grem-launch"
