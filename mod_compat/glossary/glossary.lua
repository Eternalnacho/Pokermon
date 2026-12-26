-- Glossary compat because I don't want Sleepy to yell at me
pokermon.open_pokedex = function(target)
  if target and target:is(Card) and not target:is(PokeDisplayCard) and target.facing ~= 'back'
      and not target.poke_change_sprite
      and (target.config.center.stage or target.config.center.poke_multi_item) then
    return Glossary.show_info("card", target, "card", target)
  end
end