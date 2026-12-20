import 'package:audioplayers/audioplayers.dart';

/// Efeitos sonoros curtos do app. Falhar em tocar nunca pode quebrar a tela:
/// navegador sem permissão de áudio, aparelho no silencioso ou plugin ausente
/// (como nos testes) só deixam o app mudo.
///
/// INTEGRAÇÃO: o arquivo da vinheta é `assets/audio/intro.wav`, um som original
/// gerado por síntese (ronco grave, brilho agudo, impacto e acorde). Para trocar,
/// basta substituir o arquivo mantendo o nome.
class Sfx {
  Sfx._();

  static AudioPlayer? _player;

  static Future<void> playIntro() async {
    try {
      final player = _player ??= AudioPlayer();
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(0.9);
      await player.play(AssetSource('audio/intro.wav'));
    } catch (_) {
      // Sem som, sem problema.
    }
  }

  static Future<void> stop() async {
    try {
      await _player?.stop();
    } catch (_) {
      // Nada a fazer.
    }
  }
}
