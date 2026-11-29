import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/property.dart';

const _storageKey = 'compare_properties';
const _maxItems = 3;

/// The user's compare basket. Backed by SharedPreferences so a selection
/// survives route changes and app restarts.
final compareProvider = AsyncNotifierProvider<CompareNotifier, List<Property>>(
  CompareNotifier.new,
);

class CompareNotifier extends AsyncNotifier<List<Property>> {
  @override
  Future<List<Property>> build() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_storageKey) ?? const <String>[];
    return raw
        .map((s) => Property.fromJson(jsonDecode(s) as Map<String, dynamic>))
        .toList();
  }

  Future<void> _persist(List<Property> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _storageKey,
      items.map((p) => jsonEncode(p.toJson())).toList(),
    );
  }

  /// Adds or removes [property]. Returns `true` when added, `false` when
  /// removed, and `null` when the three-item limit was reached.
  Future<bool?> toggle(Property property) async {
    final current = List<Property>.from(state.value ?? const <Property>[]);
    final index = current.indexWhere((p) => p.id == property.id);
    final bool added;

    if (index >= 0) {
      current.removeAt(index);
      added = false;
    } else if (current.length >= _maxItems) {
      return null;
    } else {
      current.add(property);
      added = true;
    }

    state = AsyncData(current);
    await _persist(current);
    return added;
  }

  Future<void> clear() async {
    state = const AsyncData(<Property>[]);
    await _persist(const <Property>[]);
  }
}
