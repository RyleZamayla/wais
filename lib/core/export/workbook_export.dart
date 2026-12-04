import '../db/repositories.dart';
import '../db/tables.dart';
import '../utils/plan_accounts.dart';
import '../utils/event_budget.dart';
import '../utils/coop.dart';
import '../utils/goals.dart';
import '../utils/period.dart';
import '../utils/plans.dart';
import 'workbook_labels.dart';
import 'xlsx_writer.dart';

/// Everything the workbook is made from. Plain data only, so it can be handed to another isolate.
class WorkbookInput {
  const WorkbookInput({
    required this.txs,
    required this.allTxs,
    required this.categories,
    required this.accounts,
    required this.groups,
    required this.budgets,
    required this.events,
    required this.eventItems,
    required this.goals,
    required this.contributions,
    this.plans = const [],
    this.planEntries = const [],
    required this.tagNames,
    required this.currencyCode,
    required this.currencySymbol,
    required this.appName,
    required this.generatedAt,
    required this.scopeLabel,
    required this.monthStartDay,
    required this.monthNames,
    required this.weekdayNames,
    required this.labels,
    this.periodYear,
    this.periodMonth,
    this.filtered = false,
  });

  /// The transactions being exported (oldest first).
  final List<TxRecord> txs;

  /// Every transaction, for the things that are not limited to the exported period (events, goals).
  final List<TxRecord> allTxs;
  final List<CategoryInfo> categories;
  final List<AccountInfo> accounts;
  final List<AccountGroupInfo> groups;
  final List<BudgetInfo> budgets;
  final List<EventInfo> events;
  final List<EventItemInfo> eventItems;
  final List<GoalInfo> goals;
  final List<GoalContributionInfo> contributions;
  final List<PlanInfo> plans;
  final List<PlanEntryInfo> planEntries;
  final Map<int, List<String>> tagNames;
  final String currencyCode, currencySymbol, appName;
  final DateTime generatedAt;

  /// What the export covers, in words ("Nov 2026", "2026", "All time").
  final String scopeLabel;
  final int monthStartDay;

  /// Short month names, January first, in the app language.
  final List<String> monthNames;

  /// Short weekday names, Monday first, in the app language.
  final List<String> weekdayNames;
  final WorkbookLabels labels;

  /// Set when the export is one labelled month: the workbook is then laid out for that month (days,
  /// categories, last month beside it) instead of for comparing months and years.
  final int? periodYear, periodMonth;

  /// A filter was on when exporting, so [allTxs] is not a fair comparison for the month.
  final bool filtered;
  bool get monthly => periodYear != null && periodMonth != null;
}

/// The finished .xlsx file for [input]. Must have at least one transaction.
List<int> buildWorkbook(WorkbookInput input) => _WorkbookBuilder(input).build();

// ---- look ------------------------------------------------------------------------------------

const _ink = 'FF1B2733', _muted = 'FF6B7C8C', _faint = 'FFA9B6C2', _line = 'FFDDE5EC';
const _navy = 'FF16242F', _teal = 'FF2EC4B6', _tealDark = 'FF178C82', _tealTint = 'FFE6F7F5';
const _green = 'FF1E9E6A', _greenTint = 'FFE3F7EE', _rose = 'FFD6455D', _roseTint = 'FFFDE8EB';
const _amberTint = 'FFFFF3DC', _amberLine = 'FFFFB454', _amberInk = 'FF7A4E00', _zebra = 'FFF6F9FB', _white = 'FFFFFFFF';
const _hairLine = XEdge('hair', _line);

/// One transaction, flattened for the sheet.
class _Row {
  _Row(this.tx, this.monthKey, this.category, this.subcategory);
  final TxRecord tx;
  final String monthKey;
  final String category, subcategory;
}

/// Where things are on the Cash Flow sheet, which the pickers and charts read from.
typedef _Cash = ({int firstRow, int lastRow, int labelCol, int incomeCol, int spentCol, int netCol, int keyCol, int yearCol, List<int> years});

/// One line of the Insights highlights: what it is, its value, and a few words of detail.
class _Fact {
  _Fact(this.label, this.value, this.detail);
  final String label;
  final XCell Function() value;
  final String detail;
}

class _Month {
  _Month(this.year, this.month, this.key, this.label);
  final int year, month;
  final String key, label;
}

class _WorkbookBuilder {
  _WorkbookBuilder(this.i) : L = i.labels;

  final WorkbookInput i;
  final WorkbookLabels L;
  final wb = XWorkbook();

  late final String sym0 = '"${i.currencySymbol}"#,##0';
  static const String plain2 = '#,##0.00';

  // Sheet names, used in formulas.
  String get nOverview => L['sheetOverview'];
  String get nBudget => L['sheetBudget'];
  String get nByMonth => L['sheetByMonth'];
  String get nCash => L['sheetCashFlow'];
  String get nAccounts => L['sheetAccounts'];
  String get nEvents => L['sheetEvents'];
  String get nGoals => L['sheetGoals'];
  String get nPlans => L['sheetPlans'];
  String get nTx => L['sheetTransactions'];
  String get nAbout => L['sheetAbout'];
  String get nInsights => L['sheetInsights'];
  String get nDaily => L['sheetDaily'];
  String get nByCategory => L['sheetByCategory'];
  String get nDayByDay => L['sheetDayByDay'];

  static String q(String sheet) => "'${sheet.replaceAll("'", "''")}'";

  // ---- prepared data ----
  late final Map<int, CategoryInfo> cats = {for (final c in i.categories) c.id: c};
  late final List<_Row> rows = _flatten();
  late final List<_Month> months = _monthSpan();
  late final bool hasTransfers = rows.any((r) => r.tx.type == TxType.transfer);
  late final bool hasFees = rows.any((r) => r.tx.feeMinor > 0);
  late final bool hasDescriptions = rows.any((r) => (r.tx.description ?? '').trim().isNotEmpty);
  late final bool hasTags = rows.any((r) => (i.tagNames[r.tx.id] ?? const []).isNotEmpty);
  late final bool hasStars = rows.any((r) => r.tx.bookmarked);

  // Totals worked out in one pass, in minor units. Formulas in the file must agree with these.
  final Map<String, int> incomeByMonth = {}, spentByMonth = {}, feesByMonth = {};
  final Map<String, Map<String, int>> spentByMonthCat = {}; // month key -> category -> minor
  final Map<String, int> spentByCat = {};
  final Map<int, int> accIncome = {}, accSpent = {}, accIn = {}, accOut = {};
  int totalIncome = 0, totalSpent = 0;

  // Transactions-sheet columns (letters), decided by what the data has.
  final Map<String, int> col = {};

  List<_Row> _flatten() {
    String top(int? id) {
      final c = cats[id];
      if (c == null) return L['uncategorised'];
      final p = c.parentId == null ? null : cats[c.parentId];
      return (p ?? c).name;
    }

    String sub(int? id) {
      final c = cats[id];
      if (c == null || c.parentId == null || cats[c.parentId] == null) return '';
      return c.name;
    }

    return [
      for (final t in i.txs)
        _Row(
          t,
          _monthKey(t.date),
          t.type == TxType.transfer ? '' : top(t.categoryId),
          t.type == TxType.transfer ? '' : sub(t.categoryId),
        ),
    ];
  }

  String _monthKey(DateTime d) {
    final m = monthOf(d, startDay: i.monthStartDay);
    return '${m.year}-${m.month.toString().padLeft(2, '0')}';
  }

  String _monthLabel(int year, int month) => '${i.monthNames[month - 1]} $year';

  /// Every labelled month from the first entry to the last, so charts have no gaps.
  List<_Month> _monthSpan() {
    if (i.txs.isEmpty) return [];
    var first = monthOf(i.txs.first.date, startDay: i.monthStartDay);
    var last = first;
    for (final t in i.txs) {
      final m = monthOf(t.date, startDay: i.monthStartDay);
      if (m.year * 12 + m.month < first.year * 12 + first.month) first = m;
      if (m.year * 12 + m.month > last.year * 12 + last.month) last = m;
    }
    final out = <_Month>[];
    var y = first.year, mo = first.month;
    while ((y < last.year || (y == last.year && mo <= last.month)) && out.length < 1200) {
      out.add(_Month(y, mo, '$y-${mo.toString().padLeft(2, '0')}', _monthLabel(y, mo)));
      mo++;
      if (mo > 12) {
        mo = 1;
        y++;
      }
    }
    return out;
  }

  void _aggregate() {
    for (final r in rows) {
      final t = r.tx;
      final k = r.monthKey;
      switch (t.type) {
        case TxType.income:
          incomeByMonth[k] = (incomeByMonth[k] ?? 0) + t.amount;
          totalIncome += t.amount;
          accIncome[t.accountId] = (accIncome[t.accountId] ?? 0) + t.amount;
        case TxType.expense:
          spentByMonth[k] = (spentByMonth[k] ?? 0) + t.amount;
          final byCat = spentByMonthCat.putIfAbsent(k, () => {});
          byCat[r.category] = (byCat[r.category] ?? 0) + t.amount;
          spentByCat[r.category] = (spentByCat[r.category] ?? 0) + t.amount;
          totalSpent += t.amount;
          accSpent[t.accountId] = (accSpent[t.accountId] ?? 0) + t.amount;
        case TxType.transfer:
          accOut[t.accountId] = (accOut[t.accountId] ?? 0) + t.amount;
          if (t.toAccountId != null) accIn[t.toAccountId!] = (accIn[t.toAccountId!] ?? 0) + t.amount;
          if (t.feeMinor > 0) {
            feesByMonth[k] = (feesByMonth[k] ?? 0) + t.feeMinor;
            totalSpent += t.feeMinor;
            accSpent[t.accountId] = (accSpent[t.accountId] ?? 0) + t.feeMinor;
          }
      }
    }
  }

  double _m(int minor) => minor / 100;
  int _monthSpent(String key) => (spentByMonth[key] ?? 0) + (feesByMonth[key] ?? 0);

  // ---- styles ----
  XStyle _st({
    bool bold = false,
    double size = 10,
    String color = _ink,
    String? fill,
    String? fmt,
    String? h,
    bool wrap = false,
    int indent = 0,
    XEdge? top,
    XEdge? bottom,
    bool italic = false,
    String v = 'center',
  }) =>
      XStyle(bold: bold, italic: italic, size: size, color: color, fill: fill, numFmt: fmt, h: h, wrap: wrap, indent: indent, top: top, bottom: bottom, v: v);

  late final XStyle bandTitle = _st(bold: true, size: 20, color: _white, fill: _navy, indent: 1);
  late final XStyle bandSub = _st(size: 11, color: _teal, fill: _navy, indent: 1);
  late final XStyle bandFill = _st(fill: _navy);
  late final XStyle sectionHead = _st(bold: true, size: 13, bottom: const XEdge('medium', _teal));
  late final XStyle sectionFill = _st(bottom: const XEdge('medium', _teal));
  late final XStyle thHead = _st(bold: true, size: 10, color: _white, fill: _navy, h: 'left', indent: 1);
  late final XStyle thHeadRight = _st(bold: true, size: 10, color: _white, fill: _navy, h: 'right', indent: 1);
  late final XStyle thHeadCenter = _st(bold: true, size: 10, color: _white, fill: _navy, h: 'center');
  late final XStyle hint = _st(size: 9, color: _muted, italic: true);
  late final XStyle keyStyle = _st(size: 8, color: _faint, h: 'center');

  XStyle body({String? fmt, bool bold = false, bool zebra = false, String? h, String color = _ink, int indent = 0, String? fill}) =>
      _st(bold: bold, fmt: fmt, h: h ?? (fmt == null ? 'left' : 'right'), color: color, indent: indent == 0 && fmt == null ? 1 : indent, fill: fill ?? (zebra ? _zebra : null), bottom: _hairLine);

  XStyle totalStyle({String? fmt, String? h}) =>
      _st(bold: true, fmt: fmt, h: h ?? (fmt == null ? 'left' : 'right'), indent: fmt == null ? 1 : 0, fill: _tealTint, top: const XEdge('thin', _teal), bottom: const XEdge('thin', _teal));

  XStyle input(String fmt) => _st(bold: true, color: _amberInk, fill: _amberTint, fmt: fmt, h: 'right', top: const XEdge('thin', _amberLine), bottom: const XEdge('thin', _amberLine));

  /// A banner over the top of a sheet: title and a line under it.
  void _band(XSheet s, String title, String sub, int lastCol) {
    s.rowHeights[0] = 36;
    s.rowHeights[1] = 22;
    s.rowHeights[2] = 8;
    s.fill(0, 0, lastCol, bandFill);
    s.fill(1, 0, lastCol, bandFill);
    s.set(0, 1, XText(title, bandTitle));
    s.set(1, 1, XText(sub, bandSub));
    // Merged across the band, so a long title is never cut off by the cell next to it.
    if (lastCol > 1) {
      s.merge(0, 1, 0, lastCol);
      s.merge(1, 1, 1, lastCol);
    }
  }

  String get _subtitle => '${i.scopeLabel}  ·  ${i.currencyCode}';

  // ---- formulas over the Transactions sheet ----
  String tcol(String name) {
    final c = xlsxColumn(col[name]!);
    return "${q(nTx)}!\$$c:\$$c";
  }

  String esc(String s) => s.replaceAll('"', '""');
  String get typeIncome => esc(L['income']);
  String get typeExpense => esc(L['expense']);

  /// SUMIFS over amounts, with extra "range, criteria" pairs.
  String sumAmount(List<String> pairs) => 'SUMIFS(${tcol('amount')},${pairs.join(',')})';

  String spentFormula(String monthKeyRef) =>
      '${sumAmount(['${tcol('month')},$monthKeyRef', '${tcol('type')},"$typeExpense"'])}${hasFees ? '+SUMIFS(${tcol('fee')},${tcol('month')},$monthKeyRef)' : ''}';

  List<int> build() {
    _aggregate();
    if (i.monthly) return _buildMonthly();
    // Sheets are added in the order they appear, but filled in the order their layouts depend on each other.
    final overview = wb.addSheet(nOverview, tabColor: _teal, showGridLines: false);
    final insights = wb.addSheet(nInsights, tabColor: _teal, showGridLines: false);
    final budget = wb.addSheet(nBudget, tabColor: _teal, showGridLines: false);
    final byMonth = wb.addSheet(nByMonth, tabColor: _teal, showGridLines: false);
    final daily = wb.addSheet(nDaily, tabColor: _teal, showGridLines: false);
    final cash = wb.addSheet(nCash, tabColor: _navy, showGridLines: false);
    final accounts = wb.addSheet(nAccounts, tabColor: _navy, showGridLines: false);
    final hasEvents = i.events.isNotEmpty;
    final hasGoals = i.goals.isNotEmpty;
    final hasPlans = i.plans.isNotEmpty;
    final events = hasEvents ? wb.addSheet(nEvents, tabColor: _navy, showGridLines: false) : null;
    final goals = hasGoals ? wb.addSheet(nGoals, tabColor: _navy, showGridLines: false) : null;
    final plans = hasPlans ? wb.addSheet(nPlans, tabColor: _navy, showGridLines: false) : null;
    final tx = wb.addSheet(nTx, tabColor: _faint);
    final about = wb.addSheet(nAbout, tabColor: _faint, showGridLines: false);

    _transactionsSheet(tx);
    final cashInfo = _cashFlowSheet(cash);
    _budgetSheet(budget, cashInfo);
    _byMonthSheet(byMonth, cashInfo);
    _dailySheet(daily, cashInfo);
    _insightsSheet(insights, cashInfo);
    _accountsSheet(accounts);
    if (events != null) _eventsSheet(events);
    if (goals != null) _goalsSheet(goals);
    if (plans != null) _plansSheet(plans);
    _overviewSheet(overview, cashInfo, hasEvents: hasEvents, hasGoals: hasGoals, hasPlans: hasPlans);
    _aboutSheet(about, hasEvents: hasEvents, hasGoals: hasGoals, hasPlans: hasPlans);
    return wb.build();
  }

