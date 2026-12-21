# CROSS — o jogo

RPG de ação isométrico em pixel art, feito no **Godot 4.8**.
Este repositório tem a **base técnica** do jogo: um salão de treino de Hebrom
com um personagem jogável, combate, luz dinâmica, diálogo com retrato,
português/inglês e save. Toda a arte atual é **provisória**.

## Como testar (sem programar)

### Opção 0: jogar no navegador, dentro do Claude
Abra a página **CROSS protótipo jogável** no Claude (o link está no projeto). Funciona no computador
(teclado e mouse) e no celular (analógico e botões na tela). Na primeira vez baixa cerca de 32 MB.
Para atualizar a página com uma versão nova: exporte o preset **Web** para `build/web/` e rode
`python3 tools/web/preparar_artifact.py build/web build/artifact` (o pacote do jogo vai em `jogo.json`).

### Opção 1: baixar o jogo pronto para Windows
1. Abra a aba **Actions** do repositório no GitHub.
2. Clique na execução mais recente de **"Testes e builds"** (bolinha verde).
3. Lá embaixo, em **Artifacts**, baixe **CROSS-windows**.
4. Descompacte e dê dois cliques em `CROSS.exe`.
   O Windows pode avisar "O Windows protegeu o computador" porque o jogo não é
   assinado: clique em **Mais informações → Executar assim mesmo**.

### Opção 2: abrir no Godot (para mexer nas coisas)
1. Baixe o Godot 4.8 em https://godotengine.org/download (versão padrão, não a .NET).
2. Abra o Godot → **Importar** → escolha o arquivo `project.godot` desta pasta.
3. Aperte **F5** (ou o botão ▶ no canto superior direito) para jogar.

## Controles

| Ação | Tecla |
|---|---|
| Andar | **WASD** ou setas |
| Mirar | **mouse** (o personagem olha para o cursor) |
| Atacar | **clique esquerdo** (ou J). Dois cliques seguidos fazem combo |
| Esquivar | **Espaço** (ou clique direito). Fica invencível por um instante |
| Falar / interagir | **E** |
| Escolher resposta no diálogo | **clique** na resposta ou teclas **1, 2...** |
| Pausa (salvar, carregar, idioma) | **Esc** |
| Salvar / carregar rápido | **F5** / **F9** |

No celular aparecem controles de toque: arraste o polegar no lado esquerdo para andar, e use os botões
**Atacar**, **Esquiva** e **Falar** à direita e **II** para pausar. No toque, o personagem mira sozinho no inimigo mais perto.

## O que testar

- [ ] O menu abre, o botão de idioma troca entre **Português** e **English** e a escolha fica salva.
- [ ] **Novo jogo** leva ao salão escuro, com a lanterna dourada iluminando em volta e os pilares fazendo sombra.
- [ ] Andar pelo salão; as paredes e pilares bloqueiam a passagem.
- [ ] Chegar perto do **Cello** (homem de terno grisalho) e apertar **E**: aparece a caixa de diálogo com o retrato ao lado.
- [ ] Escolher "O que eles são?" volta à pergunta; escolher "Estou pronto" encerra. Falando de novo, ele diz outra coisa (a escolha ficou gravada).
- [ ] Os **Corrompidos** (vultos vermelhos) perseguem; antes de atacar eles tremem e avermelham. Esquivar com Espaço evita o golpe.
- [ ] Cada inimigo morre com 3 golpes. Ao morrer, o jogador renasce no último save.
- [ ] **Esc → Salvar**, fechar o jogo, abrir de novo e usar **Continuar**: volta no mesmo lugar, com a mesma vida, e os inimigos derrotados continuam derrotados.

## Sala de testes visuais

No menu inicial, clique em **Sala de testes visuais**. Ela mostra lado a lado tudo o que forma o visual do jogo:
as animações do protagonista (girando pelas 8 direções), o Corrompido, o Cello, o pilar, o braseiro, o pisca de golpe, as faíscas de Glória,
a fumaça da corrupção, os objetos em fatias (sprite stacking) e a paleta Déco Litúrgico.

