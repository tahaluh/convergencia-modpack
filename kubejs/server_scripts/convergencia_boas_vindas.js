PlayerEvents.loggedIn(event => {
  if (!event.player.persistentData.convergencia_boas_vindas) {
    event.player.tell(Text.gold('Bem-vindo a Convergencia!'));
    event.player.tell('Abra os Progressos (tecla L por padrao) e a aba Convergencia para ver os objetivos.');
    event.player.tell('Consulte as receitas dos emblemas e do Coracao da Convergencia no EMI.');
    event.player.persistentData.convergencia_boas_vindas = true;
  }
});
