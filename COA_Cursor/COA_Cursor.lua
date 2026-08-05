--[[--------------------------------------------------------------------------
  COA Cursor  ·  nucleo
  Cliente objetivo: 3.3.5a (Interface 30300) - Conquest of Azeroth / Ascension

  Dos capas independientes que siguen al puntero, las dos del mismo color:
    1. CIRCULO - anillo grande alrededor del puntero
    2. HALO    - resplandor pegado al puntero

  El addon NO toca el cursor del juego. Ni lo oculta, ni lo sustituye, ni llama
  a SetCursor. Solo dibuja encima. Es imposible que te deje sin cursor.

  Por que no tine el guantelete de Blizzard (probado y descartado el 2026-08-05):
    - La unica via para cambiar el icono del cursor es SetCursor, y solo acepta
      ficheros BLP. Los TGA no valen: se probo con uno que estaba en disco y el
      cliente lo seguia registrando en `Logs\MissingFiles.txt` como ausente.
    - Cuando SetCursor no puede cargar el fichero, el cliente pinta un CUADRADO
      VERDE de textura ausente en el sitio del cursor.
    - El arte del guantelete esta dentro de los .MPQ (en disco, `Interface\` solo
      contiene `AddOns`), asi que habria que escribir un extractor de MPQ.
    - Y aun con todo eso, solo se podrian ofrecer colores precocinados, no un
      selector RGB, y habria que reaplicar el cursor cada fotograma porque el
      cliente lo restablece al pasar por encima de cualquier cosa.
    Cuatro pegas independientes. Se retiro el modulo entero en la version 2.0.
----------------------------------------------------------------------------]]

local ADDON = "COA_Cursor"
local MEDIA = "Interface\\AddOns\\COA_Cursor\\media\\"

COA_Cursor = {}
local A = COA_Cursor
A.VERSION = "2.0"
A.MEDIA = MEDIA

--------------------------------------------------------------------------
-- Paleta y formas
--------------------------------------------------------------------------

A.PALETTE = {
	{ "Rojo",     1.00, 0.10, 0.10 },
	{ "Naranja",  1.00, 0.48, 0.00 },
	{ "Amarillo", 1.00, 0.91, 0.00 },
	{ "Lima",     0.49, 1.00, 0.00 },
	{ "Verde",    0.00, 1.00, 0.40 },
	{ "Cian",     0.00, 0.90, 1.00 },
	{ "Azul",     0.10, 0.40, 1.00 },
	{ "Violeta",  0.62, 0.24, 1.00 },
	{ "Magenta",  1.00, 0.00, 0.78 },
	{ "Rosa",     1.00, 0.24, 0.48 },
}

A.SHAPES = {
	"glow", "glow_tight", "halo", "dot",
	"ring_thin", "ring_med", "ring_thick", "ring_glow",
	"crosshair", "crosshair_ring",
}

--------------------------------------------------------------------------
-- Valores por defecto
--------------------------------------------------------------------------

local DEFAULTS = {
	enabled = true,
	color = { r = 0.00, g = 1.00, b = 0.40 },

	circle = {
		show = true, shape = "ring_med", size = 96,
		alpha = 0.85, blend = "ADD", ox = 8, oy = -8,
	},
	halo = {
		show = true, shape = "glow", size = 44,
		alpha = 0.70, blend = "ADD", ox = 8, oy = -8,
	},

	hideInCombat = false,
	hideOutOfCombat = false,
	fadeWhenIdle = false,
	idleSeconds = 2.0,
}

local function CopyDefaults(src, dst)
	if type(dst) ~= "table" then dst = {} end
	for k, v in pairs(src) do
		if type(v) == "table" then
			dst[k] = CopyDefaults(v, dst[k])
		elseif dst[k] == nil then
			dst[k] = v
		end
	end
	return dst
end

--------------------------------------------------------------------------
-- Marcos
--------------------------------------------------------------------------

-- Marco de dibujo: hijo de UIParent, para que se oculte con la interfaz (Alt+Z).
local root = CreateFrame("Frame", "COA_CursorFrame", UIParent)
root:SetFrameStrata("TOOLTIP")
root:SetToplevel(true)
root:SetWidth(1)
root:SetHeight(1)
root:SetPoint("CENTER", UIParent, "CENTER", 0, 0)

local texCircle = root:CreateTexture(nil, "BACKGROUND")
local texHalo   = root:CreateTexture(nil, "ARTWORK")

A.root = root
A.textures = { circle = texCircle, halo = texHalo }

-- Motor del bucle. Sin padre, para que siga corriendo con la interfaz oculta.
local driver = CreateFrame("Frame")

--------------------------------------------------------------------------
-- Estado
--------------------------------------------------------------------------

local db                        -- alias de COA_CursorDB
local effScale = 1              -- escala efectiva cacheada
local inCombat = false
local lastX, lastY = -1, -1
local idleTime = 0
local fade = 1
local loaded = false

local function PX(v) return v / effScale end

--------------------------------------------------------------------------
-- Aplicar configuracion a las texturas
--------------------------------------------------------------------------

local function LayoutLayer(tex, cfg)
	local s = PX(cfg.size)
	tex:SetWidth(s)
	tex:SetHeight(s)
	tex:ClearAllPoints()
	tex:SetPoint("CENTER", root, "CENTER", PX(cfg.ox), PX(cfg.oy))
	tex:SetBlendMode(cfg.blend)
	tex:SetVertexColor(db.color.r, db.color.g, db.color.b, cfg.alpha)
end

function A:Refresh()
	if not db then return end
	effScale = root:GetEffectiveScale()
	if not effScale or effScale <= 0 then effScale = 1 end

	texCircle:SetTexture(MEDIA .. db.circle.shape)
	LayoutLayer(texCircle, db.circle)
	if db.circle.show then texCircle:Show() else texCircle:Hide() end

	texHalo:SetTexture(MEDIA .. db.halo.shape)
	LayoutLayer(texHalo, db.halo)
	if db.halo.show then texHalo:Show() else texHalo:Hide() end

	if COA_CursorOptions_Refresh then COA_CursorOptions_Refresh() end
end

function A:SetColor(r, g, b)
	db.color.r, db.color.g, db.color.b = r, g, b
	self:Refresh()
end

function A:GetDB() return db end
function A:GetDefaults() return DEFAULTS end

function A:ResetToDefaults()
	COA_CursorDB = CopyDefaults(DEFAULTS, {})
	db = COA_CursorDB
	self:Refresh()
end

--------------------------------------------------------------------------
-- Bucle principal
--------------------------------------------------------------------------

local function VisibleNow()
	if not db.enabled then return false end
	if not UIParent:IsShown() then return false end
	if db.hideInCombat and inCombat then return false end
	if db.hideOutOfCombat and not inCombat then return false end
	return true
end

local function OnUpdate(self, elapsed)
	if not loaded then return end

	if not VisibleNow() then
		if root:IsShown() then root:Hide() end
		return
	end

	local x, y = GetCursorPosition()
	if not x then return end

	-- Reposo
	if x == lastX and y == lastY then
		idleTime = idleTime + elapsed
	else
		idleTime = 0
		lastX, lastY = x, y
	end

	if db.fadeWhenIdle and idleTime > db.idleSeconds then
		fade = fade - elapsed * 2.5
		if fade < 0 then fade = 0 end
	else
		fade = fade + elapsed * 6
		if fade > 1 then fade = 1 end
	end

	if not root:IsShown() then root:Show() end
	root:SetAlpha(fade)
	root:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / effScale, y / effScale)
end

driver:SetScript("OnUpdate", OnUpdate)

--------------------------------------------------------------------------
-- Eventos
--------------------------------------------------------------------------

driver:RegisterEvent("ADDON_LOADED")
driver:RegisterEvent("PLAYER_LOGIN")
driver:RegisterEvent("PLAYER_ENTERING_WORLD")
driver:RegisterEvent("UI_SCALE_CHANGED")
driver:RegisterEvent("DISPLAY_SIZE_CHANGED")
driver:RegisterEvent("PLAYER_REGEN_ENABLED")
driver:RegisterEvent("PLAYER_REGEN_DISABLED")

driver:SetScript("OnEvent", function(self, event, arg1)
	if event == "ADDON_LOADED" then
		if arg1 ~= ADDON then return end
		COA_CursorDB = CopyDefaults(DEFAULTS, COA_CursorDB)
		db = COA_CursorDB
		-- Limpieza de los guardados de 1.x: el modulo del puntero ya no existe.
		db.pointer = nil
		loaded = true
		A:Refresh()

	elseif event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD"
		or event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" then
		inCombat = InCombatLockdown() and true or false
		if loaded then A:Refresh() end

	elseif event == "PLAYER_REGEN_DISABLED" then
		inCombat = true

	elseif event == "PLAYER_REGEN_ENABLED" then
		inCombat = false
	end
end)

--------------------------------------------------------------------------
-- Comandos
--------------------------------------------------------------------------

local function Say(msg)
	DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99COA Cursor|r: " .. msg)
end
A.Say = Say

local function Trim(s) return (string.gsub(s, "^%s*(.-)%s*$", "%1")) end

SLASH_COACURSOR1 = "/coacursor"
SLASH_COACURSOR2 = "/coac"
SlashCmdList["COACURSOR"] = function(msg)
	msg = Trim(string.lower(msg or ""))
	local cmd, rest = string.match(msg, "^(%S*)%s*(.*)$")

	if cmd == "" or cmd == "config" or cmd == "opciones" then
		if COA_CursorOptionsPanel and InterfaceOptionsFrame_OpenToCategory then
			InterfaceOptionsFrame_OpenToCategory(COA_CursorOptionsPanel)
			InterfaceOptionsFrame_OpenToCategory(COA_CursorOptionsPanel)
		else
			Say("el panel de opciones no esta disponible.")
		end

	elseif cmd == "off" then
		db.enabled = false
		root:Hide()
		A:Refresh()
		Say("apagado. |cffffff00/coac on|r para volver.")

	elseif cmd == "on" then
		db.enabled = true
		A:Refresh()
		Say("encendido.")

	elseif cmd == "toggle" then
		db.enabled = not db.enabled
		A:Refresh()
		Say(db.enabled and "encendido." or "apagado.")

	elseif cmd == "color" then
		local r, g, b = string.match(rest, "^([%d%.]+)%s+([%d%.]+)%s+([%d%.]+)$")
		r, g, b = tonumber(r), tonumber(g), tonumber(b)
		if r and g and b then
			if r > 1 or g > 1 or b > 1 then r, g, b = r / 255, g / 255, b / 255 end
			A:SetColor(r, g, b)
			Say(string.format("color = %.2f %.2f %.2f", r, g, b))
		else
			local hit
			for _, c in ipairs(A.PALETTE) do
				if string.lower(c[1]) == rest then hit = c end
			end
			if hit then
				A:SetColor(hit[2], hit[3], hit[4])
				Say("color = " .. hit[1])
			else
				Say("uso: |cffffff00/coac color 1 0 0|r  o  |cffffff00/coac color verde|r")
			end
		end

	elseif cmd == "reset" then
		A:ResetToDefaults()
		Say("valores por defecto restaurados.")

	else
		Say("comandos: |cffffff00config|r · |cffffff00on|r · |cffffff00off|r · |cffffff00toggle|r · |cffffff00color <r g b>|r · |cffffff00reset|r")
	end
end

--------------------------------------------------------------------------
-- Atajo de teclado
--------------------------------------------------------------------------

BINDING_HEADER_COA_CURSOR = "COA Cursor"
BINDING_NAME_COA_CURSOR_TOGGLE = "Encender / apagar COA Cursor"

function COA_Cursor_ToggleAll()
	SlashCmdList["COACURSOR"]("toggle")
end