| Tecla | O que faz |
|---|---|
| Mouse | move a luz (clique solta faíscas) |
| WASD / rodinha | move a câmera / zoom |
| 1 | ambiente: noite, entardecer, dia |
| 2 | cor da luz: dourado da Glória, cobalto, vermelho da corrupção, branco |
| 3 | liga e desliga as sombras |
| 4 | liga e desliga a tremulação da luz |
| 5 | gira ou para os objetos em fatias |
| 6 | inclinação da câmera nos objetos em fatias (0.5, 0.75, 1.0) |
| T | mostra os retratos na caixa de diálogo, um por vez |
| P / H | mostra ou esconde a paleta / a ajuda |
| R | recarrega a sua pasta de arte |
| Esc | volta ao menu |

### Testar a sua arte sem programar

Ao lado do `CROSS.exe` existe a pasta **`teste_visual`** (o jogo cria sozinho se não existir).
Coloque PNGs nela, com a sala aberta aperte **R**, e eles aparecem na fileira de baixo:

| Nome do arquivo | Vira |
|---|---|
| `qualquer.png` | imagem parada |
| `andar_anim8.png` | animação com 8 quadros lado a lado (`_fps12` muda a velocidade) |
| `bau_stack16.png` | objeto em fatias com 16 fatias, do chão para cima (`_topo` se a primeira fatia for a de cima) |
| `retrato_ophelia.png` | retrato na caixa de diálogo (tecla T) |
| `tile_marmore.png` | tile de chão 64x32, espalhado num pedaço do piso |

### SpriteStack e objetos em fatias

O SpriteStack não tem conector nem jeito de ser controlado de fora, e a última versão é de 2021, mas ele **exporta as fatias
como PNG** (uma ao lado da outra), que é exatamente o que a sala lê: exporte, renomeie para `nome_stackN.png`
(N = número de fatias) e jogue na pasta. O MagicaVoxel também exporta fatias assim.

