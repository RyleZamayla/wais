import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money.dart';
import '../../l10n/app_localizations.dart';

String currencyName(AppLocalizations l, AppCurrency c) => l.currencyOption(c.code, c.symbol);

/// More > Main Currency Setting. Only the symbol changes; stored amounts are not converted.
class MainCurrencyScreen extends ConsumerWidget {
  const MainCurrencyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final current = ref.watchCurrency();
    return Scaffold(
      appBar: AppBar(title: Text(l.mainCurrency)),
      body: RadioGroup<AppCurrency>(
        groupValue: current,
        onChanged: (v) async {
          if (v == null) return;
          await ref.putSetting(SettingKeys.currency, v.code);
          // The sub currency must differ from the main one.
          if (ref.read(settingsMapProvider).value?[SettingKeys.subCurrency] == v.code) await ref.putSetting(SettingKeys.subCurrency, '');
        },
        child: ListView(children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), child: Text(l.mainCurrencyNote, style: const TextStyle(color: AppColors.muted))),
          for (final c in AppCurrency.values) RadioListTile<AppCurrency>(value: c, title: Text(currencyName(l, c))),
        ]),
      ),
    );
  }
}

/// More > Sub Currency Setting: a second currency shown beside totals and while typing an amount.
class SubCurrencyScreen extends ConsumerWidget {
  const SubCurrencyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final main = ref.watchCurrency();
    final sub = ref.watchSubCurrency();
    final converter = ref.watchConverter();
    final hasRate = sub != null && converter.rate(main, sub) != null;
    return Scaffold(
      appBar: AppBar(title: Text(l.subCurrency)),
      body: RadioGroup<AppCurrency?>(
        groupValue: sub,
        onChanged: (v) => ref.putSetting(SettingKeys.subCurrency, v?.code ?? ''),
        child: ListView(children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), child: Text(l.subCurrencyNote, style: const TextStyle(color: AppColors.muted))),
          RadioListTile<AppCurrency?>(value: null, title: Text(l.none)),
          for (final c in AppCurrency.values.where((c) => c != main)) RadioListTile<AppCurrency?>(value: c, title: Text(currencyName(l, c))),
          if (sub != null && !hasRate)
            Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), child: Text(l.subCurrencyNoRate, style: const TextStyle(color: Color(0xFFFFB454)))),
          ListTile(leading: const Icon(Icons.currency_exchange), title: Text(l.exchangeRates), subtitle: Text(l.setRates), onTap: () => context.push('/more/exchange-rates')),
        ]),
      ),
    );
  }
}

/// One rate per currency against the main one, set by the user (or filled in from today's online
/// rates). The reverse of each is worked out, and a pair can also go through another currency. These
/// only serve the second currency shown beside totals: a transaction in another currency has its
/// own rate, looked up for its date.
class ExchangeRatesScreen extends ConsumerStatefulWidget {
  const ExchangeRatesScreen({super.key});

  @override
  ConsumerState<ExchangeRatesScreen> createState() => _ExchangeRatesScreenState();
}

class _ExchangeRatesScreenState extends ConsumerState<ExchangeRatesScreen> {
  final _formKey = GlobalKey<FormState>();
  final Map<AppCurrency, TextEditingController> _controllers = {for (final c in AppCurrency.values) c: TextEditingController()};
  bool _loaded = false;
  bool _filling = false;

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Every currency but the main one, each against the main one.
  List<(AppCurrency, AppCurrency)> _pairs(AppCurrency main) => [for (final c in AppCurrency.values) if (c != main) (c, main)];

  TextEditingController _c((AppCurrency, AppCurrency) p) => _controllers[p.$1]!;

  Future<void> _fillOnline(AppCurrency main) async {
    final l = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _filling = true);
    final service = ref.read(fxServiceProvider);
    var failed = false;
    for (final p in _pairs(main)) {
      final quote = await service.rateOn(p.$1, p.$2, DateTime.now());
      if (!mounted) return;
      if (quote == null) {
        failed = true;
      } else {
        _c(p).text = formatRate(quote.rate);
      }
    }
    setState(() => _filling = false);
    if (failed) messenger.showSnackBar(SnackBar(content: Text(l.fxFillFailed)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final settings = ref.watch(settingsMapProvider);
    if (!settings.hasValue) return Scaffold(appBar: AppBar(title: Text(l.exchangeRates)), body: const Center(child: CircularProgressIndicator()));
    final main = ref.watchCurrency();
    final pairs = _pairs(main);
    if (!_loaded) {
      _loaded = true;
      for (final p in pairs) {
        _c(p).text = settings.value![SettingKeys.fxRate(p.$1, p.$2)] ?? '';
      }
    }
    String? validate(String? v) {
      if (v == null || v.trim().isEmpty) return null;
      final d = double.tryParse(v.trim());
      return (d == null || d <= 0) ? l.rateInvalid : null;
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.exchangeRates)),
      body: Form(
        key: _formKey,
        child: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: const EdgeInsets.all(16), children: [
          Text(l.ratesHelp, style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _filling ? null : () => _fillOnline(main),
              icon: _filling ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.cloud_download_outlined),
              label: Text(l.fxFillOnline),
            ),
          ),
          const SizedBox(height: 16),
          for (final p in pairs) ...[
            TextFormField(
              controller: _c(p),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: l.oneEquals(p.$1.code), suffixText: p.$2.code),
              validator: validate,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 0, 14),
              child: Builder(builder: (_) {
                final v = double.tryParse(_c(p).text.trim());
                return Text(v == null || v <= 0 ? '' : l.reverseRate(p.$2.code, (1 / v).toStringAsPrecision(4), p.$1.code), style: const TextStyle(color: AppColors.muted, fontSize: 12));
              }),
            ),
          ],
          FilledButton(
            onPressed: () async {
              if (!_formKey.currentState!.validate()) return;
              final messenger = ScaffoldMessenger.of(context);
              for (final p in pairs) {
                await ref.putSetting(SettingKeys.fxRate(p.$1, p.$2), _c(p).text.trim());
              }
              messenger.showSnackBar(SnackBar(content: Text(l.ratesSaved)));
              if (context.mounted) context.pop();
            },
            child: Padding(padding: const EdgeInsets.all(12), child: Text(l.save)),
          ),
        ]),
      ),
    );
  }
}
