// Função "conta": abre conta (com CPF válido e senha) e entra com CPF ou e-mail.
//
// O CPF nunca é salvo: o banco guarda só um HMAC (chave secreta dentro do
// próprio Postgres) e os 2 últimos dígitos. Assim dá para impedir conta
// duplicada e permitir "entrar com CPF" sem expor o número de ninguém.
//
// POST { action: "cadastrar", nome, email, cpf, senha }
// POST { action: "entrar", login (CPF ou e-mail), senha }  -> { session }
import { createClient } from "npm:@supabase/supabase-js@2";

const url = Deno.env.get("SUPABASE_URL")!;
const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
const admin = createClient(url, serviceKey, { auth: { persistSession: false } });

const ALLOWED_ORIGINS = ["https://incentivabr.vercel.app", "http://localhost"];

function cors(req: Request): HeadersInit {
  const origin = req.headers.get("origin") ?? "";
  const ok = ALLOWED_ORIGINS.some((o) => origin === o || origin.startsWith(o + ":")) ||
    /^https:\/\/incentivabr-[a-z0-9-]+\.vercel\.app$/.test(origin);
  return {
    "Access-Control-Allow-Origin": ok ? origin : ALLOWED_ORIGINS[0],
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Vary": "Origin",
  };
}

function json(req: Request, status: number, body: unknown) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors(req), "Content-Type": "application/json" },
  });
}

/** Mesmo algoritmo do app (lib/domain/cpf.dart). */
export function cpfValido(raw: string): boolean {
  const d = raw.replace(/\D/g, "");
  if (d.length !== 11 || /^(\d)\1{10}$/.test(d)) return false;
  const dig = (len: number) => {
    let sum = 0;
    for (let i = 0; i < len; i++) sum += Number(d[i]) * (len + 1 - i);
    const r = (sum * 10) % 11;
    return r === 10 ? 0 : r;
  };
  return dig(9) === Number(d[9]) && dig(10) === Number(d[10]);
}

function senhaForte(s: string): string | null {
  if (typeof s !== "string" || s.length < 8) return "A senha precisa ter pelo menos 8 caracteres.";
  if (s.length > 72) return "A senha pode ter no máximo 72 caracteres.";
  if (!/[A-Za-zÀ-ÿ]/.test(s) || !/\d/.test(s)) return "Use letras e números na senha.";
  return null;
}

async function hmac(cpf: string): Promise<string> {
  const { data, error } = await admin.rpc("cpf_hmac", { cpf });
  if (error || !data) throw new Error("hmac");
  return data as string;
}

async function cadastrar(req: Request, b: Record<string, string>) {
  const nome = (b.nome ?? "").trim().replace(/\s+/g, " ");
  const email = (b.email ?? "").trim().toLowerCase();
  const cpf = (b.cpf ?? "").replace(/\D/g, "");
  if (nome.length < 3 || nome.length > 120) return json(req, 400, { erro: "Informe seu nome completo." });
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) return json(req, 400, { erro: "E-mail inválido." });
  if (!cpfValido(cpf)) return json(req, 400, { erro: "CPF inválido. Confira os números." });
  const fraca = senhaForte(b.senha);
  if (fraca) return json(req, 400, { erro: fraca });

  const h = await hmac(cpf);
  const { data: existe } = await admin.from("profiles").select("id").eq("cpf_hmac", h).maybeSingle();
  if (existe) return json(req, 409, { erro: "Já existe uma conta com esse CPF. Use Entrar." });

  const { data: criado, error } = await admin.auth.admin.createUser({
    email,
    password: b.senha,
    email_confirm: true,
    user_metadata: { nome },
  });
  if (error || !criado.user) {
    const dup = /already|registered|exists/i.test(error?.message ?? "");
    return json(req, dup ? 409 : 400, { erro: dup ? "Esse e-mail já tem conta. Use Entrar." : "Não foi possível abrir a conta agora." });
  }
  const { error: perr } = await admin.from("profiles").insert({
    id: criado.user.id,
    full_name: nome,
    cpf_hmac: h,
    cpf_last2: cpf.slice(-2),
  });
  if (perr) {
    await admin.auth.admin.deleteUser(criado.user.id);
    return json(req, 409, { erro: "Já existe uma conta com esse CPF. Use Entrar." });
  }
  return entrarCom(req, email, b.senha, h);
}

async function entrarCom(req: Request, email: string, senha: string, chave: string) {
  const { data: travado } = await admin.rpc("login_locked", { k: chave });
  if (travado) return json(req, 429, { erro: "Muitas tentativas. Espere 15 minutos e tente de novo." });
  const anon = createClient(url, anonKey, { auth: { persistSession: false } });
  const { data, error } = await anon.auth.signInWithPassword({ email, password: senha });
  await admin.rpc("login_attempt", { k: chave, success: !error });
  if (error || !data.session) return json(req, 401, { erro: "CPF, e-mail ou senha incorretos." });
  return json(req, 200, {
    session: {
      access_token: data.session.access_token,
      refresh_token: data.session.refresh_token,
    },
  });
}

async function entrar(req: Request, b: Record<string, string>) {
  const login = (b.login ?? "").trim();
  if (!login || typeof b.senha !== "string" || !b.senha) return json(req, 400, { erro: "Informe CPF ou e-mail e a senha." });
  if (login.includes("@")) {
    const email = login.toLowerCase();
    return entrarCom(req, email, b.senha, "email:" + email);
  }
  if (!cpfValido(login)) return json(req, 400, { erro: "CPF inválido. Confira os números." });
  const h = await hmac(login);
  const { data: perfil } = await admin.from("profiles").select("id").eq("cpf_hmac", h).maybeSingle();
  if (!perfil) {
    await admin.rpc("login_attempt", { k: h, success: false });
    return json(req, 401, { erro: "CPF, e-mail ou senha incorretos." });
  }
  const { data: u } = await admin.auth.admin.getUserById(perfil.id);
  if (!u?.user?.email) return json(req, 401, { erro: "CPF, e-mail ou senha incorretos." });
  return entrarCom(req, u.user.email, b.senha, h);
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors(req) });
  if (req.method !== "POST") return json(req, 405, { erro: "Método não permitido." });
  try {
    const b = await req.json();
    if (b?.action === "cadastrar") return await cadastrar(req, b);
    if (b?.action === "entrar") return await entrar(req, b);
    return json(req, 400, { erro: "Ação desconhecida." });
  } catch (_) {
    return json(req, 500, { erro: "Erro inesperado. Tente de novo." });
  }
});