Também dá para criar objetos sem o SpriteStack, com a skill aberta **sprite-stacking**
([github.com/danielwh2/sprite-stacking](https://github.com/danielwh2/sprite-stacking), MIT):
você desenha ou gera por IA **4 vistas** do objeto (cima, lado, frente, trás) e o script dela "esculpe" as fatias.
O lampião da sala foi feito assim (`tools/desenhar_vistas_lampiao.py` → `assets/stacks/lampiao_stack32.png`).
No jogo, as fatias são desenhadas pelo `StackedSprite` do próprio Godot, então **recebem a luz dinâmica**, giram de verdade e fazem sombra.

## Como o projeto está organizado

```
project.godot            configuração (resolução 640x360, controles, idiomas)
scenes/
  menus/main_menu        tela inicial
  main/game              cena que monta o jogo: nível + jogador + interface
  levels/                mapas (o salão de teste é gerado por tools/gerar_nivel_teste.gd)
  actors/                jogador, inimigo, NPC
  props/                 pilar, braseiro
  ui/                    HUD, caixa de diálogo, menu de pausa
  sala_testes/           sala de testes visuais
scripts/
  core/                  Events (avisos entre sistemas), Settings (idioma),
                         GameState (estado da partida e escolhas), SaveSystem
  combat/                HealthComponent (vida), Hitbox (quem bate), Hurtbox (quem apanha)
  dialogue/              leitura, validação e execução de diálogos
  util/                  isometria, folhas de sprite, luz tremulante, interação
  visual/                StackedSprite (objetos em fatias) e leitura da pasta teste_visual
data/dialogos/*.json     falas e escolhas (cada texto é uma CHAVE de tradução)
localization/textos.csv  todos os textos do jogo em inglês e português
assets/                  imagens (provisórias), fonte Italiana
teste_visual/            sua pasta de arte para a sala de testes (o Godot não importa)
arte_original/           arquivos que já estavam no repositório (o Godot ignora esta pasta)
tests/                   testes automáticos
tools/                   geradores da arte provisória e do mapa de teste
```

### Tarefas comuns

- **Mudar ou traduzir um texto:** edite `localization/textos.csv` (dá para abrir no Excel ou Google Planilhas; salve como CSV). Coluna `en` = inglês, `pt_BR` = português.
- **Escrever um diálogo novo:** copie `data/dialogos/cello_intro.json`, troque o `id`, as falas e as escolhas. As escolhas podem ligar "flags" (`set_flags`) e só aparecer se uma flag estiver ligada (`requires_flag`). Os testes avisam se algum texto ficou sem tradução ou alguma fala aponta para outra que não existe.
- **Arte do protagonista:** as folhas ficam em `assets/sprites/protagonista/`. Cada PNG tem 8 linhas, uma por direção (de cima para baixo: s, se, e, ne, n, nw, w, sw), e quadros de 80x80 com os pés no pixel (40, 62). O arquivo `_n.png` ao lado de cada folha é o mapa de normal, que faz a luz 2D iluminar o boneco. O jogo escolhe a direção pela mira do mouse.
  - Para refazer as folhas (mudar cor, proporção ou movimento), edite `tools/protagonista/gerar_protagonista.py` e rode `python3 tools/protagonista/gerar_protagonista.py` (precisa de Python com numpy e pillow). Leva cerca de 40 segundos.
  - Para usar arte desenhada à mão no lugar, mantenha o mesmo formato. Se o número de quadros mudar, ajuste a tabela `ANIMATIONS` em `scenes/actors/player.gd`.
  - A arte antiga do Paulo continua em `assets/sprites/paulo/`, mas o jogo não usa mais.
- **Trocar retratos:** substitua `assets/retratos/*.png` (160x200 hoje, pode ser maior).
- **Mexer no mapa:** abra `scenes/levels/hebrom_salao_teste.tscn` no Godot e pinte os tiles, ou edite o desenho em texto de `tools/gerar_nivel_teste.gd` e rode o gerador.

## Testes automáticos

Rodam sozinhos no GitHub a cada mudança (aba **Actions**). Para rodar no computador:

```
godot --headless --import
godot --headless -s res://tests/run_tests.gd
```

Cobrem: vida e dano, combate com física (golpe acerta, acerta uma vez só, inimigo ataca, esquiva dá invencibilidade),
diálogos (todos válidos, todos traduzidos, escolhas e flags), idiomas, save/load (inclusive save corrompido),
controles configurados, todas as cenas abrindo e o jogo iniciando com jogador, câmera e lanterna.

## Decisões técnicas

- **Godot 4.8, renderizador Compatibility**: roda em PCs mais fracos e também no navegador.
- **Resolução interna 640x360** ampliada em números inteiros (pixel art sempre nítida), janela inicial 1280x720.
- **Luz 2D dinâmica**: a cena fica escura (`CanvasModulate`) e as luzes (`PointLight2D`) revelam. A lanterna do jogador tem duas luzes: uma faz sombra no chão e nos personagens, a outra ilumina paredes e pilares sem que eles façam sombra em si mesmos.
- **Tiles isométricos 64x32** com colisão e oclusão de luz.
- **Textos sempre por chave** (`MENU_NEW_GAME`, `DLG_...`): nada de texto fixo no código, para o jogo funcionar em PT e EN.
- **Save em JSON** com número de versão, para dar para converter saves antigos quando o formato mudar.

## Créditos provisórios

- Fonte **Italiana** (Santiago Orozco), licença SIL Open Font License, em `assets/fontes/OFL.txt`.
- Sprites do personagem: arquivos que já estavam neste repositório (confirmar a origem e a licença antes de publicar).
- Pilares, piso, inimigo, NPC e retratos: placeholders gerados por `tools/gerar_arte_provisoria.py`.
