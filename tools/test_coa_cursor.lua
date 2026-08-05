--[[--------------------------------------------------------------------------
  Banco de pruebas de COA_Cursor con un simulacro de la API de WoW 3.3.5.

  El simulacro tiene LISTA BLANCA de metodos: si el addon llama a un metodo que
  no esta en la lista, la prueba PETA. Asi se caza el usar API que no existe en
  3.3.5, no solo los errores de sintaxis.
----------------------------------------------------------------------------]]

local fails, checks = 0, 0
local function ok(cond, label, extra)
	checks = checks + 1
	if cond then
		print(string.format("  [ok]   %s", label))
	else
		fails = fails + 1
		print(string.format("  [FALLO] %s   %s", label, extra or ""))
	end
end
local function section(t) print("\n== " .. t .. " ==") end

--------------------------------------------------------------------------
-- Simulacro
--------------------------------------------------------------------------

local calls = { SetCursor = {}, ResetCursor = 0 }
local frames = {}

-- Metodos que existen de verdad en 3.3.5. Cualquier otro -> error.
local FRAME_METHODS = {
	"SetPoint", "ClearAllPoints", "SetAllPoints", "SetWidth", "SetHeight",
	"Show", "Hide", "IsShown", "SetAlpha", "GetAlpha", "SetScript", "GetScript",
	"RegisterEvent", "UnregisterEvent", "CreateTexture", "CreateFontString",
	"SetFrameStrata", "SetFrameLevel", "SetToplevel", "GetEffectiveScale",
	"SetBackdrop", "SetBackdropColor", "SetBackdropBorderColor",
	"SetMinMaxValues", "SetValueStep", "SetValue", "GetValue",
	"SetChecked", "GetChecked", "SetText", "GetText", "SetParent", "GetName",
	"SetColorRGB", "GetColorRGB", "RegisterForClicks", "EnableMouse",
	"SetOwner", "AddLine", "SetJustifyH", "SetTexture", "GetTexture",
	"SetVertexColor", "SetBlendMode", "SetTexCoord",
}

local function newObj(kind, name)
	local o = { __kind = kind, __name = name, __shown = true, __points = {},
	            __scripts = {}, __value = 0, __checked = nil, __alpha = 1,
	            __color = {}, __texture = nil, __blend = nil, __size = {} }

	function o:SetPoint(p, rel, relP, x, y)
		self.__points[p] = { rel = rel, relPoint = relP, x = x, y = y }
	end
	function o:ClearAllPoints() self.__points = {} end
	function o:SetAllPoints() self.__points.ALL = true end
	function o:SetWidth(v) self.__size.w = v end
	function o:SetHeight(v) self.__size.h = v end
	function o:Show() self.__shown = true end
	function o:Hide() self.__shown = false end
	function o:IsShown() return self.__shown end
	function o:SetAlpha(v) self.__alpha = v end
	function o:GetAlpha() return self.__alpha end
	function o:SetScript(k, fn) self.__scripts[k] = fn end
	function o:GetScript(k) return self.__scripts[k] end
	function o:RegisterEvent(e) self.__events = self.__events or {}; self.__events[e] = true end
	function o:UnregisterEvent(e) if self.__events then self.__events[e] = nil end end
	function o:SetFrameStrata() end
	function o:SetFrameLevel() end
	function o:SetToplevel() end
	function o:GetEffectiveScale() return _G.__EFF_SCALE or 1 end
	function o:SetBackdrop() end
	function o:SetBackdropColor() end
	function o:SetBackdropBorderColor(r, g, b, a) self.__border = { r, g, b, a } end
	function o:SetMinMaxValues(a, b) self.__min, self.__max = a, b end
	function o:SetValueStep(s) self.__step = s end
	function o:SetValue(v)
		self.__value = v
		local fn = self.__scripts.OnValueChanged
		if fn then fn(self, v) end
	end
	function o:GetValue() return self.__value end
	function o:SetChecked(v) self.__checked = v end
	function o:GetChecked() return self.__checked end
	function o:SetText(t) self.__text = t end
	function o:GetText() return self.__text end
	function o:SetParent(p) self.__parent = p end
	function o:GetName() return self.__name end
	function o:SetColorRGB(r, g, b) self.__color = { r, g, b } end
	function o:GetColorRGB() return self.__color[1], self.__color[2], self.__color[3] end
	function o:RegisterForClicks() end
	function o:EnableMouse() end
	function o:SetOwner() end
	function o:AddLine() end
	function o:SetJustifyH() end
	function o:SetTexture(t) self.__texture = t end
	function o:GetTexture() return self.__texture end
	function o:SetVertexColor(r, g, b, a) self.__color = { r, g, b, a } end
	function o:SetBlendMode(m) self.__blend = m end
	function o:SetTexCoord() end

	function o:CreateTexture(nm, layer)
		local t = newObj("Texture", nm)
		t.__layer = layer
		return t
	end
	function o:CreateFontString(nm, layer, tmpl)
		return newObj("FontString", nm)
	end

	-- Lista blanca: cualquier metodo desconocido revienta la prueba.
	-- Las claves internas del simulacro (prefijo __) se dejan pasar como nil.
	setmetatable(o, {
		__index = function(_, k)
			if type(k) == "string" and string.sub(k, 1, 2) == "__" then return nil end
			error("METODO/CAMPO NO EXISTENTE EN 3.3.5 (o no simulado): " .. tostring(k), 2)
		end,
	})
	return o
