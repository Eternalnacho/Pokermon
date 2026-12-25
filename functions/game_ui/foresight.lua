pokermon.ui.create_scry_cardarea = function()
  local config = { card_limit = 0, type = 'poke_scry' }
  config.major = G.deck
  local scry_view = CardArea(0, 0, 2 * G.CARD_W, 0.5 * G.CARD_H, config)
  scry_view.T.x = G.TILE_W - G.deck.T.w / 2 - scry_view.T.w / 2 - 0.4
  scry_view.T.y = G.TILE_H - G.deck.T.h - scry_view.T.h
  scry_view:hard_set_VT()

  G.GAME.poke_scry_amount = G.GAME.poke_scry_amount or 0
  return scry_view
end

pokermon.ui.hide_scry_cardarea = function()
  G.poke_scry_view.states.visible = false
  local to_kill = #G.poke_scry_view.cards
  for i = to_kill, 1, -1 do
     G.poke_scry_view.cards[i]:remove()
  end
end

pokermon.ui.update_scry_cardarea = function(scry_view)
  if not scry_view.states.visible then
     local to_kill = #scry_view.cards
     for i = to_kill, 1, -1 do
        scry_view.cards[i]:remove()
     end
    scry_view.states.visible = true
  end
  if scry_view.children.area_uibox then
     scry_view.children.area_uibox.states.visible = false
  end
  if scry_view.adjusting_cards then return end
  scry_view.adjusting_cards = true

  local deck = {}
  for i = 1, G.GAME.poke_scry_amount do
     if #G.deck.cards + 1 <= i then break end
     deck[i] = G.deck.cards[#G.deck.cards + 1 - i]
  end
  -- blank card that will cause the removal of any extra cards
  deck[G.GAME.poke_scry_amount + 1] = true

  local i = 1
  for k, card in pairs(deck) do
     while i <= #scry_view.cards and pokermon.cards_dont_match(card,scry_view.cards[i]) do
        scry_view.cards[i]:start_dissolve({G.C.PURPLE})
        i = i + 1
     end
     if k <= G.GAME.poke_scry_amount and pokermon.cards_dont_match(card, scry_view.cards[i]) then
        local temp_card = Card(card.T.x, card.T.y, G.CARD_W*(0.7), G.CARD_H*(0.7), G.P_CARDS.empty, 
                               G.P_CENTERS.c_base, {bypass_back= G.GAME.selected_back.pos})
        temp_card.ability.poke_scried = true
        copy_card(card, temp_card, 0.7)
        temp_card.states.drag.can = false
        temp_card.states.hover.can = false
        scry_view:emplace(temp_card)
        temp_card:start_materialize({G.C.PURPLE})
     end
     i = i + 1
  end
  G.E_MANAGER:add_event(Event({
     func = function()
        scry_view.adjusting_cards = false
        return true
     end,
  }))
end