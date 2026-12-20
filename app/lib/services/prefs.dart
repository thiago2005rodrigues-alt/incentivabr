import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preferências do aparelho (localStorage no navegador). Falhar nunca quebra o
/// app: nos testes não há plugin, e aí tudo só volta ao padrão.
abstract final class Prefs {
  static const _introSeen = 'intro_vista_v1';

  /// A abertura de cinema já foi vista neste aparelho? Ela toca só na primeira
  /// vez; depois o app abre direto (dá para rever no Perfil).
  static Future<bool> introSeen() async {
    try {
      return (await SharedPreferences.getInstance()).getBool(_introSeen) ?? false;
    } catch (_) {
      return false;
    }
  }

  static const _hiddenCards = 'cartoes_ocultos_v1';

  /// Cartões que a pessoa escolheu não mostrar no painel.
  static Future<Set<String>> hiddenCards() async {
    try {
      return ((await SharedPreferences.getInstance()).getStringList(_hiddenCards) ?? const <String>[]).toSet();
    } catch (_) {
      return <String>{};
    }
  }

  static Future<void> saveHiddenCards(Set<String> ids) async {
    try {
      await (await SharedPreferences.getInstance()).setStringList(_hiddenCards, ids.toList());
    } catch (_) {}
  }

  static Future<void> markIntroSeen() async {
    try {
      await (await SharedPreferences.getInstance()).setBool(_introSeen, true);
    } catch (_) {}
  }
}

/// Quais imagens existem em `assets/`. Evita pedir ao servidor (e receber 404
/// a cada troca de banner) uma foto que ainda não foi colocada.
abstract final class AssetsIndex {
  static Set<String>? _all;
  static Future<Set<String>>? _loading;

  static bool has(String path) => _all?.contains(path) ?? false;
  static bool get loaded => _all != null;

  static Future<Set<String>> load() => _loading ??= () async {
        try {
          final m = await AssetManifest.loadFromAssetBundle(rootBundle);
          return _all = m.listAssets().toSet();
        } catch (_) {
          return _all = <String>{};
        }
      }();
}
