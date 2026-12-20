# Identidade visual do Incentiva BR

## A ideia

Um banco que cuida do seu dinheiro enquanto você cuida de si mesmo. Cada passo
bom (uma caminhada, um dia sem cigarro, um gasto que você segurou) vira dinheiro
que cresce. O símbolo é a **cabeça do Juba, o leão**, num círculo verde: a juba
dourada em pétalas redondas lembra **um sol nascendo e uma moeda**.

**Frase da marca:** *Seu dinheiro cresce quando nós cuidamos dele e você cuida de si mesmo.*

**Assinatura curta:** *Cada passo libera mais.*

## Mascote: Juba, o leão

Um leão jovem, forte e de olhar gentil. O nome é a parte que mais chama atenção
nele: a **juba**, desenhada como um anel de pétalas douradas.

- **Por que um leão:** força, coragem e proteção. A gente protege o seu dinheiro
  e a sua vontade de mudar. É o leão que **anda do seu lado**, não o que cobra.
  Atenção: no Brasil, "o leão" também lembra o Imposto de Renda. Por isso o Juba
  nunca aparece cobrando, mordendo ou bravo; ele sempre comemora e acompanha.
- **Poucas cores, de propósito:** verde-mata (moletom), dourado-juba, creme
  (rosto) e a tinta verde-escura dos traços. Sem pintas, faixas, folhas ou
  bochechas coloridas. Assim ele funciona pequeno, em uma cor e ao lado de fotos.
- **Personalidade:** parceiro de treino, não fiscal. Comemora cada passo, nunca dá
  bronca e nunca usa culpa. Quando a pessoa tem uma recaída, ele diz "recomeçar
  faz parte".
- **Humores no app:** `happy` (padrão), `cheer` (acenando: boas-vindas e
  conquistas), `calm` (olhos fechados: respiração, momentos difíceis) e `proud`
  (orgulho do que a pessoa fez).
- **Símbolo da marca:** `marca/simbolo.svg`. É a cabeça do Juba simplificada
  (10 pétalas, sem bigodes), feita para ler bem em 16 px. Vira o favicon, o ícone
  do app (com versão "maskable" para Android) e o logo no topo das telas.
- **Arquivos:** `marca/juba-<humor>.svg` e `.png` (1024 px), `marca/simbolo.*`.
  Fonte única do desenho: `tools/mascot/juba.py`. Para mudar, edite esse arquivo
  e rode `python3 tools/mascot/gerar.py`: app, marca, favicon e ícones saem iguais.

**Não fazer:** Juba bravo, rugindo, mostrando os dentes, com dinheiro voando,
apostando ou cobrando. Ele nunca aparece perto de cigarro, bebida ou jogo.

## Cores

| Nome | Hex | Uso |
|---|---|---|
| Verde-mata | `#0F5A43` | Cor principal, botões, topo do app |
| Dourado-juba | `#F2A81D` | Destaques, conquistas, a juba do Juba |
| Creme | `#FFE9C2` | Rosto do Juba, fundos quentes |
| Azul-cofre | `#24457A` | Dinheiro guardado, segurança |
| Roxo-mente | `#5B45A8` | Missões de mente e meditação |
| Terra-bolso | `#7A4A00` | Missões de bolso e economia |
| Fundo | `#F3F5F0` | Fundo claro, levemente esverdeado |
| Tinta | `#10231C` | Texto principal |

**Nas campanhas, só verde-mata, dourado-juba, creme e branco.** Azul e roxo
ficam só dentro do app (categorias de missão), nunca em banners.

São 6 temas no app: Automático, Mata, Noite, Oceano, Pôr do sol e Alto
contraste. Todos passam no contraste WCAG AA, verificado em teste automático.

## Tipografia

- **Bricolage Grotesque** para títulos e números grandes: tem personalidade, sem perder a seriedade.
- **Figtree** para textos e botões: legível em qualquer tamanho.
- Valores sempre com algarismos tabulares, para os números não "dançarem" quando mudam.

Licença SIL Open Font License, em `app/assets/fonts`.

## Ícones

