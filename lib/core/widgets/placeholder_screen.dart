import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.title, this.actions});
  final String title;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: Center(child: Text(l.comingInPhase, style: Theme.of(context).textTheme.bodyMedium)),
    );
  }
}
