--[[--------------------------------------------------------------------------
  COA Cursor  ·  panel de opciones (Interface 30300)

  Dos paginas: la principal y una subpagina "Avanzado" que cuelga de ella.
  Los botones de forma muestran la textura de verdad: si una textura no cargase,
  se veria aqui antes que en el juego.
----------------------------------------------------------------------------]]

local A = COA_Cursor
local MEDIA = A.MEDIA

-- Contenedor de las paginas de Opciones de Interfaz. Con red de seguridad: si el
-- cliente no expusiera el contenedor, colgamos de UIParent y el registro de
-- categorias se encarga de reubicar la pagina.
local CONTAINER = InterfaceOptionsFramePanelContainer or UIParent

local refreshing = false          -- corta la recursion refresh -> callback -> refresh
local widgets = {}                -- todo lo que hay que repintar
local uid = 0
local function NextName(prefix)
	uid = uid + 1
	return "COA_CursorOpt" .. prefix .. uid
end

local function DB() return A:GetDB() end

--------------------------------------------------------------------------
-- Fabricas de controles
--------------------------------------------------------------------------

local function MakeHeader(parent, x, y, text)
	local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	fs:SetText(text)
	local line = parent:CreateTexture(nil, "ARTWORK")
	line:SetTexture("Interface\\Buttons\\WHITE8X8")
	line:SetVertexColor(0.4, 0.4, 0.4, 0.6)
	line:SetHeight(1)
	line:SetWidth(560)
	line:SetPoint("TOPLEFT", fs, "BOTTOMLEFT", 0, -3)
	return fs
end

local function MakeText(parent, x, y, text, font, width)
	local fs = parent:CreateFontString(nil, "ARTWORK", font or "GameFontHighlightSmall")
	fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	fs:SetJustifyH("LEFT")
	if width then fs:SetWidth(width) end
	fs:SetText(text)
	return fs
end

local function MakeCheck(parent, x, y, label, get, set, tooltip)
	local name = NextName("Check")
	local cb = CreateFrame("CheckButton", name, parent, "UICheckButtonTemplate")
	cb:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	cb:SetWidth(24); cb:SetHeight(24)
	local fs = _G[name .. "Text"]
	if fs then fs:SetText(label) end
	cb:SetScript("OnClick", function(self)
		if not DB() then return end
		set(self:GetChecked() and true or false)
		A:Refresh()
	end)
	if tooltip then
		cb:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(label, 1, 1, 1)
			GameTooltip:AddLine(tooltip, 0.8, 0.8, 0.8, true)
			GameTooltip:Show()
		end)
		cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	table.insert(widgets, function()
		if not DB() then return end
		if get() then cb:SetChecked(1) else cb:SetChecked(nil) end
	end)
	return cb
end

local function MakeSlider(parent, x, y, label, minv, maxv, step, get, set, decimals)
	local name = NextName("Slider")
	local sl = CreateFrame("Slider", name, parent, "OptionsSliderTemplate")
	sl:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	sl:SetWidth(190); sl:SetHeight(16)
	sl:SetMinMaxValues(minv, maxv)
	sl:SetValueStep(step)
	local low, high, txt = _G[name .. "Low"], _G[name .. "High"], _G[name .. "Text"]
	if low then low:SetText(tostring(minv)) end
	if high then high:SetText(tostring(maxv)) end
	local fmt = "%." .. (decimals or 0) .. "f"
	local function paint(v)
		if txt then txt:SetText(label .. ": |cffffd100" .. string.format(fmt, v) .. "|r") end
	end
	sl:SetScript("OnValueChanged", function(self, value)
		if refreshing or not DB() then return end
		value = math.floor(value / step + 0.5) * step
		paint(value)
		set(value)
		A:Refresh()
	end)
	table.insert(widgets, function()
		if not DB() then return end
		local v = get()
		-- No reescribimos el slider que se esta arrastrando: solo si difiere de verdad.
		if math.abs((sl:GetValue() or 0) - v) > step * 0.5 then
			sl:SetValue(v)
		end
		paint(v)
	end)
	return sl
end

local function MakeButton(parent, x, y, w, label, onClick)
	local btn = CreateFrame("Button", NextName("Btn"), parent, "UIPanelButtonTemplate")
	btn:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	btn:SetWidth(w); btn:SetHeight(22)
	btn:SetText(label)
	btn:SetScript("OnClick", onClick)
	return btn
end

