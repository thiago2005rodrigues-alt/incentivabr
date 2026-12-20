---
name: verificacao-atividade
description: "Como comprovar que a meta foi cumprida: Health Connect (Android) e HealthKit (iOS) via pacote health, Strava opcional, metas de saúde mental e financeira, e camadas antifraude. Use ao integrar qualquer fonte de atividade."
---

# Verificação de atividade

## Fontes (ordem de preferência)
1. Pacote Flutter `health` (carp-dk, MIT): Health Connect e HealthKit. Grátis. Filtrar entrada manual: `recordingMethodsToFilter: [RecordingMethod.manual]`. No Android, manual pode vir como `unknown`: tratar como suspeito.
2. Strava: opcional. Desde 2026 o tier Standard começa com 10 atletas e exige revisão; termos limitam uso. Pedir revisão jurídica antes de liberar dinheiro com base nele.
3. Google Fit: descontinuado, não usar.
4. Garmin: só via Health Connect/HealthKit no MVP.

## Metas não físicas
- Mente: minutos de mindfulness gravados no HealthKit/Health Connect; sono ≥ 7 h; check-in de humor diário (vale só para missões de valor baixo).
- Finanças: verificável pelo próprio banco (guardar R$ X, pagar fatura em dia, 7 dias sem delivery), sem dado externo.

## Antifraude em camadas
1. No app: rejeitar entrada manual, exigir distância + duração + ritmo plausível (ex.: 5 km entre 15 e 90 min).
2. No backend: coerência passos × distância × frequência cardíaca, fonte/dispositivo, limite diário, checagem aleatória.
3. Recurso humano rápido em caso de falso positivo (lição do STEPN).

## LGPD
Dado de saúde é sensível (art. 11). Consentimento destacado por fonte, guardar só "meta cumprida em DATA" e métricas mínimas, nunca a rota GPS.