  // =============================================================================================
  // Transactions
  // =============================================================================================
  void _transactionsSheet(XSheet s) {
    final cols = <String>[
      'date', 'day', 'month', 'type', 'category', 'subcategory', 'account',
      if (hasTransfers) 'toAccount',
      'amount',
      if (hasFees) 'fee',
      'note',
      if (hasDescriptions) 'description',
      if (hasTags) 'tags',
      if (hasStars) 'starred',
    ];
    for (var k = 0; k < cols.length; k++) {
      col[cols[k]] = k;
    }
    // Two helper columns, hidden: what each row adds to income and to spending. The line above the
    // table adds up only the rows a filter leaves showing, using them.
    col['inc'] = cols.length;
    col['out'] = cols.length + 1;
    final widths = {
      'date': 12.0, 'day': 7.0, 'month': 10.0, 'type': 11.0, 'category': 18.0, 'subcategory': 18.0, 'account': 18.0, 'toAccount': 18.0,
      'amount': 14.0, 'fee': 10.0, 'note': 30.0, 'description': 30.0, 'tags': 20.0, 'starred': 9.0, 'inc': 10.0, 'out': 10.0,
    };
    final headerStyle = _st(bold: true, color: _white, fill: _navy, h: 'left', indent: 1);
    final headerRight = _st(bold: true, color: _white, fill: _navy, h: 'right', indent: 1);
    const headRow = 1, firstRow = 2;
    s.rowHeights[0] = 26;
    s.rowHeights[headRow] = 26;
    for (final name in cols) {
      final c = col[name]!;
      s.columnWidths[c] = widths[name]!;
      final right = name == 'amount' || name == 'fee';
      final label = switch (name) {
        'amount' => '${L['amount']} (${i.currencyCode})',
        'fee' => '${L['fee']} (${i.currencyCode})',
        _ => L[name],
      };
      s.set(headRow, c, XText(label, right ? headerRight : headerStyle));
    }
    for (final name in ['inc', 'out']) {
      s.columnWidths[col[name]!] = widths[name]!;
      s.hiddenColumns.add(col[name]!);
      s.set(headRow, col[name]!, XText(name, keyStyle));
    }
    // Two shades of row, and a colour for each kind of amount.
    XStyle cell(bool z, {String? fmt, String color = _ink, bool bold = false, String? h}) =>
        _st(fmt: fmt, color: color, bold: bold, h: h ?? (fmt == null ? 'left' : 'right'), indent: fmt == null ? 1 : 0, fill: z ? _zebra : null);
    final plainRow = [cell(false), cell(true)];
    final dateRow = [cell(false, fmt: 'yyyy-mm-dd', h: 'left'), cell(true, fmt: 'yyyy-mm-dd', h: 'left')];
    final keyRow = [cell(false, color: _muted), cell(true, color: _muted)];
    final amountIn = [cell(false, fmt: plain2, color: _green, bold: true), cell(true, fmt: plain2, color: _green, bold: true)];
    final amountOut = [cell(false, fmt: plain2, color: _rose, bold: true), cell(true, fmt: plain2, color: _rose, bold: true)];
    final amountMove = [cell(false, fmt: plain2, color: _muted, bold: true), cell(true, fmt: plain2, color: _muted, bold: true)];
    final feeRow = [cell(false, fmt: plain2, color: _muted), cell(true, fmt: plain2, color: _muted)];
    final starRow = [cell(false, h: 'center'), cell(true, h: 'center')];
    final nameOf = {for (final a in i.accounts) a.id: a.name};
    String acc(int? id) => id == null ? '' : (nameOf[id] ?? '');

    for (var n = 0; n < rows.length; n++) {
      final r = rows[n], t = r.tx;
      final row = n + firstRow, z = n.isOdd ? 1 : 0;
      final typeLabel = switch (t.type) {
        TxType.income => L['income'],
        TxType.expense => L['expense'],
        TxType.transfer => L['transfer'],
      };
      s.set(row, col['date']!, XDate(t.date, dateRow[z]));
      s.set(row, col['day']!, XText(i.weekdayNames[t.date.weekday - 1], keyRow[z]));
      s.set(row, col['month']!, XText(r.monthKey, keyRow[z]));
      s.set(row, col['type']!, XText(typeLabel, plainRow[z]));
      s.set(row, col['category']!, XText(r.category, plainRow[z]));
      s.set(row, col['subcategory']!, XText(r.subcategory, plainRow[z]));
      s.set(row, col['account']!, XText(acc(t.accountId), plainRow[z]));
      if (hasTransfers) s.set(row, col['toAccount']!, XText(t.type == TxType.transfer ? acc(t.toAccountId) : '', plainRow[z]));
      s.set(row, col['amount']!, XNum(_m(t.amount), switch (t.type) { TxType.income => amountIn[z], TxType.expense => amountOut[z], TxType.transfer => amountMove[z] }));
      if (hasFees) {
        if (t.type == TxType.transfer && t.feeMinor > 0) {
          s.set(row, col['fee']!, XNum(_m(t.feeMinor), feeRow[z]));
        } else {
          s.set(row, col['fee']!, XBlank(plainRow[z]));
        }
      }
      s.set(row, col['note']!, XText(_clip(t.note ?? ''), plainRow[z]));
      if (hasDescriptions) s.set(row, col['description']!, XText(_clip(t.description ?? ''), plainRow[z]));
      if (hasTags) s.set(row, col['tags']!, XText((i.tagNames[t.id] ?? const []).join(', '), plainRow[z]));
      if (hasStars) s.set(row, col['starred']!, XText(t.bookmarked ? '★' : '', starRow[z]));
      if (t.type == TxType.income) s.set(row, col['inc']!, XNum(_m(t.amount), keyRow[z]));
      final out = switch (t.type) { TxType.expense => t.amount, TxType.transfer => t.feeMinor, TxType.income => 0 };
      if (out > 0) s.set(row, col['out']!, XNum(_m(out), keyRow[z]));
    }

    // The line above the table: how many entries are showing, and what they add up to. It follows the filter.
    final last = rows.length + firstRow - 1;
    String rangeOf(String name) => '${xlsxRef(firstRow, col[name]!, absolute: true)}:${xlsxRef(last, col[name]!, absolute: true)}';
    String money(String expr) => 'TEXT($expr,"#,##0.00")';
    final inc = 'SUBTOTAL(109,${rangeOf('inc')})', out = 'SUBTOTAL(109,${rangeOf('out')})';
    final summary = '"${esc(L['showing'])} "&SUBTOTAL(103,${rangeOf('date')})&" ${esc(L['entriesWord'])}   ·   ${esc(L['income'])} "&${money(inc)}&"   ·   ${esc(L['spent'])} "&${money(out)}&"   ·   ${esc(L['net'])} "&${money('$inc-$out')}';
    final summaryText = '${L['showing']} ${rows.length} ${L['entriesWord']}   ·   ${L['income']} ${_grouped2(totalIncome)}   ·   ${L['spent']} ${_grouped2(totalSpent)}   ·   ${L['net']} ${_grouped2(totalIncome - totalSpent)}';
    final lineStyle = _st(bold: true, size: 11, fill: _tealTint, h: 'left', indent: 1, top: const XEdge('thin', _teal), bottom: const XEdge('thin', _teal));
    s.set(0, 0, XFormula(summary, summaryText, lineStyle));
    s.fill(0, 1, col['amount']!, lineStyle);
    s.merge(0, 0, 0, col['amount']!);
    s.freezeRows = 2;
    s.autoFilter = '${xlsxRef(headRow, 0)}:${xlsxRef(last, cols.length - 1)}';
  }

  /// 1,234.50 from 123450, for sentences (the cells themselves hold numbers).
  String _grouped2(int minor) {
    final abs = minor.abs();
    final whole = (abs ~/ 100).toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
    return '${minor < 0 ? '-' : ''}$whole.${(abs % 100).toString().padLeft(2, '0')}';
  }

  /// ₱1,235 from 123450 (whole units, with the currency sign), for sentences.
  String _money0(int minor) {
    final units = (minor.abs() / 100).round();
    final whole = units.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
    return '${minor < 0 && units > 0 ? '-' : ''}${i.currencySymbol}$whole';
  }

  String _clip(String v) => v.length > 2000 ? v.substring(0, 2000) : v;

  // =============================================================================================
  // Cash flow (also feeds the pickers and charts)
  // =============================================================================================
  _Cash _cashFlowSheet(XSheet s) {
    const labelCol = 1, incomeCol = 2, spentCol = 3, netCol = 4, rateCol = 5, runCol = 6, avgCol = 7, changeCol = 8, keyCol = 20, yearCol = 22;
    s.columnWidths.addAll({0: 2.5, 1: 14, 2: 16, 3: 16, 4: 16, 5: 13, 6: 16, 7: 16, 8: 13, 9: 3});
    for (var c = 10; c <= 19; c++) {
      s.columnWidths[c] = 9;
    }
    s.columnWidths.addAll({keyCol: 10, yearCol: 8});
    _band(s, L['cfTitle'], _subtitle, 8);
    s.set(3, 1, XText(L['cfHelp'], hint));
    const headRow = 4;
    s.rowHeights[headRow] = 24;
    for (final (c, key) in [(labelCol, 'month'), (incomeCol, 'income'), (spentCol, 'spent'), (netCol, 'net'), (rateCol, 'savingsRate'), (runCol, 'runningNet'), (avgCol, 'avg3'), (changeCol, 'change')]) {
      s.set(headRow, c, XText(L[key], c == labelCol ? thHead : thHeadRight));
    }
    s.set(headRow, keyCol, XText('key', keyStyle));
    s.set(headRow, yearCol, XText(L['year'], keyStyle));

    final first = headRow + 1;
    var run = 0;
    final runValues = <num>[];
    for (var n = 0; n < months.length; n++) {
      final m = months[n];
      final r = first + n, z = n.isOdd;
      final inc = incomeByMonth[m.key] ?? 0, sp = _monthSpent(m.key);
      run += inc - sp;
      runValues.add(_m(run));
      final key = xlsxRef(r, keyCol);
      s.set(r, labelCol, XText(m.label, body(zebra: z)));
      s.set(r, incomeCol, XFormula(sumAmount(['${tcol('month')},$key', '${tcol('type')},"$typeIncome"']), _m(inc), body(fmt: plain2, zebra: z, color: _green)));
      s.set(r, spentCol, XFormula(spentFormula(key), _m(sp), body(fmt: plain2, zebra: z, color: _rose)));
      s.set(r, netCol, XFormula('${xlsxRef(r, incomeCol)}-${xlsxRef(r, spentCol)}', _m(inc - sp), body(fmt: plain2, zebra: z, bold: true)));
      s.set(r, rateCol, XFormula('IF(${xlsxRef(r, incomeCol)}=0,0,${xlsxRef(r, netCol)}/${xlsxRef(r, incomeCol)})', inc == 0 ? 0 : (inc - sp) / inc, body(fmt: '0.0%', zebra: z)));
      s.set(r, runCol, XFormula(n == 0 ? xlsxRef(r, netCol) : '${xlsxRef(r - 1, runCol)}+${xlsxRef(r, netCol)}', _m(run), body(fmt: plain2, zebra: z, color: _muted)));
      // Spending against the last three months (this one included), and against the month before.
      final from = n < 2 ? 0 : n - 2;
      final window = [for (var k = from; k <= n; k++) _monthSpent(months[k].key)];
      final avg = window.fold<int>(0, (t, v) => t + v) / window.length;
      s.set(r, avgCol, XFormula('AVERAGE(${xlsxRef(first + from, spentCol)}:${xlsxRef(r, spentCol)})', _m(avg.round()), body(fmt: plain2, zebra: z, color: _muted)));
      if (n == 0) {
        s.set(r, changeCol, XBlank(body(fmt: '0%', zebra: z)));
      } else {
        final prev = _monthSpent(months[n - 1].key);
        s.set(r, changeCol, XFormula('IF(${xlsxRef(r - 1, spentCol)}=0,"",${xlsxRef(r, spentCol)}/${xlsxRef(r - 1, spentCol)}-1)', prev == 0 ? '' : sp / prev - 1, body(fmt: '0%', zebra: z)));
      }
      s.set(r, keyCol, XText(m.key, keyStyle));
    }
    final last = first + months.length - 1;
    final totalRow = last + 1;
    s.set(totalRow, labelCol, XText(L['total'], totalStyle()));
    String sum(int c) => 'SUM(${xlsxRef(first, c)}:${xlsxRef(last, c)})';
    s.set(totalRow, incomeCol, XFormula(sum(incomeCol), _m(totalIncome), totalStyle(fmt: plain2)));
    s.set(totalRow, spentCol, XFormula(sum(spentCol), _m(totalSpent), totalStyle(fmt: plain2)));
    s.set(totalRow, netCol, XFormula(sum(netCol), _m(totalIncome - totalSpent), totalStyle(fmt: plain2)));
    s.set(totalRow, rateCol, XFormula('IF(${xlsxRef(totalRow, incomeCol)}=0,0,${xlsxRef(totalRow, netCol)}/${xlsxRef(totalRow, incomeCol)})', totalIncome == 0 ? 0 : (totalIncome - totalSpent) / totalIncome, totalStyle(fmt: '0.0%')));
    for (final c in [runCol, avgCol, changeCol]) {
      s.set(totalRow, c, XBlank(totalStyle()));
    }

    // Years that appear, for the year picker.
    final years = <int>{for (final m in months) m.year}.toList()..sort();
    for (var n = 0; n < years.length; n++) {
      s.set(first + n, yearCol, XNum(years[n], keyStyle));
    }
    s.conditionals
      ..add(XConditional('${xlsxRef(first, netCol)}:${xlsxRef(last + 1, netCol)}', const [XWhenNegative(fontColor: _rose)]))
      ..add(XConditional('${xlsxRef(first, runCol)}:${xlsxRef(last, runCol)}', const [XWhenNegative(fontColor: _rose)]))
      // Spending that jumped by a quarter or more is red; spending that fell is green.
      ..add(XConditional('${xlsxRef(first, changeCol)}:${xlsxRef(last, changeCol)}', const [XWhenGreater(0.25, fontColor: _rose), XWhenNegative(fontColor: _green)]));
    s.hiddenColumns.addAll({keyCol, yearCol});

    // The running total as a line, to the right of the table: is the money growing?
    final shown = months.length > 60 ? months.sublist(months.length - 60) : months;
    final fr = first + months.length - shown.length;
    s.charts.add(XChart(
      kind: XChartKind.line,
      title: L['runningNet'],
      categoriesRef: xlsxRange(nCash, fr, labelCol, last, labelCol),
      categories: [for (final m in shown) m.label],
      series: [
        XSeries(
          name: L['runningNet'],
          nameRef: xlsxRange(nCash, headRow, runCol, headRow, runCol),
          valuesRef: xlsxRange(nCash, fr, runCol, last, runCol),
          values: runValues.sublist(runValues.length - shown.length),
          color: '2EC4B6',
        ),
      ],
      legend: false,
      fromRow: 4, fromCol: 10, toRow: 22, toCol: 19,
    ));
    s.freezeRows = headRow + 1;
    s.landscape = true;
    return (firstRow: first, lastRow: last, labelCol: labelCol, incomeCol: incomeCol, spentCol: spentCol, netCol: netCol, keyCol: keyCol, yearCol: yearCol, years: years);
  }

