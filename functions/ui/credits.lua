-- Credits UI
local pokermon_actual_credits = function()
  local credits_text = {
    { localize("poke_credits_thanks") },
    { localize("poke_credits_lead"), "InertSteak" },
    { localize("poke_credits_graphics"), "GayCoonie, Joey J. Jester, Larantula, The Kuro, Lemmanade" },
    { localize("poke_credits_graphics"), "Yamper, MyDude, Numbuh 214, SMG9000, Sonfive, PrincessRoxie" },
    { localize("poke_credits_graphics"), "Catzzadilla, bt, KatRoman" },
    { localize("poke_credits_quality_assurance_main"), "Lemmanade, drspectred" },
    { localize("poke_credits_sound"), "Dread" },
    { localize("poke_credits_developer"), "SDM0, Jevonnissocoolman, Ishtech, Fem," },
    { localize("poke_credits_developer"), "MathIsFun_, Kek, Eternalnacho, Emma" },
    { localize("poke_credits_designer"), "Xilande, Lemmanade, PrincessRoxie, Catzzadilla", "bt", "Emma" },
    { localize("poke_credits_localization"), "Rafael, PainKiller, FlamingRok, Mr. Onyx" },
    { localize("poke_credits_localization"), "PIPIKAI, PanbimboGD, HuyCorn, IlPastaio, heyctf" },
    { localize("poke_credits_community_manager"), "Astra, Kaethela" },
    { localize("poke_credits_special_thanks"), "Marie|Tsunami, CBMX, 64x64 Pokémon Sprite Resource...and you!" },
  }

  local content_nodes = {}

  for _, text_row in ipairs(credits_text) do
    local row_node = { n = G.UIT.R, config = { align = "cm" }, nodes = {} }
    for i, text in ipairs(text_row) do
      table.insert(row_node.nodes, {
        n = G.UIT.T,
        config = {
          text = text,
          shadow = true,
          scale = 0.6,
          colour = i == 1 and G.C.UI.TEXT_LIGHT or G.C.BLUE,
        }
      })
    end
    table.insert(content_nodes, row_node)
  end

  table.insert(content_nodes, {
    n = G.UIT.R,
    config = {
      padding = 0.2,
      align = "cm",
    },
    nodes = {
      UIBox_button({
        minw = 3.85,
        button = "pokermon_github",
        label = {"Github"}
      }),
      UIBox_button({
        minw = 3.85,
        colour = HEX("9656ce"),
        button = "pokermon_discord",
        label = {"Discord"}
      })
    },
  })

  return {
    label = localize("poke_credits_actualcredits"),
    tab_definition_function = function()
      return {
        n = G.UIT.ROOT,
        config = {
          align = "cm",
          padding = 0.05,
          colour = G.C.CLEAR,
        },
        nodes = content_nodes,
      }
    end
  }
end

function G.FUNCS.pokermon_github(e)
	love.system.openURL("https://github.com/InertSteak/Pokermon")
end
function G.FUNCS.pokermon_discord(e)
  love.system.openURL("https://discord.gg/AptX86Qsyz")
end

