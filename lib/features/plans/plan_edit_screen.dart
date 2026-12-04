import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../l10n/app_localizations.dart';
import 'plan_widgets.dart';

/// Changes a plan's name, lender or borrower, note, icon and colour. The schedule stays as it is.
class PlanEditScreen extends ConsumerStatefulWidget {
  const PlanEditScreen({super.key, required this.planId});
  final int planId;

  @override
  ConsumerState<PlanEditScreen> createState() => _PlanEditScreenState();
}

class _PlanEditScreenState extends ConsumerState<PlanEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _who = TextEditingController();
  final _note = TextEditingController();
  int _icon = 0, _color = 0;
  bool _loaded = false, _isCircle = false, _isCoop = false;

  @override
  void dispose() {
    _name.dispose();
    _who.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    if (!_loaded) {
      final p = (ref.watch(plansProvider).value ?? const <PlanInfo>[]).where((p) => p.id == widget.planId).firstOrNull;
      if (p == null) return Scaffold(appBar: AppBar(title: Text(l.planEdit)), body: const Center(child: CircularProgressIndicator()));
      _loaded = true;
      _isCircle = p.isCircle || p.isCoop;
      _isCoop = p.isCoop;
      _name.text = p.name;
      _who.text = p.counterparty ?? '';
      _note.text = p.note ?? '';
      _icon = p.iconIndex;
      _color = p.colorValue;
    }
    return Scaffold(
      appBar: AppBar(title: Text(l.planEdit)),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l.planName, prefixIcon: const Icon(Icons.account_balance_outlined)),
              validator: (v) => (v == null || v.trim().isEmpty) ? l.planNameRequired : null,
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _who, textCapitalization: TextCapitalization.words, decoration: InputDecoration(labelText: _isCoop ? l.coopName : (_isCircle ? l.planOrganiserOptional : l.planLenderOptional), prefixIcon: const Icon(Icons.person_outline))),
            const SizedBox(height: 12),
            TextFormField(controller: _note, textCapitalization: TextCapitalization.sentences, decoration: InputDecoration(labelText: l.planNote, prefixIcon: const Icon(Icons.notes))),
            const SizedBox(height: 20),
            IconColorPicker(icon: _icon, color: _color, onIcon: (i) => setState(() => _icon = i), onColor: (c) => setState(() => _color = c)),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () async {
                if (!_formKey.currentState!.validate()) return;
                await ref.read(planRepoProvider).updateDetails(widget.planId,
                    name: _name.text.trim(), counterparty: _who.text, note: _note.text, iconIndex: _icon, colorValue: _color);
                if (context.mounted) context.pop();
              },
              child: Padding(padding: const EdgeInsets.all(12), child: Text(l.save)),
            ),
          ],
        ),
      ),
    );
  }
}
