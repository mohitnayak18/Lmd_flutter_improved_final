import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../app/responsive.dart';
import '../data/api.dart';
import '../state/app_state.dart';
import '../widgets/hotel_cards.dart';
import '../widgets/ui.dart';

/// Saved stays: every hotel the guest hearted (kept on the device), with live details from GET /api/hotels/:id.
class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});
  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  List<Map>? items; String _key = '';
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = Provider.of<AppState>(context);
    final k = '${s.favs.join(',')}|${s.currency}|${s.checkin}';
    if (k != _key) { _key = k; _load(s.favs.toList()); }
  }
  Future<void> _load(List<String> ids) async {
    final r = await Future.wait(ids.map((id) => api.hotel(id).then<Map?>((h) => h as Map).catchError((_) => null)));
    if (mounted) setState(() => items = r.whereType<Map>().toList());
  }
  @override
  Widget build(BuildContext context) {
    final cols = R.cols(context, phone: 1, tablet: 2, desktop: 3);
    return Scaffold(
      appBar: topBar(context, 'Saved stays'),
      body: items == null ? const Center(child: CircularProgressIndicator())
        : items!.isEmpty ? Empty('No saved stays yet', body: 'Tap the heart on any stay to keep it here.', action: Btn('Find stays', small: true, expand: false, onTap: () => context.go('/search')))
        : ListView(padding: EdgeInsets.fromLTRB(0, 16, 0, 100), children: [MaxWidth(child: CardGrid(pad: R.pad(context), cols: cols, children: [for (final h in items!) HotelCard(h, kind: cols == 1 ? 'list' : 'grid')]))]),
    );
  }
}
