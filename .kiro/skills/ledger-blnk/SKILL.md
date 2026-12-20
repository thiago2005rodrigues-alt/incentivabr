---
name: ledger-blnk
description: "Modelagem contábil das contas e missões com o ledger open source Blnk (BlnkFinance/blnk, Apache-2.0, Go): balances, transações inflight para dinheiro travado, commit por etapa e void na saída. Use ao desenhar o backend de saldo."
---

# Ledger com Blnk

Repositório: https://github.com/BlnkFinance/blnk (Apache-2.0). Roda como serviço (Docker + Postgres + Redis). O app Flutter nunca fala direto com o Blnk: passa pela API Incentiva (auth, regras, auditoria).

## Mapeamento
| Conceito Incentiva | Blnk |
|---|---|
| Conta do usuário | balance `@usuario:<id>:disponivel` (BRL, precisão 100) |
| Missão | balance `@usuario:<id>:missao:<mid>` |
| Travar R$ 500 | transação disponivel → missao, status aplicado |
| Etapa cumprida (R$ 5) | transação missao → disponivel; ou inflight criada na etapa e `commit` após antifraude |
| Saída antecipada | transação missao → disponivel do saldo restante |
| Pix entrada/saída | balance `@psp:asaas` como contrapartida, conciliado pelo módulo de reconciliação do Blnk |

## Regras
- Valores em centavos (int). Toda transação com `reference` idempotente (ex.: `etapa:<mid>:<n>`).
- O saldo real do usuário fica no parceiro regulado (Asaas). O Blnk é o espelho contábil e precisa bater com o extrato do parceiro todo dia.