  // =============================================================================================
  // Budget vs actual
  // =============================================================================================
  void _budgetSheet(XSheet s, _Cash? c) {
    s.columnWidths.addAll({0: 2.5, 1: 28, 2: 16, 3: 16, 4: 16, 5: 22, 6: 14, 7: 3, 8: 12});
    _band(s, L['bvaTitle'], _subtitle, 6);

    // Month picker and overall budget. A one-month workbook has nothing to pick: the month is fixed.
    final latest = months.last;
    s.rowHeights[3] = 24;
    s.rowHeights[4] = 24;
    final String keyRef;
    if (c == null) {
      keyRef = '"${latest.key}"';
      s.set(3, 1, XText(L['month'], _st(bold: true)));
      s.set(3, 2, XText(latest.label, _st(bold: true, color: _tealDark, h: 'left')));
    } else {
      s.set(3, 1, XText(L['bvaPick'], _st(bold: true)));
      s.set(3, 2, XText(latest.label, input('General').copyWith(h: 'center')));
      s.merge(3, 2, 3, 3);
      s.set(3, 3, XBlank(input('General')));
      const pickerRef = '\$C\$4';
      keyRef = '\$I\$4';
      s.hiddenColumns.add(8);
      s.set(3, 8, XFormula(
        'INDEX(${xlsxRange(nCash, c.firstRow, c.keyCol, c.lastRow, c.keyCol)},MATCH($pickerRef,${xlsxRange(nCash, c.firstRow, c.labelCol, c.lastRow, c.labelCol)},0))',
        latest.key,
        keyStyle,
      ));
      s.validations.add(XListValidation('C4', xlsxRange(nCash, c.firstRow, c.labelCol, c.lastRow, c.labelCol), prompt: L['bvaPick']));
    }
    s.set(4, 1, XText(L['overallBudget'], _st(bold: true)));
    final overall = i.budgets.where((b) => b.categoryId == null).firstOrNull?.amount ?? 0;
    s.set(4, 2, overall > 0 ? XNum(_m(overall), input(sym0)) : XBlank(input(sym0)));
    s.set(4, 3, XText(L['overallHint'], hint));

    // The categories shown: those with a budget or with spending in the exported period.
    final budgetOf = <String, int>{};
    for (final b in i.budgets) {
      if (b.categoryId == null) continue;
      final cat = cats[b.categoryId];
      if (cat == null) continue;
      final name = (cat.parentId != null ? cats[cat.parentId] : null)?.name ?? cat.name;
      budgetOf[name] = (budgetOf[name] ?? 0) + b.amount;
    }
    final names = {...budgetOf.keys, ...spentByCat.keys}.toList()
      ..sort((a, b) {
        final ba = budgetOf[a] ?? 0, bb = budgetOf[b] ?? 0;
        if ((ba > 0) != (bb > 0)) return ba > 0 ? -1 : 1;
        final byBudget = bb.compareTo(ba);
        if (byBudget != 0) return byBudget;
        return (spentByCat[b] ?? 0).compareTo(spentByCat[a] ?? 0);
      });

    // Table.
    const headRow = 9;
    s.rowHeights[headRow] = 24;
    for (final (col_, key) in [(1, 'category'), (2, 'budgeted'), (3, 'spent'), (4, 'left'), (5, 'used'), (6, 'status')]) {
      s.set(headRow, col_, XText(L[key], col_ == 1 ? thHead : (col_ == 5 || col_ == 6 ? thHeadCenter : thHeadRight)));
    }
    final selectedKey = latest.key;
    final selSpent = spentByMonthCat[selectedKey] ?? const <String, int>{};
    String status(int budgetMinor, int spentMinor) {
      if (budgetMinor <= 0) return spentMinor > 0 ? L['noBudget'] : '—';
      if (spentMinor > budgetMinor) return L['overBudget'];
      if (spentMinor * 10 >= budgetMinor * 8) return L['nearLimit'];
      return L['onTrack'];
    }

    String statusFormula(String b, String sp) =>
        'IF($b=0,IF($sp>0,"${esc(L['noBudget'])}","—"),IF($sp>$b,"${esc(L['overBudget'])}",IF($sp>=0.8*$b,"${esc(L['nearLimit'])}","${esc(L['onTrack'])}")))';

    var r = headRow + 1;
    final firstBody = r;
    var sumBudget = 0, sumSpent = 0;
    for (final name in names) {
      final z = (r - firstBody).isOdd;
      final b = budgetOf[name] ?? 0, sp = selSpent[name] ?? 0;
      sumBudget += b;
      sumSpent += sp;
      budgetRowOf[name] = r;
      final bRef = xlsxRef(r, 2), sRef = xlsxRef(r, 3);
      s.set(r, 1, XText(name, body(zebra: z)));
      s.set(r, 2, b > 0 ? XNum(_m(b), input(plain2)) : XBlank(input(plain2)));
      s.set(r, 3, XFormula(sumAmount(['${tcol('month')},$keyRef', '${tcol('type')},"$typeExpense"', '${tcol('category')},${xlsxRef(r, 1, absolute: true)}']), _m(sp), body(fmt: plain2, zebra: z)));
      s.set(r, 4, XFormula('$bRef-$sRef', _m(b - sp), body(fmt: plain2, zebra: z)));
      s.set(r, 5, XFormula('IF($bRef=0,0,$sRef/$bRef)', b == 0 ? 0 : sp / b, body(fmt: '0%', zebra: z, h: 'center')));
      s.set(r, 6, XFormula(statusFormula(bRef, sRef), status(b, sp), body(zebra: z, h: 'center', bold: true)));
      r++;
    }
    if (hasFees) {
      final z = (r - firstBody).isOdd;
      final fees = feesByMonth[selectedKey] ?? 0;
      sumSpent += fees;
      s.set(r, 1, XText(L['transferFees'], body(zebra: z)));
      s.set(r, 2, XBlank(body(fmt: plain2, zebra: z)));
      s.set(r, 3, XFormula('SUMIFS(${tcol('fee')},${tcol('month')},$keyRef)', _m(fees), body(fmt: plain2, zebra: z)));
      s.set(r, 4, XBlank(body(fmt: plain2, zebra: z)));
      s.set(r, 5, XBlank(body(zebra: z)));
      s.set(r, 6, XBlank(body(zebra: z)));
      r++;
    }
    final lastBody = r - 1;
    final hasBody = lastBody >= firstBody; // no spending and no budgets at all: nothing to add up
    final totalRow = r;
    final overallRef = '\$C\$5';
    final totalBudget_ = overall > 0 ? overall : sumBudget;
    final tb = xlsxRef(totalRow, 2), ts = xlsxRef(totalRow, 3);
    s.set(totalRow, 1, XText(L['total'], totalStyle()));
    s.set(totalRow, 2, XFormula('IF($overallRef>0,$overallRef,${hasBody ? 'SUM(${xlsxRef(firstBody, 2)}:${xlsxRef(lastBody, 2)})' : '0'})', _m(totalBudget_), totalStyle(fmt: plain2)));
    s.set(totalRow, 3, XFormula(hasBody ? 'SUM(${xlsxRef(firstBody, 3)}:${xlsxRef(lastBody, 3)})' : '0', _m(sumSpent), totalStyle(fmt: plain2)));
    s.set(totalRow, 4, XFormula('$tb-$ts', _m(totalBudget_ - sumSpent), totalStyle(fmt: plain2)));
    s.set(totalRow, 5, XFormula('IF($tb=0,0,$ts/$tb)', totalBudget_ == 0 ? 0 : sumSpent / totalBudget_, totalStyle(fmt: '0%', h: 'center')));
    s.set(totalRow, 6, XFormula(statusFormula(tb, ts), status(totalBudget_, sumSpent), totalStyle(h: 'center')));

    // Tiles under the pickers.
    void tile(int col_, String label, Object formula, Object cached, String fmt) {
      s.set(6, col_, XText(label, _st(size: 9, bold: true, color: _muted, fill: _tealTint, top: const XEdge('thick', _teal), indent: 1)));
      s.set(7, col_, XFormula(formula as String, cached, _st(size: 18, bold: true, fill: _tealTint, fmt: fmt, h: 'left', indent: 1)));
    }

    s.rowHeights[6] = 20;
    s.rowHeights[7] = 32;
    tile(1, L['budgeted'], tb, _m(totalBudget_), sym0);
    tile(2, L['spent'], ts, _m(sumSpent), sym0);
    tile(3, L['left'], xlsxRef(totalRow, 4), _m(totalBudget_ - sumSpent), sym0);
    tile(4, L['used'], xlsxRef(totalRow, 5), totalBudget_ == 0 ? 0 : sumSpent / totalBudget_, '0%');
    s.set(6, 5, XText(L['status'], _st(size: 9, bold: true, color: _muted, fill: _tealTint, top: const XEdge('thick', _teal), indent: 1)));
    s.set(7, 5, XFormula(xlsxRef(totalRow, 6), status(totalBudget_, sumSpent), _st(size: 18, bold: true, fill: _tealTint, h: 'left', indent: 1)));
    s.set(6, 6, XBlank(_st(fill: _tealTint, top: const XEdge('thick', _teal))));
    s.set(7, 6, XBlank(_st(fill: _tealTint)));
    s.rowHeights[8] = 14;

    final statusRange = '${xlsxRef(firstBody, 6)}:${xlsxRef(totalRow, 6)}';
    s.conditionals
      ..add(XConditional('${xlsxRef(firstBody, 5)}:${xlsxRef(hasBody ? lastBody : firstBody, 5)}', const [XDataBar(_teal)]))
      ..add(XConditional(statusRange, [
        XWhenText(L['overBudget'], fontColor: _rose, fillColor: _roseTint),
        XWhenText(L['nearLimit'], fontColor: _amberInk, fillColor: _amberTint),
        XWhenText(L['onTrack'], fontColor: _green, fillColor: _greenTint),
      ]))
      ..add(XConditional('${xlsxRef(firstBody, 4)}:${xlsxRef(totalRow, 4)}', const [XWhenNegative(fontColor: _rose)]))
      ..add(XConditional('F8', [
        XWhenText(L['overBudget'], fontColor: _rose),
        XWhenText(L['nearLimit'], fontColor: _amberInk),
        XWhenText(L['onTrack'], fontColor: _green),
      ]));
    s.set(totalRow + 2, 1, XText(L['bvaHelp'], hint));
    s.landscape = true;
  }

  // =============================================================================================
  // Spending by month (a year grid)
  // =============================================================================================
  void _byMonthSheet(XSheet s, _Cash c) {
    s.columnWidths.addAll({0: 2.5, 1: 24, 14: 14, 15: 25});
    for (var k = 2; k <= 13; k++) {
      s.columnWidths[k] = 10.5;
    }
    _band(s, L['bmTitle'], _subtitle, 15);
    final year = c.years.last;
    s.rowHeights[3] = 24;
    s.set(3, 1, XText(L['bmPick'], _st(bold: true)));
    s.set(3, 2, XNum(year, input('0').copyWith(h: 'center')));
    s.validations.add(XListValidation('C4', xlsxRange(nCash, c.firstRow, c.yearCol, c.firstRow + c.years.length - 1, c.yearCol), prompt: L['bmPick']));
    s.set(3, 4, XText(L['bmHelp'], hint));

    // Helper row with the month keys (2026-01 ...), built from the chosen year.
    const keyRow = 5, headRow = 6;
    s.hiddenRows.add(keyRow);
    for (var m = 1; m <= 12; m++) {
      s.set(keyRow, 1 + m, XFormula('\$C\$4&"-${m.toString().padLeft(2, '0')}"', '$year-${m.toString().padLeft(2, '0')}', keyStyle));
    }
    s.set(keyRow, 1, XText('key', keyStyle));
    s.rowHeights[headRow] = 24;
    s.set(headRow, 1, XText(L['category'], thHead));
    for (var m = 1; m <= 12; m++) {
      s.set(headRow, 1 + m, XText(i.monthNames[m - 1], thHeadRight));
    }
    s.set(headRow, 14, XText(L['total'], thHeadRight));
    s.set(headRow, 15, XText(L['avgActive'], thHeadRight));

    final yearKeys = [for (var m = 1; m <= 12; m++) '$year-${m.toString().padLeft(2, '0')}'];
    int catIn(String cat, String key) => spentByMonthCat[key]?[cat] ?? 0;
    final names = {...spentByCat.keys, ...budgetRowOf.keys}.toList()
      ..sort((a, b) {
        final byTotal = (spentByCat[b] ?? 0).compareTo(spentByCat[a] ?? 0);
        return byTotal != 0 ? byTotal : a.compareTo(b);
      });

    var r = headRow + 1;
    final firstBody = r;
    final monthTotals = List<int>.filled(12, 0);
    void rowOf(String label, int Function(String key) valueOf, String Function(int r, String keyRef) formula, bool z) {
      s.set(r, 1, XText(label, body(zebra: z)));
      var total = 0, active = 0;
      for (var m = 1; m <= 12; m++) {
        final v = valueOf(yearKeys[m - 1]);
        monthTotals[m - 1] += v;
        total += v;
        if (v > 0) active++;
        s.set(r, 1 + m, XFormula(formula(r, '${xlsxColumn(1 + m)}\$6'), _m(v), body(fmt: '#,##0;-#,##0;"·"', zebra: false)));
      }
      final range = '${xlsxRef(r, 2)}:${xlsxRef(r, 13)}';
      s.set(r, 14, XFormula('SUM($range)', _m(total), body(fmt: plain2, bold: true, zebra: z)));
      s.set(r, 15, XFormula('IFERROR(AVERAGEIF($range,">0"),0)', active == 0 ? 0 : _m(total) / active, body(fmt: plain2, zebra: z, color: _muted)));
      r++;
    }

    for (final name in names) {
      gridRowOf[name] = r;
      rowOf(
        name,
        (key) => catIn(name, key),
        (row, keyRef) => sumAmount(['${tcol('month')},$keyRef', '${tcol('type')},"$typeExpense"', '${tcol('category')},${xlsxRef(row, 1, absolute: true)}']),
        (r - firstBody).isOdd,
      );
    }
    if (hasFees) {
      rowOf(L['transferFees'], (key) => feesByMonth[key] ?? 0, (row, keyRef) => 'SUMIFS(${tcol('fee')},${tcol('month')},$keyRef)', (r - firstBody).isOdd);
    }
    final lastBody = r - 1;

    // Heat map over the body.
    if (lastBody >= firstBody) {
      s.conditionals.add(XConditional('${xlsxRef(firstBody, 2)}:${xlsxRef(lastBody, 13)}', const [XColorScale('FFFFFFFF', 'FF7FD8CF')]));
    }

    // Summary rows.
    r++;
    void summary(String label, int Function(String) valueOf, String Function(String keyRef) formula, {String monthFmt = '#,##0;-#,##0;"·"'}) {
      s.set(r, 1, XText(label, totalStyle()));
      var total = 0;
      for (var m = 1; m <= 12; m++) {
        final v = valueOf(yearKeys[m - 1]);
        total += v;
        s.set(r, 1 + m, XFormula(formula('${xlsxColumn(1 + m)}\$6'), _m(v), totalStyle(fmt: monthFmt)));
      }
      s.set(r, 14, XFormula('SUM(${xlsxRef(r, 2)}:${xlsxRef(r, 13)})', _m(total), totalStyle(fmt: plain2)));
      s.set(r, 15, XBlank(totalStyle()));
      r++;
    }

    final incomeRow = r;
    summary(L['income'], (k) => incomeByMonth[k] ?? 0, (kr) => sumAmount(['${tcol('month')},$kr', '${tcol('type')},"$typeIncome"']));
    final spentRow = r;
    summary(L['spent'], _monthSpent, (kr) => spentFormula(kr));
    summary(
      L['net'],
      (k) => (incomeByMonth[k] ?? 0) - _monthSpent(k),
      (kr) => '${xlsxColumn(_colOfKeyRef(kr))}${incomeRow + 1}-${xlsxColumn(_colOfKeyRef(kr))}${spentRow + 1}',
      monthFmt: '#,##0', // can be negative: the plain format puts one minus sign in front
    );
    s.conditionals.add(XConditional('${xlsxRef(r - 1, 2)}:${xlsxRef(r - 1, 14)}', const [XWhenNegative(fontColor: _rose)]));

    // How much of each category's monthly budget every month used: where the budget keeps being broken.
    final budgetOfName = <String, int>{};
    for (final b in i.budgets) {
      final cat = cats[b.categoryId];
      if (cat == null) continue;
      final name = (cat.parentId != null ? cats[cat.parentId] : null)?.name ?? cat.name;
      budgetOfName[name] = (budgetOfName[name] ?? 0) + b.amount;
    }
    final budgeted = [for (final n in names) if (budgetRowOf.containsKey(n) && (budgetOfName[n] ?? 0) > 0) n];
    if (budgeted.isNotEmpty) {
      r += 2;
      s.set(r, 1, XText(L['bmAgainst'], sectionHead));
      s.fill(r, 1, 15, sectionFill);
      s.rowHeights[r] = 26;
      r++;
      s.set(r, 1, XText(L['bmAgainstHelp'], hint));
      r++;
      s.rowHeights[r] = 24;
      s.set(r, 1, XText(L['category'], thHead));
      for (var m = 1; m <= 12; m++) {
        s.set(r, 1 + m, XText(i.monthNames[m - 1], thHeadRight));
      }
      s.set(r, 14, XText(L['overBudget'], thHeadRight));
      s.set(r, 15, XBlank(thHeadRight));
      r++;
      final firstPct = r;
      for (final name in budgeted) {
        final z = (r - firstPct).isOdd;
        final budgetCell = "${q(nBudget)}!${xlsxRef(budgetRowOf[name]!, 2, absolute: true)}";
        final gridRow = gridRowOf[name]!;
        final bud = budgetOfName[name] ?? 0;
        s.set(r, 1, XText(name, body(zebra: z)));
        var over = 0;
        for (var m = 1; m <= 12; m++) {
          final sp = catIn(name, yearKeys[m - 1]);
          final used = bud == 0 ? null : sp / bud;
          if (used != null && used > 1) over++;
          s.set(r, 1 + m, XFormula('IF($budgetCell=0,"",${xlsxRef(gridRow, 1 + m)}/$budgetCell)', used ?? '', body(fmt: '0%', zebra: z, h: 'center')));
        }
        s.set(r, 14, XFormula('COUNTIF(${xlsxRef(r, 2)}:${xlsxRef(r, 13)},">1")', over, body(fmt: '0', zebra: z, h: 'center', bold: true)));
        s.set(r, 15, XBlank(body(zebra: z)));
        r++;
      }
      s.conditionals.add(XConditional('${xlsxRef(firstPct, 2)}:${xlsxRef(r - 1, 13)}', const [
        XWhenGreater(1, fontColor: _rose, fillColor: _roseTint),
        XWhenGreater(0.8, fontColor: _amberInk, fillColor: _amberTint),
      ]));
    }
    s.freezeRows = headRow + 1;
    s.freezeCols = 2;
    s.landscape = true;
  }

  /// The column number of a reference like "C$6" (its letters).
  int _colOfKeyRef(String ref) {
    final letters = ref.replaceAll(RegExp(r'[^A-Z]'), '');
    var n = 0;
    for (final ch in letters.codeUnits) {
      n = n * 26 + (ch - 64);
    }
    return n - 1;
  }

