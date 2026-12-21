# CROSS (jogo) — notas para agentes

- Godot 4.8, GDScript, renderizador gl_compatibility. Projeto na raiz (`project.godot`).
- O dono do projeto não programa: explique mudanças em português simples e mantenha o README "Como testar" atualizado.
- Testes: `godot --headless --import` e depois `godot --headless -s res://tests/run_tests.gd` (sai com 1 se falhar). Novos testes: `tests/test_*.gd` estendendo `TestCase`.
- Textos visíveis sempre como chave em `localization/textos.csv` (colunas en, pt_BR); o teste `test_localization` acusa chave desconhecida.
- Diálogos em `data/dialogos/*.json`, validados por `DialogueData.validate`.
- O mapa `scenes/levels/hebrom_salao_teste.tscn` e o tileset são gerados por `tools/gerar_nivel_teste.gd`; regenerar sobrescreve edições manuais nesses dois arquivos.
- Camadas de física: 1 mundo, 2 jogador, 3 inimigos, 4 hurtbox do jogador, 5 hurtbox dos inimigos, 6 interação. Camadas de luz: 1 com sombra, 2 sem sombra (paredes/pilares).
- Lore e regras de conteúdo vêm do repositório cross-codex; não invente cânone: marque texto novo como provisório.
