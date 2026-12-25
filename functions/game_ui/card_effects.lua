-- Compatibility Node for Joker Text Box
pokermon.ui.blueprint_compat = function(copy)
  local compatible = copy and copy.config.center.blueprint_compat

  local text = localize('k_' .. (compatible and 'compatible' or 'incompatible'))
  local colour = mix_colours(compatible and G.C.GREEN or G.C.RED, G.C.JOKER_GREY, 0.8)
  return {
    {
      n = G.UIT.C,
      config = { align = "bm", padding = 0.02 },
      nodes = {
        {
          n = G.UIT.C,
          config = { align = "m", colour = colour, r = 0.05, padding = 0.05 },
          nodes = {
            {
              n = G.UIT.T,
              config = { text = ' ' .. text .. ' ', colour = G.C.UI.TEXT_LIGHT, scale = 0.32 * 0.8 }
            }
          }
        }
      }
    }
  }
end

-- Bird Energy text
pokermon.ui.random_text = function(strings, config)
  config = config or {}
  local c_colours = config.colours or {G.C.UI.TEXT_DARK}
  if config.poke_rep_string and config.poke_rep_num then
    for i = 1, config.poke_rep_num do
      strings[#strings + 1] = config.poke_rep_string
    end
  end
  local c_scale = config.scale or 0.32
  local c_pop_in_rate = config.pop_in_rate or 9999999
  local c_silent = config.not_silent and false or true
  local c_random_element = config.not_random_element and false or true
  local c_pop_delay = config.pop_delay or 0.2011
  local c_min_cycle_time = config.min_cycle_time or 0
  return {colours = c_colours, string = strings, scale = c_scale, pop_in_rate = c_pop_in_rate, silent = c_silent, random_element = c_random_element, 
          pop_delay = c_pop_delay, min_cycle_time = c_min_cycle_time}
end

-- Zorua Shop Disguise
pokermon.ui.generate_illusion = function(other_center, info_queue, card, desc_nodes, specific_vars, full_UI_table)
  -- Create the illusion joker's text boxes
  local old_ability = card.ability
  card.ability = copy_table(old_ability)
  for k, v in pairs(other_center.config) do card.ability[k] = v end
  other_center:generate_ui(info_queue, card, desc_nodes, specific_vars, full_UI_table)
  card.ability = old_ability
  -- Adds the "...?" to the end of the name
  if next(full_UI_table.name[1].nodes) then
    local name_nodes = full_UI_table.name[1].nodes
    local dynatext = name_nodes[#name_nodes].nodes[1].config.object
    dynatext.string = dynatext.string .. localize("poke_illusion")
    dynatext.config.string = {dynatext.string}
    dynatext.strings = {}
    dynatext:update_text(true)
  end
end