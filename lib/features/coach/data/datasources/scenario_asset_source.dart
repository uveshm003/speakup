import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/entities/scenario.dart';

/// Reads the shipped scenario packs from `assets/coach/packs/`.
class ScenarioAssetSource {
  ScenarioAssetSource([AssetBundle? bundle]) : _bundle = bundle ?? rootBundle;

  static const String _dir = 'assets/coach/packs';

  final AssetBundle _bundle;
  List<ScenarioPack>? _cache;

  Future<List<ScenarioPack>> load() async {
    final List<ScenarioPack>? cached = _cache;
    if (cached != null) return cached;
    final Map<String, dynamic> index = jsonDecode(await _bundle.loadString('$_dir/index.json')) as Map<String, dynamic>;
    final List<ScenarioPack> packs = <ScenarioPack>[
      for (final String file in (index['packs'] as List<dynamic>).cast<String>())
        ScenarioPack.fromJson(jsonDecode(await _bundle.loadString('$_dir/$file')) as Map<String, dynamic>),
    ];
    return _cache = packs;
  }
}
