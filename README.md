# Convergência — Windows

**[Baixar Convergencia-Windows.zip](https://github.com/tahaluh/convergencia-modpack/releases/latest/download/Convergencia-Windows.zip)**

1. Extraia o ZIP inteiro numa pasta.
2. Abra **JOGAR.bat** e aguarde.
3. No launcher, entre na sua conta Microsoft, selecione **Convergencia 2.1** e clique **Jogar**.

O instalador prepara Java 21, SKlauncher oficial, NeoForge 21.1.268 e os 92 arquivos de mods e bibliotecas. Cria um atalho Convergencia na área de trabalho quando permitido. Para jogar de novo, use esse atalho ou o mesmo JOGAR.bat.

```text
Convergencia/
├── JOGAR.bat      ← instalar e abrir
├── LEIA-ME.txt    ← instruções curtas
└── jogo/          ← arquivos, configurações e mundos
```

Mantenha a pasta jogo junto do JOGAR.bat. A instalação principal do Minecraft é preservada.

Windows 10/11 de 64 bits, 8 GB de RAM ou mais, 6 GB livres em disco e internet na primeira instalação. O jogo recebe 4 GB de RAM em PCs com 8 GB e 5 GB em PCs com 16 GB ou mais. As configurações iniciais usam português e 6 chunks, sem shaders incluídos.

O endereço público é consultado em [servidor.json](servidor.json). Enquanto endereco estiver vazio, o acesso público ainda está pendente. O endereço 127.0.0.1:25565 é exclusivo do teste no PC do dono.

Os mods são baixados das fontes oficiais e verificados em SHA-512; Java, NeoForge e launcher em SHA-256. Manifestos em jogo/convergencia. O instalador não inclui conta nem licença de Minecraft.

Validação no Linux: sintaxe PowerShell conferida, estrutura do BAT revisada, downloads e hashes conferidos, integridade do ZIP verificada. A instalação completa e o atalho ainda precisam de teste no Windows.
