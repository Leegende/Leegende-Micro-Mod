do
	local function is_finite_number(v)
		return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
	end

	local function is_int(v)
		return is_finite_number(v) and math.floor(v) == v
	end

	local function safe_get(tbl, k)
		if type(tbl) ~= "table" then
			return nil
		end
		local v = rawget(tbl, k)
		if v ~= nil then
			return v
		end
		local ok, idx_v = pcall(function() return tbl[k] end)
		if ok then
			return idx_v
		end
		return nil
	end

	local function safe_set(tbl, k, v)
		if type(tbl) ~= "table" then
			return false
		end
		return pcall(function() tbl[k] = v end)
	end

	local function validate_table(t, expected_len, allow_var_len, stride)
		local n = #t
		if allow_var_len then
			if n == 0 or (stride and (n % stride) ~= 0) then
				return false
			end
		elseif expected_len ~= nil and n ~= expected_len then
			return false
		end
		for i = 1, n do
			if not is_finite_number(t[i]) then
				return false
			end
		end
		return true
	end

	local function set_gfx(category, key, value, allow_var_len, stride, require_int)
		if type(NDefines_Graphics) ~= "table" then
			return
		end
		local cat = safe_get(NDefines_Graphics, category)
		if type(cat) ~= "table" then
			return
		end
		local cur = safe_get(cat, key)
		if cur == nil or type(cur) ~= type(value) then
			return
		end

		if type(value) == "number" then
			if not is_finite_number(value) then
				return
			end
			if require_int and not is_int(value) then
				return
			end
		elseif type(value) == "table" then
			if not validate_table(value, #cur, allow_var_len, stride) then
				return
			end
		else
			return
		end

		safe_set(cat, key, value)
	end

	local function raise_gfx_min(category, key, min_value)
		if type(NDefines_Graphics) ~= "table" or not is_finite_number(min_value) then
			return
		end
		local cat = safe_get(NDefines_Graphics, category)
		if type(cat) ~= "table" then
			return
		end
		local cur = safe_get(cat, key)
		if not is_finite_number(cur) then
			return
		end
		if cur < min_value then
			safe_set(cat, key, min_value)
		end
	end

	local function ensure_pair_lt(category, low_key, high_key, min_gap)
		if type(NDefines_Graphics) ~= "table" or not is_finite_number(min_gap) or min_gap <= 0 then
			return
		end
		local cat = safe_get(NDefines_Graphics, category)
		if type(cat) ~= "table" then
			return
		end
		local low_val = safe_get(cat, low_key)
		local high_val = safe_get(cat, high_key)
		if is_finite_number(low_val) and is_finite_number(high_val) and high_val <= low_val then
			safe_set(cat, high_key, low_val + min_gap)
		end
	end

	local function ensure_pair_le(category, min_key, max_key)
		if type(NDefines_Graphics) ~= "table" then
			return
		end
		local cat = safe_get(NDefines_Graphics, category)
		if type(cat) ~= "table" then
			return
		end
		local min_val = safe_get(cat, min_key)
		local max_val = safe_get(cat, max_key)
		if is_finite_number(min_val) and is_finite_number(max_val) and max_val < min_val then
			safe_set(cat, max_key, min_val)
		end
	end

	pcall(function()
		set_gfx("NGraphics", "COUNTRY_COLOR_SATURATION_MODIFIER", 0.75)
		set_gfx("NGraphics", "COUNTRY_COLOR_BRIGHTNESS_MODIFIER", 0.9)
		set_gfx("NMapMode", "MAP_MODE_TERRAIN_TRANSPARENCY", 0.8)
		set_gfx("NMapMode", "SELECTED_COUNTRY_HIGHLIGHT_THICKNESS_MULT", 1.6)
		set_gfx("NGraphics", "BORDER_WIDTH", 1.35)

		set_gfx("NGraphics", "PROVINCE_BORDER_FADE_NEAR", 260)
		set_gfx("NGraphics", "PROVINCE_BORDER_FADE_FAR", 420)
		set_gfx("NGraphics", "STATE_BORDER_FADE_NEAR", 460)
		set_gfx("NGraphics", "STATE_BORDER_FADE_FAR", 680)
		set_gfx("NGraphics", "DRAW_COUNTRY_NAMES_CUTOFF", 320)
		set_gfx("NGraphics", "PROVINCE_NAME_DRAW_DISTANCE", 750.0)

		set_gfx("NGraphics", "GRADIENT_BORDERS_FIELD_COUNTRY_REFRESH", 10)
		set_gfx("NGraphics", "GRADIENT_BORDERS_FIELD_COUNTRY_LOW", 300.0)
		set_gfx("NGraphics", "GRADIENT_BORDERS_FIELD_COUNTRY_HIGH", 9000.0)
		set_gfx("NGraphics", "GRADIENT_BORDERS_REFRESH_FREQ", 0.12)
		set_gfx("NGraphics", "GRADIENT_BORDERS_OPTIMIZATION_RANGE", 80.0)
		set_gfx("NGraphics", "GRADIENT_BORDERS_THICKNESS_COUNTRY_LOW", 5.0)
		set_gfx("NGraphics", "GRADIENT_BORDERS_THICKNESS_COUNTRY_HIGH", 25.0)
		set_gfx("NGraphics", "GRADIENT_BORDERS_COUNTRY_CENTER_THICKNESS", 2.0)
		set_gfx("NGraphics", "GRADIENT_BORDERS_THICKNESS_STATE", 1.0)
		set_gfx("NGraphics", "GRADIENT_BORDERS_OUTLINE_CUTOFF_COUNTRY", 0.973)
		set_gfx("NGraphics", "GRADIENT_BORDERS_OUTLINE_CUTOFF_STATE", 0.973)
		set_gfx("NGraphics", "GRADIENT_BORDERS_CAMERA_DISTANCE_OVERRIDE_TERRAIN", -1)
		set_gfx("NGraphics", "RIVER_FADE_FROM", 20.0)
		set_gfx("NGraphics", "RIVER_FADE_TO", 3.0)
		set_gfx("NGraphics", "MAP_BUILDINGS_DAMAGED_THRESHOLD", 0.80)

		set_gfx("NMapMode", "SUPPLY_MAP_MODE_COUNTRY_BORDER_CAMERA_DISTANCE", 1.0)
		set_gfx("NMapMode", "SUPPLY_MAP_MODE_COUNTRY_BORDER_OUTLINE_CUTOFF", 0.973)
		set_gfx("NMapMode", "GRADIENT_BORDERS_THICKNESS_SUPPLY_COUNTRY_BORDER", 10.0)

		set_gfx("NGraphics", "SUPPLYFLOW_SMOOTHEN_PASSES", 3)
		set_gfx("NGraphics", "SUPPLYFLOW_SMOOTHNESS", 0.50)
		set_gfx("NGraphics", "SNAPPED_OFF_FRONT_SMOOTHEN_PASSES", 3)
		set_gfx("NGraphics", "SNAPPED_OFF_FRONT_SMOOTHNESS", 0.60)
		set_gfx("NGraphics", "ROOT_FRONT_SMOOTHEN_PASSES", 2)
		set_gfx("NGraphics", "ROOT_FRONT_SMOOTHNESS", 0.60)
		set_gfx("NGraphics", "ORDER_FRONT_SMOOTHEN_PASSES", 3)
		set_gfx("NGraphics", "ORDER_FRONT_SMOOTHNESS", 0.60)
		set_gfx("NGraphics", "ORDER_MOVE_SMOOTHEN_PASSES", 3)
		set_gfx("NGraphics", "ORDER_MOVE_SMOOTHNESS", 0.99)
		set_gfx("NGraphics", "TRADEROUTE_SMOOTHEN_PASSES", 3)
		set_gfx("NGraphics", "TRADEROUTE_SMOOTHNESS", 0.75)
		set_gfx("NGraphics", "ARROW_MIN_TEXT_POINTS_LIMIT", 8)
		set_gfx("NGraphics", "ARROW_EXT_TEXT_POINTS_LIMIT", 16)
		set_gfx("NGraphics", "ARROW_MOVEMENT_SPEED", 2.0)

		set_gfx("NGraphics", "RAID_ARROW_NAVAL_SUBDIVISIONS", 32)
		set_gfx("NGraphics", "RAID_ARROW_LAND_SUBDIVISIONS", 32)
		set_gfx("NGraphics", "RAID_ARROW_NAVAL_SHARP_TURN_SMOOTHNESS", 0.15)
		set_gfx("NGraphics", "RAID_ARROW_LAND_SHARP_TURN_SMOOTHNESS", 0.15)
		set_gfx("NGraphics", "RAID_ARROW_BALLISTIC_MAX_SEGMENTS", 120)
		set_gfx("NGraphics", "RAID_ARROW_AIR_MAX_SEGMENTS", 120)

		set_gfx("NGraphics", "ORDERS_MOUSE_INTERSECT_DISTANCE_MULT", 3.0)
		set_gfx("NGraphics", "FRONTS_MOUSE_INTERSECT_DISTANCE_MULT", 7.0)
		set_gfx("NGraphics", "MOVE_ORDERS_MOUSE_INTERSECT_DISTANCE_MULT", 0.6)
		set_gfx("NGraphics", "TRADE_ROUTE_INTERSECT_DISTANCE_MULT", 12.0)
		set_gfx("NGraphics", "RAILWAY_INTERSECT_DISTANCE_MULT", 4.0)
		set_gfx("NGraphics", "RAILWAY_CAMERA_CUTOFF", 520.0)
		set_gfx("NGraphics", "RAILWAY_CAMERA_CUTOFF_SPEED", 4.0)
		set_gfx("NGraphics", "RAILWAY_Y_OFFSET", 1.05)
		set_gfx("NGraphics", "RAILWAY_ICON_CUTOFF", 1350.0)
		set_gfx("NGraphics", "RAILWAY_MAP_ARROW_COLOR_DEFAULT", { 1.0, 1.0, 1.0, 1.0 })
		set_gfx("NGraphics", "RAILWAY_MAP_ARROW_COLOR_HIGHLIGHTED", { 1.0, 0.95, 0.45, 1.0 })
		set_gfx("NGraphics", "RAILWAY_MAP_ARROW_COLOR_DAMAGED", { 1.0, 0.45, 0.15, 1.0 })
		set_gfx("NGraphics", "RAILWAY_MAP_ARROW_COLOR_ONCOOLDOWN", { 0.72, 0.72, 0.78, 1.0 })

		raise_gfx_min("NGraphics", "MAX_NUMBER_OF_TEXTURES", 100000)
		set_gfx("NGraphics", "MAX_MESHES_LOADED_PER_FRAME", 15)

		set_gfx("NGraphics", "DRAW_MAP_OBJECTS_CUTOFF", 650.0)
		set_gfx("NGraphics", "DRAW_REFRACTIONS_CUTOFF", 0.0)
		set_gfx("NGraphics", "MAP_BUILDINGS_SHRINK_DISTANCE", 360)
		set_gfx("NGraphics", "CITY_SPRAWL_SHRINK_DISTANCE", 320.0)
		set_gfx("NGraphics", "WEATHER_DISTANCE_CUTOFF", 1050)
		set_gfx("NGraphics", "WEATHER_DISTANCE_FADE_LENGTH", 300)
		set_gfx("NGraphics", "WEATHER_ZOOM_IN_CUTOFF", 260)
		set_gfx("NGraphics", "WEATHER_ZOOM_IN_FADE_LENGTH", 180)
		set_gfx("NGraphics", "WEATHER_ZOOM_IN_FADE_FACTOR", 0.15)
		set_gfx("NGraphics", "WEATHER_PLAYBACK_RATE", 0.22)
		set_gfx("NGraphics", "TREE_FADE_NEAR", 300.0)
		set_gfx("NGraphics", "TREE_FADE_FAR", 450.0)

		set_gfx("NGraphics", "DRAW_SHADOWS_CUTOFF", 400)
		set_gfx("NGraphics", "DRAW_SHADOWS_FADE_LENGTH", 100)
		set_gfx("NGraphics", "DRAW_FOW_CUTOFF", 450)
		set_gfx("NGraphics", "DRAW_FOW_FADE_LENGTH", 150)
		set_gfx("NGraphics", "LIGHT_HDR_RANGE", 1.0)
		set_gfx("NGraphics", "CUBEMAP_INTENSITY", 1.0)
		set_gfx("NGraphics", "BLOOM_WIDTH", 1.0)
		set_gfx("NGraphics", "BLOOM_SCALE", 0)
		set_gfx("NGraphics", "BRIGHT_THRESHOLD", 1.0)
		set_gfx("NGraphics", "EMISSIVE_BLOOM_STRENGTH", 0)
		set_gfx("NGraphics", "DAY_NIGHT_FEATHER", 0.035)

		set_gfx("NGraphics", "DECISION_MAP_ICON_DISTANCE_CUTOFF", 800)
		set_gfx("NGraphics", "NAVAL_COMBAT_DISTANCE_CUTOFF", 1500)
		set_gfx("NGraphics", "LAND_COMBAT_DISTANCE_CUTOFF", 1200)
		set_gfx("NGraphics", "PROVINCE_ANIM_TEXT_DISTANCE_CUTOFF", 400)
		set_gfx("NGraphics", "AIRBASE_ICON_DISTANCE_CUTOFF", 950)
		set_gfx("NGraphics", "NAVALBASE_ICON_DISTANCE_CUTOFF", 1100)
		set_gfx("NGraphics", "RADAR_ICON_DISTANCE_CUTOFF", 600)
		set_gfx("NGraphics", "RESOURCE_MAP_ICON_TEXT_CUTOFF", 850)
		set_gfx("NGraphics", "UNITS_DISTANCE_CUTOFF", 550)
		set_gfx("NGraphics", "SHIPS_DISTANCE_CUTOFF", 550)
		set_gfx("NGraphics", "UNIT_ARROW_DISTANCE_CUTOFF", 950)
		set_gfx("NGraphics", "UNITS_ICONS_DISTANCE_CUTOFF", 1100)
		set_gfx("NGraphics", "ADJACENCY_RULE_DISTANCE_CUTOFF", 1500)
		set_gfx("NGraphics", "SUPPLY_ICON_CUTOFF", 1600)
		set_gfx("NGraphics", "CAPITAL_ICON_CUTOFF", 1300)
		set_gfx("NGraphics", "FACILITY_DISTANCE_CUTOFF", 1000)
		set_gfx("NGraphics", "PROV_CONSTRUCTION_ICON_DISTANCE_CUTOFF", 450)
		set_gfx("NGraphics", "STATE_CONSTRUCTION_ICON_DISTANCE_CUTOFF", 750)
		set_gfx("NGraphics", "RESISTANCE_MAP_ICON_DISTANCE_CUTOFF", 1400)
		set_gfx("NGraphics", "NAVAL_MISSION_ICONS_DISTANCE_CUTOFF", 1600)
		set_gfx("NGraphics", "NAVAL_MINES_DISTANCE_CUTOFF", 950)
		set_gfx("NGraphics", "CRYPTOLOGY_MAP_ICON_DISTANCE_CUTOFF", 1200)
		set_gfx("NGraphics", "PEACE_CONFERENCE_MAP_ICON_DISTANCE_CUTOFF", 700)

		set_gfx("NGraphics", "VICTORY_POINT_MAP_ICON_TEXT_CUTOFF", { 260, 480, 750 })
		set_gfx("NGraphics", "VICTORY_POINT_MAP_ICON_CAPITAL_CUTOFF_MAX", 1300.0)
		set_gfx("NGraphics", "VICTORY_POINT_MAP_ICON_TEXT_CUTOFF_MAX", 1000.0)
		set_gfx("NGraphics", "VICTORY_POINT_MAP_ICON_DOT_CUTOFF_MAX", 1200.0)

		set_gfx("NAirGfx", "AIRPLANES_ANIMATION_GLOBAL_SPEED_PER_GAMESPEED", { 0.3, 0.3, 0.3, 0.3, 0.3, 0.3 })
		set_gfx("NAirGfx", "AIRPLANES_CURVE_POINT_DENSITY", 1.2)
		set_gfx("NAirGfx", "AIRPLANES_SMOOTH_INTERPOLATION_MOVE", 0.10)
		set_gfx("NAirGfx", "AIRPLANES_SMOOTH_INTERPOLATION_TURN", 0.10)
		set_gfx("NAirGfx", "AIRPLANES_BANK_STRENGTH", 220.0)
		set_gfx("NAirGfx", "AIRPLANES_BANK_ANGLE_LIMIT", 55.0)

		set_gfx("NMapIcons", "INTERPOLATION_SNAP_DISTANCE", 0.25)
		set_gfx("NGraphics", "MAP_ICONS_STATE_HUGE", 100)
		set_gfx("NGraphics", "MAPICON_GROUP_PASSES", 5)
		set_gfx("NGraphics", "MAP_ICONS_GROUP_CAM_DISTANCE", 100)
		set_gfx("NGraphics", "MAP_ICONS_STATE_GROUP_CAM_DISTANCE", 500)
		set_gfx("NGraphics", "MAP_ICONS_STRATEGIC_GROUP_CAM_DISTANCE", 1000)
		set_gfx("NGraphics", "MAP_ICONS_STRATEGIC_AREA_HUGE", 250)
		set_gfx("NGraphics", "MAP_ICONS_COARSE_COUNTRY_GROUPING_DISTANCE", 300)
		set_gfx("NGraphics", "MAP_ICONS_COARSE_COUNTRY_GROUPING_DISTANCE_STRATEGIC", 0)

		set_gfx("NInterface", "GRIDBOX_ELEMENTS_INTERPOLATION_SPEED", 0.35)
		set_gfx("NInterface", "MIN_FOCUS_TREE_ZOOM", 0.15)
		set_gfx("NInterface", "MAX_FOCUS_TREE_ZOOM", 1.15)
		set_gfx("NInterface", "FOCUS_TREE_ZOOM_SPEED", 0.2)
		set_gfx("NInterface", "FOCUS_TREE_ZOOM_FACTOR", 0.4)
		set_gfx("NInterface", "DRAG_AND_DROP_SCROLLING_SENSITIVITY", 14.0)

		set_gfx("NMapMode", "RADAR_ROTATION_SPEED", 0.0)
		set_gfx("NMapMode", "AIR_RANGE_INDICATOR_ROTATION_SPEED", 0.0000)
		set_gfx("NGraphics", "DIRECTION_POINTER_INTERPOLATION_SPEED", 0.28)
		set_gfx("NGraphics", "CAMERA_ZOOM_SPEED_DISTANCE_MULT", 20)
		set_gfx("NGraphics", "CAMERA_ZOOM_SPEED", 50)
		set_gfx("NGraphics", "CAMERA_ZOOM_KEY_SCALE", 0.02)

		set_gfx("NGraphics", "MIN_TRAIN_WAGON_COUNT", 1)
		set_gfx("NGraphics", "MAX_TRAIN_WAGON_COUNT", 2)
		set_gfx("NGraphics", "TUNNELBANA_TIMETABLE", { 90000, 180000 })
		set_gfx("NGraphics", "TRAIN_MAP_SPEED", 3.0)

		set_gfx("NMapMode", "SUPPLY_MAP_MODE_REACH_COLOR", {
			0.0,   0.45, 0.00, 0.20, 1.0,
			0.02,  0.35, 0.12, 0.45, 1.0,
			0.12,  0.20, 0.15, 0.45, 1.0,
			0.2,   0.27, 0.27, 0.50, 1.0,
			0.4,   0.15, 0.25, 0.40, 1.0,
			0.6,   0.20, 0.42, 0.60, 1.0,
			0.8,   0.35, 0.50, 0.30, 1.0,
			1.0,   0.15, 0.54, 0.15, 1.0,
		}, true, 5)

		set_gfx("NGraphics", "COMMANDGROUP_PRESET_COLORS_HSV", {
			0.0 / 360.0, 0.95, 0.92,
			28.0 / 360.0, 0.95, 0.95,
			54.0 / 360.0, 0.95, 0.95,
			125.0 / 360.0, 0.90, 0.85,
			180.0 / 360.0, 0.92, 0.90,
			220.0 / 360.0, 0.90, 0.95,
			275.0 / 360.0, 0.90, 0.95,
			320.0 / 360.0, 0.92, 0.95,
			0.0 / 360.0, 0.00, 0.85,
		}, true, 3)

		-- Post-configuration C++ cross-define invariants (safe even if another mod partially locked a define)
		ensure_pair_lt("NGraphics", "PROVINCE_BORDER_FADE_NEAR", "PROVINCE_BORDER_FADE_FAR", 1.0)
		ensure_pair_lt("NGraphics", "STATE_BORDER_FADE_NEAR", "STATE_BORDER_FADE_FAR", 1.0)
		ensure_pair_lt("NGraphics", "TREE_FADE_NEAR", "TREE_FADE_FAR", 1.0)
		ensure_pair_lt("NGraphics", "GRADIENT_BORDERS_FIELD_COUNTRY_LOW", "GRADIENT_BORDERS_FIELD_COUNTRY_HIGH", 1.0)
		ensure_pair_lt("NGraphics", "MAP_ICONS_GROUP_CAM_DISTANCE", "MAP_ICONS_STATE_GROUP_CAM_DISTANCE", 1.0)
		ensure_pair_lt("NGraphics", "MAP_ICONS_STATE_GROUP_CAM_DISTANCE", "MAP_ICONS_STRATEGIC_GROUP_CAM_DISTANCE", 1.0)
		ensure_pair_lt("NInterface", "MIN_FOCUS_TREE_ZOOM", "MAX_FOCUS_TREE_ZOOM", 0.05)
		ensure_pair_lt("NGraphics", "MIN_TRAIN_WAGON_COUNT", "MAX_TRAIN_WAGON_COUNT", 1)
		ensure_pair_lt("NGraphics", "ARROW_MIN_TEXT_POINTS_LIMIT", "ARROW_EXT_TEXT_POINTS_LIMIT", 1)

		raise_gfx_min("NGraphics", "WEATHER_DISTANCE_FADE_LENGTH", 1)
		raise_gfx_min("NGraphics", "WEATHER_ZOOM_IN_FADE_LENGTH", 1)
		raise_gfx_min("NGraphics", "WEATHER_PLAYBACK_RATE_LENGTH", 1)
		raise_gfx_min("NGraphics", "DRAW_SHADOWS_FADE_LENGTH", 1)
		raise_gfx_min("NGraphics", "DRAW_FOW_FADE_LENGTH", 1)
		raise_gfx_min("NGraphics", "BLOOM_WIDTH", 0.1)
		raise_gfx_min("NGraphics", "DAY_NIGHT_FEATHER", 0.001)
		raise_gfx_min("NGraphics", "GRADIENT_BORDERS_REFRESH_FREQ", 0.01)
		raise_gfx_min("NAirGfx", "AIRPLANES_CURVE_POINT_DENSITY", 0.1)
		raise_gfx_min("NGraphics", "TRAIN_MAP_SPEED", 0.1)

		local n_gfx = safe_get(NDefines_Graphics, "NGraphics")
		if type(n_gfx) == "table" then
			local tt = safe_get(n_gfx, "TUNNELBANA_TIMETABLE")
			if type(tt) == "table" and #tt == 2 and is_finite_number(tt[1]) and is_finite_number(tt[2]) then
				if tt[1] < 1000 or tt[2] <= tt[1] then
					safe_set(n_gfx, "TUNNELBANA_TIMETABLE", { 90000, 180000 })
				end
			end
			local vp = safe_get(n_gfx, "VICTORY_POINT_MAP_ICON_TEXT_CUTOFF")
			if type(vp) == "table" and #vp == 3 and is_finite_number(vp[1]) and is_finite_number(vp[2]) and is_finite_number(vp[3]) then
				if vp[1] <= 0 or vp[2] <= vp[1] or vp[3] <= vp[2] then
					safe_set(n_gfx, "VICTORY_POINT_MAP_ICON_TEXT_CUTOFF", { 260, 480, 750 })
					vp = { 260, 480, 750 }
				end
				local vp_max = safe_get(n_gfx, "VICTORY_POINT_MAP_ICON_TEXT_CUTOFF_MAX")
				if is_finite_number(vp_max) and vp_max <= vp[3] then
					safe_set(n_gfx, "VICTORY_POINT_MAP_ICON_TEXT_CUTOFF_MAX", vp[3] + 100.0)
				end
			end
		end
	end)
end
