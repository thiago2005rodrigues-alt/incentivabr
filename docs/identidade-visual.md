# Identidade visual do Incentiva BR

## A ideia

Um banco que cuida do seu dinheiro enquanto você cuida de si mesmo. Cada passo
bom (uma caminhada, um dia sem cigarro, um gasto que você segurou) vira dinheiro
que cresce. O símbolo é uma **moeda com um broto de ipê**: o dinheiro que brota.

**Frase da marca:** *Seu dinheiro cresce quando nós cuidamos dele e você cuida de si mesmo.*

**Assinatura curta:** *Cada passo libera mais.*

## Mascote: Jaguá, a onça

Uma onça-pintada jovem e atlética. O nome vem de *jaguara*, a palavra tupi para onça.

- **Por que uma onça:** é forte, é brasileira e protege o seu território. A gente
  protege o seu dinheiro e a sua vontade de mudar.
- **Detalhes de marca:** as pintas são **moedinhas** (anel com um ponto no meio). A
  **faixa de atleta amarelo-ipê** leva o broto da marca. A **camiseta verde-mata**
  tem o emblema da moeda no peito.
- **Personalidade:** parceiro de treino, não fiscal. Comemora cada passo, nunca dá
  bronca e nunca usa culpa. Quando a pessoa tem uma recaída, ele diz "recomeçar
  faz parte".
- **Humores no app:** `happy` (padrão), `cheer` (acenando: boas-vindas e
  conquistas), `calm` (olhos fechados: respiração, momentos difíceis) e `proud`
  (orgulho do que a pessoa fez).
- **Arquivos:** `marca/jagua-<humor>.svg` e `.png` (1024 px). Fonte única do
  desenho: `tools/mascot/jagua.py`. Para mudar o mascote, edite esse arquivo e
  rode `python3 tools/mascot/gerar.py`: o app e os arquivos da marca saem iguais.

**Não fazer:** Jaguá bravo, mostrando os dentes, com dinheiro voando ou apostando.
Ele nunca aparece perto de cigarro, bebida ou jogo, nem para criticar.

## Cores

| Nome | Hex | Uso |
|---|---|---|
| Verde-mata | `#0F5A43` | Cor principal, botões, topo do app |
| Amarelo-ipê | `#F4B000` | Destaques, conquistas, a faixa do Jaguá |
| Azul-cofre | `#24457A` | Dinheiro guardado, segurança |
| Roxo-mente | `#5B45A8` | Missões de mente e meditação |
| Terra-bolso | `#7A4A00` | Missões de bolso e economia |
| Fundo | `#F3F5F0` | Fundo claro, levemente esverdeado |
| Tinta | `#10231C` | Texto principal |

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
- **Comunidade (marketing):** quem completa missões faz parte do **Bando da
  Onça**, como a torcida tem um nome. Use o apelido em campanhas e redes
  sociais, não nas telas de dinheiro.
- **Tom:** curto, caloroso e sem culpa. A gente reconhece o esforço e mostra os
  números de verdade. O botão de resgatar e o de "enviar mesmo assim" ficam
  sempre visíveis: incentivo não é pegadinha.

## Prompts para os banners

Feitos para o ChatGPT (gerador de imagem) ou o Nano Banana. Gere em **formato
horizontal 3:2 (1536 × 1024)** e deixe o assunto principal **no centro**, porque
no celular a foto é cortada nas laterais. Deixe a **parte de baixo mais calma**,
porque o título do banner fica ali. Salve como JPG de até 400 KB em
`app/assets/banners/` com o nome indicado.

Estilo comum a todos (já incluído em cada prompt): fotografia editorial
brasileira, luz natural quente, pessoas reais e diversas, alegria genuína, sem
texto e sem logotipos na imagem.

**1. `boas-vindas-1.jpg`: caminhada**
> Fotografia editorial de três amigos brasileiros de idades e tons de pele diferentes caminhando e rindo juntos num parque arborizado de uma cidade brasileira, no fim da tarde, roupas esportivas casuais com detalhes em verde-escuro e amarelo, ipês amarelos floridos ao fundo, luz dourada suave, profundidade de campo rasa, sensação de leveza e companheirismo, assunto centralizado, parte inferior da imagem com grama e caminho desfocados, sem texto, sem logotipos, formato 3:2.

**2. `boas-vindas-2.jpg`: sol da manhã**
> Fotografia editorial de uma mulher brasileira de cerca de 35 anos, sorrindo de olhos fechados, sentindo o sol da manhã numa varanda com plantas, segurando uma caneca de café, roupa confortável, luz do amanhecer entrando de lado, tons quentes de amarelo e verde, sensação de calma e recomeço, assunto centralizado, parte inferior com tons suaves e desfocados, sem texto, sem logotipos, formato 3:2.

**3. `boas-vindas-3.jpg`: exercício juntos**
> Fotografia editorial de um homem brasileiro de cerca de 40 anos e um jovem de cerca de 20, pai e filho, correndo juntos na orla de uma praia brasileira ao amanhecer, sorrindo um para o outro, tênis de corrida e camisetas verdes, céu limpo com tons de pêssego, movimento natural, energia positiva, assunto centralizado, parte inferior com a calçada desfocada, sem texto, sem logotipos, formato 3:2.

**4. `boas-vindas-4.jpg`: o lado do bem**
> Fotografia editorial de um homem brasileiro de cerca de 30 anos, sorrindo aliviado, recebendo um abraço de apoio de uma amiga ao ar livre num parque pela manhã, luz suave do sol entre as árvores, sensação de vitória pessoal, superação e recomeço, roupas claras, clima de esperança, nenhum cigarro, bebida ou droga visível na cena, assunto centralizado, parte inferior desfocada, sem texto, sem logotipos, formato 3:2.

### Prompts extras: banners da Início (opcional)

**Investir:** *Fotografia editorial de uma jovem brasileira sorrindo enquanto rega um pequeno vaso de planta num parapeito com moedas douradas empilhadas ao lado, luz da manhã, tons de verde e amarelo, simbolizando o dinheiro que cresce, fundo limpo, sem texto, formato 3:2.*

**Meus gastos:** *Fotografia editorial de um casal brasileiro sentado no sofá olhando juntos para o celular com expressão de alívio e sorriso, sala iluminada e organizada, tons neutros com detalhes verdes, sem texto, sem logotipos na tela, formato 3:2.*

### Prompt do Jaguá em 3D (campanhas e redes sociais)

> Personagem mascote 3D estilo animação, uma onça-pintada jovem, atlética e simpática, de pelagem dourada-alaranjada com pintas em forma de pequenos anéis com um ponto no centro, parecendo moedinhas, usando uma faixa amarelo-ipê na testa com um pequeno broto verde de duas folhas, camiseta verde-escura (#0F5A43) com um emblema redondo amarelo de moeda com broto no peito, olhos grandes e confiantes, sorriso caloroso, pose acenando com uma pata, corpo inteiro, fundo branco limpo, iluminação de estúdio suave, estilo de mascote de marca brasileira, amigável e forte, sem texto.

Para manter o personagem igual entre imagens, envie também `marca/jagua-cheer.png`
como referência e peça: *"mantenha exatamente este personagem, as mesmas cores e
os mesmos detalhes"*.
