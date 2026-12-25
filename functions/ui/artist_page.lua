local PS = pokermon.sprites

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

  for _, sprite in ipairs(PS.get_artist_sprites(artist)) do
    local key = {}

    key.display_text = sprite.display_text or localize(get_series_localize_key(sprite.atlas_prefix))
    key.layer = sprite.layer

    if sprite.anim_atlas then
      key.anim_key = 'j_poke_'..sprite.name
      key.atlas = 'poke_'..sprite.anim_atlas
      key.pos = { x = 0, y = 0 }
    else
      key.atlas = 'poke_'..PS.get_atlas_string(sprite.atlas_prefix, sprite.gen_atlas, sprite.others_atlas)
      key.pos = sprite.pos
      key.soul_pos = sprite.soul_pos
    end

    keys[#keys+1] = key
  end

  -- Jokers get special treatment because we only want jokers without alts
  for _, joker in ipairs(G.P_CENTER_POOLS["Joker"]) do
    local layer = PS.get_artist_layer(joker, artist)
    if layer and joker.stage == 'Other' then
      keys[#keys+1] = { existing_key = joker.key, set = "Joker", layer = layer }
    end
  end

  local add_pool_to_keys = function(pool)
    for _, item in pairs(pool) do
      local layer = PS.get_artist_layer(item, artist)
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

local function pokermon_artist_info(artist)
  local artist_info = PS.get_artist_info(artist)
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

  return {
    n = G.UIT.ROOT,
    config = { align = "cm", colour = G.C.CLEAR },
    nodes = {
      {
        n = G.UIT.R,
        config = { align="bm", minh = 1.5 },
        nodes = {
          {
            n = G.UIT.R,
            config = { align="cm", colour = colour, r = 0.1, padding = 0.1 },
            nodes = {
              { n=G.UIT.T, config = { text = display_name, colour = text_colour, scale = 1 } },
            }
          },
        }
      },
      { n = G.UIT.R, config = { minh = 0.2 } },
      {
        n = G.UIT.R,
        config = { align="cm", padding = 0.1 },
        nodes = {
          { n = G.UIT.C, nodes = row_link_nodes }
        }
      },
    }
  }
end

local function pokermon_artist_jokers(artist)
  local keys = get_sprite_keys_by_artist(artist)

  return {
    n = G.UIT.ROOT,
    config = { align = "cm", colour = G.C.CLEAR },
    nodes = pokermon.ui.create_UIBox_your_collection {
      keys = keys,
      create_card_func = pokermon.ui.create_art_display_card,
    }
  }
end

G.FUNCS.poke_view_artist_page = function(e)
  if not e then return end
  local artist = e.config.id
  local t = create_UIBox_generic_options({
    back_func = G.ACTIVE_MOD_UI and "openModUI_"..G.ACTIVE_MOD_UI.id or 'exit_overlay_menu',
    contents = {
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
                tab_definition_function = pokermon_artist_info,
                tab_definition_function_args = artist,
              },
              {
                label = localize("poke_artist_credits_art_collection"),
                tab_definition_function = pokermon_artist_jokers,
                tab_definition_function_args = artist,
              }
            },
          },
        }
      }
    }
  })

  G.FUNCS.overlay_menu{
    definition = t,
  }
end