end

_G.__EFF_SCALE = 0.83

function CreateFrame(kind, name, parent, template)
	local f = newObj(kind, name)
	f.__parent = parent
	f.__template = template
	if name then _G[name] = f end
	-- Las plantillas de Blizzard crean hijos con nombre
	if template == "OptionsSliderTemplate" and name then
		_G[name .. "Low"] = newObj("FontString", name .. "Low")
		_G[name .. "High"] = newObj("FontString", name .. "High")
		_G[name .. "Text"] = newObj("FontString", name .. "Text")
	elseif template == "UICheckButtonTemplate" and name then
		_G[name .. "Text"] = newObj("FontString", name .. "Text")
	end
	table.insert(frames, f)
	return f
end

UIParent = newObj("Frame", "UIParent")
WorldFrame = newObj("Frame", "WorldFrame")
InterfaceOptionsFramePanelContainer = newObj("Frame", "InterfaceOptionsFramePanelContainer")
GameTooltip = newObj("GameTooltip", "GameTooltip")
ColorPickerFrame = newObj("Frame", "ColorPickerFrame")
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) _G.__LAST_MSG = m end }
SlashCmdList = {}

_G.__CURSOR_X, _G.__CURSOR_Y = 0, 0
_G.__MOUSEOVER = false
_G.__CURSOR_INFO = nil
_G.__TARGETING = false
_G.__COMBAT = false

function GetCursorPosition() return _G.__CURSOR_X, _G.__CURSOR_Y end
function SetCursor(p) table.insert(calls.SetCursor, p); return true end
function ResetCursor() calls.ResetCursor = calls.ResetCursor + 1 end
function GetCursorInfo() return _G.__CURSOR_INFO end
function SpellIsTargeting() return _G.__TARGETING end
function InRepairMode() return false end
function UnitExists(u) return (u == "mouseover") and _G.__MOUSEOVER or false end
function InCombatLockdown() return _G.__COMBAT end
local categories = {}
function InterfaceOptions_AddCategory(p) table.insert(categories, p) end
function InterfaceOptionsFrame_OpenToCategory(p) _G.__OPENED = p end

--------------------------------------------------------------------------
-- Carga
--------------------------------------------------------------------------