-- Botones cuadrados con borde, base de las muestras de color y de forma
local function MakeTile(parent, x, y, size)
	local b = CreateFrame("Button", NextName("Tile"), parent)
	b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	b:SetWidth(size); b:SetHeight(size)
	b:SetBackdrop({
		bgFile = "Interface\\Buttons\\WHITE8X8",
		edgeFile = "Interface\\Buttons\\WHITE8X8",
		edgeSize = 1,
	})
	b:SetBackdropColor(0.05, 0.05, 0.05, 0.9)
	b:SetBackdropBorderColor(0.35, 0.35, 0.35, 1)
	b.tex = b:CreateTexture(nil, "ARTWORK")
	b.tex:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
	b.tex:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
	b.SetSelected = function(self, on)
		if on then
			self:SetBackdropBorderColor(1, 0.82, 0, 1)
		else
			self:SetBackdropBorderColor(0.35, 0.35, 0.35, 1)
		end
	end
	return b
end

local function MakeShapeRow(parent, x, y, get, set)
	local size, gap = 32, 36
	local tiles = {}
	for i, shape in ipairs(A.SHAPES) do
		local b = MakeTile(parent, x + (i - 1) * gap, y, size)
		b.tex:SetTexture(MEDIA .. shape)
		b.shape = shape
		b:SetScript("OnClick", function()
			if not DB() then return end
			set(shape)
			A:Refresh()
		end)
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(shape, 1, 1, 1)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		tiles[i] = b
	end
	table.insert(widgets, function()
		if not DB() then return end
		local db = DB()
		local cur = get()
		for _, b in ipairs(tiles) do
			b.tex:SetVertexColor(db.color.r, db.color.g, db.color.b, 1)
			b:SetSelected(b.shape == cur)
		end
	end)
	return tiles
end

--------------------------------------------------------------------------
-- Selector de color
--------------------------------------------------------------------------

local function OpenColorPicker()
	local db = DB()
	if not db then return end
	local r0, g0, b0 = db.color.r, db.color.g, db.color.b

	local function apply()
		local r, g, b = ColorPickerFrame:GetColorRGB()
		A:SetColor(r, g, b)
	end

	ColorPickerFrame.hasOpacity = false
	ColorPickerFrame.opacity = nil
	ColorPickerFrame.previousValues = { r = r0, g = g0, b = b0 }
	ColorPickerFrame.func = apply
	ColorPickerFrame.opacityFunc = apply
	ColorPickerFrame.cancelFunc = function(prev)
		if type(prev) == "table" then
			A:SetColor(prev.r or prev[1] or r0, prev.g or prev[2] or g0, prev.b or prev[3] or b0)
		else
			A:SetColor(r0, g0, b0)
		end
	end
	ColorPickerFrame:SetColorRGB(r0, g0, b0)
	ColorPickerFrame:Hide()
	ColorPickerFrame:Show()
end

--------------------------------------------------------------------------
-- Pagina principal
--------------------------------------------------------------------------

local panel = CreateFrame("Frame", "COA_CursorOptionsPanel", CONTAINER)
panel:SetAllPoints()
panel.name = "COA Cursor"
-- OBLIGATORIO: las paginas de Opciones de Interfaz nacen visibles. Si no se
-- ocultan aqui, las tres se dibujan a la vez y encima de la pagina de Blizzard.
panel:Hide()

do
	local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
	title:SetText("COA Cursor  |cff888888v" .. A.VERSION .. "|r")

	MakeText(panel, 18, -40,
		"Halo y circulo de color que siguen al puntero.  Comandos: |cffffd100/coac|r",
		"GameFontHighlightSmall", 560)

	MakeCheck(panel, 14, -62, "Activar COA Cursor",
		function() return DB().enabled end,
		function(v) DB().enabled = v end)

	-- ------------------------------------------------------------- color
	MakeHeader(panel, 18, -98, "Color")
	local swatches = {}
	for i, c in ipairs(A.PALETTE) do
		local b = MakeTile(panel, 18 + (i - 1) * 34, -122, 30)
		b.tex:SetTexture("Interface\\Buttons\\WHITE8X8")
		b.tex:SetVertexColor(c[2], c[3], c[4], 1)
		b.col = c
		b:SetScript("OnClick", function() A:SetColor(c[2], c[3], c[4]) end)
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(c[1], c[2], c[3], c[4])
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		swatches[i] = b
	end
	MakeButton(panel, 378, -124, 150, "Color personalizado...", OpenColorPicker)

	table.insert(widgets, function()
		local db = DB(); if not db then return end
		for _, b in ipairs(swatches) do
			local c = b.col
			local same = math.abs(c[2] - db.color.r) < 0.01
				and math.abs(c[3] - db.color.g) < 0.01
				and math.abs(c[4] - db.color.b) < 0.01
			b:SetSelected(same)
		end
	end)

	-- ------------------------------------------------------------ circulo
	MakeHeader(panel, 18, -166, "Circulo")
	MakeCheck(panel, 14, -188, "Mostrar el circulo",
		function() return DB().circle.show end,
		function(v) DB().circle.show = v end)
	MakeShapeRow(panel, 18, -216,
		function() return DB().circle.shape end,
		function(v) DB().circle.shape = v end)
	MakeSlider(panel, 30, -276, "Tamano (px)", 20, 300, 2,
		function() return DB().circle.size end,
		function(v) DB().circle.size = v end)
	MakeSlider(panel, 300, -276, "Opacidad", 0, 1, 0.05,
		function() return DB().circle.alpha end,
		function(v) DB().circle.alpha = v end, 2)

	-- --------------------------------------------------------------- halo
	MakeHeader(panel, 18, -320, "Halo (pegado al puntero)")
	MakeCheck(panel, 14, -342, "Mostrar el halo",
		function() return DB().halo.show end,
		function(v) DB().halo.show = v end)
	MakeShapeRow(panel, 18, -370,
		function() return DB().halo.shape end,
		function(v) DB().halo.shape = v end)
	MakeSlider(panel, 30, -430, "Tamano (px)", 10, 200, 2,
		function() return DB().halo.size end,
		function(v) DB().halo.size = v end)
	MakeSlider(panel, 300, -430, "Opacidad", 0, 1, 0.05,
		function() return DB().halo.alpha end,
		function(v) DB().halo.alpha = v end, 2)

	MakeButton(panel, 18, -472, 200, "Restaurar valores por defecto", function()
		A:ResetToDefaults()
	end)
