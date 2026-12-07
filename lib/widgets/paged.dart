import 'package:flutter/material.dart';

/// Paginated state; stale responses cannot overwrite a newer search.
class Paged extends ChangeNotifier {
  Paged(this.loader);
  final Future<dynamic> Function(int offset) loader;
  final List<Map<String, dynamic>> items = [];
  int? next = 0; int total = 0; bool busy = false; String? error;
  Map<String, dynamic> extra = {};
  int _generation = 0;
  bool _disposed = false;
  bool get done => next == null;
  Future<void> reset() async {
    if (_disposed) return;
    _generation++; items.clear(); next = 0; total = 0; error = null; extra = {}; busy = false;
    await more();
  }
  Future<void> more() async {
    if (_disposed || busy || next == null) return;
    final generation = _generation, offset = next!;
    busy = true; error = null; notifyListeners();
    try {
      final r = await loader(offset) as Map;
      if (_disposed || generation != _generation) return;
      extra = Map<String, dynamic>.from(r)..remove('items');
      items.addAll(((r['items'] as List?) ?? []).cast<Map>().map((e) => Map<String, dynamic>.from(e)));
      final n = r['next'] as int?;
      next = n != null && n > offset ? n : null;
      total = (r['total'] as int?) ?? items.length;
    } catch (e) { if (_disposed || generation != _generation) return; error = '$e'; next = null; }
    if (_disposed || generation != _generation) return;
    busy = false; notifyListeners();
  }
  void onScroll(ScrollController c) { if (c.hasClients && c.position.pixels > c.position.maxScrollExtent - 600) more(); }
  @override
  void dispose() { _disposed = true; _generation++; super.dispose(); }
}