section("Carga de los ficheros")
local base = (arg and arg[1]) or "COA_Cursor"
dofile(base .. "/COA_Cursor.lua")
ok(type(COA_Cursor) == "table", "COA_Cursor.lua se carga y expone la tabla")
dofile(base .. "/COA_Options.lua")
ok(type(COA_CursorOptions_Refresh) == "function", "COA_Options.lua se carga y define el refresco")
ok(#categories == 2, "registra 2 paginas en Opciones de Interfaz", "(" .. #categories .. ")")
ok(categories[2].parent == "COA Cursor", "la subpagina cuelga de la principal")
-- Fallo real cazado el 2026-08-04: las paginas nacian visibles y se dibujaban
-- las tres a la vez encima de la pagina de Blizzard.
local vis = 0
for _, c in ipairs(categories) do if c.__shown then vis = vis + 1 end end
ok(vis == 0, "las paginas nacen OCULTAS (si no, se apilan sobre la de Blizzard)",
	"(" .. vis .. " visibles)")

local A = COA_Cursor

-- Localizar el marco motor (el que tiene OnUpdate) y el de dibujo
local driver, root
for _, f in ipairs(frames) do
	if f.__scripts.OnUpdate then driver = f end
end
root = _G.COA_CursorFrame
ok(driver ~= nil, "existe el marco motor con OnUpdate")
ok(root ~= nil, "existe el marco de dibujo COA_CursorFrame")
ok(driver.__parent == nil, "el motor no cuelga de UIParent (sigue vivo con la interfaz oculta)")

local function fire(event, a1) driver.__scripts.OnEvent(driver, event, a1) end
local function tick(dt) driver.__scripts.OnUpdate(driver, dt or 0.016) end

--------------------------------------------------------------------------
section("ADDON_LOADED")
--------------------------------------------------------------------------
fire("ADDON_LOADED", "OtroAddon")
ok(COA_CursorDB == nil, "ignora el ADDON_LOADED de otros addons")

-- un guardado heredado de 1.x, con la seccion del puntero que ya no existe
COA_CursorDB = { pointer = { enabled = true, hideMode = "missing" } }
fire("ADDON_LOADED", "COA_Cursor")
ok(type(COA_CursorDB) == "table", "crea la tabla de guardado")
ok(COA_CursorDB.enabled == true, "por defecto viene activado")
ok(COA_CursorDB.circle.shape == "ring_med" and COA_CursorDB.halo.shape == "glow",
	"formas por defecto correctas")

-- defaults parciales: no debe pisar lo que el usuario ya tenia
COA_CursorDB.circle.size = 123
COA_CursorDB.halo = nil
fire("ADDON_LOADED", "COA_Cursor")
ok(COA_CursorDB.circle.size == 123, "no pisa valores guardados existentes")
ok(type(COA_CursorDB.halo) == "table" and COA_CursorDB.halo.shape == "glow",
	"rellena las secciones que falten")
A:ResetToDefaults()

--------------------------------------------------------------------------
section("Seguimiento del cursor")
--------------------------------------------------------------------------
_G.__CURSOR_X, _G.__CURSOR_Y = 960, 540
tick()
ok(root:IsShown(), "el marco se muestra")
local p = root.__points.CENTER
ok(p and p.relPoint == "BOTTOMLEFT", "se ancla a BOTTOMLEFT de UIParent")
local expX, expY = 960 / 0.83, 540 / 0.83
ok(p and math.abs(p.x - expX) < 0.001 and math.abs(p.y - expY) < 0.001,
	"divide por la escala efectiva (0.83)",
	string.format("esperado %.2f/%.2f, obtenido %.2f/%.2f", expX, expY, p.x or -1, p.y or -1))

local sizeUI = A.textures.circle.__size.w
ok(math.abs(sizeUI - 96 / 0.83) < 0.001,
	"el tamano en px se convierte a unidades de interfaz",
	tostring(sizeUI))

--------------------------------------------------------------------------
section("Color")
--------------------------------------------------------------------------
A:SetColor(1, 0, 0)
local c = A.textures.halo.__color
ok(c[1] == 1 and c[2] == 0 and c[3] == 0, "SetColor tine el halo")
ok(A.textures.circle.__color[1] == 1, "SetColor tine el circulo")
ok(math.abs(A.textures.halo.__color[4] - COA_CursorDB.halo.alpha) < 0.001,
	"la opacidad del halo se aplica como alfa del color")

SlashCmdList["COACURSOR"]("color 0 1 0.4")
ok(COA_CursorDB.color.g == 1 and COA_CursorDB.color.b == 0.4, "/coac color r g b")
SlashCmdList["COACURSOR"]("color 255 0 128")
ok(COA_CursorDB.color.r == 1 and math.abs(COA_CursorDB.color.b - 128 / 255) < 0.001,
	"/coac color acepta 0-255 y lo normaliza")
SlashCmdList["COACURSOR"]("color magenta")
ok(COA_CursorDB.color.r == 1 and COA_CursorDB.color.b == 0.78, "/coac color <nombre de la paleta>")
SlashCmdList["COACURSOR"]("color pepino")
ok(string.find(_G.__LAST_MSG or "", "uso:") ~= nil, "color invalido devuelve ayuda, no error")

--------------------------------------------------------------------------
section("Visibilidad")
--------------------------------------------------------------------------
A:ResetToDefaults()
COA_CursorDB.hideInCombat = true
fire("PLAYER_REGEN_DISABLED")
tick()
ok(root:IsShown() == false, "oculta en combate cuando se pide")
fire("PLAYER_REGEN_ENABLED")
tick()
ok(root:IsShown() == true, "vuelve al salir de combate")

A:ResetToDefaults()
COA_CursorDB.hideOutOfCombat = true
tick()
ok(root:IsShown() == false, "oculta fuera de combate cuando se pide")
fire("PLAYER_REGEN_DISABLED")
tick()
ok(root:IsShown() == true, "aparece al entrar en combate")
fire("PLAYER_REGEN_ENABLED")

A:ResetToDefaults()
COA_CursorDB.fadeWhenIdle = true
COA_CursorDB.idleSeconds = 1
for i = 1, 5 do tick(0.5) end          -- raton quieto 2.5 s
ok(root:GetAlpha() < 0.5, "se atenua con el raton parado", tostring(root:GetAlpha()))
_G.__CURSOR_X = _G.__CURSOR_X + 10
for i = 1, 20 do tick(0.05) end
ok(root:GetAlpha() > 0.9, "vuelve al moverlo", tostring(root:GetAlpha()))

--------------------------------------------------------------------------
section("Comandos")
--------------------------------------------------------------------------
A:ResetToDefaults()
SlashCmdList["COACURSOR"]("off")
ok(COA_CursorDB.enabled == false, "/coac off apaga")
tick()
ok(root:IsShown() == false, "/coac off oculta de verdad")
SlashCmdList["COACURSOR"]("on")
tick()
ok(root:IsShown() == true, "/coac on enciende")
SlashCmdList["COACURSOR"]("toggle")
ok(COA_CursorDB.enabled == false, "/coac toggle alterna")
SlashCmdList["COACURSOR"]("toggle")

COA_CursorDB.circle.size = 250
SlashCmdList["COACURSOR"]("reset")
ok(COA_CursorDB.circle.size == 96, "/coac reset restaura los valores por defecto")

SlashCmdList["COACURSOR"]("")
ok(_G.__OPENED ~= nil, "/coac abre el panel de opciones")

COA_Cursor_ToggleAll()
ok(COA_CursorDB.enabled == false, "el atajo de teclado alterna el addon")
COA_Cursor_ToggleAll()

--------------------------------------------------------------------------
section("Panel de opciones")
--------------------------------------------------------------------------
local okRefresh = pcall(COA_CursorOptions_Refresh)
ok(okRefresh, "el refresco del panel no lanza errores")

-- todos los sliders deben tener texto y limites
local sliders, checks_n = 0, 0
for _, f in ipairs(frames) do
	if f.__template == "OptionsSliderTemplate" then
		sliders = sliders + 1
		local txt = _G[f.__name .. "Text"]
		if not (txt and txt.__text and f.__min) then
			ok(false, "slider mal montado: " .. tostring(f.__name))
		end
	elseif f.__template == "UICheckButtonTemplate" then
		checks_n = checks_n + 1
	end
end
ok(sliders >= 9, "hay sliders suficientes (" .. sliders .. ")")
ok(checks_n >= 8, "hay casillas suficientes (" .. checks_n .. ")")

-- el selector de color no revienta
ColorPickerFrame.__color = { 0.2, 0.4, 0.6 }
local btnFound = false
for _, f in ipairs(frames) do
	if f.__template == "UIPanelButtonTemplate" and f.__text == "Color personalizado..." then
		btnFound = true
		local okPick = pcall(f.__scripts.OnClick, f)
		ok(okPick, "abrir el selector de color no lanza errores")
		ok(type(ColorPickerFrame.func) == "function", "deja preparado el callback del selector")
		ColorPickerFrame.__color = { 0.9, 0.1, 0.1 }
		ColorPickerFrame.func()
		ok(math.abs(COA_CursorDB.color.r - 0.9) < 0.001, "el selector aplica el color elegido")
		local okCancel = pcall(ColorPickerFrame.cancelFunc, ColorPickerFrame.previousValues)
		ok(okCancel, "cancelar el selector no lanza errores")
	end
end
ok(btnFound, "existe el boton de color personalizado")

--------------------------------------------------------------------------
section("Cambio de escala de la interfaz")
--------------------------------------------------------------------------
A:ResetToDefaults()
_G.__EFF_SCALE = 0.64
fire("UI_SCALE_CHANGED")
local w = A.textures.circle.__size.w
ok(math.abs(w - 96 / 0.64) < 0.001, "recalcula tamanos al cambiar la escala", tostring(w))
tick()
local p2 = root.__points.CENTER
ok(math.abs(p2.x - (_G.__CURSOR_X / 0.64)) < 0.001, "recalcula la posicion al cambiar la escala")
_G.__EFF_SCALE = 0.83
fire("UI_SCALE_CHANGED")

--------------------------------------------------------------------------
section("El addon no toca el cursor del juego")
--------------------------------------------------------------------------
ok(#calls.SetCursor == 0, "en toda la sesion no ha llamado a SetCursor ni una vez",
	"(" .. #calls.SetCursor .. " llamadas)")
ok(calls.ResetCursor == 0, "ni a ResetCursor",
	"(" .. calls.ResetCursor .. " llamadas)")
ok(COA_CursorDB.pointer == nil, "un guardado de 1.x pierde la seccion del puntero al cargar")

--------------------------------------------------------------------------
print(string.format("\n%s  %d comprobaciones, %d fallos\n",
	fails == 0 and "TODO OK." or "HAY FALLOS.", checks, fails))
os.exit(fails == 0 and 0 or 1)
