local E = pokermon.energy

E.max = 3

E.scale_factor = {
  ['mult'] = .4,
  ['chips'] = .3,
  ['Xmult'] = .2,
  ['Xchips'] = .2,
  ['money'] = .3,
  ['money_mod'] = .1,
  ['mult_mod'] = .2,
  ['chip_mod'] = .2,
  ['Xmult_mod'] = .2,
  ['Xmult_multi'] = .05,
  ['Xchips_multi'] = .05,
  ['Xmult_scalar'] = .05,
  -- Vanilla / other mod stuff
  ['x_mult'] = .2,
  ['x_mult_mod'] = .2,
  ['x_mult_multi'] = .05,
}

---@param key string
E.get_scale_factor = function(key)
  -- Cover funky exceptions first
  if key:match("^x_mult") then key = key:gsub("x_mult", "Xmult") end

  -- Now check category templates
  for k, _ in pairs(E.scale_factor) do
    local match = string.match(key, '^'..k) -- Allows for mult, mult1, mult2, etc.
    if match then
      if string.match(key, '^'..k..'_') then -- Attempting to get "best match", a.k.a not letting "mult_mod" count for "mult"
      else return match end
    end
  end
  return nil
end

--#region Energize

---@param card Card
---@param center table
---@param amount number | "evolving"
---@param etype string
---@param silent boolean
E.energize = function(card, etype, amount, center, silent)
  if not amount then amount = 1 end
  if amount == 'evolving' then
    local ecount, ccount = E.get_count(card, true)
    amount = ecount + ccount / 2
  else
    E.modify_counts(card, etype, amount)
    if E.apply_colorless_penalty(card, etype) then amount = amount / 2 end
  end
  E.backend_energize(card, center, amount, silent)
end

E.backend_energize = function(card, center, amount, silent)
  if not center then center = card.config.center end
  local override
  if POKE_VANILLA_ENERGY_VALUE_OVERRIDES[center.name] then
    override = E.handle_vanilla_values(card, center, amount)
  end

  if not override then
    if type(card.ability.extra) == "table" then
      for field, value in pairs(card.ability.extra) do
        local base = center.config.extra[field]
        card.ability.extra[field] = E.increment_value(card, value, field, base, amount)
      end
    else
      for field, value in pairs(card.ability) do
        if type(value) == 'number' then
          local base = center.config[field]
          card.ability[field] = E.increment_value(card, value, field, base, amount)
        end
      end
    end
  end

  if not silent then
    SMODS.calculate_effect({
      message = localize("poke_energized_ex"),
      colour = pokermon.colours.pink
    }, card)
  end
end

E.increment_value = function(card, value, field, base, amount)
  local scale_factor = E.get_scale_factor(field)
  if scale_factor and type(value) == "number" and value > 0 then
    local old_value = value
    value = E.get_energized_value(value, scale_factor, base, amount)
    value = E.apply_precision(card, value, scale_factor, old_value)
  end
  return value
end

E.handle_vanilla_values = function(card, center, amount)
  if not center then center = card.config.center end
  local override_success
  for _, entry in ipairs(POKE_VANILLA_ENERGY_VALUE_OVERRIDES[center.name]) do
    local field, target = entry.field, entry.value

    if not target then -- The value was probably hardcoded and Nacho was screaming internally
      override_success = true
    else
      local config = (type(center.config[target]) == "number" and center.config[target] > 0) and center.config or center.config.extra
      local ability = (config == center.config) and card.ability or card.ability.extra

      -- handle the Xmult <-> x_mult problem
      local base = config[target]
      target = (target == 'Xmult' and ability == card.ability) and 'x_mult' or target
      local value = ability[target]

      if (type(base) == "number") and (type(value) == "number") then
        ability[target] = E.increment_value(card, value, field, base, amount)
        override_success = true
      end
    end

  end
  return override_success
end

E.get_energized_value = function(value, field, base, amount)
  if not value then return end
  if not (field and base and amount) then return value end
  local new_value = value + base * E.scale_factor[field] * amount
  return new_value
end

--#region Precision

E.apply_precision = function(card, value, field, old_value)
  if pokermon_config.precise_energy then return value end
  local rounded, frac = E.round_value(value, field)
  if frac then
    local increased = rounded > 0
    local ratio = old_value and (field == "chip_mod" or field == "mult_mod") and (value / old_value)
    rounded = E.set_frac(card, rounded, frac, field, increased, ratio)
  end
  return rounded
end

E.round_value = function(value, field)
  local rounded, frac
  if field == "mult" or field == "chips" then
    rounded = math.ceil(value)
  elseif field == "money" or field == "mult_mod" or field == "chip_mod" or field == "money_mod" then
    rounded, frac = math.modf(value)
  end
  return (rounded or value), frac
end

E.set_frac = function(card, value, frac, field, increased, ratio)
  local frac_name = field.."_frac"
  local bonus_amt = math.ceil(value / (increased and 2 or 1))
  card.ability[frac_name] = (card.ability[frac_name] or 0) + frac
  if card.ability[frac_name] >= 1 then
    local int, remainder = math.modf(card.ability[frac_name])
    value = value + int
    card.ability[frac_name] = remainder
    if not increased then bonus_amt = bonus_amt / 2 end
  end
  local ability = type(card.ability.extra) == "table" and card.ability.extra or card.ability
  for _, f in ipairs {"mult", "chips", "money"} do  -- from 'mult',     'chips',    'money'
    local mod_field = f:gsub('(.+)s*', '(%1)') .. '_mod' -- 'mult_mod', 'chip_mod', 'money_mod'
    if field == mod_field and ability[f] then
      if ratio then ability[f] = math.ceil(ability[f] * ratio) end
      ability[f] = ability[f] + bonus_amt
    end
  end
  return value
