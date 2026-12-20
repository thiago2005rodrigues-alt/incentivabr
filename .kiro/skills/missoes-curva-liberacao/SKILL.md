---
name: missoes-curva-liberacao
description: "Regras de negócio das missões: dinheiro travado, etapas, curva de liberação progressiva, bônus de sequência, pop-up de continuidade e saída antecipada. Use ao criar ou mudar qualquer regra de missão ou ao escrever testes de domínio."
---

# Missões e curva de liberação

Fonte da verdade do código: `app/lib/domain/release_curve.dart` (testes em `app/test/release_curve_test.dart`).

## Regras (decisões do MVP)
1. O usuário trava um valor próprio (ex.: R$ 500). O dinheiro é sempre dele. Nada vai para a empresa nem para outros usuários (evita enquadramento como aposta, ver compliance-bcb-lgpd).
2. Cada etapa cumprida (ex.: correr 5 km) libera um valor. Valor base definido na criação (ex.: R$ 5).
3. Sequência: se o usuário NÃO resgata e cumpre a próxima etapa, o valor liberado cresce `passo` (ex.: +R$ 2) até um teto (ex.: R$ 25). Resgatar volta o valor da próxima etapa para a base. Isso é o "continuar libera mais".
4. A última etapa libera o que faltar, para o total fechar exatamente no valor travado.
5. Antes de resgatar o liberado, o app mostra o pop-up de continuidade com números concretos: "Se continuar, a próxima corrida libera R$ 9 em vez de R$ 5".
6. Saída antecipada: o usuário pode encerrar a missão e receber todo o travado de volta. O app explica a regra (ex.: devolução em D+1 ou em parcelas semanais, a decidir com jurídico) sem multa.
7. Limite anti-abuso: no máximo 1 etapa por dia por missão, salvo metas financeiras.

## Pesquisa que embasa (docs/pesquisa.md)
- Patel 2016 (Annals): perder um valor já creditado motivou mais que ganhar o mesmo valor. Por isso a tela mostra "R$ 500 seus esperando".
- Halpern 2015 (NEJM): depósito próprio funciona, mas poucos aceitam. Por isso valores mínimos baixos (R$ 20) e modo sem trava no futuro.
- Beeminder: perguntar se a falha foi legítima reduz frustração.

## Testes obrigatórios
Soma das liberações = valor travado; bônus nunca passa do teto; resgate zera a sequência; nenhuma liberação negativa; arredondamento em centavos (int).