  // =============================================================================================
  // Accounts
  // =============================================================================================
  void _accountsSheet(XSheet s) {
    // A plan column appears only when some account is run by a plan or still set up the old way.
    final planOf = planByAccount(i.plans);
    String planStatus(AccountInfo a) => planOf[a.id]?.name ?? (needsPlanSetup(a, i.groups, planOf) ? L['acPlanNeedsSetup'] : '');
    final hasPlanCol = i.accounts.any((a) => planStatus(a).isNotEmpty);
    s.columnWidths.addAll({0: 2.5, 1: 26, 2: 18, 3: 16, 4: 15, 5: 15, 6: 15, 7: 15, 8: 17, if (hasPlanCol) 9: 24});
    _band(s, L['acTitle'], _subtitle, hasPlanCol ? 9 : 8);
    s.set(3, 1, XText(L['acHelp'], hint));
    const headRow = 4;
    s.rowHeights[headRow] = 24;
    final heads = ['account', 'group', 'opening', 'income', 'spent', 'transfersIn', 'transfersOut', 'balanceToday'];
    for (var k = 0; k < heads.length; k++) {
      s.set(headRow, 1 + k, XText(L[heads[k]], k < 2 ? thHead : thHeadRight));
    }
    if (hasPlanCol) s.set(headRow, 9, XText(L['acPlanStatus'], thHead));
    final groupOf = {for (final g in i.groups) g.id: g};
    final sorted = [...i.accounts]
      ..sort((a, b) {
        final ga = groupOf[a.groupId]?.sortOrder ?? 0, gb = groupOf[b.groupId]?.sortOrder ?? 0;
        return ga != gb ? ga.compareTo(gb) : a.name.compareTo(b.name);
      });
    var r = headRow + 1;
    final first = r;
    var totalBalance = 0;
    final acct = tcol('account');
    for (final a in sorted) {
      final z = (r - first).isOdd;
      final nameRef = xlsxRef(r, 1, absolute: true);
      s.set(r, 1, XText(a.hidden ? '${a.name} (${L['hiddenTag']})' : a.name, body(zebra: z)));
      // A hidden account's label carries a "(hidden)" tag, so its lookups use the plain name.
      final crit = a.hidden ? '"${esc(a.name)}"' : nameRef;
      s.set(r, 2, XText(groupOf[a.groupId]?.name ?? '', body(zebra: z, color: _muted)));
      s.set(r, 3, XNum(_m(a.openingBalance), body(fmt: plain2, zebra: z, color: _muted)));
      s.set(r, 4, XFormula(sumAmount(['$acct,$crit', '${tcol('type')},"$typeIncome"']), _m(accIncome[a.id] ?? 0), body(fmt: plain2, zebra: z, color: _green)));
      final feeExtra = hasFees ? '+SUMIFS(${tcol('fee')},$acct,$crit)' : '';
      s.set(r, 5, XFormula('${sumAmount(['$acct,$crit', '${tcol('type')},"$typeExpense"'])}$feeExtra', _m(accSpent[a.id] ?? 0), body(fmt: plain2, zebra: z, color: _rose)));
      s.set(r, 6, hasTransfers
          ? XFormula(sumAmount(['${tcol('toAccount')},$crit', '${tcol('type')},"${esc(L['transfer'])}"']), _m(accIn[a.id] ?? 0), body(fmt: plain2, zebra: z))
          : XNum(0, body(fmt: plain2, zebra: z)));
      s.set(r, 7, XFormula(sumAmount(['$acct,$crit', '${tcol('type')},"${esc(L['transfer'])}"']), _m(accOut[a.id] ?? 0), body(fmt: plain2, zebra: z)));
      s.set(r, 8, XNum(_m(a.balance), body(fmt: plain2, zebra: z, bold: true)));
      if (hasPlanCol) s.set(r, 9, XText(planStatus(a), body(zebra: z, color: _muted)));
      if (a.includeInTotals) totalBalance += a.balance;
      r++;
    }
    final last = r - 1;
    s.set(r, 1, XText(L['acTotal'], totalStyle()));
    s.set(r, 2, XBlank(totalStyle()));
    for (var c = 3; c <= 7; c++) {
      final sumOf = switch (c) {
        3 => sorted.fold<int>(0, (t, a) => t + a.openingBalance),
        4 => sorted.fold<int>(0, (t, a) => t + (accIncome[a.id] ?? 0)),
        5 => sorted.fold<int>(0, (t, a) => t + (accSpent[a.id] ?? 0)),
        6 => sorted.fold<int>(0, (t, a) => t + (accIn[a.id] ?? 0)),
        _ => sorted.fold<int>(0, (t, a) => t + (accOut[a.id] ?? 0)),
      };
      s.set(r, c, XFormula('SUM(${xlsxRef(first, c)}:${xlsxRef(last, c)})', _m(sumOf), totalStyle(fmt: plain2)));
    }
    s.set(r, 8, XNum(_m(totalBalance), totalStyle(fmt: plain2)));
    s.conditionals.add(XConditional('${xlsxRef(first, 8)}:${xlsxRef(r, 8)}', const [XWhenNegative(fontColor: _rose)]));
    s.freezeRows = headRow + 1;
    s.landscape = true;
    _netWorth = totalBalance;
  }

  int _netWorth = 0;

  /// The row each category has on the Budget vs Actual sheet (its budget cell is there).
  final Map<String, int> budgetRowOf = {};
  final Map<String, int> gridRowOf = {};

