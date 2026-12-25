pokermon.sprites.load_sprites = function(item)
  if item.animated then return end
  local sprite_info = PokemonSprites[item.name]
  local sprite = nil
  local new_pos = {}
  if sprite_info then
    sprite = pokermon_config.pokemon_altart and sprite_info.alt or sprite_info.base
    local position = sprite.pos.x and sprite.pos or nil
    if not position then
      position = sprite.pos[math.random(#sprite.pos)]
      new_pos.x = position.x
      new_pos.y = position.y
      item.poke_multi_sprite = true
    else
      new_pos.x = position.x
      new_pos.y = position.y
    end
    local soul_position = sprite.soul_pos
    
    if position then item.pos = new_pos end
    if soul_position then item.soul_pos = soul_position end
  end
end

pokermon.sprites.get_atlas_prefix = function(name, sprite_info)
  local atlas_prefix = nil
  if pokermon_config.pokemon_spritesheet_overrides[name] then return pokermon_config.pokemon_spritesheet_overrides[name] end
  if sprite_info.alts and sprite_info.alts[pokermon_config.pokemon_spritesheet_atlas] then
    atlas_prefix = pokermon_config.pokemon_spritesheet_atlas
  else
    atlas_prefix = "AtlasJokersBasic"
  end
  return atlas_prefix
end

pokermon.sprites.get_atlas_string = function(atlas_prefix, gen_atlas, others_atlas)
  if gen_atlas then
    local gen_string
    if gen_atlas < 10 then
      gen_string = 'Gen0'..gen_atlas
    else
      gen_string = 'Gen'..gen_atlas
    end
    return atlas_prefix..gen_string
  elseif others_atlas then
    return atlas_prefix.."Others"
  else
    return atlas_prefix.."Natdex"
  end
end

pokermon.sprites.load_atlas = function(item)
  if not item.poke_custom_atlas and PokemonSprites[item.name] then
    local sprite_info = PokemonSprites[item.name]
    local atlas_prefix = pokermon.sprites.get_atlas_prefix(item.name, sprite_info)
    if sprite_info.alts and sprite_info.alts[atlas_prefix] and sprite_info.alts[atlas_prefix].artist then
      item.artist = sprite_info.alts[atlas_prefix].artist
      local soul_pos = sprite_info.alts[atlas_prefix].soul_pos
      if soul_pos then
        item.soul_pos = soul_pos
        item.poke_apply_soul_edition = soul_pos.apply_edition
      end
      if sprite_info.alts[atlas_prefix].anim_atlas then
        item.animated = true
        item.atlas = sprite_info.alts[atlas_prefix].anim_atlas
        item.pos = {x = 0, y = 0}
      end
    elseif atlas_prefix == "AtlasJokersBasic" and sprite_info.base.artist then
      item.artist = sprite_info.base.artist
    end
    if not item.animated then
      item.atlas = pokermon.sprites.get_atlas_string(atlas_prefix, sprite_info.gen_atlas, sprite_info.others_atlas)
      if sprite_info.lookup_gen_atlas then
        item.poke_lookup_atlas = pokermon.sprites.get_atlas_string(atlas_prefix, sprite_info.lookup_gen_atlas)
      end
    end
  end
end

local artistname = function(record)
  return type(record) == 'table' and record.name or record
end

pokermon.sprites.get_artist_info = function(name_or_record)
  return pokermon.artist_info[artistname(name_or_record)]
end

pokermon.sprites.get_artist_list = function()
  local list = {}
  for artist, _ in pairs(pokermon.artist_info) do
    list[#list+1] = artist
  end
  table.sort(list, function(a,b) return a:lower() < b:lower() end)
  return list
end

pokermon.sprites.get_artist_layer = function(obj, by_artist)
  local artists = (type(obj.artist) == 'table' and not obj.artist.name)
      and obj.artist
      or { obj.artist }

  for _, _artist in ipairs(artists) do
    local artist_name = artistname(_artist)
    if by_artist == artist_name then
      return _artist.layer or 'both'
    end
  end
end

pokermon.sprites.get_artist_sprites = function(artist)
  local sprites = {}

  local add_sprite_to_list = function(sprite, layer, atlas_prefix, alt)
    local anim_atlas = alt and alt.anim_atlas
    if not alt then anim_atlas = sprite.base.anim_atlas end -- prevent base anim_atlas to be used as a fallback

    local display_text = alt and alt.display_text or sprite.base.display_text or sprite.display_text

    if type(display_text) == 'table' then
      -- Default to Joker name text localization for keys, pass `false` to either type or set to disable at will
      if display_text.key and display_text.type == nil and display_text.set == nil then
        display_text.type = 'name_text'
        display_text.set = 'Joker'
      end
      -- Support simple localizations for ex. dictionary entries, just providing a string instead of `{ _localize = 'text' }` will make it render as is
      if display_text._localize then
        display_text = display_text._localize
      end
      display_text = localize(display_text)
    end

    table.insert(sprites, {
      name = sprite.name,
      pos = sprite.base.pos,
      soul_pos = alt and alt.soul_pos or sprite.base.soul_pos,
      atlas_prefix = atlas_prefix,
      display_text = display_text,
      gen_atlas = sprite.gen_atlas,
      others_atlas = sprite.others_atlas,
      anim_atlas = anim_atlas,
      layer = layer
    })
  end

  for _, sprite in ipairs(PokemonSprites.list) do
    if sprite.base and sprite.base.artist then
      local layer = pokermon.sprites.get_artist_layer(sprite.base, artist)
      if layer then
        add_sprite_to_list(sprite, layer, "AtlasJokersBasic")
      end
    end
    if sprite.alts then
      for atlas_prefix, alt in pairs(sprite.alts) do
        local layer = pokermon.sprites.get_artist_layer(alt, artist)

        if layer then
          add_sprite_to_list(sprite, layer, atlas_prefix, alt)
        end
      end
    end
  end

  return sprites
end

pokermon.sprites.get_sprite_artists = function(name)
  local sprite_info = PokemonSprites[name]
  local artists = {}
  if sprite_info then
    if sprite_info.base.artist then
      artists[#artists+1] = sprite_info.base.artist
    end
    for _, alt in pairs(sprite_info.alts or {}) do
      if alt.artist then
        artists[#artists+1] = alt.artist
      end
    end
  end
  return artists
end