Família [Phosphor](https://phosphoricons.com) (MIT): traço fino (regular) no dia a
dia, preenchido (fill) para a aba selecionada e dois tons (duotone) nos destaques.
Nunca misture com Material Icons.

## Como falamos com o cliente

- **Pelo primeiro nome**, como fazem os grandes bancos digitais: "Olá, Ana".
- **"Você"**, nunca "o senhor" ou "usuário".
- Nos textos oficiais (termos, Banco Central, LGPD), quem usa o app é **cliente**.
  É o mesmo padrão do Nubank, que chama os funcionários de "Nubankers" e quem
  usa o app de "clientes".
- **Comunidade (marketing):** quem completa missões faz parte do **Bando do
  Juba**, como a torcida tem um nome. Use o apelido em campanhas e redes
  sociais, não nas telas de dinheiro.
- **Tom:** curto, caloroso e sem culpa. A gente reconhece o esforço e mostra os
  números de verdade. O botão de resgatar e o de "enviar mesmo assim" ficam
  sempre visíveis: incentivo não é pegadinha.

## Prompts para os banners

Cada prompt gera o **banner pronto**: foto, título, ícones e cores da marca. Use
o ChatGPT (gerador de imagem) ou o Nano Banana.

**Formato:** quadrado **1:1 (1080 × 1080)**. No celular o banner é quase
quadrado, e assim nenhum texto é cortado.

**Zonas livres:** o app desenha o logo no canto superior esquerdo e os
pontinhos do carrossel embaixo. Por isso os prompts pedem os **12% de cima e os
10% de baixo sem texto**. Salve como JPG de até 400 KB em `app/assets/banners/`
com o nome indicado. Quando as fotos chegarem, o app deixa de escrever o título
por cima, porque ele já vem na imagem.

**Dicas para o texto sair certo:**
- Gere 2 ou 3 variações e escolha a que tiver os acentos corretos.
- Se uma palavra sair errada, peça só a correção: *"corrija o texto para
  exatamente: …, mantendo todo o resto igual"*. O Nano Banana é ótimo nisso.
- Mantenha os títulos curtos, como estão aqui. IA erra mais em frases longas.

### 1. `boas-vindas-1.jpg`: caminhada

```
Banner publicitário quadrado 1:1 (1080x1080) para um banco digital brasileiro chamado Incentiva BR, estilo campanha de banco premium (como Nubank, Itaú, Inter), acabamento profissional.

FOTO: três amigos brasileiros de idades e tons de pele diferentes (uma mulher negra de ~30 anos, um homem de ~45 anos, uma jovem de ~22 anos) caminhando lado a lado e rindo de verdade num parque arborizado de cidade brasileira, fim de tarde, ipês amarelos floridos ao fundo, roupas esportivas casuais em tons de verde-escuro, branco e amarelo, tênis de corrida. Fotografia editorial, lente 50mm, f/2.0, luz dourada lateral, pele natural com textura real, mãos e rostos anatômicos corretos, profundidade de campo rasa. As pessoas ocupam a metade direita da imagem.

COMPOSIÇÃO: lado esquerdo com um degradê suave do verde-escuro #0F5A43 (opaco na borda esquerda) para transparente, criando área limpa para o texto. Deixe os 12% superiores e os 10% inferiores sem nenhum texto ou ícone.

TEXTO (exatamente assim, em português do Brasil, com acentos corretos, alinhado à esquerda, na área verde):
Título grande, branco, fonte sans-serif geométrica extra-negrito, 2 linhas: "Cada passo vale."
Subtítulo menor, branco 85% de opacidade, fonte sans-serif regular, até 2 linhas: "Caminhe, cuide de você e veja seu dinheiro crescer."

ÍCONES: abaixo do subtítulo, uma fileira de 3 ícones de traço fino arredondado, em amarelo #F2A81D, dentro de círculos brancos translúcidos: um tênis, uma moeda com um pequeno broto de duas folhas saindo do topo, um coração.

PALETA: verde-mata #0F5A43, amarelo-ipê #F2A81D, branco. Sem nenhum outro texto além do indicado, sem logotipos, sem marcas de roupas, sem marca d'água.
```

### 2. `boas-vindas-2.jpg`: sol da manhã

```
Banner publicitário quadrado 1:1 (1080x1080) para um banco digital brasileiro chamado Incentiva BR, estilo campanha de banco premium, acabamento profissional.

FOTO: mulher brasileira de ~35 anos, cabelo cacheado preso, sorrindo de olhos fechados e rosto levemente erguido para o sol da manhã, numa varanda de apartamento com plantas (costela-de-adão, samambaia), segurando uma caneca de café com as duas mãos, camiseta branca e calça de linho. Fotografia editorial, lente 85mm, f/1.8, luz do amanhecer entrando pela direita com leve brilho (lens flare suave), tons quentes. A mulher ocupa a metade direita da imagem.

COMPOSIÇÃO: lado esquerdo com degradê de amarelo-ipê quente #F2A81D para creme #FFF3DC, área limpa para texto. Deixe os 12% superiores e os 10% inferiores sem texto ou ícone.

TEXTO (exatamente assim, em português do Brasil, com acentos corretos, alinhado à esquerda):
Título grande, verde-escuro #10231C, fonte sans-serif geométrica extra-negrito, 3 linhas: "Bom dia para você e para o seu bolso."
Subtítulo menor, verde-escuro 80% de opacidade, fonte sans-serif regular: "Começar o dia com sol é começar bem."

ÍCONES: fileira de 3 ícones de traço fino arredondado em verde-mata #0F5A43, dentro de círculos brancos: um sol nascendo, uma xícara, um cofrinho de porquinho.

PALETA: amarelo-ipê #F2A81D, creme #FFF3DC, verde-mata #0F5A43. Sem outro texto além do indicado, sem logotipos, sem marca d'água.
```

### 3. `boas-vindas-3.jpg`: exercício juntos

```
Banner publicitário quadrado 1:1 (1080x1080) para um banco digital brasileiro chamado Incentiva BR, estilo campanha de banco premium, acabamento profissional.

FOTO: pai brasileiro de ~45 anos e filho de ~20 anos correndo juntos na orla de uma praia brasileira ao amanhecer, sorrindo um para o outro em movimento natural, camisetas verde-escuras e tênis de corrida, mar calmo e céu limpo com tons de pêssego e azul. Fotografia editorial esportiva, lente 70mm, f/2.8, leve desfoque de movimento nos pés, luz rasante do sol nascente. Os dois ocupam a metade direita da imagem.

COMPOSIÇÃO: lado esquerdo com degradê de verde-mata #0F5A43 (opaco na borda) para transparente. Deixe os 12% superiores e os 10% inferiores sem texto ou ícone.

TEXTO (exatamente assim, em português do Brasil, com acentos corretos, alinhado à esquerda, em branco):
Título grande, fonte sans-serif geométrica extra-negrito, 3 linhas: "Seu dinheiro rende enquanto você se cuida."
Destaque pequeno em formato de etiqueta arredondada amarela #F2A81D com texto verde-escuro: "Investimentos a partir de R$ 1"

ÍCONES: fileira de 3 ícones de traço fino arredondado em branco, dentro de círculos translúcidos: uma seta de gráfico subindo, um troféu, um tênis de corrida.

PALETA: verde-mata #0F5A43, dourado #F2A81D, branco. Sem outro texto além do indicado, sem logotipos, sem marca d'água.
```

### 4. `boas-vindas-4.jpg`: o lado do bem

```
Banner publicitário quadrado 1:1 (1080x1080) para um banco digital brasileiro chamado Incentiva BR, estilo campanha de banco premium, acabamento profissional, tom de esperança e superação.

FOTO: homem brasileiro de ~30 anos sorrindo aliviado, olhos levemente marejados de alegria, recebendo um abraço de apoio de uma amiga ao ar livre num parque pela manhã; luz do sol atravessando as árvores (raios suaves), roupas claras, clima de vitória pessoal e recomeço. Nenhum cigarro, bebida, droga ou objeto de aposta visível na cena. Fotografia editorial documental, lente 50mm, f/2.0, pele natural, mãos anatômicas corretas. A dupla ocupa a metade direita da imagem.

COMPOSIÇÃO: lado esquerdo com degradê de verde-escuro #0B3B2C para verde-mata #0F5A43, quase opaco na borda e transparente perto das pessoas. Deixe os 12% superiores e os 10% inferiores sem texto ou ícone.

TEXTO (exatamente assim, em português do Brasil, com acentos corretos, alinhado à esquerda, em branco):
Título grande, fonte sans-serif geométrica extra-negrito, 3 linhas: "Escolha o lado do bem. Todo dia."
Subtítulo menor, branco 85% de opacidade: "Largar um vício também é investir em você."

ÍCONES: fileira de 3 ícones de traço fino arredondado em amarelo #F2A81D, dentro de círculos brancos translúcidos: um escudo com um visto, um coração, um broto de duas folhas.

PALETA: verde-mata #0F5A43, dourado #F2A81D, branco. Sem outro texto além do indicado, sem logotipos, sem marca d'água.
```

### Com o Juba no banner (opcional)

Envie `marca/juba-cheer.png` junto com qualquer prompt acima e acrescente:

```
Inclua no canto inferior direito, sem cobrir os rostos, o personagem da imagem de referência (um leão mascote de juba dourada em pétalas redondas, rosto creme e moletom verde-escuro), em estilo ilustração 3D suave, acenando, ocupando cerca de 20% da altura do banner. Mantenha exatamente o mesmo personagem, as mesmas cores e os mesmos detalhes da referência. Não acrescente outras cores ao personagem.
```

### Prompts extras: banners da Início (opcional)

**Investir:** *Fotografia editorial de uma jovem brasileira sorrindo enquanto rega um pequeno vaso de planta num parapeito com moedas douradas empilhadas ao lado, luz da manhã, tons de verde e amarelo, simbolizando o dinheiro que cresce, fundo limpo, sem texto, formato 3:2.*

**Meus gastos:** *Fotografia editorial de um casal brasileiro sentado no sofá olhando juntos para o celular com expressão de alívio e sorriso, sala iluminada e organizada, tons neutros com detalhes verdes, sem texto, sem logotipos na tela, formato 3:2.*

### Prompt do Juba em 3D (campanhas e redes sociais)

> Personagem mascote 3D estilo animação, um leão jovem, forte e simpático, de olhar gentil e confiante. A juba é um anel de pétalas redondas e fofas em dourado #F2A81D, como um sol nascendo; o rosto e as orelhas são creme #FFE9C2; nariz e olhos verde-escuros #123A2D. Usa um moletom verde-mata #0F5A43 com gola creme e um pequeno emblema redondo dourado de moeda no peito. Pose acenando com uma pata, sorriso de boca aberta, corpo do peito para cima. Paleta restrita a essas quatro cores, sem pintas, sem faixas, sem acessórios coloridos. Fundo branco limpo, iluminação de estúdio suave, acabamento de mascote de marca brasileira, amigável e forte, sem texto, sem dentes à mostra.

Para manter o personagem igual entre imagens, envie também `marca/juba-cheer.png`
como referência e peça: *"mantenha exatamente este personagem, as mesmas cores e
os mesmos detalhes"*.

## Fórmula de vídeo curto (Google Flow)

Usada nos 4 vídeos da campanha de entrada, no Veo 3.1 Lite: 720p, 8 s,
vertical 9:16, uma variação por vez, 10 créditos cada.

**Estrutura do prompt:**
1. **Formato:** "Vídeo vertical 9:16 de 8 segundos, comercial de banco digital brasileiro, estética de campanha premium, realista e cinematográfico."
2. **Gancho (0 a 2 s):** um close com movimento que prende o olho (tênis nas pétalas, respingo na areia, raio de sol nas folhas, mão no ombro).
3. **Ação (2 a 6 s):** uma só ação clara e emocional, com pessoas reais e diversas.
4. **Final (6 a 8 s):** gesto de vitória ou calma, com a **câmera parada e espaço livre em cima**, onde o texto entra na edição.
5. **Figurino, luz, lente e som:** ambiente natural e música leve.
6. **Restrições:** sem texto, legendas, logotipos, equipamento de filmagem ou celular à vista.

**Lições aprendidas:**
- Não escreva "steadicam", "gimbal" ou "bastão": o modelo desenha o equipamento
  no quadro. Descreva o movimento: "a câmera recua devagar na frente deles".
- Verde e amarelo juntos viram uniforme da seleção. Peça "roupas lisas em branco,
  cinza-claro e verde-escuro, sem listras, números ou logotipos".
- O texto entra depois, na edição (CapCut ou o próprio app): IA de vídeo ainda
  erra letras.
- Gere um vídeo, confira três quadros (começo, meio e fim) e só então gere os
  outros com as correções.
