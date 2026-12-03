// Convergencia: objetivos coletivos, sem bloquear os mods.
StartupEvents.registry('item', event => {
  event.create('emblema_industrial').displayName('Emblema Industrial')
    .texture('minecraft:item/echo_shard').rarity('rare')
    .tooltip('Create, Mekanism e AE2 trabalhando juntos.');
  event.create('emblema_arcano').displayName('Emblema Arcano')
    .texture('minecraft:item/amethyst_shard').rarity('rare')
    .tooltip('Feiticos e bruxaria.');
  event.create('emblema_explorador').displayName('Emblema do Explorador')
    .texture('minecraft:item/prismarine_crystals').rarity('rare')
    .tooltip('Uma lembranca das expedicoes do grupo.');
  event.create('coracao_da_convergencia').displayName('Coracao da Convergencia')
    .texture('minecraft:item/nether_star').rarity('epic')
    .tooltip('Trofeu final da temporada: industria, magia e aventura.');
});
