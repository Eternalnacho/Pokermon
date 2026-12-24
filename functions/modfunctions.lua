-- Describe when and how variables reset

function SMODS.current_mod.reset_game_globals(run_start)
  -- Variables that reset at start of run
  if run_start then
    if G.GAME.modifiers.poke_no_energy then
      G.GAME.poke_energy_rate = 0
    end
  end

  -- Variables that reset at end of round
  local rank_resets = {'bulb1card', 'sneaselcard', 'bramblincard', 'wingullcard'}
  for i = 1, #rank_resets do
    pokermon.reset_rank(rank_resets[i])
  end
  pokermon.reset_bronzo_card()
  pokermon.reset_espeon_suit()
  pokermon.reset_gligar_suit()
  pokermon.reset_type('cattype', {'skitty', 'delcatty'})
end


-- The same calculate function that jokers have, but without requiring a card

function SMODS.current_mod.calculate(self, context)
  -- Poliwag/Lotad line
  if context.after then
    pokermon.change_poli_suit()
    pokermon.change_beat()
  end
  -- Vending deck
  if G.GAME.modifiers.poke_vending == true then
    if context and context.round_eval and G.GAME.last_blind and G.GAME.last_blind.boss and ((G.GAME.round_resets.ante - 1) % 2 == 1) then
        G.E_MANAGER:add_event(Event({
            func = function()
                add_tag(Tag('tag_voucher'))
                play_sound('generic1', 0.9 + math.random() * 0.1, 0.8)
                play_sound('holo1', 1.2 + math.random() * 0.1, 0.4)
                return true
            end
        }))
    end
  end
  --Hazard level
  if context.first_hand_drawn then
    if G.GAME.poke_hazard_level and G.GAME.poke_hazard_level > 0 then
      local hazards = math.min(G.GAME.poke_hazard_max or 3, G.GAME.poke_hazard_level)
      G.E_MANAGER:add_event(Event({
          trigger = 'before',
          delay = 0.4,
          func = function()
            pokermon.add_hazards(nil, hazards, G.hand)
            return true
          end
      }))
    end
  end
  --Garbodor
  if context.end_of_round and context.game_over == false and context.main_eval and context.beat_boss == true then
    G.GAME.poke_ante_discards_used = 0
    G.GAME.poke_lucky_triggers = 0
  end
  if context.pre_discard and not context.hook then
    G.GAME.poke_ante_discards_used = (G.GAME.poke_ante_discards_used or 0) + 1
  end
  
  --Leafeon
  if context.individual and context.cardarea == G.play and context.other_card.lucky_trigger then
    G.GAME.poke_lucky_triggers = (G.GAME.poke_lucky_triggers or 0) + 1
  end
  if context.end_of_round and context.main_eval then
    G.GAME.poke_lucky_triggers = 0
  end

  --Revive fainted Jokers (MP Fix)
  if context.round_eval then
    for _, area in ipairs(SMODS.get_card_areas('jokers')) do
      for _, joker in ipairs(area.cards) do
        joker.ability.fainted = nil
      end
    end
  end

  if context.modify_weights then
    pokermon.modify_pool(context.pool)
  end
  
  --Imposter Syndrome challenge
  if G.GAME.modifiers.poke_noncolorless and context.debuff_card and context.debuff_card.area == G.jokers and not pokermon.is_type(context.debuff_card, "Colorless") then
    return {
        debuff = true
    }
  end
  
  if G.GAME.modifiers.poke_add_ditto and context.end_of_round and context.game_over == false and context.main_eval and context.beat_boss then
    if (#G.jokers.cards + G.GAME.joker_buffer) < G.jokers.config.card_limit then
      G.GAME.joker_buffer = G.GAME.joker_buffer + 1
      G.E_MANAGER:add_event(Event({
        trigger = 'after',
        delay = 0.2,
        func = function()
          G.GAME.joker_buffer = 0
          play_sound('timpani')
          SMODS.add_card({set = 'Joker', key = 'j_poke_ditto', no_edition = true})
          return true
        end
      }))
    end
  end
  
  --Mean Look challenge
  if context.debuff_hand and G.GAME.modifiers.poke_unforeseen_hand then
    local text,disp_text,poker_hands = G.FUNCS.get_poker_hand_info(G.poke_scry_view.cards)
    
    if next(poker_hands[context.scoring_name]) then
      return {
        debuff = true,
        debuff_text = localize{type = 'variable', key = 'poke_unforeseen_debuff', vars = {context.scoring_name}}
      }
    end
  end
end


-- Describe all the logic for debuffing or undebuffing
-- return values: true, false, or 'prevent_debuff'

function SMODS.current_mod.set_debuff(card)
   if card and card.ability and card.ability.fainted == G.GAME.round then
      return G.GAME.facing_blind
   end

   -- prevent debuffs
   if card.ability.name == "gholdengo" then return 'prevent_debuff' end
   if SMODS.has_enhancement(card, 'm_wild') and next(SMODS.find_card("j_poke_tangrowth")) then return 'prevent_debuff' end
   if card:get_id() == 10 and next(SMODS.find_card("j_poke_tentacruel")) then return 'prevent_debuff' end

   return false
end

-- Menu Cards

function SMODS.current_mod.menu_cards()
  local shiny = pseudorandom('poke_shiny_menu_card') < 1 / 4096

  local sprite_info = PokemonSprites['unown']
  local atlas_prefix = pokermon.sprites.get_atlas_prefix('unown', sprite_info)

  local atlas = 'poke_' .. atlas_prefix .. 'TitleCard'

  if not SMODS.get_atlas(atlas) then
    atlas = 'poke_AtlasJokersBasicTitleCard'
  end

  local y = shiny and 1 or 0

  return {
    {
      poke_display_card_args = {
        atlas = atlas,
        pos = { x = 0, y = y },
        soul_pos = { x = 1, y = y },
        shader = shiny and 'poke_shiny',
        soul_shader = shiny and 'poke_shiny',
      }
    },
    remove_original = true,
  }
end