-- Art Credits UI
local pokermon_actual_credits_artists_create_grid = function()
  local page = G.pokermon_actual_credits_artists_grid_page or 1
  local rows, cols = 4, 5
  local artist_list = pokermon.sprites.get_artist_list()
  local row_nodes = {}
      
  local marker = 1 + rows * cols * (page - 1)
  for i = 1, rows do
    local col_nodes = {}
    local row_end = math.min(marker + cols - 1, #artist_list)
    for j = marker, row_end do
      local artist = artist_list[j]
      if not artist then break end
      local info = pokermon.sprites.get_artist_info(artist)
      local button = {
        n = G.UIT.C,
        config = { align = "tm", padding = 0.1 },
        nodes = {
          UIBox_button {
            id = artist,
            label = {info.display_name},
            button = "pokermon_actual_credits_artists_view_artist",
            text_colour = info.artist_colour,
            colour = info.highlight_colour or G.C.BLACK
          },
        }}
      col_nodes[#col_nodes+1] = button
    end
    row_nodes[i] = {n=G.UIT.R, config={align="tm", minw = 3 * cols, minh = 1.2}, nodes=col_nodes}
    marker = marker + cols
  end

  local total_pages = math.ceil(#artist_list / (rows * cols))
  local cycle_options = {}
  for i = 1, total_pages do
    cycle_options[#cycle_options+1] = localize('k_page') .. " " .. i .. "/" .. total_pages
  end

  row_nodes[#row_nodes+1] = {n = G.UIT.R, config = {align = "cm"}, nodes={
    create_option_cycle {
      options = cycle_options,
      w = 2.5,
      cycle_shoulders = true,
      opt_callback = 'pokermon_actual_credits_artists_page',
      current_option = page,
      colour = G.C.RED,
      no_pips = true,
      focus_args = {snap_to = true, nav = 'wide'}
    }
  }}

  return {
    n = G.UIT.ROOT,
    config = {
      align = "cm",
      r = 0.1,
      padding = 0.1,
      colour = G.C.CLEAR,
    },
    nodes = row_nodes,
  }
end

local pokermon_actual_credits_artists = function()
  return {
    label = localize('poke_artist_credits_art_credits'),
    tab_definition_function = function()
      return {
        n = G.UIT.ROOT,
        config = {
          align = "cm",
          r = 0.1,
          padding = 0.1,
          colour = G.C.CLEAR,
        },
        nodes = {
          {n=G.UIT.R, config={align = "cm"}, nodes={
            {n=G.UIT.T, config={text = localize('poke_artist_credits_basic_sprites_by') .. ' ', padding = 0.1, colour = mix_colours(G.C.UI.TEXT_LIGHT, G.C.UI.TEXT_INACTIVE, 0.5), scale = 0.55}},
            UIBox_button { col = true, button = 'pokermon_sprite_resource', label={localize('poke_artist_credits_sprite_resource')}, text_colour = mix_colours(G.C.UI.TEXT_LIGHT, G.C.UI.TEXT_INACTIVE, 0.625), colour = adjust_alpha(G.C.UI.BACKGROUND_INACTIVE, 0.25), scale = 0.55, minw = 7.5 },
          }},
          {n=G.UIT.R, config={align = "cm", padding = 0.1}, nodes={
            {n=G.UIT.T, config={text = localize('poke_artist_credits_artists'), colour = G.C.UI.TEXT_LIGHT, scale = 1}}
          }},
          {n = G.UIT.R, config = {align = "tm"}, nodes={
            {n = G.UIT.O, config = { id = 'poke_artist_grid_wrap', object = UIBox {
              definition = pokermon_actual_credits_artists_create_grid(),
              config = { align = "cm" }
            }}}
          }},
        },
      }
    end,
  }
end

G.FUNCS.pokermon_sprite_resource = function()
  local lines = localize('poke_artist_credits_sprite_resource_content')
  local content_nodes = {}

  if type(lines) == 'table' then
    for _, text in ipairs(lines) do
      table.insert(content_nodes, { n = G.UIT.R, config = { align = "cm" }, nodes = {
        { n = G.UIT.T, config = { text = text, scale = 0.6, colour = G.C.UI.TEXT_LIGHT } }
      }})
    end
  end

  local t = create_UIBox_generic_options({ back_func = G.ACTIVE_MOD_UI and "openModUI_" .. G.ACTIVE_MOD_UI.id or 'exit_overlay_menu', contents = {
    {n=G.UIT.C, config={align = "cm"}, nodes={
      { n = G.UIT.R, config = { align = "cm", padding = 0.1, }, nodes = {
        { n = G.UIT.C, config = { align = "cm" }, nodes = content_nodes }
      }},
      { n = G.UIT.R, config = { align = "cm" }, nodes = {
        { n = G.UIT.C, config = { align = "cm" }, nodes = {
          { n = G.UIT.R, config = { minh = 0.2 }},
          { n = G.UIT.R, config = { align = "cl", padding = 0.1, }, nodes = {
            pokermon.ui.UIBox_link_button({ label = { "Gen I-V" }, col = true, minw = 3.85, scale = 0.6, url = "https://www.pokecommunity.com/threads/the-ds-style-64x64-pok%C3%A9mon-sprite-resource-completed.267728/" }),
            { n = G.UIT.T, config = { text = "by Chaos Rush", scale = 0.6, colour = G.C.UI.TEXT_LIGHT }}
          }},
          { n = G.UIT.R, config = { align = "cl", padding = 0.1, }, nodes = {
            pokermon.ui.UIBox_link_button({ label = { "Gen VI" }, col = true, minw = 3.85, scale = 0.6, url = "https://www.pokecommunity.com/threads/gen-vi-ds-style-64x64-pokemon-sprite-resource.314422/" }),
            { n = G.UIT.T, config = { text = "by MrDollSteak", scale = 0.6, colour = G.C.UI.TEXT_LIGHT }}
          }},
          { n = G.UIT.R, config = { align = "cl", padding = 0.1, }, nodes = {
            pokermon.ui.UIBox_link_button({ label = { "Gen VII+" }, col = true, minw = 3.85, scale = 0.6, url = "https://www.pokecommunity.com/threads/ds-style-gen-vii-and-beyond-pok%C3%A9mon-sprite-repository-in-64x64.368703/" }),
            { n = G.UIT.T, config = { text = "by thedarkdragon11", scale = 0.6, colour = G.C.UI.TEXT_LIGHT }}
          }},
        }}
      }},
    }},
  }})

  G.FUNCS.overlay_menu{
    definition = t,
  }
end

G.FUNCS.pokermon_actual_credits_artists_page = function(e)
  if not e or not e.cycle_config then return end
  local page = e.cycle_config.current_option

  G.pokermon_actual_credits_artists_grid_page = page

  if G.OVERLAY_MENU then
    local grid_wrap = G.OVERLAY_MENU:get_UIE_by_ID('poke_artist_grid_wrap')

    grid_wrap.config.object:remove()
    grid_wrap.config.object = UIBox {
      definition = pokermon_actual_credits_artists_create_grid(),
      config = { parent = grid_wrap, type = "cm" }
    }

    grid_wrap.UIBox:recalculate()
  end
end

SMODS.current_mod.extra_tabs = function()
  return {
    pokermon_actual_credits(),
    pokermon_actual_credits_artists(),
  }
end