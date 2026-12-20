# Pesquisa inicial (20/12/2026)

Feita por 3 agentes em paralelo (mercado e comunidade; GitHub e APIs; BaaS e regulação). Reddit e YouTube bloquearam leitura direta (HTTP 403); no lugar usamos App Store, Trustpilot, BBB e o fórum do Beeminder. Itens sem fonte estão marcados "não confirmado".

## 1. Concorrentes
| App | Mecânica | O que aprendemos |
|---|---|---|
| stickK | contrato com juiz; perde para causa ou "anticaridade" | juiz humano dá credibilidade |
| Beeminder | multa crescente ao sair da linha | pergunta se a falha foi legítima antes de cobrar |
| Forfeit | prova por foto/Apple Health; quem falha paga | prova automática reduz atrito |
| HealthyWage | aposta em perder peso | reclamação de prêmio negado por formato do vídeo ([BBB](https://www.bbb.org/us/fl/coral-gables/profile/weight-loss/healthywage-llc-0633-90427927/complaints)) |
| DietBet/StepBet | bolão; quem cumpre divide | tracker sem bateria elimina sem recurso |
| Sweatcoin | moeda por passo validado | só ~65% dos passos validados |
| STEPN | NFT + token por corrida | colapso; antifraude marcou usuários reais como bots |
| Qapital | regras de poupança (ex.: guardar ao bater meta no Fitbit/Strava) | modelo mais próximo do nosso |
| Nubank Caixinhas, PicPay Cofrinhos, Inter Meu Porquinho | objetivos com rendimento, sem trava comportamental | ninguém no Brasil liga saque a meta de saúde: é o nosso espaço |

## 2. Evidência científica
- Patel et al. 2016, Annals of Internal Medicine: perder US$ 1,40/dia de um valor já creditado levou a 45% dos dias na meta de passos vs 30–35% nos outros grupos ([Penn](https://penntoday.upenn.edu/2016-03-24/research/prospect-losing-money-pushes-people-achieve-fitness-goals)). É a mecânica do Incentiva BR.
- Halpern et al. 2015, NEJM: depósito próprio funciona para quem aceita, mas só 13,7% aceitaram vs 90% na recompensa ([Medscape](https://www.medscape.com/medline/abstract/25970009)).
- Volpp et al. 2008, JAMA: depósito e loteria levaram 47–53% à meta de peso vs 10,5% ([Medscape](https://www.medscape.com/medline/abstract/19066383)); houve reganho depois.
- Royer, Stehr, Sydnor: contrato de compromisso após o incentivo gerou hábito duradouro ([AEA](https://www.aeaweb.org/articles?id=10.1257/app.20130327)).

## 3. Dinheiro real sem custo fixo
- Desde a Res. BCB 494/2025 toda instituição de pagamento precisa de autorização do BC. Caminho viável: ser canal de um parceiro (Res. Conjunta nº 16/2025, BaaS), mostrando o parceiro ao usuário.
- **Asaas BaaS**: sandbox grátis, sem mensalidade, subconta por CPF, Conta Escrow para reter valor, período de avaliação de 60 dias com 10 subcontas e R$ 2 mil cada ([docs](https://docs.asaas.com/docs/sobre-baas), [escrow](https://docs.asaas.com/docs/introducao-conta-escrow), [avaliação](https://central.ajuda.asaas.com/hc/pt-br/articles/49136067163931-Como-habilitar-o-BaaS-para-novos-clientes)). Pix recebido R$ 0,99–1,99. Custo da Escrow por subconta: não confirmado.
- Efí: conta PJ grátis, Pix 1,19%, API de abertura de contas; bloqueio de saldo não confirmado.
- Outros (Celcoin, Dock, Swap, QI Tech, Zoop): exigem contrato; QI Tech tem contas escrow e sandbox.
- Precisa de CNPJ. MEI cobrir o CNAE: não confirmado.

## 4. Regulação e riscos
- Aposta: se o usuário só recupera o próprio dinheiro, sem prêmio, sorte ou pote, fica longe da Lei 14.790/2023. Não é parecer jurídico.
- LGPD art. 11: dados de corrida, sono e frequência cardíaca são sensíveis; consentimento destacado, minimização, RIPD.

## 5. Tecnologia
- Skills oficiais: [flutter/agent-plugins](https://github.com/flutter/agent-plugins) (BSD-3), [dart-lang/skills](https://github.com/dart-lang/skills). MCP oficial: [dart-lang/ai](https://github.com/dart-lang/ai) (`dart_mcp_server`).
- Referências Flutter: flutter/samples `compass_app` (arquitetura oficial), bizz84/starter_architecture_flutter_firebase (MIT), RIP-Comm/sossoldi (MIT). Cashew é GPL: só olhar, não copiar.
- Ledger: [BlnkFinance/blnk](https://github.com/BlnkFinance/blnk) (Apache-2.0, Go), inflight transactions para dinheiro travado.
- Saúde: pacote `health` (Health Connect + HealthKit). Google Fit descontinuado. Strava: tier Standard começa com 10 atletas desde 2026 e tem termos restritivos.
- Pacotes para a fase 2: flutter_riverpod, go_router, fl_chart, local_auth, flutter_secure_storage, qr_flutter, confetti.

## 6. Recomendações adotadas no mockup
1. Mostrar o travado como "seu, esperando por você" (Patel).
2. Valor mínimo baixo para travar (R$ 20) (Halpern).
3. Pop-up de continuidade com números e resgate sempre visível.
4. Saída antecipada sem multa.
5. Recurso "minha atividade não apareceu" em cada etapa (StepBet/STEPN).
6. Parceiro exibido no Perfil (Res. Conjunta 16).
7. Consentimento de saúde por fonte, separado (LGPD).