end

--#endregion Precision

--#endregion Energize

--#region Energy Count

E.modify_counts = function(card, etype, amount)
  if E.apply_colorless_penalty(card, etype) then
    card.ability.poke_c_energy_count = (card.ability.poke_c_energy_count or 0) + amount
  else
    card.ability.poke_energy_count = (card.ability.poke_energy_count or 0) + amount
  end
end

---@param card Card
---@param get_separate? boolean
E.get_count = function(card, get_separate)
  if not card.ability then return end
  local ecount = card.ability.poke_energy_count or 0
  local ccount = card.ability.poke_c_energy_count or 0
  if get_separate then return ecount, ccount
  else return ecount + ccount end
end

---@param card Card
E.get_card_maximum = function(card)
  if not card.ability then return 0 end
  return E.max + (G.GAME.poke_energy_plus or 0) + (card.ability.poke_e_limit_up or 0)
end

E.can_increase = function(card, etype)
  if pokermon_config.unlimited_energy or card.config.center.no_energy_limit or etype == "Bird" then return true end
  return E.get_count(card) < E.get_card_maximum(card)
end

--#endregion Energy Count

--#region Energy Type

E.matches_etype = function(card, etype, include_colorless)
  local ptype = pokermon.get_type(card); if not ptype then return false end
  if ptype and (etype == "Trans" or etype == "Bird") then return true end
  if ptype and etype == "Colorless" then return include_colorless or ptype == "Colorless" end
  return pokermon.is_type(card, etype)
end

E.apply_colorless_penalty = function(card, etype)
  if G.GAME.modifiers.poke_disable_colorless_penalty then return false
  else return (etype == "Colorless" and not pokermon.is_type(card, "Colorless")) end
end

pokermon.get_matching_energy = function(card, allow_bird)
  if not pokermon.get_type(card) or (pokermon.get_type(card) == "Bird" and not allow_bird) then return end
  local etype = string.lower(pokermon.get_type(card) or '')
  local e_key = "c_poke_"..etype..(etype == 'dark' and 'ness' or '')..'_energy'
  if G.P_CENTERS[e_key] then return "c_poke_"..etype..(etype == 'dark' and 'ness' or '')..'_energy' end
end

--#endregion Energy Type

-- Checking for compatible values
E.is_energizable = function(card)
  -- Vanilla Jokers check
  if POKE_VANILLA_ENERGY_VALUE_OVERRIDES[card.config.center.name] then
    return true
  end
  -- Regular case
  if type(card.ability.extra) == "table" then
    for key, _ in pairs(card.ability.extra) do
      if E.get_scale_factor(key) then
        return true
      end
    end
  -- More generic check for energizable values that aren't in ability.extra
  else
    local center = card.config.center
    for key, _ in pairs(center.config) do
      if E.get_scale_factor(key) then
        return true
      end
    end
  end
  return false
end

-- Handle the hardcoded vanilla jokers because I have hatred and rage inside my heart
--#region Vanilla Energy Compat

-- Stencil updates its value every frame and that's annoying.
local old_card_update = Card.update
Card.update = function(self, dt, ...)
  old_card_update(self, dt, ...)
  if self.ability.name == "Joker Stencil" then
    local ecount, ccount = E.get_count(self, true)
    local amount = ecount + ccount / 2
    self.ability.x_mult = self.ability.x_mult + (self.ability.x_mult * E.scale_factor['x_mult'] * amount)
  end
end

-- Business Card hates me and I hate it. Have some VanillaRemade code.
SMODS.Joker:take_ownership('business', {
  config = {extra = 2, dollars = 2},
  loc_vars = function(self, info_queue, card)
    local numerator, denominator = SMODS.get_probability_vars(card, 1, card.ability.extra, 'business')
    return { vars = { numerator, denominator, card.ability.dollars } }
  end,
  calculate = function(self, card, context)
    if context.individual and context.cardarea == G.play and
        context.other_card:is_face() and
        SMODS.pseudorandom_probability(card, 'business', 1, card.ability.extra) then
      G.GAME.dollar_buffer = (G.GAME.dollar_buffer or 0) + card.ability.dollars
      return {
        dollars = card.ability.dollars,
        func = function()
          G.E_MANAGER:add_event(Event({
            func = function()
              G.GAME.dollar_buffer = 0
              return true
            end
          }))
        end
      }
    end
  end
}, true)
-- We have to fix the loc_text or else it stays at 2
local fix_business_card_text = function()
  local desc_text = G.localization.descriptions.Joker['j_business']['text']
  for i, line in ipairs(desc_text) do
    line = line:gsub('$2', '$#3#')
    desc_text[i] = line
  end
  local desc_text_parsed = pokermon.map_list(desc_text, loc_parse_string)
  SMODS.process_loc_text(G.localization.descriptions.Joker, 'j_business', desc_text, 'text')
  G.localization.descriptions.Joker['j_business'].text_parsed = desc_text_parsed
  return true
end
G.E_MANAGER:add_event(Event({ func = fix_business_card_text }))

--#endregion Vanilla Energy Compat

---@deprecated use pokermon.energy_template.can_use for the base energy function
pokermon.energy.can_use = function(self, card)
  return pokermon.energy_template.can_use(self, card)
end

---@deprecated use pokermon.energy_template.use for the base energy function
pokermon.energy.use = function(self, card, area, copier, exclude_spoon)
  return pokermon.energy_template.use(self, card, area, copier, exclude_spoon)
end