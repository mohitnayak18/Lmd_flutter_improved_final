import 'package:flutter/material.dart';
import 'search.dart';

/// Hotels near me (GPS), and near-me needs / places: /near, /near/couple-friendly, /near/station …
/// Same results screen as Search, with radius chips and the "for every need" links.
class NearScreen extends StatelessWidget {
  const NearScreen({super.key, this.need});
  final String? need;
  @override
  Widget build(BuildContext context) => SearchScreen(key: ValueKey('near-$need'), near: true, need: need);
}
