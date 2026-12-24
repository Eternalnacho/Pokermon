local mod_dir = ''..SMODS.current_mod.path

local function get_series_localize_key(atlas_prefix)
  local series_start = string.find(atlas_prefix, "Series")
  if series_start then
    local series = string.sub(atlas_prefix, series_start)
    local localize_prefix = 'poke_settings_pokemon_spritesheet_'
    return localize_prefix .. string.lower(series)
  end
  return 'poke_settings_pokemon_spritesheet_basicseries'
end

local function get_sprite_keys_by_artist(artist)
  local keys = {}

  for _, sprite in ipairs(pokermon.sprites.get_artist_sprites(artist)) do
    local key = {}

    key.display_text = sprite.display_text or localize(get_series_localize_key(sprite.atlas_prefix))
    key.layer = sprite.layer

    if sprite.anim_atlas then
      key.anim_key = 'j_poke_'..sprite.name
      key.atlas = 'poke_'..sprite.anim_atlas
      key.pos = { x = 0, y = 0 }
    else
      key.atlas = 'poke_'..pokermon.sprites.get_atlas_string(sprite.atlas_prefix, sprite.gen_atlas, sprite.others_atlas)
      key.pos = sprite.pos
      key.soul_pos = sprite.soul_pos
    end

    keys[#keys+1] = key
  end

  -- Jokers get special treatment because we only want jokers without alts
  for _, joker in ipairs(G.P_CENTER_POOLS["Joker"]) do
    local layer = pokermon.sprites.get_artist_layer(joker, artist)
    if layer and joker.stage == 'Other' then
      keys[#keys+1] = { existing_key = joker.key, set = "Joker", layer = layer }
    end
  end

  local add_pool_to_keys = function(pool)
    for _, item in pairs(pool) do
      local layer = pokermon.sprites.get_artist_layer(item, artist)
      if layer then
        keys[#keys+1] = { existing_key = item.key, set = item.set, layer = layer }
      end
    end
  end

  -- We take from the pools because we want the sprites to be in order
  add_pool_to_keys(G.P_CENTER_POOLS["Back"])
  add_pool_to_keys(G.P_CENTER_POOLS["Voucher"])
  add_pool_to_keys(G.P_CENTER_POOLS["Consumeables"])
  add_pool_to_keys(G.P_CENTER_POOLS["Enhanced"])
  add_pool_to_keys(G.P_CENTER_POOLS["Edition"])
  add_pool_to_keys(G.P_CENTER_POOLS["Booster"])
  add_pool_to_keys(G.P_CENTER_POOLS["Seal"])
  add_pool_to_keys(G.P_CENTER_POOLS["Tag"])
  add_pool_to_keys(G.P_BLINDS)

  if artist == 'Sonfive' then
    keys[#keys+1] = { display_text = "Main Menu Logo", atlas = "poke_logo", pos = { x = 0, y = 0 }, w = G.CARD_H*1.80092593 }
    keys[#keys+1] = { display_text = "Pokermon Logo", atlas = "poke_logo_alt", pos = { x = 0, y = 0 }, w = G.CARD_H*1.80092593 }
  end

  return keys
end

local function pokermon_show_artist_info(artist)
  local artist_info = pokermon.sprites.get_artist_info(artist)
  local display_name = artist_info.display_name
  local text_colour = artist_info.artist_colour
  local colour = artist_info.highlight_colour
  local links = artist_info.links

  local row_link_nodes = {}

  if links then
    local rows, cols = 3, 3

    local marker = 1
    for i = 1, rows do
      local col_nodes = {}
      for j = marker, marker + cols - 1 do
        local link = links[j]
        if not link then break end
        col_nodes[#col_nodes+1] = {n=G.UIT.C, config={align="cm", padding=0.1}, nodes = {
          pokermon.ui.UIBox_link_button {
            url = link.url,
            colour = link.colour,
            site_text = link.site,
            bottom_text = link.account,
            scale = { 0.55, 0.32 },
            minh = 1.12,
            padding = 0.1,
          }
        }}
      end
      row_link_nodes[#row_link_nodes+1] = {n=G.UIT.R, config={align = "cm"}, nodes=col_nodes}
      marker = marker + cols
    end
  end

  return {n=G.UIT.ROOT, config={align = "cm", colour = G.C.CLEAR}, nodes = {
    {n=G.UIT.R, config={align="bm", minh = 1.5}, nodes = {
      {n=G.UIT.R, config={align="cm", colour = colour, r = 0.1, padding = 0.1}, nodes = {
        {n=G.UIT.T, config={text = display_name, colour = text_colour, scale = 1}},
      }}
    }},
    {n=G.UIT.R, config={minh = 0.2}},
    {n=G.UIT.R, config={align="cm", padding = 0.1}, nodes = {
      {n=G.UIT.C, nodes = row_link_nodes},
    }},
  }}
end

local function pokermon_show_artist_jokers(artist)
  local keys = get_sprite_keys_by_artist(artist)

  return { n = G.UIT.ROOT, config = { align = "cm", colour = G.C.CLEAR },
    nodes = pokermon.ui.create_UIBox_your_collection {
      keys = keys,
      create_card_func = pokermon.ui.create_art_display_card,
    }
  }
end

G.FUNCS.pokermon_actual_credits_artists_view_artist = function(e)
  if not e then return end
  local artist = e.config.id
  local t = create_UIBox_generic_options({ back_func = G.ACTIVE_MOD_UI and "openModUI_"..G.ACTIVE_MOD_UI.id or 'exit_overlay_menu', contents = {
    {
      n = G.UIT.R,
      config = {
        align = "tm",
        colour = G.C.CLEAR,
        -- minh = 10.9 -- required for the tab buttons to stay in place
      },
      nodes = {
        create_tabs {
          tabs = {
            {
              label = localize("poke_artist_credits_artist_info"),
              chosen = true,
              tab_definition_function = pokermon_show_artist_info,
              tab_definition_function_args = artist,
            },
            {
              label = localize("poke_artist_credits_art_collection"),
              tab_definition_function = pokermon_show_artist_jokers,
              tab_definition_function_args = artist,
            }
          },
        },
      }
    }
  }})

  G.FUNCS.overlay_menu{
    definition = t,
  }
end

-- Pokedex View Functionality
poke_joker_page = 1

local function create_UIBox_pokedex_jokers(keys, previous_menu)
  return create_UIBox_generic_options {
    back_func = previous_menu or 'exit_overlay_menu',
    contents = pokermon.ui.create_UIBox_your_collection {
      keys = keys,
      cols = 4,
      dynamic_sizing = true
    }
  }
end

local function open_pokedex(target)
  if target and target:is(Card) and not target:is(PokeDisplayCard) and target.facing ~= 'back'
      and not target.poke_change_sprite
      and (target.config.center.stage or target.config.center.poke_multi_item) then
    local menu = G.SETTINGS.paused and 'pokedex_back' or nil
    if menu and G.OVERLAY_MENU:get_UIE_by_ID('cycle_shoulders') then poke_joker_page = G.OVERLAY_MENU:get_UIE_by_ID('cycle_shoulders').children[1].children[1].config.ref_table.current_option end
    if menu and target.config.center.poke_multi_item then menu = 'your_collection_consumables' end
    G.SETTINGS.paused = true
    G.FUNCS.overlay_menu {
      definition = create_UIBox_pokedex_jokers(pokermon.get_family_keys(target), menu),
    }
    G.CONTROLLER:update_focus()
  end
end

local function open_pokedex_from_highlighted()
  local highlighted = (G.jokers and G.jokers.highlighted and G.jokers.highlighted[1])
      or (G.consumeables and G.consumeables.highlighted and G.consumeables.highlighted[1])

  if highlighted then
    open_pokedex(highlighted)
  end
end

G.FUNCS.pokedex_back = function()
  G.FUNCS.your_collection_jokers()
  G.FUNCS.SMODS_card_collection_page({ cycle_config = { current_option = poke_joker_page } })
  local page = G.OVERLAY_MENU:get_UIE_by_ID('cycle_shoulders').children[1].children[1]
  page.config.ref_table.current_option = poke_joker_page
  page.config.ref_table.current_option_val = page.config.ref_table.options[poke_joker_page]
end

poke_input_manager:add_listener({ 'right_click', 'double_click', 'right_stick' }, open_pokedex)

SMODS.Keybind({ key = "openPokedex", key_pressed = "p", action = open_pokedex_from_highlighted })

--Reserve Area for Pocket packs (adapted from betmma)
local G_UIDEF_use_and_sell_buttons_ref=G.UIDEF.use_and_sell_buttons
function G.UIDEF.use_and_sell_buttons(card)
    if (card.area == G.pack_cards and G.pack_cards) and card.ability.consumeable then --Add a use button
        if pokermon.can_save_consumable(card) then
            return {
                n=G.UIT.ROOT, config = {padding = -0.1,  colour = G.C.CLEAR}, nodes={
                  {n=G.UIT.R, config={ref_table = card, r = 0.08, padding = 0.1, align = "bm", minw = 0.5*card.T.w - 0.15, minh = 0.7*card.T.h, maxw = 0.7*card.T.w - 0.15, hover = true, shadow = true, colour = G.C.UI.BACKGROUND_INACTIVE, one_press = true, button = 'use_card', func = 'can_use_consumeable'}, nodes={
                    {n=G.UIT.T, config={text = localize('b_use'),colour = G.C.UI.TEXT_LIGHT, scale = 0.55, shadow = true}}
                  }},
                  {n=G.UIT.R, config={ref_table = card, r = 0.08, padding = 0.1, align = "bm", minw = 0.5*card.T.w - 0.15, maxw = 0.9*card.T.w - 0.15, minh = 0.1*card.T.h, hover = true, shadow = true, colour = G.C.UI.BACKGROUND_INACTIVE, one_press = true, button = 'Can Reserve', func = 'poke_can_reserve_card'}, nodes={
                    {n=G.UIT.T, config={text = localize('b_save'),colour = G.C.UI.TEXT_LIGHT, scale = 0.45, shadow = true}}
                  }},
                  {n=G.UIT.R, config = {align = "bm", w=7.7*card.T.w}},
                  {n=G.UIT.R, config = {align = "bm", w=7.7*card.T.w}},
                  {n=G.UIT.R, config = {align = "bm", w=7.7*card.T.w}},
                  {n=G.UIT.R, config = {align = "bm", w=7.7*card.T.w}},
                  -- I can't explain it
              }}
        end
    end
    return G_UIDEF_use_and_sell_buttons_ref(card)
end
G.FUNCS.poke_can_reserve_card = function(e)
    if #G.consumeables.cards < G.consumeables.config.card_limit then 
        e.config.colour = pokermon.colours.pink
        e.config.button = 'poke_reserve_card' 
    else
      e.config.colour = G.C.UI.BACKGROUND_INACTIVE
      e.config.button = nil
    end
end
G.FUNCS.poke_reserve_card = function(e) -- only works for consumeables
    local c1 = e.config.ref_table
    G.E_MANAGER:add_event(Event({
        trigger = 'after',
        delay = 0.1,
        func = function()
          c1.area:remove_card(c1)
          c1:add_to_deck()
          if c1.children.price then c1.children.price:remove() end
          c1.children.price = nil
          if c1.children.buy_button then c1.children.buy_button:remove() end
          c1.children.buy_button = nil
          remove_nils(c1.children)
          G.consumeables:emplace(c1)
          G.GAME.pack_choices = G.GAME.pack_choices - 1
          if G.GAME.pack_choices <= 0 then
            G.FUNCS.end_consumeable(nil, 1)
          end
          return true
        end
    }))
end
G.FUNCS.poke_reserve_card_to_joker_slot = function(e) -- only works for consumeables
    local c1 = e.config.ref_table
    G.E_MANAGER:add_event(Event({
        trigger = 'after',
        delay = 0.1,
        func = function()
          c1.area:remove_card(c1)
          c1:add_to_deck()
          if c1.children.price then c1.children.price:remove() end
          c1.children.price = nil
          if c1.children.buy_button then c1.children.buy_button:remove() end
          c1.children.buy_button = nil
          remove_nils(c1.children)
          G.jokers:emplace(c1)
          G.GAME.pack_choices = G.GAME.pack_choices - 1
          if G.GAME.pack_choices <= 0 then
            G.FUNCS.end_consumeable(nil, 1)
          end
          return true
        end
    }))
end

-- Toggle Individual Sprites UI
G.FUNCS.pokermon_upd_sprite_setting = function(e)
  local atlas = {"AtlasJokersBasic", "AtlasJokersSeriesA"}
  pokermon_config.pokemon_spritesheet_atlas = atlas[e.to_key]
  pokermon_config.pokemon_spritesheet_id = e.to_key
  pokermon_config.pokemon_spritesheet_overrides = {}
  NFS.write(mod_dir.."/config.lua", STR_PACK(pokermon_config))
end

G.FUNCS.pokermon_individual_sprites = function(e)
  local keys = {}
  for k, v in ipairs(G.P_CENTER_POOLS["Joker"]) do
    local sprite_info = PokemonSprites[v.name]
    if v.stage and sprite_info and sprite_info.alts and sprite_info.alts["AtlasJokersSeriesA"] and not v.poke_custom_prefix then
      keys[#keys + 1] = v
    end
  end

  G.FUNCS.overlay_menu{
    definition = create_UIBox_generic_options {
      back_func = G.ACTIVE_MOD_UI and "openModUI_"..G.ACTIVE_MOD_UI.id or 'exit_overlay_menu',
      contents = pokermon.ui.create_UIBox_your_collection {
        keys = keys,
        cols = 3,
        create_card_func = function(key, x, y)
          local card = pokermon.ui.create_your_collection_card(key, x, y, { bypass_discovery_center = true })
          card.poke_change_sprite = true
          return card
        end,
        page_text = localize('poke_settings_pokemon_sprites_right_click_to_change')
      }
    }
  }
end

G.FUNCS.pokemon_toggle_sprite = function(card)
  local sprite_info = PokemonSprites[card.config.center.name]
  if sprite_info.alts and not card.config.center.poke_custom_prefix then
    local atlas = card.config.center.atlas
    local atlas_prefix = nil
    local atlas_find = nil
    
    local series_atlas_prefixes = {"AtlasJokersSeriesA", "AtlasJokersSeriesB"}
    local availible_atlas_prefixes = {"AtlasJokersBasic"}
    for i = 1, #series_atlas_prefixes do
      if sprite_info.alts[series_atlas_prefixes[i]] then
        availible_atlas_prefixes[#availible_atlas_prefixes + 1] = series_atlas_prefixes[i]
      end
    end
    for j = 1, #availible_atlas_prefixes do
      local _, found = string.find(atlas, availible_atlas_prefixes[j])
      if found then
        atlas_find = found
        if j == #availible_atlas_prefixes then
          atlas_prefix = availible_atlas_prefixes[1]
        else
          atlas_prefix = availible_atlas_prefixes[j + 1]
        end
        break
      end
    end
    
    if sprite_info.alts[atlas_prefix] and sprite_info.alts[atlas_prefix].anim_atlas then
      card.config.center.atlas = 'poke_'..sprite_info.alts[atlas_prefix].anim_atlas
      card.config.center.pos = {x = 0, y = 0}
      card.config.center.animated = true
      card:set_sprites(card.config.center)
    else
      card.config.center.animated = nil
      local base_pos = {}
      base_pos.x = sprite_info.base.pos.x
      base_pos.y = sprite_info.base.pos.y
      card.config.center.pos = base_pos
    end
    
    if sprite_info.alts[atlas_prefix] and sprite_info.alts[atlas_prefix].soul_pos then
      card.config.center.soul_pos = sprite_info.alts[atlas_prefix].soul_pos
    end
    
    if atlas_prefix then
      if not card.config.center.animated then
        local stub = string.sub(atlas, atlas_find + 1)
        if SMODS.get_atlas('poke_'..atlas_prefix..stub) then
          card.config.center.atlas = 'poke_'..atlas_prefix..stub
        else
          card.config.center.atlas = 'poke_'..atlas_prefix..'Natdex'
        end
        card:set_sprites(card.config.center)
      end
      
      pokermon_config.pokemon_spritesheet_overrides[card.config.center.name] = atlas_prefix
      NFS.write(mod_dir.."/config.lua", STR_PACK(pokermon_config))
    end
  end
end

poke_input_manager:add_listener({ 'right_click', 'right_stick' }, function(target)
  if target and target.poke_change_sprite then
    G.FUNCS.pokemon_toggle_sprite(target)
  end
end)

-- Tooltip Credits UI
local divider_text = function(i, limit)
  local div_text

  -- separate by commas if 3 or more items
  if limit > 2 then
    div_text = ', '
  else
    div_text = ' '
  end

  -- add "and" to the last divider
  if limit - 1 == i then
    div_text = div_text .. localize('poke_and') .. ' '
  end

  return div_text
end

pokermon.ui.poke_artist_credit = function(artists)
  if type(artists) == 'table' and not artists[1] then artists = { artists.name } end
  if type(artists) == 'string' then artists = { artists } end

  local artist_credit = {n=G.UIT.R, config = {align = 'tm'}, nodes = {
      {n=G.UIT.T, config={
          text = localize('poke_credits_artist'),
          shadow = true,
          colour = G.C.UI.BACKGROUND_WHITE,
          scale = 0.27}}
  }}

  local outline_nodes = {}

  for _, artist in ipairs(artists) do
    local artist_info = pokermon.sprites.get_artist_info(artist) or {}
    local artist_name = artist_info.display_name or (type(artist) == 'table' and artist.name) or artist
    local artist_colour = artist_info.artist_colour or G.C.FILTER
    local artist_highlight = artist_info.highlight_colour or G.C.CLEAR

    local outline_node = {n=G.UIT.C, config={align = "m", colour = artist_highlight, r = 0.05, padding = 0.03, res = 0.15}, nodes = {}}

    local artist_node = {n=G.UIT.O, config={
      object = DynaText({string = artist_name,
        colours = {artist_colour},
        bump = true,
        silent = true,
        pop_in = 0,
        pop_in_rate = 4,
        shadow = true,
        y_offset = -0.6,
        scale =  0.27
      })
    }}

    table.insert(outline_node.nodes, artist_node)

    outline_nodes[#outline_nodes + 1] = outline_node
  end

  for j = 1, #outline_nodes do
    table.insert(artist_credit.nodes, outline_nodes[j])

    if #outline_nodes > 1 and j ~= #outline_nodes then
      local text = divider_text(j, #outline_nodes)

      local amp_node = {n=G.UIT.T, config={
        text = text,
        shadow = true,
        colour = G.C.UI.BACKGROUND_WHITE,
        scale = 0.27}}
      table.insert(artist_credit.nodes, amp_node)
    end
  end
  return artist_credit
end

function pokermon.ui.poke_designer_credit(designer_name)
    local designer_credit = {n=G.UIT.R, config = {align = 'tm'}, nodes = {
        {n=G.UIT.T, config={
            text = localize('poke_credits_designer'),
            shadow = true,
            colour = G.C.UI.BACKGROUND_WHITE,
            scale = 0.27}}
    }}
    
    local designer_node = {n=G.UIT.O, config={
            object = DynaText({string = designer_name,
            colours = {G.C.FILTER},
            bump = true,
            silent = true,
            pop_in = 0,
            pop_in_rate = 4,
            shadow = true,
            y_offset = -0.6,
            scale =  0.27
            })
        }}
    
    table.insert(designer_credit.nodes, designer_node)
    return designer_credit
end

local get_credits = function(card)
  if not (card and card.config) then return end
  local center = card.config.center
  if center then
    if card.seal and center.key == 'c_base' and card.area and card.area.config.collection then
      local seal = G.P_SEALS[card.seal]
      return seal.artist, seal.designer
    end

    return center.artist, center.designer
  end
  local tag = card.config.tag
  if tag then
    local proto = G.P_TAGS[tag.key]
    return proto.artist, proto.designer
  end
end

local prev_card_h_popup = G.UIDEF.card_h_popup
function G.UIDEF.card_h_popup(card)
  local ret_val =prev_card_h_popup(card)
  local artist, designer = get_credits(card)
  if artist then
    table.insert(ret_val.nodes[1].nodes[1].nodes[1].nodes, pokermon.ui.poke_artist_credit(artist))
  end
  if designer then
    table.insert(ret_val.nodes[1].nodes[1].nodes[1].nodes, pokermon.ui.poke_designer_credit(designer))
  end
  
  return ret_val
end

local cuibbp = create_UIBox_blind_popup
function create_UIBox_blind_popup(blind, discovered, vars)
  local ret = cuibbp(blind, discovered, vars)
  if blind.artist or blind.designer then
    local nodes = {}
    if blind.artist then
      nodes[#nodes+1] = pokermon.ui.poke_artist_credit(blind.artist)
    end
    if blind.designer then
      nodes[#nodes+1] = pokermon.ui.poke_designer_credit(blind.designer)
    end
    table.insert(ret.nodes,
      {n=G.UIT.R, config = {align = "cm"}, nodes = {
        {n=G.UIT.R, config = {align = "cm", r = 1, colour = adjust_alpha(darken(G.C.BLACK, 0.1), 0.8), padding = 0.05}, nodes = {
          {n=G.UIT.C, config = {minw = 0.2}},
          {n=G.UIT.C, nodes = nodes},
          {n=G.UIT.C, config = {minw = 0.2}},
        }}
      }}
    )
  end
  return ret
end
