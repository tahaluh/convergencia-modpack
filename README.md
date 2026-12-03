# Convergencia 2.0 — pacote da turma

Minecraft Java 1.21.1 + NeoForge 21.1.268 + 74 mods de industria, magia, animais e aventura.

1. Baixe o ZIP da ultima versao em Releases.
2. Extraia tudo numa pasta propria, por exemplo `Documentos/Convergencia`. Nao execute de dentro do ZIP.
3. Windows 64 bits: abra **JOGAR.bat**. Linux x86_64: execute `bash JOGAR-LINUX.sh` (requer Python 3).
4. Aguarde os downloads. O instalador baixa Java 21, SKlauncher oficial, NeoForge e os mods nas versoes fixadas, conferindo os hashes.
5. No SKlauncher, entre na sua conta Microsoft que possui Minecraft Java e escolha **Convergencia 2.0**. Depois clique Jogar.

Para jogar novamente, abra o mesmo arquivo. Os downloads existentes sao reaproveitados.
Nao precisa instalar Java, Forge ou mods manualmente. Nao precisa de administrador.
Cada pasta tem seu proprio jogo, configuracoes e mundos; nao mistura os mods da instalacao principal.
SKlauncher pode pedir atualizacoes e o jogo pode baixar bibliotecas e recursos na primeira abertura.
O instalador nao inclui uma conta nem compra/licenca de Minecraft.

## Servidor

O servidor fica no GitHub Codespaces do dono e abre nos encontros combinados.
O endereco publico sera publicado em `servidor.json`. O instalador consulta esse arquivo a cada abertura e adiciona o servidor automaticamente se ainda nao houver `servers.dat`.
Se voce ja tiver uma lista de servidores, ela e preservada: use Multijogador > Conexao direta e informe o endereco publicado.
O endereco `127.0.0.1:25565` do teste local do dono NAO funciona para os amigos.
Enquanto o campo `endereco` estiver vazio, o acesso publico ainda nao foi configurado. O pacote permite jogar sozinho normalmente.

## Requisitos iniciais

Windows 64 bits ou Linux x86_64, internet para baixar aproximadamente 1–2 GB entre mods, Java e jogo, e pelo menos 4 GB livres em disco.
Com 8 GB de RAM total, o instalador destina 4 GB ao jogo; com 16 GB ou mais, 5 GB. Feche outros programas se faltar memoria.
Comece com 6–8 chunks, sem shaders. O desempenho varia conforme o computador.

## Downloads e verificacao

O ZIP distribui configuracoes e instaladores. Os JARs sao baixados das fontes oficiais listadas em `convergencia/mods.lock.json` e `convergencia/downloads.json`.
SKlauncher: https://skmedix.pl/downloads
NeoForge: https://neoforged.net/
Java: Eclipse Adoptium (Temurin 21).
Os mods usam SHA-512; Java, launcher e instalador NeoForge usam SHA-256.
Configurar o servidor, contas e portas nao faz parte da instalacao de cliente dos amigos.