  // =============================================================================================
  // Events
  // =============================================================================================
  void _eventsSheet(XSheet s) {
    s.columnWidths.addAll({0: 2.5, 1: 28, 2: 22, 3: 15, 4: 15, 5: 15, 6: 22, 7: 14});
    _band(s, L['evTitle'], _subtitle, 7);
    s.set(3, 1, XText(L['evHelp'], hint));
    const headRow = 4;
    s.rowHeights[headRow] = 24;
    final heads = ['eventName', 'dates', 'budgetCol', 'spent', 'left', 'used', 'status'];
    for (var k = 0; k < heads.length; k++) {
      s.set(headRow, 1 + k, XText(L[heads[k]], k < 2 ? thHead : (k >= 5 ? thHeadCenter : thHeadRight)));
    }
    final cats2 = cats;
    final sorted = [...i.events]..sort((a, b) => b.startDate.compareTo(a.startDate));
    String date(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    var r = headRow + 1;
    final first = r;
    for (final e in sorted) {
      final p = computeEventProgress(event: e, items: i.eventItems.where((x) => x.eventId == e.id), allTxs: i.allTxs, categories: cats2);
      final z = (r - first).isOdd;
      final bRef = xlsxRef(r, 3), sRef = xlsxRef(r, 4);
      final st = e.finished ? L['finished'] : (p.budget <= 0 ? (p.spent > 0 ? L['noBudget'] : '—') : (p.spent > p.budget ? L['overBudget'] : (p.spent * 10 >= p.budget * 8 ? L['nearLimit'] : L['onTrack'])));
      s.set(r, 1, XText(e.name, body(zebra: z)));
      s.set(r, 2, XText(e.startDate == e.endDate ? date(e.startDate) : '${date(e.startDate)} → ${date(e.endDate)}', body(zebra: z, color: _muted)));
      s.set(r, 3, XNum(_m(p.budget), body(fmt: plain2, zebra: z)));
      s.set(r, 4, XNum(_m(p.spent), body(fmt: plain2, zebra: z)));
      s.set(r, 5, XFormula('$bRef-$sRef', _m(p.budget - p.spent), body(fmt: plain2, zebra: z)));
      s.set(r, 6, XFormula('IF($bRef=0,0,$sRef/$bRef)', p.budget == 0 ? 0 : p.spent / p.budget, body(fmt: '0%', zebra: z, h: 'center')));
      s.set(r, 7, XText(st, body(zebra: z, h: 'center', bold: true)));
      r++;
    }
    final last = r - 1;
    s.conditionals
      ..add(XConditional('${xlsxRef(first, 6)}:${xlsxRef(last, 6)}', const [XDataBar(_teal)]))
      ..add(XConditional('${xlsxRef(first, 7)}:${xlsxRef(last, 7)}', [
        XWhenText(L['overBudget'], fontColor: _rose, fillColor: _roseTint),
        XWhenText(L['nearLimit'], fontColor: _amberInk, fillColor: _amberTint),
        XWhenText(L['onTrack'], fontColor: _green, fillColor: _greenTint),
        XWhenText(L['finished'], fontColor: _muted),
      ]))
      ..add(XConditional('${xlsxRef(first, 5)}:${xlsxRef(last, 5)}', const [XWhenNegative(fontColor: _rose)]));
    s.freezeRows = headRow + 1;
    s.landscape = true;
  }

  // =============================================================================================
  // Goals
  // =============================================================================================
  void _goalsSheet(XSheet s) {
    s.columnWidths.addAll({0: 2.5, 1: 28, 2: 15, 3: 15, 4: 15, 5: 22, 6: 14, 7: 18});
    _band(s, L['glTitle'], _subtitle, 7);
    const headRow = 3;
    s.rowHeights[headRow] = 24;
    final heads = ['goalName', 'target', 'saved', 'remaining', 'progress', 'targetDate', 'needPerMonth'];
    for (var k = 0; k < heads.length; k++) {
      s.set(headRow, 1 + k, XText(L[heads[k]], k == 0 ? thHead : (k == 4 || k == 5 ? thHeadCenter : thHeadRight)));
    }
    var r = headRow + 1;
    final first = r;
    final today = i.generatedAt;
    for (final g in i.goals) {
      final p = computeGoalProgress(goal: g, contributions: i.contributions, today: today, accounts: i.accounts);
      final z = (r - first).isOdd;
      final tRef = xlsxRef(r, 2), sRef = xlsxRef(r, 3);
      final d = g.targetDate;
      s.set(r, 1, XText(g.name, body(zebra: z)));
      s.set(r, 2, XNum(_m(p.target), body(fmt: plain2, zebra: z)));
      s.set(r, 3, XNum(_m(p.saved), body(fmt: plain2, zebra: z, color: _green)));
      s.set(r, 4, XFormula('MAX($tRef-$sRef,0)', _m(p.remaining), body(fmt: plain2, zebra: z)));
      s.set(r, 5, XFormula('IF($tRef=0,1,MIN($sRef/$tRef,1))', p.fraction, body(fmt: '0%', zebra: z, h: 'center')));
      s.set(r, 6, d == null ? XBlank(body(zebra: z)) : XDate(d, body(fmt: 'yyyy-mm-dd', zebra: z, h: 'center')));
      s.set(r, 7, p.neededPerMonth == null ? XText(p.reached ? L['reached'] : '', body(zebra: z, h: 'right', color: _green, bold: true)) : XNum(_m(p.neededPerMonth!), body(fmt: plain2, zebra: z)));
      r++;
    }
    s.conditionals.add(XConditional('${xlsxRef(first, 5)}:${xlsxRef(r - 1, 5)}', const [XDataBar(_green)]));
    s.freezeRows = headRow + 1;
    s.landscape = true;
  }

  /// What the Plans sheet (and the overview) say about one plan, in minor units.
  ({String type, int amount, int paid, int toPay, PlanEntryInfo? next}) _planFigures(PlanInfo p) {
    final entries = i.planEntries.where((e) => e.planId == p.id).toList()
      ..sort((a, b) {
        final c = a.dueDate.compareTo(b.dueDate);
        return c != 0 ? c : a.seq.compareTo(b.seq);
      });
    int sum(Iterable<PlanEntryInfo> es) => es.fold(0, (t, e) => t + e.amount);
    final bool Function(PlanEntryInfo) isRegular = switch (p.kind) {
      PlanKind.loanBorrowed || PlanKind.loanLent => (e) => e.kind == PlanEntryKind.instalment,
      _ => (e) => e.kind == PlanEntryKind.contribution,
    };
    final next = entries.where((e) => !e.paid && (isRegular(e) || e.kind == PlanEntryKind.payout)).firstOrNull;
    switch (p.kind) {
      case PlanKind.loanBorrowed:
      case PlanKind.loanLent:
        return (
          type: p.kind == PlanKind.loanBorrowed ? L['planTypeBorrowed'] : L['planTypeLent'],
          amount: p.principal,
          // Interest the lender waived (a rebate) was never paid.
          paid: sum(entries.where((e) => e.paid && (e.kind == PlanEntryKind.instalment || e.kind == PlanEntryKind.extra))) - sum(entries.where((e) => e.kind == PlanEntryKind.rebate)),
          toPay: sum(entries.where((e) => !e.paid && e.kind == PlanEntryKind.instalment)),
          next: next,
        );
      case PlanKind.circle:
        return (
          type: L['planTypeCircle'],
          amount: entries.where((e) => e.kind == PlanEntryKind.payout).firstOrNull?.amount ?? 0,
          paid: sum(entries.where((e) => e.paid && e.kind == PlanEntryKind.contribution)),
          toPay: sum(entries.where((e) => !e.paid && e.kind == PlanEntryKind.contribution)),
          next: next,
        );
      case PlanKind.coop:
        return (
          type: L['planTypeCoop'],
          amount: coopBalances(entries).total,
          paid: sum(entries.where((e) => e.paid && (e.kind == PlanEntryKind.contribution || e.kind == PlanEntryKind.deposit))),
          toPay: 0,
          next: next,
        );
    }
  }

  // =============================================================================================
  // Plans
  // =============================================================================================
  void _plansSheet(XSheet s) {
    s.columnWidths.addAll({0: 2.5, 1: 26, 2: 30, 3: 20, 4: 15, 5: 15, 6: 15, 7: 14, 8: 14});
    _band(s, L['plTitle'], _subtitle, 8);
    const headRow = 3;
    s.rowHeights[headRow] = 24;
    final heads = ['planName', 'planType', 'planWith', 'planAmount', 'planPaid', 'planToPay', 'planNextDue', 'planNextAmount'];
    for (var k = 0; k < heads.length; k++) {
      final head = k <= 2 ? thHead : (k == 6 ? thHeadCenter : thHeadRight);
      s.set(headRow, 1 + k, XText(L[heads[k]], head));
    }
    var r = headRow + 1;
    for (final p in i.plans) {
      final z = (r - headRow - 1).isOdd;
      final (:type, :amount, :paid, :toPay, :next) = _planFigures(p);
      s.set(r, 1, XText(p.name, body(zebra: z)));
      s.set(r, 2, XText(type, body(zebra: z)));
      s.set(r, 3, XText(p.counterparty ?? '', body(zebra: z)));
      s.set(r, 4, XNum(_m(amount), body(fmt: plain2, zebra: z)));
      s.set(r, 5, XNum(_m(paid), body(fmt: plain2, zebra: z, color: _green)));
      s.set(r, 6, XNum(_m(toPay), body(fmt: plain2, zebra: z)));
      s.set(r, 7, next == null ? XBlank(body(zebra: z)) : XDate(next.dueDate, body(fmt: 'yyyy-mm-dd', zebra: z, h: 'center')));
      s.set(r, 8, next == null ? XBlank(body(zebra: z)) : XNum(_m(next.amount), body(fmt: plain2, zebra: z)));
      r++;
    }
    s.freezeRows = headRow + 1;
    s.landscape = true;
  }

  // =============================================================================================
  // Plans on the overview (shared by the all-time/yearly and the monthly overview)
  // =============================================================================================
  /// A small "Plans" section at [row], [col] .. [col]+5: what you owe, are owed and hold, what falls due
  /// soon, and each plan with its next payment. Returns the first free row below it.
  int _plansBlock(XSheet s, int row, int col) {
    final today = dateOnly(i.generatedAt);
    final soon = today.add(const Duration(days: 30));
    var owe = 0, owed = 0, held = 0, dueCount = 0, dueAmount = 0;
    for (final p in i.plans) {
      final entries = i.planEntries.where((e) => e.planId == p.id).toList();
      final sum = summarisePlan(plan: p, entries: entries, accounts: i.accounts, today: today);
      switch (p.kind) {
        case PlanKind.loanBorrowed:
          owe += sum.outstanding;
        case PlanKind.loanLent:
          owed += sum.outstanding;
        case PlanKind.coop:
          held += sum.outstanding;
        case PlanKind.circle:
          break;
      }
      // Money you will pay out: instalments of what you borrowed, and circle and coop contributions.
      for (final e in entries) {
        if (e.paid || dateOnly(e.dueDate).isAfter(soon)) continue;
        final pays = switch (p.kind) {
          PlanKind.loanBorrowed => e.kind == PlanEntryKind.instalment,
          PlanKind.circle || PlanKind.coop => e.kind == PlanEntryKind.contribution,
          PlanKind.loanLent => false,
        };
        if (!pays) continue;
        dueCount++;
        dueAmount += e.amount;
      }
    }
    s.set(row, col, XText(L['ovPlans'], sectionHead));
    s.fill(row, col, col + 5, sectionFill);
    s.links.add(XLink(xlsxRef(row, col), nPlans, nPlans));
    s.rowHeights[row] = 26;
    var r = row + 1;
    void line(String label, XCell value, {bool bold = false}) {
      s.set(r, col, XText(label, _st(h: 'left', indent: 1, bold: bold, bottom: _hairLine)));
      s.fill(r, col + 1, col + 3, _st(bottom: _hairLine));
      s.merge(r, col, r, col + 3);
      s.set(r, col + 4, value);
      s.merge(r, col + 4, r, col + 5);
      s.set(r, col + 5, XBlank(_st(bottom: _hairLine)));
      r++;
    }

    XStyle num(String color) => _st(bold: true, fmt: sym0, h: 'right', color: color, bottom: _hairLine);
    line(L['ovPlanOwe'], XNum(_m(owe), num(owe > 0 ? _rose : _ink)));
    line(L['ovPlanOwed'], XNum(_m(owed), num(owed > 0 ? _green : _ink)));
    line(L['ovPlanCoop'], XNum(_m(held), num(_ink)));
    line('${L['ovPlanDue']}${dueCount == 0 ? '' : '  ($dueCount)'}', XNum(_m(dueAmount), num(dueAmount > 0 ? _rose : _ink)), bold: true);

    // Each plan, read from the Plans sheet so the two never disagree.
    r++;
    final heads = [(0, L['planName']), (2, L['planType']), (3, L['planToPay']), (4, L['planNextDue']), (5, L['planNextAmount'])];
    for (final (k, text) in heads) {
      s.set(r, col + k, XText(text, k == 0 || k == 2 ? thHead : (k == 4 ? thHeadCenter : thHeadRight)));
    }
    s.set(r, col + 1, XBlank(thHead));
    s.merge(r, col, r, col + 1);
    r++;
    final shown = i.plans.length > 8 ? i.plans.take(8).toList() : i.plans;
    for (var n = 0; n < shown.length; n++) {
      final f = _planFigures(shown[n]);
      final z = n.isOdd;
      final sheetRow = 4 + n; // the Plans sheet lists them in the same order, from its fifth row
      String ref(int c) => "${q(nPlans)}!${xlsxRef(sheetRow, c, absolute: true)}";
      s.set(r, col, XFormula(ref(1), shown[n].name, body(zebra: z)));
      s.set(r, col + 1, XBlank(body(zebra: z)));
      s.merge(r, col, r, col + 1);
      s.set(r, col + 2, XFormula(ref(2), f.type, body(zebra: z)));
      s.set(r, col + 3, XFormula(ref(6), _m(f.toPay), body(fmt: plain2, zebra: z)));
      s.set(r, col + 4, f.next == null ? XBlank(body(zebra: z)) : XFormula(ref(7), _serialOf(f.next!.dueDate), body(fmt: 'yyyy-mm-dd', zebra: z, h: 'center')));
      s.set(r, col + 5, f.next == null ? XBlank(body(zebra: z)) : XFormula(ref(8), _m(f.next!.amount), body(fmt: plain2, zebra: z)));
      r++;
    }
    return r;
  }

  // =============================================================================================
  // Overview
  // =============================================================================================
  void _overviewSheet(XSheet s, _Cash c, {required bool hasEvents, required bool hasGoals, bool hasPlans = false}) {
    s.columnWidths[0] = 2.5;
    for (var k = 1; k <= 12; k++) {
      s.columnWidths[k] = 12.5;
    }
    s.columnWidths[13] = 2.5;
    final from = i.txs.first.date, to = i.txs.last.date;
    String ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    s.rowHeights[0] = 40;
    s.rowHeights[1] = 22;
    s.rowHeights[2] = 8;
    s.fill(0, 0, 13, bandFill);
    s.fill(1, 0, 13, bandFill);
    s.set(0, 1, XText('${i.appName}  ·  ${L['ovTitle']}', bandTitle));
    s.merge(0, 1, 0, 12);
    s.set(1, 1, XText('${i.scopeLabel}  ·  ${ymd(from)} → ${ymd(to)}  ·  ${i.currencyCode}', bandSub));
    s.merge(1, 1, 1, 12);

    // ---- KPI tiles: row 4-6 and 8-10, four tiles of three columns ----
    final totalNet = totalIncome - totalSpent;
    final incomeF = sumAmount(['${tcol('type')},"$typeIncome"']);
    final spentF = '${sumAmount(['${tcol('type')},"$typeExpense"'])}${hasFees ? '+SUM(${tcol('fee')})' : ''}';

    void tile(int row, int colStart, String label, XCell value, XCell sub, {String accent = _teal}) {
      final lab = _st(size: 9, bold: true, color: _muted, fill: _tealTint, top: XEdge('thick', accent), indent: 1);
      final fillOnly = _st(fill: _tealTint, top: XEdge('thick', accent));
      s.rowHeights[row] = 20;
      s.rowHeights[row + 1] = 34;
      s.rowHeights[row + 2] = 20;
      s.set(row, colStart, XText(label.toUpperCase(), lab));
      s.fill(row, colStart, colStart + 2, fillOnly);
      s.merge(row, colStart, row, colStart + 2);
      s.set(row + 1, colStart, value);
      s.fill(row + 1, colStart, colStart + 2, _st(fill: _tealTint));
      s.merge(row + 1, colStart, row + 1, colStart + 2);
      s.set(row + 2, colStart, sub);
      s.fill(row + 2, colStart, colStart + 2, _st(fill: _tealTint));
      s.merge(row + 2, colStart, row + 2, colStart + 2);
    }

    XStyle big(String fmt, {String color = _ink}) => _st(size: 22, bold: true, color: color, fill: _tealTint, fmt: fmt, h: 'left', indent: 1);
    XStyle subStyle() => _st(size: 9, color: _muted, fill: _tealTint, indent: 1, h: 'left');
    XStyle subNum(String fmt) => _st(size: 9, color: _muted, fill: _tealTint, fmt: fmt, h: 'left', indent: 1);

    const r1 = 3, r2 = 7;
    // Cell addresses of the first row's values, used by formulas below.
    final incomeRef = xlsxRef(r1 + 1, 1), spentRef = xlsxRef(r1 + 1, 4), netRef = xlsxRef(r1 + 1, 7);
    tile(r1, 1, L['kpiIncome'], XFormula(incomeF, _m(totalIncome), big(sym0, color: _green)), XText(L['subIncome'], subStyle()), accent: _green);
    tile(r1, 4, L['kpiSpent'], XFormula(spentF, _m(totalSpent), big(sym0, color: _rose)), XText(L['subSpent'], subStyle()), accent: _rose);
    tile(r1, 7, L['kpiNet'], XFormula('$incomeRef-$spentRef', _m(totalNet), big(sym0, color: totalNet < 0 ? _rose : _ink)), XText(L['subNet'], subStyle()));
    final rate = totalIncome == 0 ? 0.0 : totalNet / totalIncome;
    tile(r1, 10, L['kpiRate'], XFormula('IF($incomeRef=0,0,$netRef/$incomeRef)', rate, big('0.0%')), XText(L['subRate'], subStyle()));

    final spentCol = xlsxRange(nCash, c.firstRow, c.spentCol, c.lastRow, c.spentCol);
    final labelRange = xlsxRange(nCash, c.firstRow, c.labelCol, c.lastRow, c.labelCol);
    var maxMonth = months.first;
    for (final m in months) {
      if (_monthSpent(m.key) > _monthSpent(maxMonth.key)) maxMonth = m;
    }
    final topCats = spentByCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final topName = topCats.isEmpty ? '—' : topCats.first.key;
    final topShare = topCats.isEmpty || totalSpent == 0 ? 0.0 : topCats.first.value / totalSpent;

    // Top-category table position (needed by the "top category" tile).
    const topHead = 31;
    final topFirst = topHead + 1;

    tile(r2, 1, L['kpiEntries'], XFormula('COUNT(${tcol('date')})', rows.length, big('#,##0')), XText('${ymd(from)} → ${ymd(to)}', subStyle()));
    tile(r2, 4, L['kpiAvgMonth'], XFormula('IFERROR($spentRef/ROWS($spentCol),0)', _m((totalSpent / months.length).round()), big(sym0)), XText(L['subAvgMonth'], subStyle()));
    tile(r2, 7, L['kpiBiggest'], XFormula('INDEX($labelRange,MATCH(MAX($spentCol),$spentCol,0))', maxMonth.label, _st(size: 22, bold: true, fill: _tealTint, h: 'left', indent: 1)),
        XFormula('MAX($spentCol)', _m(_monthSpent(maxMonth.key)), subNum(sym0)));
    tile(r2, 10, L['kpiTopCategory'], XFormula(xlsxRef(topFirst, 2), topName, _st(size: 22, bold: true, fill: _tealTint, h: 'left', indent: 1)),
        XFormula('TEXT(${xlsxRef(topFirst, 5)},"0%")&" ${esc(L['subOfSpending'])}"', '${(topShare * 100).round()}% ${L['subOfSpending']}', subStyle()));
    // (the net-worth figure sits on its own line below the tiles)
    s.rowHeights[6] = 12;
    s.rowHeights[10] = 12;

    // ---- charts ----
    s.set(11, 1, XText(L['chartFlow'], sectionHead));
    s.fill(11, 1, 6, sectionFill);
    s.set(11, 7, XText(L['chartTop'], sectionHead));
    s.fill(11, 7, 12, sectionFill);
    s.rowHeights[11] = 26;

    final shown = months.length > 24 ? months.sublist(months.length - 24) : months;
    final fr = c.firstRow + months.length - shown.length, lr = c.lastRow;
    final cats24 = [for (final m in shown) m.label];
    s.charts.add(XChart(
      kind: XChartKind.column,
      title: '', // the section heading above the chart says it
      categoriesRef: xlsxRange(nCash, fr, c.labelCol, lr, c.labelCol),
      categories: cats24,
      series: [
        XSeries(name: L['income'], nameRef: xlsxRange(nCash, 4, c.incomeCol, 4, c.incomeCol), valuesRef: xlsxRange(nCash, fr, c.incomeCol, lr, c.incomeCol), values: [for (final m in shown) _m(incomeByMonth[m.key] ?? 0)], color: '3DDC97'),
        XSeries(name: L['spent'], nameRef: xlsxRange(nCash, 4, c.spentCol, 4, c.spentCol), valuesRef: xlsxRange(nCash, fr, c.spentCol, lr, c.spentCol), values: [for (final m in shown) _m(_monthSpent(m.key))], color: 'F0647E'),
      ],
      fromRow: 12, fromCol: 1, toRow: 29, toCol: 7,
    ));

    // ---- top categories table (the second chart reads it) ----
    final shownCats = topCats.take(8).toList();
    s.set(topHead - 1, 1, XText(L['topTable'], sectionHead));
    s.fill(topHead - 1, 1, 6, sectionFill);
    s.rowHeights[topHead - 1] = 26;
    s.rowHeights[topHead] = 22;
    s.set(topHead, 1, XText('#', thHeadCenter));
    s.set(topHead, 2, XText(L['category'], thHead));
    s.merge(topHead, 2, topHead, 3);
    s.set(topHead, 3, XBlank(thHead));
    s.set(topHead, 4, XText(L['spent'], thHeadRight));
    s.set(topHead, 5, XText(L['share'], thHeadCenter));
    s.set(topHead, 6, XBlank(thHeadCenter));
    s.merge(topHead, 5, topHead, 6);
    final totalSpentRef = xlsxRef(topFirst + shownCats.length, 4);
    for (var n = 0; n < shownCats.length; n++) {
      final r = topFirst + n, z = n.isOdd;
      final e = shownCats[n];
      s.set(r, 1, XNum(n + 1, body(zebra: z, h: 'center', color: _muted)));
      s.set(r, 2, XText(e.key, body(zebra: z)));
      s.merge(r, 2, r, 3);
      s.set(r, 3, XBlank(body(zebra: z)));
      s.set(r, 4, XFormula(sumAmount(['${tcol('type')},"$typeExpense"', '${tcol('category')},${xlsxRef(r, 2, absolute: true)}']), _m(e.value), body(fmt: plain2, zebra: z)));
      s.set(r, 5, XFormula('IF($totalSpentRef=0,0,${xlsxRef(r, 4)}/$totalSpentRef)', totalSpent == 0 ? 0 : e.value / totalSpent, body(fmt: '0%', zebra: z, h: 'center')));
      s.set(r, 6, XBlank(body(zebra: z)));
      s.merge(r, 5, r, 6);
    }
    // The whole table: the topFirst row doubles as the "top category" tile; the total sits under it.
    final restRow = topFirst + shownCats.length;
    s.set(restRow, 1, XBlank(totalStyle()));
    s.set(restRow, 2, XText(L['total'], totalStyle()));
    s.merge(restRow, 2, restRow, 3);
    s.set(restRow, 3, XBlank(totalStyle()));
    s.set(restRow, 4, XFormula(spentRef, _m(totalSpent), totalStyle(fmt: plain2)));
    s.set(restRow, 5, XBlank(totalStyle()));
    s.set(restRow, 6, XBlank(totalStyle()));
    s.merge(restRow, 5, restRow, 6);
    if (shownCats.isNotEmpty) {
      s.conditionals.add(XConditional('${xlsxRef(topFirst, 5)}:${xlsxRef(topFirst + shownCats.length - 1, 5)}', const [XDataBar(_teal)]));
      s.charts.add(XChart(
        kind: XChartKind.bar,
        title: '',
        categoriesRef: xlsxRange(nOverview, topFirst, 2, topFirst + shownCats.length - 1, 2),
        categories: [for (final e in shownCats) e.key],
        series: [
          XSeries(
            name: L['spent'],
            nameRef: xlsxRange(nOverview, topHead, 4, topHead, 4),
            valuesRef: xlsxRange(nOverview, topFirst, 4, topFirst + shownCats.length - 1, 4),
            values: [for (final e in shownCats) _m(e.value)],
            color: '2EC4B6',
          ),
        ],
        legend: false,
        dataLabels: true,
        fromRow: 12, fromCol: 7, toRow: 29, toCol: 13,
      ));
    }

    // ---- net worth and jump links, beside the table ----
    s.set(topHead - 1, 7, XText(L['kpiNetWorth'], sectionHead));
    s.fill(topHead - 1, 7, 12, sectionFill);
    s.set(topHead, 7, XFormula("${q(nAccounts)}!${xlsxRef(5 + i.accounts.length, 8, absolute: true)}", _m(_netWorth), _st(size: 22, bold: true, fmt: sym0, h: 'left', indent: 1, color: _netWorth < 0 ? _rose : _ink)));
    s.merge(topHead, 7, topHead, 9);
    s.rowHeights[topHead] = 34;
    s.set(topHead + 1, 7, XText(L['subNetWorth'], _st(size: 9, color: _muted, h: 'left', indent: 1)));

    final jumpHead = topHead + 3;
    s.set(jumpHead, 7, XText(L['jumpTo'], _st(bold: true, size: 11, bottom: const XEdge('thin', _line))));
    s.fill(jumpHead, 7, 12, _st(bottom: const XEdge('thin', _line)));
    final links = <(String, String)>[
      (nInsights, L['dInsights']),
      (nBudget, L['dBudget']),
      (nByMonth, L['dByMonth']),
      (nDaily, L['dDaily']),
      (nCash, L['dCashFlow']),
      (nAccounts, L['dAccounts']),
      if (hasEvents) (nEvents, L['dEvents']),
      if (hasGoals) (nGoals, L['dGoals']),
      if (hasPlans) (nPlans, L['dPlans']),
      (nTx, L['dTransactions']),
      (nAbout, L['abTitle']),
    ];
    var lr_ = jumpHead + 1;
    for (final (sheet, desc) in links) {
      s.set(lr_, 7, XText(sheet, _st(bold: true, color: _tealDark, size: 10, h: 'left', indent: 1)));
      s.merge(lr_, 7, lr_, 8);
      s.links.add(XLink(xlsxRef(lr_, 7), sheet, sheet));
      s.set(lr_, 9, XText(desc, _st(size: 9, color: _muted, h: 'left')));
      lr_++;
    }
    // Plans, under the top-categories table.
    var footerRow = lr_ + 1;
    if (hasPlans) {
      final end = _plansBlock(s, restRow + 3, 1);
      if (end + 1 > footerRow) footerRow = end + 1;
    }
    s.set(footerRow, 1, XText('${L['abMade']} ${i.appName}  ·  ${ymd(i.generatedAt)}', hint));
    s.landscape = true;
    s.zoom = 100;
  }

  // =============================================================================================
  // Daily map: a calendar heat map of one year
  // =============================================================================================
  int _serialOf(DateTime d) => DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(1899, 12, 30)).inDays;

  /// What was spent on each calendar day (expenses and transfer fees), by day.
  late final Map<int, int> spentByDay = () {
    final out = <int, int>{};
    for (final r in rows) {
      final t = r.tx;
      final v = switch (t.type) { TxType.expense => t.amount, TxType.transfer => t.feeMinor, TxType.income => 0 };
      if (v > 0) out[dayKey(t.date)] = (out[dayKey(t.date)] ?? 0) + v;
    }
    return out;
  }();

