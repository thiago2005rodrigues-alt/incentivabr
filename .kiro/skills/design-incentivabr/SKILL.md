---
name: design-incentivabr
description: "Sistema visual do Incentiva BR: paleta verde-mata e ipê, tipografia Bricolage Grotesque + Figtree, tokens Flutter, componentes (saldo, cartão de missão, trilha de etapas, pop-up de continuidade) e checklist de acessibilidade. Use antes de mudar qualquer tela, cor, componente ou texto do app."
---

# Design do Incentiva BR

Direção: um banco calmo que torce por você. Fundo claro e frio, verde-mata para ação, amarelo-ipê só para dinheiro liberado. O dinheiro travado nas missões aparece em azul-cofre, para nunca se confundir com saldo livre.
Base: frontend-design, ui-ux-pro-max (stack flutter), ui-typography, accessibility-scan/fix. Esta skill vence quando houver conflito.

## Tokens (`app/lib/theme/tokens.dart`)
| Token | Hex | Uso |
|---|---|---|
| bg | #F3F5F0 | fundo das telas |
| surface | #FFFFFF | cartões |
| line | #DCE3DC | divisórias |
| ink / ink2 / ink3 | #10231C / #3E5249 / #5B6C64 | texto principal, secundário, rótulos |
| mata / mataSoft | #0F5A43 / #DDEFE6 | botão primário, foco, categoria corpo |
| ipe / ipeSoft | #F4B000 / #FFF1C7 | dinheiro liberado (fundo; texto sempre ink) |
| cofre / cofreSoft | #24457A / #E2E9F5 | dinheiro travado em missão |
| mente / menteSoft | #5B45A8 / #ECE8F8 | categoria saúde mental |
| bolso / bolsoSoft | #8A5300 / #FBEBD2 | categoria saúde financeira |
| erro | #B3261E | erro, saída |

Pares de texto AA: ink3 sobre bg 5,07:1 (menor par); branco sobre mata 8,19:1; ink sobre ipe 8,64:1. Nunca texto branco sobre ipe.
Cor nunca é o único sinal: travado tem ícone de cadeado, liberado tem ícone de folha brotando, categorias têm ícone + nome.

## Tipografia
- Display e números: Bricolage Grotesque (variável; usar `fontVariations` de peso). Valores em reais sempre com `FontFeature.tabularFigures()` e formato pt-BR (R$ 1.234,56).
- Texto: Figtree. Base 16, rótulos 13 no mínimo. Sentence case, sem caixa alta, sem eyebrow acima de títulos.

## Componentes
- SaldoHero: saldo disponível grande; abaixo, linha "Em missões" (cofre) e "Liberado para gastar" (ipê). Botão de olho esconde valores.
- MissionCard: ícone da categoria, título, barra de progresso em duas cores (liberado ipê sobre travado cofreSoft), "R$ 35 de R$ 500 liberados", próxima etapa.
- Trilha de etapas: lista vertical com conector; etapa feita (mata, check), atual (contorno mata, destaque), futura (line). Mostra o valor que cada etapa libera.
- ContinuidadeSheet (o pop-up "Tem certeza?"): bottom sheet modal. Primário = continuar a missão. Secundário = resgatar agora, sempre visível e sem truque visual. Nunca bloquear o resgate.
- Navegação: NavigationBar com 4 destinos (Início, Missões, Pix, Perfil). Alvos de toque ≥ 48 dp.

## Movimento
Um único momento celebrado: a tela de etapa concluída (moeda subindo + valor). O resto só responde ao toque. Respeitar `MediaQuery.disableAnimations`.

## Checklist antes de publicar
1. `flutter analyze` e `flutter test` verdes (CI).
2. Capturas em 390×844 e 1280×800 sem overflow.
3. Semantics em botões só de ícone; leitor de tela lê valores como "quinhentos reais".
4. Textos: voz ativa, você, sem jargão bancário sem explicação, erro diz o que fazer.
