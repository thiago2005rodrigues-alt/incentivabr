# Incentiva BR

Conta digital com **missões de bem-estar**. Você trava um dinheiro seu (ex.: R$ 500) numa missão e libera uma parte a cada etapa cumprida: correr 5 km, meditar 10 minutos, passar uma semana sem delivery. Quem continua sem resgatar vê cada etapa liberar mais.

> Fase 1: **mockup navegável em Flutter**, com dados falsos e nenhuma chamada de rede.
> Mockup publicado pela Vercel (veja "Publicar na Vercel").

## Como a missão funciona
1. Trave um valor (mínimo R$ 20). Ele continua seu.
2. Cada etapa cumprida libera a base (ex.: R$ 5).
3. Cada etapa seguida sem resgate soma um passo (ex.: +R$ 2) até um teto (ex.: R$ 25).
4. Antes de resgatar, o pop-up de continuidade mostra quanto você libera se continuar. O botão de resgatar fica sempre visível.
5. Encerrar a missão devolve todo o valor, sem multa.

Regra no código: `app/lib/domain/release_curve.dart`, testada em `app/test/release_curve_test.dart`.

## Telas do mockup
Boas-vindas e entrada · Início (saldo, travado, liberado) · Missões (ativas e concluídas) · Detalhe da missão (gráfico de liberação, trilha de etapas, histórico) · Registrar etapa (busca na fonte, confirmação, celebração) · Pop-up de continuidade · Nova missão em 4 passos (missão, valor, ritmo, revisão com consentimento LGPD) · Pix (enviar com teclado, receber com QR) · Extrato com filtros · Perfil (fontes de verificação, privacidade, parceiro regulado).

## Novidades da v0.4 (seus bancos num lugar só)

- **Aba Bancos**: painel com todos os bancos conectados pelo Open Finance. Gráfico principal com uma linha por banco, na cor de cada um (Nubank roxo, Banco do Brasil amarelo, Santander vermelho, Bradesco salmão, Itaú laranja e outros). Toque ou arraste para ver o saldo de cada banco no dia; toque no nome para esconder ou mostrar.
- **Velas**: no mesmo gráfico, o modo Velas mostra o saldo diário do banco escolhido em velas na cor dele (cheia = subiu no dia, vazada = desceu). Cada banco também tem o próprio painel com velas, entrou/saiu/agendado, contas, empréstimos, movimentações filtráveis e o consentimento (com botão para desconectar).
- **Contas por prioridade**: faturas, parcelas e boletos de todos os bancos numa fila só. Atrasadas primeiro (a mais atrasada no topo), depois as que vencem hoje, depois as mais próximas. A conta mais urgente aparece na Início e o sino mostra quantas estão atrasadas ou vencendo hoje.
- **Regra dos avisos** (`app/lib/domain/reminders.dart`, testada em `test/reminders_test.dart`):
  - R$ 1.000 ou mais: 30 dias, 7, 3 e 1 dia antes, e no dia.
  - De R$ 200 a R$ 999,99: 7, 3 e 1 dia antes, e no dia.
  - Abaixo de R$ 200: 3 e 1 dia antes, e no dia.
  - Atrasada: com 1, 3, 7, 15 e 30 dias, e depois todo mês.
- **Pagar**: com o saldo Incentiva (gera o lançamento no extrato) ou marcar "Já paguei" no outro banco, o que desliga os avisos.
- **Dados de demonstração**: até a integração real, `DemoBankSource` (`app/lib/data/bank_source.dart`) gera 90 dias estáveis por banco. Para ligar os bancos de verdade, troque `AppState.bankSource` por uma fonte que fale com um agregador Open Finance (Pluggy, Belvo ou similar) pelo seu backend. O app nunca pede a senha do banco.

## Novidades da v0.2 (redesign)

- **Abertura animada**: a logo (moeda com broto de ipê) é desenhada à mão na tela, com vinheta sonora original (`app/assets/audio/intro.wav`, gerada por síntese, sem samples de terceiros). Dá para pular, silenciar e rever pelo Perfil.
- **Temas**: Automático, Mata, Noite, Oceano, Pôr do sol e Alto contraste. Todos passam no contraste WCAG AA (`test/palette_contrast_test.dart`).
- **Menu com categorias** (botão ☰ na Início): Conta, Missões, Hábitos e apoio, Futuro, Você.
- **Hábitos**: missões para parar de fumar, apostas e bebida, com contador de dias, economia, linha do tempo da saúde (OMS), botão **"A vontade apertou"** (respiração guiada) e recaída sem multa.
- **Pix com motivo**: antes de enviar, a pessoa escolhe "O que é esse gasto?". Cigarro, apostas, bebida, delivery e impulso abrem a **segunda chance**, com o custo real e as opções de desistir ou guardar no cofrinho. "Enviar mesmo assim" libera em 5 segundos.
- **Pop-up de resgate**: "Deixar rendendo +X%" contra "Resgatar agora", com os números de verdade. O resgate fica sempre disponível.
- **Corrida e caminhada ao vivo**: mapa com a rota, tempo, ritmo, batimentos, parciais por km, mensagens de apoio e resumo. Ao terminar, registra a etapa da missão.
- **Meus gastos**: gráficos por motivo, saídas por mês, custo dos hábitos e gastos evitados.
- **Investir**: total, rendimento, sequência de meses investindo, meta do mês, simulador do futuro e vitrine de produtos.
- **Segurança**: CSP e cabeçalhos HTTP no `vercel.json`, CanvasKit servido pelo próprio site, CPF validado, limite de Pix noturno (R$ 1.000 entre 20h e 6h), proteção contra envio duplicado e contra encerrar missão duas vezes.

### Pontos de integração (fase 2)

| Onde | Hoje | Depois |
|---|---|---|
| `lib/features/run/run_screen.dart` (`RunSource`) | `RunSimulator` | GPS (`geolocator`), Apple Watch/HealthKit e Health Connect (`health`) |
| `RouteMapPainter` | mapa desenhado | `flutter_map` (OpenStreetMap) ou Apple/Google Maps |
| `AppState.products` e `investments` | dados de exemplo | API de investimentos do parceiro regulado, com taxa do dia |
| `InvestMath` | taxa de exemplo (10% a.a.) | CDI/Selic oficial com data |
| `AppState.sendPix` / `pixError` | em memória | Asaas Pix + ledger Blnk |
| `services/sfx.dart` | `audioplayers` | igual |

### Localização (corrida com GPS real)

No navegador, o app pede a permissão sozinho (a Vercel já libera `geolocation` para o próprio site). No celular, depois do `flutter create`, acrescente:

- **iOS** (`app/ios/Runner/Info.plist`): `NSLocationWhenInUseUsageDescription` com o texto "O Incentiva BR usa sua localização para desenhar a rota da corrida. A rota fica só no seu aparelho."
- **Android** (`app/android/app/src/main/AndroidManifest.xml`): `<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>` e `ACCESS_COARSE_LOCATION`.

Sem permissão, a corrida continua funcionando no modo simulado, com o mapa centrado em São Paulo.

### Ícones

Os ícones são da família [Phosphor](https://phosphoricons.com) (MIT), embutidos em `app/assets/fonts` porque o pacote `phosphor_flutter` não compila no Flutter atual. Para usar um ícone duotone novo, rode `python3 tools/gen_phosphor.py <clone de phosphor-icons/flutter>`.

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