end

--------------------------------------------------------------------------
-- Subpagina: Avanzado
--------------------------------------------------------------------------

local adv = CreateFrame("Frame", "COA_CursorOptionsAdvanced", CONTAINER)
adv:SetAllPoints()
adv.name = "Avanzado"
adv.parent = panel.name
adv:Hide()

do
	local title = adv:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title:SetPoint("TOPLEFT", adv, "TOPLEFT", 16, -16)
	title:SetText("COA Cursor  ·  Avanzado")

	-- ----------------------------------------------------------- posicion
	MakeHeader(adv, 18, -50, "Posicion respecto a la punta del cursor")
	MakeSlider(adv, 30, -80, "Circulo X", -60, 60, 1,
		function() return DB().circle.ox end,
		function(v) DB().circle.ox = v end)
	MakeSlider(adv, 300, -80, "Circulo Y", -60, 60, 1,
		function() return DB().circle.oy end,
		function(v) DB().circle.oy = v end)
	MakeSlider(adv, 30, -122, "Halo X", -60, 60, 1,
		function() return DB().halo.ox end,
		function(v) DB().halo.ox = v end)
	MakeSlider(adv, 300, -122, "Halo Y", -60, 60, 1,
		function() return DB().halo.oy end,
		function(v) DB().halo.oy = v end)

	MakeCheck(adv, 14, -152, "Circulo en modo ADD (desmarcado = BLEND)",
		function() return DB().circle.blend == "ADD" end,
		function(v) DB().circle.blend = v and "ADD" or "BLEND" end,
		"ADD suma luz: colores mas vivos sobre fondo oscuro. BLEND es opacidad normal.")
	MakeCheck(adv, 14, -178, "Halo en modo ADD (desmarcado = BLEND)",
		function() return DB().halo.blend == "ADD" end,
		function(v) DB().halo.blend = v and "ADD" or "BLEND" end)

	-- -------------------------------------------------------- visibilidad
	MakeHeader(adv, 18, -216, "Visibilidad")
	MakeCheck(adv, 14, -238, "Ocultar en combate",
		function() return DB().hideInCombat end,
		function(v) DB().hideInCombat = v end)
	MakeCheck(adv, 300, -238, "Ocultar fuera de combate",
		function() return DB().hideOutOfCombat end,
		function(v) DB().hideOutOfCombat = v end)
	MakeCheck(adv, 14, -264, "Atenuar cuando el raton lleva parado un rato",
		function() return DB().fadeWhenIdle end,
		function(v) DB().fadeWhenIdle = v end)
	MakeSlider(adv, 30, -300, "Segundos de reposo", 0.5, 10, 0.5,
		function() return DB().idleSeconds end,
		function(v) DB().idleSeconds = v end, 1)

	MakeText(adv, 18, -344,
		"Consejo: el punto de referencia es la |cffffd100punta del dedo|r del guantelete, "
		.. "no su centro. Por eso los desplazamientos por defecto son positivos en X y "
		.. "negativos en Y: centran el halo sobre el guante.",
		"GameFontDisableSmall", 560)
end

--------------------------------------------------------------------------
-- Registro y refresco
--------------------------------------------------------------------------

InterfaceOptions_AddCategory(panel)
InterfaceOptions_AddCategory(adv)

function COA_CursorOptions_Refresh()
	if refreshing then return end
	refreshing = true
	for _, fn in ipairs(widgets) do
		fn()
	end
	refreshing = false
end

function COA_CursorOptions_Build()
	COA_CursorOptions_Refresh()
end

panel.refresh = COA_CursorOptions_Refresh
adv.refresh = COA_CursorOptions_Refresh
panel.default = function() A:ResetToDefaults() end