  void _dailySheet(XSheet s, _Cash c) {
    const firstWeekCol = 2, weeks = 54;
    const lastCol = firstWeekCol + weeks - 1;
    s.columnWidths[0] = 2.5;
    s.columnWidths[1] = 6;
    for (var w = 0; w < weeks; w++) {
      s.columnWidths[firstWeekCol + w] = 4.6;
    }
    _band(s, L['dmTitle'], _subtitle, lastCol);
    final year = c.years.last;

    s.rowHeights[3] = 24;
    s.set(3, 1, XText(L['bmPick'], _st(bold: true)));
    s.merge(3, 1, 3, 3);
    s.set(3, 4, XNum(year, input('0').copyWith(h: 'center')));
    s.set(3, 5, XBlank(input('0')));
    s.merge(3, 4, 3, 5);
    s.validations.add(XListValidation('E4', xlsxRange(nCash, c.firstRow, c.yearCol, c.firstRow + c.years.length - 1, c.yearCol), prompt: L['bmPick']));
    s.set(3, 7, XText(L['dmHelp'], hint));

    // Layout: helper row (week start dates, hidden), month labels, then seven rows, Monday first.
    const helperRow = 8, monthRow = 9, gridFirst = 10, gridLast = 16;
    s.hiddenRows.add(helperRow);
    final jan1 = DateTime(year, 1, 1);
    final firstMonday = DateTime(year, 1, 1 - (jan1.weekday - 1));
    DateTime weekStart(int k) => DateTime(firstMonday.year, firstMonday.month, firstMonday.day + 7 * k);
    final yearRef = '\$E\$4';
    final monthStyle = _st(size: 8, bold: true, color: _muted, fmt: 'mmm', h: 'left');
    for (var k = 0; k < weeks; k++) {
      final col = firstWeekCol + k;
      final ws = weekStart(k);
      s.set(helperRow, col, XFormula('DATE($yearRef,1,1)-WEEKDAY(DATE($yearRef,1,1),3)+7*$k', _serialOf(ws), keyStyle));
      final h = '${xlsxColumn(col)}\$${helperRow + 1}';
      s.set(monthRow, col, XFormula('IF(DAY($h)<=7,$h,"")', ws.day <= 7 && ws.year == year ? _serialOf(ws) : (ws.day <= 7 ? '' : ''), monthStyle));
    }
    // (A week that starts in the previous December is never labelled.)

    final cellStyle = XStyle(
      size: 7,
      color: _ink,
      h: 'center',
      numFmt: '[>=1000]0.0,"k";[>0]0;',
      top: const XEdge('thin', _white),
      bottom: const XEdge('thin', _white),
      left: const XEdge('thin', _white),
      right: const XEdge('thin', _white),
    );
    var total = 0, days = 0, peak = 0;
    for (var w = 0; w < 7; w++) {
      final row = gridFirst + w;
      s.rowHeights[row] = 22;
      s.set(row, 1, XText(i.weekdayNames[w], _st(size: 8, color: _muted, h: 'right')));
      for (var k = 0; k < weeks; k++) {
        final col = firstWeekCol + k;
        final d = weekStart(k);
        final date = DateTime(d.year, d.month, d.day + w);
        final h = '${xlsxColumn(col)}\$${helperRow + 1}';
        final fee = hasFees ? '+SUMIFS(${tcol('fee')},${tcol('date')},$h+$w)' : '';
        final formula = 'IF(YEAR($h+$w)<>$yearRef,"",${sumAmount(['${tcol('date')},$h+$w', '${tcol('type')},"$typeExpense"'])}$fee)';
        Object cached = '';
        if (date.year == year) {
          final v = spentByDay[dayKey(date)] ?? 0;
          cached = _m(v);
          total += v;
          days++;
          if (v > peak) peak = v;
        }
        s.set(row, col, XFormula(formula, cached, cellStyle));
      }
    }
    final grid = '${xlsxRef(gridFirst, firstWeekCol)}:${xlsxRef(gridLast, lastCol)}';
    s.conditionals.add(XConditional(grid, const [XColorScale('FFFFFFFF', 'FF35B3A7')]));

    // Tiles above the grid.
    void tile(int c1, int c2, String label, XFormula value) {
      final lab = _st(size: 9, bold: true, color: _muted, fill: _tealTint, top: const XEdge('thick', _teal), indent: 1);
      s.set(5, c1, XText(label.toUpperCase(), lab));
      s.fill(5, c1, c2, _st(fill: _tealTint, top: const XEdge('thick', _teal)));
      s.merge(5, c1, 5, c2);
      s.set(6, c1, value);
      s.fill(6, c1, c2, _st(fill: _tealTint));
      s.merge(6, c1, 6, c2);
    }

    s.rowHeights[5] = 20;
    s.rowHeights[6] = 32;
    s.rowHeights[7] = 10;
    final big = _st(size: 18, bold: true, fill: _tealTint, fmt: sym0, h: 'left', indent: 1);
    tile(1, 12, L['dmSpentYear'], XFormula('SUM($grid)', _m(total), big));
    tile(13, 24, L['dmAvgDay'], XFormula('IFERROR(SUM($grid)/COUNT($grid),0)', days == 0 ? 0 : _m(total) / days, big));
    tile(25, 36, L['dmBusiest'], XFormula('MAX($grid)', _m(peak), big));
    s.freezeRows = 0;
    s.zoom = 90;
    s.landscape = true;
  }

  // =============================================================================================
  // Insights
  // =============================================================================================
  String _plain(int r1, int c1, int r2, int c2) => '${xlsxRef(r1, c1, absolute: true)}:${xlsxRef(r2, c2, absolute: true)}';

  /// Groups of expenses by their note (lower-cased), for the repeating-bills and top-notes tables.
  late final Map<String, List<_Row>> notesGroups = () {
    final out = <String, List<_Row>>{};
    for (final r in rows) {
      if (r.tx.type != TxType.expense) continue;
      final n = (r.tx.note ?? '').trim();
      if (n.isEmpty) continue;
      (out[n.toLowerCase()] ??= []).add(r);
    }
    return out;
  }();

