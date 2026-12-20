---
name: baas-asaas-pix
description: "Integração com o parceiro regulado: Asaas BaaS (subcontas por CPF, Conta Escrow, Pix) em sandbox; Efí como plano B. Use ao conectar dinheiro real, KYC ou Pix."
---

# BaaS: Asaas (principal) e Efí (plano B)

Por que: desde a Res. BCB 494/2025 toda instituição de pagamento precisa de autorização; o caminho sem custo fixo é operar como canal de um parceiro (Res. Conjunta nº 16/2025).

## Asaas
- Sandbox grátis: https://docs.asaas.com/docs/sandbox
- Subconta por usuário (BaaS): https://docs.asaas.com/docs/sobre-baas
- Conta Escrow para reter valores: https://docs.asaas.com/docs/introducao-conta-escrow (confirmar com o comercial se vale para depósito do próprio usuário e o custo por subconta).
- Período de avaliação: 60 dias, até 10 subcontas, R$ 2 mil por subconta. Bom para piloto fechado.
- Pix recebido: R$ 0,99 a R$ 1,99 (confirmar tabela vigente).

## Regras
- Chave de API só no backend (`ASAAS_API_KEY` em variável de ambiente ou cofre). Nunca no app nem no repositório.
- Webhooks assinados e idempotentes. Conciliação diária com o ledger.
- O app mostra "Conta de pagamento mantida por Asaas Gestão Financeira" no Perfil e no onboarding.
- Exige CNPJ do Incentiva BR (MEI pode não cobrir o CNAE; confirmar com contador).
