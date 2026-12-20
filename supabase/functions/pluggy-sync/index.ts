// Função "pluggy-sync": traz os dados dos bancos do dono do app pelo Open
// Finance, usando o acesso pessoal gratuito do Meu Pluggy (Pluggy Passport).
//
// Só funciona para quem tem profiles.is_owner = true (por enquanto, só o
// Thiago). As credenciais ficam como segredos da função, nunca no app:
//   PLUGGY_CLIENT_ID, PLUGGY_CLIENT_SECRET  -> Meu Pluggy > Acesso à API
//   PLUGGY_ITEM_IDS                         -> ids das conexões, separados por vírgula
//
// Fluxo: POST /auth -> /items/{id} -> /accounts -> /transactions (90 dias)
//        -> /bills (cartões) -> /loans. Grava tudo nas tabelas bank_* com o
//        user_id do dono; o app só lê (RLS).
import { createClient } from "npm:@supabase/supabase-js@2";

const API = "https://api.pluggy.ai";
const url = Deno.env.get("SUPABASE_URL")!;
const admin = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, { auth: { persistSession: false } });

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

const cents = (v: unknown) => Math.round(Number(v ?? 0) * 100);
const day = (s: string) => s.slice(0, 10);

async function pluggy(path: string, key: string): Promise<any> {
  const r = await fetch(API + path, { headers: { "X-API-KEY": key, accept: "application/json" } });
  if (!r.ok) throw new Error(`Pluggy ${path.split("?")[0]} respondeu ${r.status}`);
  return r.json();
}