  void _insightsSheet(XSheet s, _Cash c) {
    s.columnWidths[0] = 2.5;
    for (var k = 1; k <= 12; k++) {
      s.columnWidths[k] = 12.5;
    }
    s.columnWidths[13] = 2.5;
    _band(s, L['inTitle'], _subtitle, 12);

    final expenses = [for (final r in rows) if (r.tx.type == TxType.expense) r];
    final firstDay = dateOnly(i.txs.first.date), lastDay = dateOnly(i.txs.last.date);
    final spanDays = daysBetween(firstDay, lastDay) + 1;
    String ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

    // ---- weekday figures (also in the table below, as formulas) ----
    final wdSpent = List<int>.filled(7, 0), wdCount = List<int>.filled(7, 0);
    for (final r in rows) {
      final t = r.tx, wd = t.date.weekday - 1;
      if (t.type == TxType.expense) {
        wdSpent[wd] += t.amount;
        wdCount[wd]++;
      } else if (t.type == TxType.transfer) {
        wdSpent[wd] += t.feeMinor;
      }
    }

    // ---- bills that keep coming back ----
    final repeating = <({String note, String category, int months, int typical, DateTime last, int perMonth})>[];
    for (final g in notesGroups.values) {
      final amounts = [for (final r in g) r.tx.amount]..sort();
      final median = amounts[amounts.length ~/ 2];
      final close = [for (final r in g) if ((r.tx.amount - median).abs() <= median * 0.2) r];
      final monthsSeen = {for (final r in close) r.monthKey};
      if (monthsSeen.length < 3) continue;
      // A bill or subscription shows up about once or twice a month, not every day.
      if (close.length / monthsSeen.length > 2.5) continue;
      final cat = <String, int>{};
      for (final r in close) {
        cat[r.category] = (cat[r.category] ?? 0) + 1;
      }
      final topCat = (cat.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;
      final last = close.map((r) => r.tx.date).reduce((a, b) => a.isAfter(b) ? a : b);
      repeating.add((note: g.first.tx.note!.trim(), category: topCat, months: monthsSeen.length, typical: median, last: last, perMonth: (median * close.length / months.length).round()));
    }
    repeating.sort((a, b) => (b.typical * b.months).compareTo(a.typical * a.months));
    final repeatShown = repeating.take(10).toList();
    final repeatPerMonth = repeating.fold<int>(0, (t, r) => t + r.perMonth);

    // ---- the facts ----
    late int wdFirst, wdLast;
    final facts = <_Fact>[];
    final valueStyle = _st(bold: true, size: 12, h: 'left', indent: 1, bottom: _hairLine);
    XStyle valueNum(String fmt) => _st(bold: true, size: 12, fmt: fmt, h: 'left', indent: 1, bottom: _hairLine);
    final cashLabels = xlsxRange(nCash, c.firstRow, c.labelCol, c.lastRow, c.labelCol);
    final cashNet = xlsxRange(nCash, c.firstRow, c.netCol, c.lastRow, c.netCol);

    facts.add(_Fact(L['inAvgDaily'], () => XFormula("${q(nCash)}!${xlsxRef(c.lastRow + 1, c.spentCol, absolute: true)}/$spanDays", _m(totalSpent) / spanDays, valueNum(sym0)), '${L['inOver']} $spanDays ${L['inDays']}'));
    if (expenses.isNotEmpty) {
      final big = expenses.reduce((a, b) => b.tx.amount > a.tx.amount ? b : a);
      final what = [if ((big.tx.note ?? '').trim().isNotEmpty) big.tx.note!.trim(), big.category, ymd(big.tx.date)].join('  ·  ');
      facts.add(_Fact(L['inBiggest'], () => XNum(_m(big.tx.amount), valueNum(sym0)), what));
      int pick(bool max) {
        var best = 0;
        for (var d = 1; d < 7; d++) {
          if (max ? wdSpent[d] > wdSpent[best] : wdSpent[d] < wdSpent[best]) best = d;
        }
        return best;
      }

      final hi = pick(true), lo = pick(false);
      String wdFormula(String fn) => 'INDEX(${_plain(wdFirst, 1, wdLast, 1)},MATCH($fn(${_plain(wdFirst, 2, wdLast, 2)}),${_plain(wdFirst, 2, wdLast, 2)},0))';
      facts.add(_Fact(L['inBusiest'], () => XFormula(wdFormula('MAX'), i.weekdayNames[hi], valueStyle), _money0(wdSpent[hi])));
      facts.add(_Fact(L['inQuietest'], () => XFormula(wdFormula('MIN'), i.weekdayNames[lo], valueStyle), _money0(wdSpent[lo])));
    }
    final spendDays = {for (final r in expenses) dayKey(r.tx.date)}.length;
    facts.add(_Fact(L['inNoSpend'], () => XNum(spanDays - spendDays, valueNum('#,##0')), '${((spanDays - spendDays) * 100 / spanDays).round()}%  ·  $spanDays ${L['inDays']}'));
    var best = 0, worst = 0;
    int netOf(int n) => (incomeByMonth[months[n].key] ?? 0) - _monthSpent(months[n].key);
    for (var n = 1; n < months.length; n++) {
      if (netOf(n) > netOf(best)) best = n;
      if (netOf(n) < netOf(worst)) worst = n;
    }
    String monthFormula(String fn) => 'INDEX($cashLabels,MATCH($fn($cashNet),$cashNet,0))';
    facts.add(_Fact(L['inBestMonth'], () => XFormula(monthFormula('MAX'), months[best].label, valueStyle), '${L['net']} ${_money0(netOf(best))}'));
    if (months.length > 1) {
      facts.add(_Fact(L['inWorstMonth'], () => XFormula(monthFormula('MIN'), months[worst].label, valueStyle), '${L['net']} ${_money0(netOf(worst))}'));
    }
    if (months.length >= 2) {
      final lastIdx = months.length - 1;
      final from = lastIdx - 3 < 0 ? 0 : lastIdx - 3;
      final prev = [for (var n = from; n < lastIdx; n++) _monthSpent(months[n].key)];
      final avg = prev.fold<int>(0, (t, v) => t + v) / prev.length;
      final ratio = avg == 0 ? 0.0 : _monthSpent(months[lastIdx].key) / avg - 1;
      String spentRange(int a, int b) => xlsxRange(nCash, c.firstRow + a, c.spentCol, c.firstRow + b, c.spentCol);
      facts.add(_Fact(
        L['inRecent'],
        () => XFormula('IFERROR(${q(nCash)}!${xlsxRef(c.firstRow + lastIdx, c.spentCol, absolute: true)}/AVERAGE(${spentRange(from, lastIdx - 1)})-1,0)', ratio, valueNum('0%')),
        '${months[lastIdx].label} ${L['inVs']} ${L['inPrev3']}',
      ));
      // The category that rose the most against its usual level.
      String? riseCat;
      var riseBy = 0, riseUsual = 0;
      final lastCats = spentByMonthCat[months[lastIdx].key] ?? const <String, int>{};
      for (final cat in {...lastCats.keys}) {
        final usual = [for (var n = from; n < lastIdx; n++) spentByMonthCat[months[n].key]?[cat] ?? 0].fold<int>(0, (t, v) => t + v) / (lastIdx - from);
        final delta = (lastCats[cat] ?? 0) - usual;
        if (delta > riseBy) {
          riseBy = delta.round();
          riseCat = cat;
          riseUsual = usual.round();
        }
      }
      if (riseCat != null) {
        facts.add(_Fact(L['inRise'], () => XText('$riseCat  +${_money0(riseBy)}', valueStyle), '${months[lastIdx].label}: ${_money0(lastCats[riseCat] ?? 0)} ${L['inVs']} ${_money0(riseUsual)}'));
      }
    }
    if (repeating.isNotEmpty) {
      facts.add(_Fact(L['inRepeating'], () => XNum(_m(repeatPerMonth), valueNum(sym0)), '${repeating.length} ${L['inFoundPerMonth']}'));
    }

    // ---- layout ----
    var r = 3;
    s.set(r, 1, XText(L['inHighlights'], sectionHead));
    s.fill(r, 1, 12, sectionFill);
    s.rowHeights[r] = 26;
    r++;
    void merged(int row, int c1, int c2, XCell cell, XStyle style) {
      s.set(row, c1, cell);
      s.fill(row, c1, c2, style);
      if (c2 > c1) s.merge(row, c1, row, c2);
    }

    s.rowHeights[r] = 22;
    merged(r, 1, 3, XText(L['inInsight'], thHead), thHead);
    merged(r, 4, 6, XText(L['inValue'], thHead), thHead);
    merged(r, 7, 12, XText(L['inDetail'], thHead), thHead);
    r++;
    final factsFirst = r;
    wdFirst = factsFirst + facts.length + 3; // the weekday table starts after the facts and its section heading
    wdLast = wdFirst + 6;
    for (var n = 0; n < facts.length; n++, r++) {
      final z = n.isOdd;
      s.rowHeights[r] = 26;
      merged(r, 1, 3, XText(facts[n].label, body(zebra: z)), body(zebra: z));
      final v = facts[n].value();
      merged(r, 4, 6, v, valueStyle);
      merged(r, 7, 12, XText(facts[n].detail, body(zebra: z, color: _muted)), body(zebra: z, color: _muted));
    }

    // ---- spending by weekday: a table of formulas and a chart ----
    r += 1;
    final wdSection = r;
    s.set(r, 1, XText(L['inWeekday'], sectionHead));
    s.fill(r, 1, 12, sectionFill);
    s.rowHeights[r] = 26;
    r++;
    assert(r == wdFirst - 1);
    s.rowHeights[r] = 22;
    for (final (c_, key) in [(1, 'day'), (2, 'spent'), (3, 'entriesCol'), (4, 'avgEntry')]) {
      s.set(r, c_, XText(L[key], c_ == 1 ? thHead : thHeadRight));
    }
    r++;
    for (var d = 0; d < 7; d++, r++) {
      final z = d.isOdd;
      final nameRef = xlsxRef(r, 1, absolute: true);
      final feePart = hasFees ? '+SUMIFS(${tcol('fee')},${tcol('day')},$nameRef)' : '';
      s.set(r, 1, XText(i.weekdayNames[d], body(zebra: z)));
      s.set(r, 2, XFormula('${sumAmount(['${tcol('day')},$nameRef', '${tcol('type')},"$typeExpense"'])}$feePart', _m(wdSpent[d]), body(fmt: plain2, zebra: z)));
      s.set(r, 3, XFormula('COUNTIFS(${tcol('day')},$nameRef,${tcol('type')},"$typeExpense")', wdCount[d], body(fmt: '#,##0', zebra: z)));
      s.set(r, 4, XFormula('IF(${xlsxRef(r, 3)}=0,0,${xlsxRef(r, 2)}/${xlsxRef(r, 3)})', wdCount[d] == 0 ? 0 : _m(wdSpent[d]) / wdCount[d], body(fmt: plain2, zebra: z, color: _muted)));
    }
    s.conditionals.add(XConditional(_plain(wdFirst, 2, wdLast, 2).replaceAll(r'$', ''), const [XColorScale('FFFFFFFF', 'FF7FD8CF')]));
    s.charts.add(XChart(
      kind: XChartKind.column,
      title: '',
      categoriesRef: xlsxRange(nInsights, wdFirst, 1, wdLast, 1),
      categories: i.weekdayNames,
      series: [
        XSeries(
          name: L['spent'],
          nameRef: xlsxRange(nInsights, wdFirst - 1, 2, wdFirst - 1, 2),
          valuesRef: xlsxRange(nInsights, wdFirst, 2, wdLast, 2),
          values: [for (final v in wdSpent) _m(v)],
          color: '2EC4B6',
        ),
      ],
      legend: false,
      fromRow: wdSection + 1, fromCol: 6, toRow: wdSection + 11, toCol: 13,
    ));
    r = wdSection + 13;

    // ---- the ten largest expenses ----
    final largest = [...expenses]..sort((a, b) => b.tx.amount.compareTo(a.tx.amount));
    final largestShown = largest.take(10).toList();
    if (largestShown.isNotEmpty) {
      s.set(r, 1, XText(L['inLargest'], sectionHead));
      s.fill(r, 1, 12, sectionFill);
      s.rowHeights[r] = 26;
      r++;
      s.rowHeights[r] = 22;
      s.set(r, 1, XText(L['date'], thHead));
      merged(r, 2, 4, XText(L['note'], thHead), thHead);
      merged(r, 5, 6, XText(L['category'], thHead), thHead);
      merged(r, 7, 8, XText(L['account'], thHead), thHead);
      merged(r, 9, 10, XText(L['amount'], thHeadRight), thHeadRight);
      r++;
      final nameOf = {for (final a in i.accounts) a.id: a.name};
      for (var n = 0; n < largestShown.length; n++, r++) {
        final e = largestShown[n], z = n.isOdd;
        s.set(r, 1, XDate(e.tx.date, body(fmt: 'yyyy-mm-dd', zebra: z, h: 'left', indent: 1)));
        merged(r, 2, 4, XText(_clip((e.tx.note ?? '').trim().isEmpty ? e.category : e.tx.note!.trim()), body(zebra: z)), body(zebra: z));
        merged(r, 5, 6, XText(e.category, body(zebra: z, color: _muted)), body(zebra: z));
        merged(r, 7, 8, XText(nameOf[e.tx.accountId] ?? '', body(zebra: z, color: _muted)), body(zebra: z));
        merged(r, 9, 10, XNum(_m(e.tx.amount), body(fmt: plain2, zebra: z, color: _rose, bold: true)), body(fmt: plain2, zebra: z));
      }
      r++;
    }

    // ---- repeating bills and subscriptions ----
    s.set(r, 1, XText(L['inRepeatTitle'], sectionHead));
    s.fill(r, 1, 12, sectionFill);
    s.rowHeights[r] = 26;
    r++;
    s.set(r, 1, XText(repeatShown.isEmpty ? L['noRepeating'] : L['inRepeatHelp'], hint));
    r++;
    if (repeatShown.isNotEmpty) {
      s.rowHeights[r] = 22;
      merged(r, 1, 4, XText(L['note'], thHead), thHead);
      merged(r, 5, 6, XText(L['category'], thHead), thHead);
      s.set(r, 7, XText(L['inMonths'], thHeadCenter));
      merged(r, 8, 9, XText(L['inTypical'], thHeadRight), thHeadRight);
      merged(r, 10, 11, XText(L['inLast'], thHeadCenter), thHeadCenter);
      r++;
      for (var n = 0; n < repeatShown.length; n++, r++) {
        final e = repeatShown[n], z = n.isOdd;
        merged(r, 1, 4, XText(_clip(e.note), body(zebra: z)), body(zebra: z));
        merged(r, 5, 6, XText(e.category, body(zebra: z, color: _muted)), body(zebra: z));
        s.set(r, 7, XNum(e.months, body(fmt: '0', zebra: z, h: 'center')));
        merged(r, 8, 9, XNum(_m(e.typical), body(fmt: plain2, zebra: z, bold: true)), body(fmt: plain2, zebra: z));
        merged(r, 10, 11, XDate(e.last, body(fmt: 'yyyy-mm-dd', zebra: z, h: 'center')), body(zebra: z));
      }
    }
    r += 2;

    // ---- the notes used most ----
    final topNotes = notesGroups.values.toList()
      ..sort((a, b) => b.fold<int>(0, (t, e) => t + e.tx.amount).compareTo(a.fold<int>(0, (t, e) => t + e.tx.amount)));
    final notesShown = topNotes.take(10).toList();
    if (notesShown.isNotEmpty) {
      s.set(r, 1, XText(L['inTopNotes'], sectionHead));
      s.fill(r, 1, 12, sectionFill);
      s.rowHeights[r] = 26;
      r++;
      s.set(r, 1, XText(L['inTopNotesHelp'], hint));
      r++;
      s.rowHeights[r] = 22;
      merged(r, 1, 4, XText(L['note'], thHead), thHead);
      s.set(r, 5, XText(L['inTimes'], thHeadCenter));
      merged(r, 6, 7, XText(L['total'], thHeadRight), thHeadRight);
      merged(r, 8, 9, XText(L['inAverage'], thHeadRight), thHeadRight);
      merged(r, 10, 11, XText(L['share'], thHeadCenter), thHeadCenter);
      r++;
      final firstShare = r;
      for (var n = 0; n < notesShown.length; n++, r++) {
        final g = notesShown[n], z = n.isOdd;
        final total = g.fold<int>(0, (t, e) => t + e.tx.amount);
        merged(r, 1, 4, XText(_clip(g.first.tx.note!.trim()), body(zebra: z)), body(zebra: z));
        s.set(r, 5, XNum(g.length, body(fmt: '#,##0', zebra: z, h: 'center')));
        merged(r, 6, 7, XNum(_m(total), body(fmt: plain2, zebra: z, bold: true)), body(fmt: plain2, zebra: z));
        merged(r, 8, 9, XNum(_m((total / g.length).round()), body(fmt: plain2, zebra: z, color: _muted)), body(fmt: plain2, zebra: z));
        merged(r, 10, 11, XNum(totalSpent == 0 ? 0 : total / totalSpent, body(fmt: '0%', zebra: z, h: 'center')), body(zebra: z));
      }
      s.conditionals.add(XConditional('${xlsxRef(firstShare, 10)}:${xlsxRef(r - 1, 10)}', const [XDataBar(_teal)]));
    }
    s.landscape = true;
  }


  // =============================================================================================
  // One month: the workbook laid out for a single month instead of for comparing months and years
  // =============================================================================================
  late final DateRange? period = i.monthly ? monthRange(i.periodYear!, i.periodMonth!, startDay: i.monthStartDay) : null;

  /// Every day of the month, first to last (capped, as a safety net).
  late final List<DateTime> days = () {
    final r = period;
    if (r == null) return <DateTime>[];
    final out = <DateTime>[];
    for (var d = r.start; d.isBefore(r.end) && out.length < 62; d = DateTime(d.year, d.month, d.day + 1)) {
      out.add(d);
    }
    return out;
  }();

  /// The days that count towards an average: all of them, or those so far if the month is not over.
  int get daysCounted {
    final today = dateOnly(i.generatedAt);
    final n = days.where((d) => !d.isAfter(today)).length;
    return n == 0 ? days.length : n;
  }

  String _topName(int? id) {
    final c = cats[id];
    if (c == null) return L['uncategorised'];
    final p = c.parentId == null ? null : cats[c.parentId];
    return (p ?? c).name;
  }

  /// Last month's totals, from the full history. Null when there is nothing fair to compare with.
  late final ({String label, int income, int spent, Map<String, int> byCat})? prev = () {
    if (!i.monthly || i.filtered) return null;
    var y = i.periodYear!, m = i.periodMonth! - 1;
    if (m < 1) {
      m = 12;
      y--;
    }
    final r = monthRange(y, m, startDay: i.monthStartDay);
    var income = 0, spent = 0, any = false;
    final byCat = <String, int>{};
    for (final t in i.allTxs) {
      if (!r.contains(dateOnly(t.date))) continue;
      any = true;
      switch (t.type) {
        case TxType.income:
          income += t.amount;
        case TxType.expense:
          spent += t.amount;
          final name = _topName(t.categoryId);
          byCat[name] = (byCat[name] ?? 0) + t.amount;
        case TxType.transfer:
          spent += t.feeMinor;
      }
    }
    return any ? (label: _monthLabel(y, m), income: income, spent: spent, byCat: byCat) : null;
  }();

  /// "vs Oct 2026: +12%", or null when there is no last month to compare with.
  String? _versus(int now, int before) {
    final p = prev;
    if (p == null || before <= 0) return null;
    final pct = ((now / before - 1) * 100).round();
    return '${L['vs']} ${p.label}: ${pct > 0 ? '+' : ''}$pct%';
  }

  List<int> _buildMonthly() {
    final overview = wb.addSheet(nOverview, tabColor: _teal, showGridLines: false);
    final budget = wb.addSheet(nBudget, tabColor: _teal, showGridLines: false);
    final byCat = wb.addSheet(nByCategory, tabColor: _teal, showGridLines: false);
    final byDay = wb.addSheet(nDayByDay, tabColor: _teal, showGridLines: false);
    final accounts = wb.addSheet(nAccounts, tabColor: _navy, showGridLines: false);
    final hasEvents = i.events.isNotEmpty;
    final hasGoals = i.goals.isNotEmpty;
    final hasPlans = i.plans.isNotEmpty;
    final events = hasEvents ? wb.addSheet(nEvents, tabColor: _navy, showGridLines: false) : null;
    final goals = hasGoals ? wb.addSheet(nGoals, tabColor: _navy, showGridLines: false) : null;
    final plans = hasPlans ? wb.addSheet(nPlans, tabColor: _navy, showGridLines: false) : null;
    final tx = wb.addSheet(nTx, tabColor: _faint);
    final about = wb.addSheet(nAbout, tabColor: _faint, showGridLines: false);

    _transactionsSheet(tx);
    _budgetSheet(budget, null);
    final day = _dayByDaySheet(byDay);
    final cat = _categorySheet(byCat);
    _accountsSheet(accounts);
    if (events != null) _eventsSheet(events);
    if (goals != null) _goalsSheet(goals);
    if (plans != null) _plansSheet(plans);
    _monthOverviewSheet(overview, day, cat, hasEvents: hasEvents, hasGoals: hasGoals, hasPlans: hasPlans);
    _aboutSheet(about, hasEvents: hasEvents, hasGoals: hasGoals, hasPlans: hasPlans);
    return wb.build();
  }

  // ---- Day by Day -----------------------------------------------------------------------------
  ({int first, int last, int labelCol, int spentCol}) _dayByDaySheet(XSheet s) {
    const dateCol = 1, labelCol = 2, incomeCol = 3, spentCol = 4, netCol = 5, runCol = 6;
    s.columnWidths.addAll({0: 2.5, 1: 13, 2: 11, 3: 16, 4: 16, 5: 16, 6: 16, 7: 3});
    _band(s, L['dayTitle'], _subtitle, 6);
    s.set(3, 1, XText(L['dayHelp'], hint));
    const headRow = 4;
    s.rowHeights[headRow] = 24;
    for (final (c, key) in [(dateCol, 'date'), (labelCol, 'day'), (incomeCol, 'income'), (spentCol, 'spent'), (netCol, 'net'), (runCol, 'runningNet')]) {
      s.set(headRow, c, XText(L[key], c <= labelCol ? thHead : thHeadRight));
    }
    final incomeBy = <int, int>{}, spentBy = <int, int>{};
    for (final r in rows) {
      final k = dayKey(r.tx.date);
      switch (r.tx.type) {
        case TxType.income:
          incomeBy[k] = (incomeBy[k] ?? 0) + r.tx.amount;
        case TxType.expense:
          spentBy[k] = (spentBy[k] ?? 0) + r.tx.amount;
        case TxType.transfer:
          spentBy[k] = (spentBy[k] ?? 0) + r.tx.feeMinor;
      }
    }
    final first = headRow + 1;
    var run = 0;
    final spentValues = <num>[];
    final labels = <String>[];
    for (var n = 0; n < days.length; n++) {
      final d = days[n];
      final r = first + n, z = n.isOdd;
      final inc = incomeBy[dayKey(d)] ?? 0, sp = spentBy[dayKey(d)] ?? 0;
      run += inc - sp;
      spentValues.add(_m(sp));
      final label = '${i.weekdayNames[d.weekday - 1]} ${d.day}';
      labels.add(label);
      final dRef = xlsxRef(r, dateCol);
      s.set(r, dateCol, XDate(d, body(fmt: 'yyyy-mm-dd', zebra: z, h: 'left', indent: 1)));
      s.set(r, labelCol, XText(label, body(zebra: z, color: _muted)));
      s.set(r, incomeCol, XFormula(sumAmount(['${tcol('date')},$dRef', '${tcol('type')},"$typeIncome"']), _m(inc), body(fmt: plain2, zebra: z, color: _green)));
      final fee = hasFees ? '+SUMIFS(${tcol('fee')},${tcol('date')},$dRef)' : '';
      s.set(r, spentCol, XFormula('${sumAmount(['${tcol('date')},$dRef', '${tcol('type')},"$typeExpense"'])}$fee', _m(sp), body(fmt: plain2, zebra: z, color: _rose)));
      s.set(r, netCol, XFormula('${xlsxRef(r, incomeCol)}-${xlsxRef(r, spentCol)}', _m(inc - sp), body(fmt: plain2, zebra: z, bold: true)));
      s.set(r, runCol, XFormula(n == 0 ? xlsxRef(r, netCol) : '${xlsxRef(r - 1, runCol)}+${xlsxRef(r, netCol)}', _m(run), body(fmt: plain2, zebra: z, color: _muted)));
    }
    final last = first + days.length - 1;
    final totalRow = last + 1;
    String sum(int c) => 'SUM(${xlsxRef(first, c)}:${xlsxRef(last, c)})';
    s.set(totalRow, dateCol, XText(L['total'], totalStyle()));
    s.set(totalRow, labelCol, XBlank(totalStyle()));
    s.set(totalRow, incomeCol, XFormula(sum(incomeCol), _m(totalIncome), totalStyle(fmt: plain2)));
    s.set(totalRow, spentCol, XFormula(sum(spentCol), _m(totalSpent), totalStyle(fmt: plain2)));
    s.set(totalRow, netCol, XFormula(sum(netCol), _m(totalIncome - totalSpent), totalStyle(fmt: plain2)));
    s.set(totalRow, runCol, XBlank(totalStyle()));
    s.conditionals
      ..add(XConditional('${xlsxRef(first, spentCol)}:${xlsxRef(last, spentCol)}', const [XDataBar(_rose)]))
      ..add(XConditional('${xlsxRef(first, netCol)}:${xlsxRef(totalRow, netCol)}', const [XWhenNegative(fontColor: _rose)]))
      ..add(XConditional('${xlsxRef(first, runCol)}:${xlsxRef(last, runCol)}', const [XWhenNegative(fontColor: _rose)]));
    s.charts.add(XChart(
      kind: XChartKind.column,
      title: L['chartDaily'],
      categoriesRef: xlsxRange(nDayByDay, first, labelCol, last, labelCol),
      categories: labels,
      series: [
        XSeries(name: L['spent'], nameRef: xlsxRange(nDayByDay, headRow, spentCol, headRow, spentCol), valuesRef: xlsxRange(nDayByDay, first, spentCol, last, spentCol), values: spentValues, color: 'F0647E'),
      ],
      legend: false,
      fromRow: 4, fromCol: 8, toRow: 24, toCol: 18,
    ));
    s.freezeRows = headRow + 1;
    s.landscape = true;
    return (first: first, last: last, labelCol: labelCol, spentCol: spentCol);
  }

  // ---- Spending by Category -------------------------------------------------------------------
  ({int first, int count, int nameCol, int spentCol, int shareCol}) _categorySheet(XSheet s) {
    const nameCol = 1, spentCol = 2, shareCol = 3, prevCol = 4, changeCol = 5;
    s.columnWidths.addAll({0: 2.5, 1: 28, 2: 16, 3: 12, 4: 16, 5: 12, 6: 3});
    _band(s, L['catTitle'], _subtitle, 5);
    s.set(3, 1, XText(L['catHelp'], hint));
    final p = prev;

    // Spending: this month's categories, then any that had spending last month and none now.
    final nowBy = spentByCat;
    final names = [
      ...(nowBy.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).map((e) => e.key),
      if (p != null) ...(p.byCat.entries.where((e) => !nowBy.containsKey(e.key)).toList()..sort((a, b) => b.value.compareTo(a.value))).map((e) => e.key),
    ];
    const headRow = 5;
    s.set(headRow - 1, 1, XText(L['catSpendTitle'], sectionHead));
    s.fill(headRow - 1, 1, 5, sectionFill);
    s.rowHeights[headRow - 1] = 26;
    s.rowHeights[headRow] = 24;
    s.set(headRow, nameCol, XText(L['category'], thHead));
    s.set(headRow, spentCol, XText(L['spent'], thHeadRight));
    s.set(headRow, shareCol, XText(L['share'], thHeadCenter));
    s.set(headRow, prevCol, XText(L['prevMonth'], thHeadRight));
    s.set(headRow, changeCol, XText(L['change'], thHeadRight));
    final first = headRow + 1;
    var r = first;
    final fees = hasFees ? rows.fold<int>(0, (t, x) => t + (x.tx.type == TxType.transfer ? x.tx.feeMinor : 0)) : 0;
    final totalRow = first + names.length + (hasFees ? 1 : 0);
    final totalRef = xlsxRef(totalRow, spentCol, absolute: true);
    void shareAndPrev(int row, int now, int? before, bool z) {
      s.set(row, shareCol, XFormula('IF($totalRef=0,0,${xlsxRef(row, spentCol)}/$totalRef)', totalSpent == 0 ? 0 : now / totalSpent, body(fmt: '0%', zebra: z, h: 'center')));
      s.set(row, prevCol, before == null ? XBlank(body(fmt: plain2, zebra: z)) : XNum(_m(before), body(fmt: plain2, zebra: z, color: _muted)));
      s.set(row, changeCol, before == null || before == 0
          ? XBlank(body(fmt: '0%', zebra: z))
          : XFormula('${xlsxRef(row, spentCol)}/${xlsxRef(row, prevCol)}-1', now / before - 1, body(fmt: '0%', zebra: z)));
    }

    for (var n = 0; n < names.length; n++, r++) {
      final z = n.isOdd, name = names[n];
      final now = nowBy[name] ?? 0;
      s.set(r, nameCol, XText(name, body(zebra: z)));
      s.set(r, spentCol, XFormula(sumAmount(['${tcol('type')},"$typeExpense"', '${tcol('category')},${xlsxRef(r, nameCol, absolute: true)}']), _m(now), body(fmt: plain2, zebra: z)));
      shareAndPrev(r, now, p == null ? null : (p.byCat[name] ?? 0), z);
    }
    if (hasFees) {
      final z = names.length.isOdd;
      s.set(r, nameCol, XText(L['transferFees'], body(zebra: z)));
      s.set(r, spentCol, XFormula('SUM(${tcol('fee')})', _m(fees), body(fmt: plain2, zebra: z)));
      shareAndPrev(r, fees, null, z);
      r++;
    }
    s.set(totalRow, nameCol, XText(L['total'], totalStyle()));
    s.set(totalRow, spentCol, XFormula(r > first ? 'SUM(${xlsxRef(first, spentCol)}:${xlsxRef(totalRow - 1, spentCol)})' : '0', _m(totalSpent), totalStyle(fmt: plain2)));
    s.set(totalRow, shareCol, XBlank(totalStyle()));
    s.set(totalRow, prevCol, p == null ? XBlank(totalStyle()) : XNum(_m(p.spent), totalStyle(fmt: plain2)));
    s.set(totalRow, changeCol, p == null || p.spent == 0 ? XBlank(totalStyle()) : XFormula('${xlsxRef(totalRow, spentCol)}/${xlsxRef(totalRow, prevCol)}-1', totalSpent / p.spent - 1, totalStyle(fmt: '0%')));
    if (names.isNotEmpty) {
      s.conditionals
        ..add(XConditional('${xlsxRef(first, shareCol)}:${xlsxRef(first + names.length - 1, shareCol)}', const [XDataBar(_teal)]))
        // Spending that went up by a quarter or more is red; spending that fell is green.
        ..add(XConditional('${xlsxRef(first, changeCol)}:${xlsxRef(totalRow, changeCol)}', const [XWhenGreater(0.25, fontColor: _rose), XWhenNegative(fontColor: _green)]));
      final shown = names.where((n) => (nowBy[n] ?? 0) > 0).take(10).toList();
      if (shown.isNotEmpty) {
        s.charts.add(XChart(
          kind: XChartKind.bar,
          title: L['catSpendTitle'],
          categoriesRef: xlsxRange(nByCategory, first, nameCol, first + shown.length - 1, nameCol),
          categories: shown,
          series: [
            XSeries(name: L['spent'], nameRef: xlsxRange(nByCategory, headRow, spentCol, headRow, spentCol), valuesRef: xlsxRange(nByCategory, first, spentCol, first + shown.length - 1, spentCol), values: [for (final n in shown) _m(nowBy[n]!)], color: '2EC4B6'),
          ],
          legend: false,
          dataLabels: true,
          fromRow: 4, fromCol: 7, toRow: 24, toCol: 15,
        ));
      }
    }

    // Income, below.
    final incomeBy = <String, int>{};
    for (final x in rows) {
      if (x.tx.type == TxType.income) incomeBy[x.category] = (incomeBy[x.category] ?? 0) + x.tx.amount;
    }
    if (incomeBy.isNotEmpty) {
      final entries = incomeBy.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      final head = totalRow + 3;
      s.set(head - 1, 1, XText(L['catIncomeTitle'], sectionHead));
      s.fill(head - 1, 1, 5, sectionFill);
      s.rowHeights[head - 1] = 26;
      s.rowHeights[head] = 24;
      s.set(head, nameCol, XText(L['category'], thHead));
      s.set(head, spentCol, XText(L['income'], thHeadRight));
      s.set(head, shareCol, XText(L['share'], thHeadCenter));
      final f = head + 1;
      final incTotalRow = f + entries.length;
      final incTotal = xlsxRef(incTotalRow, spentCol, absolute: true);
      for (var n = 0; n < entries.length; n++) {
        final rr = f + n, z = n.isOdd, e = entries[n];
        s.set(rr, nameCol, XText(e.key, body(zebra: z)));
        s.set(rr, spentCol, XFormula(sumAmount(['${tcol('type')},"$typeIncome"', '${tcol('category')},${xlsxRef(rr, nameCol, absolute: true)}']), _m(e.value), body(fmt: plain2, zebra: z, color: _green)));
        s.set(rr, shareCol, XFormula('IF($incTotal=0,0,${xlsxRef(rr, spentCol)}/$incTotal)', totalIncome == 0 ? 0 : e.value / totalIncome, body(fmt: '0%', zebra: z, h: 'center')));
      }
      s.set(incTotalRow, nameCol, XText(L['total'], totalStyle()));
      s.set(incTotalRow, spentCol, XFormula('SUM(${xlsxRef(f, spentCol)}:${xlsxRef(incTotalRow - 1, spentCol)})', _m(totalIncome), totalStyle(fmt: plain2)));
      s.set(incTotalRow, shareCol, XBlank(totalStyle()));
      s.conditionals.add(XConditional('${xlsxRef(f, shareCol)}:${xlsxRef(incTotalRow - 1, shareCol)}', const [XDataBar(_green)]));
    }
    s.freezeRows = headRow + 1;
    s.landscape = true;
    return (first: first, count: names.length, nameCol: nameCol, spentCol: spentCol, shareCol: shareCol);
  }

  // ---- Overview of one month ------------------------------------------------------------------
  void _monthOverviewSheet(
    XSheet s,
    ({int first, int last, int labelCol, int spentCol}) day,
    ({int first, int count, int nameCol, int spentCol, int shareCol}) cat, {
    required bool hasEvents,
    required bool hasGoals,
    required bool hasPlans,
  }) {
    s.columnWidths[0] = 2.5;
    for (var k = 1; k <= 12; k++) {
      s.columnWidths[k] = 12.5;
    }
    s.columnWidths[13] = 2.5;
    final range = period!;
    String ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    s.rowHeights[0] = 40;
    s.rowHeights[1] = 22;
    s.rowHeights[2] = 8;
    s.fill(0, 0, 13, bandFill);
    s.fill(1, 0, 13, bandFill);
    s.set(0, 1, XText('${i.appName}  ·  ${L['ovTitle']}', bandTitle));
    s.merge(0, 1, 0, 12);
    s.set(1, 1, XText('${i.scopeLabel}  ·  ${ymd(range.start)} → ${ymd(range.end.subtract(const Duration(days: 1)))}  ·  ${i.currencyCode}', bandSub));
    s.merge(1, 1, 1, 12);

    void tile(int row, int colStart, String label, XCell value, XCell sub, {String accent = _teal}) {
      final lab = _st(size: 9, bold: true, color: _muted, fill: _tealTint, top: XEdge('thick', accent), indent: 1);
      s.rowHeights[row] = 20;
      s.rowHeights[row + 1] = 34;
      s.rowHeights[row + 2] = 20;
      s.set(row, colStart, XText(label.toUpperCase(), lab));
      s.fill(row, colStart, colStart + 2, _st(fill: _tealTint, top: XEdge('thick', accent)));
      s.merge(row, colStart, row, colStart + 2);
      s.set(row + 1, colStart, value);
      s.fill(row + 1, colStart, colStart + 2, _st(fill: _tealTint));
      s.merge(row + 1, colStart, row + 1, colStart + 2);
      s.set(row + 2, colStart, sub);
      s.fill(row + 2, colStart, colStart + 2, _st(fill: _tealTint));
      s.merge(row + 2, colStart, row + 2, colStart + 2);
    }

    XStyle big(String fmt, {String color = _ink}) => _st(size: 22, bold: true, color: color, fill: _tealTint, fmt: fmt, h: 'left', indent: 1);
    XStyle bigText() => _st(size: 22, bold: true, fill: _tealTint, h: 'left', indent: 1);
    XStyle subStyle() => _st(size: 9, color: _muted, fill: _tealTint, indent: 1, h: 'left');
    XStyle subNum(String fmt) => _st(size: 9, color: _muted, fill: _tealTint, fmt: fmt, h: 'left', indent: 1);

    final totalNet = totalIncome - totalSpent;
    final incomeF = sumAmount(['${tcol('type')},"$typeIncome"']);
    final spentF = '${sumAmount(['${tcol('type')},"$typeExpense"'])}${hasFees ? '+SUM(${tcol('fee')})' : ''}';
    const r1 = 3, r2 = 7;
    final incomeRef = xlsxRef(r1 + 1, 1), spentRef = xlsxRef(r1 + 1, 4), netRef = xlsxRef(r1 + 1, 7);
    final p = prev;
    tile(r1, 1, L['kpiIncome'], XFormula(incomeF, _m(totalIncome), big(sym0, color: _green)), XText(_versus(totalIncome, p?.income ?? 0) ?? L['subIncome'], subStyle()), accent: _green);
    tile(r1, 4, L['kpiSpent'], XFormula(spentF, _m(totalSpent), big(sym0, color: _rose)), XText(_versus(totalSpent, p?.spent ?? 0) ?? L['subSpent'], subStyle()), accent: _rose);
    tile(r1, 7, L['kpiNet'], XFormula('$incomeRef-$spentRef', _m(totalNet), big(sym0, color: totalNet < 0 ? _rose : _ink)), XText(L['subNet'], subStyle()));
    final rate = totalIncome == 0 ? 0.0 : totalNet / totalIncome;
    tile(r1, 10, L['kpiRate'], XFormula('IF($incomeRef=0,0,$netRef/$incomeRef)', rate, big('0.0%')), XText(L['subRate'], subStyle()));

    final spentRange = xlsxRange(nDayByDay, day.first, day.spentCol, day.last, day.spentCol);
    final labelRange = xlsxRange(nDayByDay, day.first, day.labelCol, day.last, day.labelCol);
    var bigDay = days.first;
    var bigSpent = -1;
    final byDay = <int, int>{};
    for (final x in rows) {
      final amt = x.tx.type == TxType.expense ? x.tx.amount : (x.tx.type == TxType.transfer ? x.tx.feeMinor : 0);
      if (amt > 0) byDay[dayKey(x.tx.date)] = (byDay[dayKey(x.tx.date)] ?? 0) + amt;
    }
    for (final d in days) {
      final v = byDay[dayKey(d)] ?? 0;
      if (v > bigSpent) {
        bigSpent = v;
        bigDay = d;
      }
    }
    final topFirst = cat.first;
    final hasTop = cat.count > 0 && spentByCat.isNotEmpty;
    final topCats = spentByCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    String catSheetRef(int c) => "${q(nByCategory)}!${xlsxRef(topFirst, c, absolute: true)}";
    tile(r2, 1, L['kpiEntries'], XFormula('COUNT(${tcol('date')})', rows.length, big('#,##0')), XText('${ymd(range.start)} → ${ymd(range.end.subtract(const Duration(days: 1)))}', subStyle()));
    tile(r2, 4, L['kpiAvgDay'], XFormula('IFERROR($spentRef/$daysCounted,0)', _m((totalSpent / daysCounted).round()), big(sym0)), XText(L['subAvgDay'], subStyle()));
    tile(r2, 7, L['kpiBiggestDay'], XFormula('INDEX($labelRange,MATCH(MAX($spentRange),$spentRange,0))', '${i.weekdayNames[bigDay.weekday - 1]} ${bigDay.day}', bigText()),
        XFormula('MAX($spentRange)', _m(bigSpent < 0 ? 0 : bigSpent), subNum(sym0)));
    tile(r2, 10, L['kpiTopCategory'], hasTop ? XFormula(catSheetRef(cat.nameCol), topCats.first.key, bigText()) : XText('—', bigText()),
        hasTop
            ? XFormula('TEXT(${catSheetRef(cat.shareCol)},"0%")&" ${esc(L['subOfSpending'])}"', '${(totalSpent == 0 ? 0 : topCats.first.value / totalSpent * 100).round()}% ${L['subOfSpending']}', subStyle())
            : XBlank(subStyle()));
    s.rowHeights[6] = 12;
    s.rowHeights[10] = 12;

    // ---- charts (read from the Day by Day and Spending by Category sheets) ----
    s.set(11, 1, XText(L['chartDaily'], sectionHead));
    s.fill(11, 1, 6, sectionFill);
    s.set(11, 7, XText(L['chartTop'], sectionHead));
    s.fill(11, 7, 12, sectionFill);
    s.rowHeights[11] = 26;
    s.charts.add(XChart(
      kind: XChartKind.column,
      title: '',
      categoriesRef: labelRange,
      categories: [for (final d in days) '${i.weekdayNames[d.weekday - 1]} ${d.day}'],
      series: [
        XSeries(name: L['spent'], nameRef: xlsxRange(nDayByDay, 4, day.spentCol, 4, day.spentCol), valuesRef: spentRange, values: [for (final d in days) _m(byDay[dayKey(d)] ?? 0)], color: 'F0647E'),
      ],
      legend: false,
      fromRow: 12, fromCol: 1, toRow: 29, toCol: 7,
    ));
    final shown = topCats.take(8).toList();
    if (shown.isNotEmpty) {
      s.charts.add(XChart(
        kind: XChartKind.bar,
        title: '',
        categoriesRef: xlsxRange(nByCategory, topFirst, cat.nameCol, topFirst + shown.length - 1, cat.nameCol),
        categories: [for (final e in shown) e.key],
        series: [
          XSeries(name: L['spent'], nameRef: xlsxRange(nByCategory, 5, cat.spentCol, 5, cat.spentCol), valuesRef: xlsxRange(nByCategory, topFirst, cat.spentCol, topFirst + shown.length - 1, cat.spentCol), values: [for (final e in shown) _m(e.value)], color: '2EC4B6'),
        ],
        legend: false,
        dataLabels: true,
        fromRow: 12, fromCol: 7, toRow: 29, toCol: 13,
      ));
    }

    // ---- net worth and jump links, on the right; plans on the left ----
    const head = 31;
    s.set(head - 1, 7, XText(L['kpiNetWorth'], sectionHead));
    s.fill(head - 1, 7, 12, sectionFill);
    s.rowHeights[head - 1] = 26;
    s.set(head, 7, XFormula("${q(nAccounts)}!${xlsxRef(5 + i.accounts.length, 8, absolute: true)}", _m(_netWorth), _st(size: 22, bold: true, fmt: sym0, h: 'left', indent: 1, color: _netWorth < 0 ? _rose : _ink)));
    s.merge(head, 7, head, 9);
    s.rowHeights[head] = 34;
    s.set(head + 1, 7, XText(L['subNetWorth'], _st(size: 9, color: _muted, h: 'left', indent: 1)));
    final jumpHead = head + 3;
    s.set(jumpHead, 7, XText(L['jumpTo'], _st(bold: true, size: 11, bottom: const XEdge('thin', _line))));
    s.fill(jumpHead, 7, 12, _st(bottom: const XEdge('thin', _line)));
    final links = <(String, String)>[
      (nBudget, L['dBudgetMonth']),
      (nByCategory, L['dByCategory']),
      (nDayByDay, L['dDayByDay']),
      (nAccounts, L['dAccounts']),
      if (hasEvents) (nEvents, L['dEvents']),
      if (hasGoals) (nGoals, L['dGoals']),
      if (hasPlans) (nPlans, L['dPlans']),
      (nTx, L['dTransactions']),
      (nAbout, L['abTitle']),
    ];
    var lr = jumpHead + 1;
    for (final (sheet, desc) in links) {
      s.set(lr, 7, XText(sheet, _st(bold: true, color: _tealDark, size: 10, h: 'left', indent: 1)));
      s.merge(lr, 7, lr, 8);
      s.links.add(XLink(xlsxRef(lr, 7), sheet, sheet));
      s.set(lr, 9, XText(desc, _st(size: 9, color: _muted, h: 'left')));
      lr++;
    }
    var footer = lr + 1;
    if (hasPlans) {
      final end = _plansBlock(s, head - 1, 1);
      if (end + 1 > footer) footer = end + 1;
    }
    s.set(footer, 1, XText('${L['abMade']} ${i.appName}  ·  ${ymd(i.generatedAt)}', hint));
    s.landscape = true;
    s.zoom = 100;
  }

  // =============================================================================================
  // About
  // =============================================================================================
  void _aboutSheet(XSheet s, {required bool hasEvents, required bool hasGoals, bool hasPlans = false}) {
    s.columnWidths.addAll({0: 2.5, 1: 30, 2: 90});
    _band(s, L['abTitle'], '${L['abMade']} ${i.appName}  ·  ${i.generatedAt.year}-${i.generatedAt.month.toString().padLeft(2, '0')}-${i.generatedAt.day.toString().padLeft(2, '0')}', 2);
    var r = 3;
    s.set(r, 1, XText(L['abSheets'], sectionHead));
    s.fill(r, 1, 2, sectionFill);
    s.rowHeights[r] = 26;
    r++;
    final list = i.monthly
        ? <(String, String)>[
            (nOverview, L['dOverview']),
            (nBudget, L['dBudgetMonth']),
            (nByCategory, L['dByCategory']),
            (nDayByDay, L['dDayByDay']),
            (nAccounts, L['dAccounts']),
            if (hasEvents) (nEvents, L['dEvents']),
            if (hasGoals) (nGoals, L['dGoals']),
            if (hasPlans) (nPlans, L['dPlans']),
            (nTx, L['dTransactions']),
          ]
        : <(String, String)>[
      (nOverview, L['dOverview']),
      (nInsights, L['dInsights']),
      (nBudget, L['dBudget']),
      (nByMonth, L['dByMonth']),
      (nDaily, L['dDaily']),
      (nCash, L['dCashFlow']),
      (nAccounts, L['dAccounts']),
      if (hasEvents) (nEvents, L['dEvents']),
      if (hasGoals) (nGoals, L['dGoals']),
      if (hasPlans) (nPlans, L['dPlans']),
      (nTx, L['dTransactions']),
    ];
    for (final (sheet, desc) in list) {
      s.set(r, 1, XText(sheet, _st(bold: true, color: _tealDark, indent: 1, h: 'left')));
      s.links.add(XLink(xlsxRef(r, 1), sheet, sheet));
      s.set(r, 2, XText(desc, _st(color: _ink, h: 'left')));
      r++;
    }
    r++;
    s.set(r, 1, XText(L['abColours'], sectionHead));
    s.fill(r, 1, 2, sectionFill);
    s.rowHeights[r] = 26;
    r++;
    s.set(r, 1, XText('1,500.00', input(plain2).copyWith(h: 'center')));
    s.set(r, 2, XText(L['abAmber'], _st(h: 'left')));
    r += 2;
    for (final line in [L['abLive'], L['abTx'], if (i.monthly) L['abMonthOnly'] else L['abPickers'], L['abMonthStart']]) {
      s.set(r, 1, XText('•', _st(h: 'right', color: _teal, bold: true)));
      s.set(r, 2, XText(line, _st(h: 'left')));
      s.rowHeights[r] = 24;
      r++;
    }
  }
}
