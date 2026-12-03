ServerEvents.recipes(event => {
  event.shapeless('kubejs:emblema_industrial', ["create:precision_mechanism", "mekanism:ultimate_control_circuit", "ae2:singularity", "mekanism:pellet_polonium"]).id('convergencia:emblema_industrial');
  event.shapeless('kubejs:emblema_arcano', ["ars_nouveau:wilden_tribute", "enchanted:attuned_stone_charged", "enchanted:creeper_heart", "minecraft:nether_star"]).id('convergencia:emblema_arcano');
  event.shapeless('kubejs:emblema_explorador', ["twilightforest:fiery_ingot", "ad_astra:ostrum_ingot", "cataclysm:ignitium_ingot", "eternal_starlight:starcore"]).id('convergencia:emblema_explorador');
  event.shapeless('kubejs:coracao_da_convergencia', ["kubejs:emblema_industrial", "kubejs:emblema_arcano", "kubejs:emblema_explorador", "minecraft:dragon_breath", "minecraft:nether_star", "exposure:album"]).id('convergencia:coracao_da_convergencia');
});
