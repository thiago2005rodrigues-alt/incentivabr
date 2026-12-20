# Incentiva BR

Conta digital com **missões de bem-estar**. Você trava um dinheiro seu (ex.: R$ 500) numa missão e libera uma parte a cada etapa cumprida: correr 5 km, meditar 10 minutos, passar uma semana sem delivery. Quem continua sem resgatar vê cada etapa liberar mais.

> Fase 1: **mockup navegável em Flutter**, com dados falsos e nenhuma chamada de rede.
> Mockup publicado: https://thiago2005rodrigues-alt.github.io/IncentivaBR/

## Como a missão funciona
1. Trave um valor (mínimo R$ 20). Ele continua seu.
2. Cada etapa cumprida libera a base (ex.: R$ 5).
3. Cada etapa seguida sem resgate soma um passo (ex.: +R$ 2) até um teto (ex.: R$ 25).
4. Antes de resgatar, o pop-up de continuidade mostra quanto você libera se continuar. O botão de resgatar fica sempre visível.
5. Encerrar a missão devolve todo o valor, sem multa.

Regra no código: `app/lib/domain/release_curve.dart`, testada em `app/test/release_curve_test.dart`.

## Telas do mockup
Boas-vindas e entrada · Início (saldo, travado, liberado) · Missões (ativas e concluídas) · Detalhe da missão (gráfico de liberação, trilha de etapas, histórico) · Registrar etapa (busca na fonte, confirmação, celebração) · Pop-up de continuidade · Nova missão em 4 passos (missão, valor, ritmo, revisão com consentimento LGPD) · Pix (enviar com teclado, receber com QR) · Extrato com filtros · Perfil (fontes de verificação, privacidade, parceiro regulado).

## Publicar na Vercel
1. Na Vercel: **Add New → Project** e importe este repositório.
2. Não mude nada: o `vercel.json` já define o build (`scripts/vercel-build.sh` baixa o Flutter stable e gera `app/build/web`).
3. Clique em **Deploy**. O primeiro build leva uns 3 a 5 minutos.

## Rodar localmente
```bash
cd app
flutter create . --platforms=web,android,ios --project-name incentiva_br --org br.com.incentivabr
rm -f test/widget_test.dart
flutter pub get
flutter test
flutter run -d chrome
```
As pastas de plataforma (android/, ios/, web/) são geradas pelo `flutter create`; o CI faz o mesmo.

## Agentes e skills (Kiro)
`.kiro/agents/` tem 11 agentes coordenados por `incentiva-orquestrador`:
pesquisador-mercado, designer-interface (vindo do newpurotrader), redator-ux, engenheiro-flutter, economista-comportamental, verificador-missoes, arquiteto-ledger, integrador-baas, guardiao-compliance, auditor-qa.

`.kiro/skills/` junta skills próprias (design-incentivabr, missoes-curva-liberacao, verificacao-atividade, ledger-blnk, baas-asaas-pix, compliance-bcb-lgpd, copy-incentiva, entrevista-plano, passagem-de-bastao) e de terceiros (skills oficiais do Flutter e Dart, frontend-design, ui-ux-pro-max, ui-typography, web-design-guidelines, accessibility-scan/fix). Créditos em `.kiro/skills/TERCEIROS.md`.

## Próximas fases
- **Fase 2 (funcionalidade):** API Incentiva + ledger [Blnk](https://github.com/BlnkFinance/blnk) + Asaas em sandbox + pacote `health` (Health Connect e HealthKit).
- **Fase 3 (piloto):** período de avaliação do Asaas BaaS (10 contas, R$ 2 mil cada) com dinheiro real.

Pesquisa completa em `docs/pesquisa.md`. Decisões em `.kiro/steering/produto.md`.

Fontes: Bricolage Grotesque e Figtree (SIL Open Font License, em `app/assets/fonts/`).