async function allPages(path: string, key: string): Promise<any[]> {
  const out: any[] = [];
  for (let page = 1; page <= 20; page++) {
    const sep = path.includes("?") ? "&" : "?";
    const r = await pluggy(`${path}${sep}page=${page}&pageSize=500`, key);
    out.push(...(r.results ?? []));
    if (!r.totalPages || page >= r.totalPages) break;
  }
  return out;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json(405, { erro: "Método não permitido." });

  // Quem está chamando?
  const jwt = (req.headers.get("authorization") ?? "").replace(/^Bearer\s+/i, "");
  const { data: who } = await admin.auth.getUser(jwt);
  const user = who?.user;
  if (!user) return json(401, { erro: "Entre na sua conta." });
  const { data: perfil } = await admin.from("profiles").select("is_owner").eq("id", user.id).maybeSingle();
  if (!perfil?.is_owner) {
    return json(403, { erro: "A sincronização real está liberada só para a conta do dono, por enquanto." });
  }

  const clientId = Deno.env.get("PLUGGY_CLIENT_ID");
  const clientSecret = Deno.env.get("PLUGGY_CLIENT_SECRET");
  const itemIds = (Deno.env.get("PLUGGY_ITEM_IDS") ?? "").split(",").map((s) => s.trim()).filter(Boolean);
  const configured = !!clientId && !!clientSecret && itemIds.length > 0;

  // { action: "status" }: diz se a conexão está configurada (sem revelar valores).
  const body = await req.json().catch(() => ({}));
  if (body?.action === "status") {
    const { data: last } = await admin.from("bank_sync_runs").select("finished_at, ok, message")
      .eq("user_id", user.id).not("finished_at", "is", null).order("started_at", { ascending: false }).limit(1).maybeSingle();
    return json(200, { configurado: configured, conexoes: itemIds.length, ultima: last ?? null });
  }

  if (!configured) {
    return json(412, { erro: "Faltam as credenciais do Meu Pluggy nos segredos da função." });
  }

  const { data: run } = await admin.from("bank_sync_runs").insert({ user_id: user.id }).select("id").single();
  const finish = (ok: boolean, message: string) =>
    admin.from("bank_sync_runs").update({ ok, message, finished_at: new Date().toISOString() }).eq("id", run!.id);

  try {
    const auth = await fetch(API + "/auth", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ clientId, clientSecret }),
    });
    if (!auth.ok) throw new Error("Credenciais do Meu Pluggy recusadas.");
    const { apiKey } = await auth.json();

    const from = new Date(Date.now() - 90 * 864e5).toISOString().slice(0, 10);
    const today = new Date().toISOString().slice(0, 10);
    const avisos: string[] = [];
    let nAcc = 0, nTx = 0, nBills = 0, nLoans = 0;

    for (const itemId of itemIds) {
      const item = await pluggy(`/items/${itemId}`, apiKey);
      if (item.status === "LOGIN_ERROR" || item.status === "OUTDATED") {
        avisos.push(`${item.connector?.name ?? itemId}: autorização vencida, renove no Meu Pluggy.`);
        continue;
      }
      const institution: string = item.connector?.name ?? "Banco";
      // Nome do titular (produto Identity). Se não vier, o app usa o nome do perfil.
      let holder: string | null = null;
      try {
        const id = await pluggy(`/identity?itemId=${itemId}`, apiKey);
        holder = id.fullName ?? null;
      } catch (_) {
        holder = null;
      }

      const accounts = (await pluggy(`/accounts?itemId=${itemId}`, apiKey)).results ?? [];
      for (const a of accounts) {
        const isCredit = a.type === "CREDIT";
        await admin.from("bank_accounts").upsert({
          id: a.id,
          user_id: user.id,
          item_id: itemId,
          institution,
          type: a.type,
          subtype: a.subtype ?? null,
          name: a.marketingName ?? a.name ?? institution,
          number_masked: a.number ? `•••• ${String(a.number).slice(-4)}` : null,
          // No cartão, o "saldo" é a fatura em aberto: entra como dívida.
          balance_cents: isCredit ? -Math.abs(cents(a.balance)) : cents(a.balance),
          credit_limit_cents: a.creditData?.creditLimit != null ? cents(a.creditData.creditLimit) : null,
          holder_name: a.owner ?? holder,
          card_brand: a.creditData?.brand ?? null,
          card_level: a.creditData?.level ?? null,
          available_limit_cents: a.creditData?.availableCreditLimit != null ? cents(a.creditData.availableCreditLimit) : null,
          bill_due_date: a.creditData?.balanceDueDate && day(a.creditData.balanceDueDate) >= today ? day(a.creditData.balanceDueDate) : null,
          bill_close_date: a.creditData?.balanceCloseDate ? day(a.creditData.balanceCloseDate) : null,
          currency: a.currencyCode ?? "BRL",
          updated_at: new Date().toISOString(),
        });
        nAcc++;

        const txs = await allPages(`/transactions?accountId=${a.id}&from=${from}&to=${today}`, apiKey);
        const rows = txs.map((t) => {
          const v = Math.abs(cents(t.amount));
          // DEBIT = saiu; CREDIT = entrou (vale para conta e cartão).
          const signed = t.type === "DEBIT" ? -v : v;
          return {
            id: t.id,
            user_id: user.id,
            account_id: a.id,
            date: t.date,
            description: t.descriptionRaw ?? t.description ?? "Movimentação",
            category: t.category ?? null,
            amount_cents: signed,
            status: t.status ?? "POSTED",
            balance_after_cents: t.balance != null ? cents(t.balance) : null,
            installment_text: t.creditCardMetadata?.totalInstallments > 1
              ? `${t.creditCardMetadata.installmentNumber}/${t.creditCardMetadata.totalInstallments}`
              : null,
          };
        });
        for (let i = 0; i < rows.length; i += 500) {
          await admin.from("bank_transactions").upsert(rows.slice(i, i + 500));
        }
        nTx += rows.length;

        if (isCredit && a.creditData?.balanceDueDate && day(a.creditData.balanceDueDate) >= today && Math.abs(cents(a.balance)) > 0) {
          // Fatura em aberto (ainda não fechada): entra nos avisos com o vencimento do cartão.
          // Só com vencimento futuro: alguns bancos mandam a data da fatura passada.
          await admin.from("bank_bills").upsert({
            id: `${a.id}-atual`,
            user_id: user.id,
            account_id: a.id,
            institution,
            kind: "cardInvoice",
            title: `Fatura atual ${a.marketingName ?? a.name ?? "do cartão"}`,
            due_date: day(a.creditData.balanceDueDate),
            amount_cents: Math.abs(cents(a.balance)),
            paid: false,
          });
          nBills++;
        }
        if (isCredit) {
          try {
            const bills = (await pluggy(`/bills?accountId=${a.id}`, apiKey)).results ?? [];
            for (const b of bills) {
              const total = Math.abs(cents(b.totalAmount));
              const paidSum = (b.payments ?? []).reduce((s: number, p: any) => s + Math.abs(cents(p.amount)), 0);
              const due = day(b.dueDate);
              // Sem informação de pagamento, fatura antiga é considerada paga
              // (evita alarme falso de atraso). Fatura futura nunca é paga.
              const paid = b.payments ? paidSum >= total * 0.99 : due < today;
              await admin.from("bank_bills").upsert({
                id: b.id,
                user_id: user.id,
                account_id: a.id,
                institution,
                kind: "cardInvoice",
                title: `Fatura ${a.marketingName ?? a.name ?? "do cartão"}`,
                due_date: due,
                amount_cents: total,
                paid,
              });
              nBills++;
            }
          } catch (e) {
            avisos.push(`${institution}: faturas indisponíveis (${(e as Error).message}).`);
          }
        }
      }

      try {
        const loans = (await pluggy(`/loans?itemId=${itemId}`, apiKey)).results ?? [];
        for (const l of loans) {
          const inst = l.installments ?? {};
          const total = Number(inst.totalNumberOfInstallments ?? 0);
          const left = Number(inst.dueInstallments ?? inst.remainingNumberOfInstallments ?? 0);
          const rate = Number((l.interestRates?.[0]?.preFixedRate ?? 0)) / 12;
          await admin.from("bank_loans").upsert({
            id: l.id,
            user_id: user.id,
            item_id: itemId,
            institution,
            title: l.productName ?? l.type ?? "Empréstimo",
            contracted_cents: cents(l.contractAmount),
            outstanding_cents: cents(l.contractOutstandingBalance ?? l.outstandingBalance ?? 0),
            installment_cents: cents(l.installmentAmount ?? (l.contractAmount && total ? l.contractAmount / total : 0)),
            installments_total: total,
            installments_left: left,
            monthly_rate: rate,
          });
          nLoans++;
        }
      } catch (_) {
        // Nem toda conexão tem empréstimos; seguimos.
      }
    }

    const msg = `${nAcc} contas, ${nTx} movimentações, ${nBills} faturas, ${nLoans} empréstimos.` +
      (avisos.length ? " " + avisos.join(" ") : "");
    await finish(true, msg);
    return json(200, { ok: true, mensagem: msg, avisos });
  } catch (e) {
    const msg = (e as Error).message || "Falha na sincronização.";
    await finish(false, msg);
    return json(502, { erro: msg });
  }
});
