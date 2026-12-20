# Sincronização dos bancos (Open Finance)

## O caminho escolhido

**Fase atual: só as contas do dono (Thiago), de graça, pelo Meu Pluggy.**

O Meu Pluggy é o portal pessoal da Pluggy (o "Plaid do Brasil"). Você conecta os
seus bancos lá, pelo Open Finance regulado do Banco Central, e libera um acesso
de API pessoal para ler os próprios dados. É gratuito, com limite de conexões
ativas, e sem garantia comercial. Serve exatamente para "só os meus bancos".

**Para abrir para outros clientes depois:** plano comercial da Pluggy, Belvo ou
outro agregador. Os relatos de desenvolvedores em 2026 falam em pisos de alguns
milhares de reais por mês (Pluggy ~R$ 2,5 mil, Belvo ~R$ 6 mil). O código já
está pronto para trocar: a função `pluggy-sync` usa a mesma API da Pluggy.

## Como o S1NC faz (e o que copiamos)

O S1NC (da W1) junta contas, cartões, investimentos e objetivos num lugar só,
com categorização automática e "previsto x realizado". A conexão automática é
pelo Open Finance, no plano pago. O método é o de todo agregador:

1. A pessoa autoriza no app do próprio banco (consentimento com prazo).
2. Um agregador regulado guarda o consentimento e busca os dados.
3. O app lê do agregador pelo servidor, nunca do celular, e mostra consolidado.

No Incentiva BR é igual, com o Supabase no meio:

```
Bancos ──Open Finance──> Meu Pluggy ──API──> função pluggy-sync (Supabase)
                                                   │ grava com o id do dono
                                                   ▼
                              tabelas bank_* (RLS: cada um lê só o seu)
                                                   │
                                     app (aba Bancos, gráficos, avisos)
```

## O que é sincronizado

| Dado | API da Pluggy | Tabela | No app |
|---|---|---|---|
| Contas e saldos | `GET /accounts?itemId=` | `bank_accounts` | saldo e linha do banco no gráfico |
| Cartões (limite, disponível, vencimento, fechamento, bandeira, titular) | `GET /accounts` (`creditData`, `owner`) e `GET /identity` | `bank_accounts` | cartões no formato de cartão |
| Movimentações (90 dias) | `GET /transactions?accountId=` | `bank_transactions` | entrou, saiu, agendado, velas |
| Faturas de cartão | `GET /bills?accountId=` | `bank_bills` | contas por prioridade e avisos |
| Empréstimos | `GET /loans?itemId=` | `bank_loans` | dívida e parcelas |
| Histórico | — | `bank_sync_runs` | "Atualizado às..." |

As velas diárias são calculadas no app: parte do saldo atual e volta dia a dia
somando as movimentações da conta corrente. O cartão entra como dívida, não
como saldo.

## Segurança

- **Nenhuma senha de banco** passa pelo Incentiva BR: a autorização é no app do banco.
- As chaves do Meu Pluggy ficam só nos **segredos da função** no Supabase.
- A função só roda para quem tem `profiles.is_owner = true`.
- **CPF:** o banco guarda só um HMAC (com chave secreta gerada dentro do próprio
  Postgres) e os 2 últimos dígitos. Dá para impedir conta duplicada e entrar com
  CPF sem que o número fique salvo em lugar nenhum.
- Entrada trava por 15 minutos depois de 5 senhas erradas.

## Passo a passo para ligar os seus bancos

1. Entre em **meu.pluggy.ai**, crie a conta e conecte seus bancos (Nubank, BB,
   Santander, Bradesco...). Cada banco abre o próprio app para você confirmar.
2. No Meu Pluggy, abra **Acesso à API**, ative e marque as conexões.
3. Anote o **Client ID**, o **Client Secret** e o **itemId** de cada conexão.
4. No Supabase (projeto `incentivabr`) > Edge Functions > Secrets, crie:
   `PLUGGY_CLIENT_ID`, `PLUGGY_CLIENT_SECRET` e `PLUGGY_ITEM_IDS` (os itemIds
   separados por vírgula). Não mande esses valores por chat.
5. Sua conta no app já está marcada como dona (`is_owner = true`).
6. Na aba **Bancos**, toque em **Configurar a conexão com os bancos** > **Verificar**
   e depois **Sincronizar agora**. Depois disso o app sincroniza sozinho ao entrar,
   se a última sincronização tiver mais de 6 horas.

**Renovação:** a autorização do Meu Pluggy vale 1 ano, e cada banco tem o próprio
prazo de consentimento. Quando vencer, a sincronização avisa qual banco renovar.

## Próximos passos

- Sincronização automática diária (agendamento no Supabase com `pg_cron`).
- Webhook da Pluggy (`item/updated`) para atualizar assim que o banco mandar dado novo.
- Categorização própria em cima da categoria da Pluggy (cigarro, mercado...),
  ligando com o "o que é esse gasto?" do Pix.
