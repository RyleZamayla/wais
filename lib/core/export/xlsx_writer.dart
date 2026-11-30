import 'dart:convert';

import 'package:archive/archive.dart';

/// A small writer for .xlsx workbooks (Office Open XML), made for the app's own export.
///
/// It covers what a presentable workbook needs and the `excel` package cannot do: styles and number
/// formats, column widths, merged cells, frozen panes, filters, drop-down lists, data bars, colour
/// scales, hyperlinks between sheets, formulas that carry their last value (so previews that do not
/// calculate still show numbers), and column / bar charts.
///
/// Rows and columns are 0-based everywhere in this API (row 0 is Excel's row 1).

/// A column letter: 0 -> A, 25 -> Z, 26 -> AA.
String xlsxColumn(int col) {
  var n = col + 1;
  final out = StringBuffer();
  final letters = <String>[];
  while (n > 0) {
    final r = (n - 1) % 26;
    letters.add(String.fromCharCode(65 + r));
    n = (n - 1) ~/ 26;
  }
  out.writeAll(letters.reversed);
  return out.toString();
}

/// "B3" for row 2, column 1. [absolute] gives "$B$3".
String xlsxRef(int row, int col, {bool absolute = false}) =>
    absolute ? '\$${xlsxColumn(col)}\$${row + 1}' : '${xlsxColumn(col)}${row + 1}';

/// A reference to a range on a sheet, as used in formulas and charts: 'Sheet name'!$B$2:$B$9.
String xlsxRange(String sheet, int row1, int col1, int row2, int col2) =>
    "'${sheet.replaceAll("'", "''")}'!${xlsxRef(row1, col1, absolute: true)}:${xlsxRef(row2, col2, absolute: true)}";

/// One side of a cell border.
class XEdge {
  const XEdge(this.style, this.color);
  final String style; // thin, medium, thick, hair
  final String color; // ARGB, e.g. FFDDE5EC
  @override
  String toString() => '$style:$color';
}

/// How a cell looks. Colours are ARGB hex strings ("FF2EC4B6").
class XStyle {
  const XStyle({
    this.bold = false,
    this.italic = false,
    this.size = 11,
    this.color = 'FF1B2733',
    this.fill,
    this.numFmt,
    this.h,
    this.v = 'center',
    this.wrap = false,
    this.indent = 0,
    this.top,
    this.bottom,
    this.left,
    this.right,
  });
  final bool bold, italic, wrap;
  final double size;
  final String color;
  final String? fill, numFmt, h; // h: left, center, right
  final String v; // top, center, bottom
  final int indent;
  final XEdge? top, bottom, left, right;

  XStyle copyWith({bool? bold, double? size, String? color, String? fill, String? numFmt, String? h, bool? wrap, int? indent, XEdge? top, XEdge? bottom}) => XStyle(
        bold: bold ?? this.bold,
        italic: italic,
        size: size ?? this.size,
        color: color ?? this.color,
        fill: fill ?? this.fill,
        numFmt: numFmt ?? this.numFmt,
        h: h ?? this.h,
        v: v,
        wrap: wrap ?? this.wrap,
        indent: indent ?? this.indent,
        top: top ?? this.top,
        bottom: bottom ?? this.bottom,
        left: left,
        right: right,
      );

  String get key => '$bold|$italic|$size|$color|$fill|$numFmt|$h|$v|$wrap|$indent|$top|$bottom|$left|$right';
}

sealed class XCell {
  const XCell(this.style);
  final XStyle? style;
}

class XText extends XCell {
  const XText(this.text, [super.style]);
  final String text;
}

class XNum extends XCell {
  const XNum(this.value, [super.style]);
  final num value;
}

/// A date, shown with the cell's number format (use something like `yyyy-mm-dd`).
class XDate extends XCell {
  const XDate(this.date, [super.style]);
  final DateTime date;
}

/// A formula (without the leading "="). [cached] is the value it gives (a number or text), kept in
/// the file so viewers that do not calculate formulas still show it. Excel recalculates on open.
class XFormula extends XCell {
  const XFormula(this.formula, this.cached, [super.style]);
  final String formula;
  final Object? cached;
}

/// An empty cell that only carries a style (a fill, a border).
class XBlank extends XCell {
  const XBlank(super.style);
}

/// Something that changes how cells look depending on their value.
sealed class XRule {
  const XRule();
}

/// A bar inside the cell, as long as the value is (0 to [max]).
class XDataBar extends XRule {
  const XDataBar(this.color, {this.max = 1});
  final String color;
  final num max;
}

/// Shades cells from [low] (smallest value) to [high] (largest).
class XColorScale extends XRule {
  const XColorScale(this.low, this.high);
  final String low, high;
}

/// Looks different when the cell equals [text].
class XWhenText extends XRule {
  const XWhenText(this.text, {this.fontColor, this.fillColor, this.bold = true});
  final String text;
  final String? fontColor, fillColor;
  final bool bold;
}

/// Looks different when the number is below zero.
class XWhenNegative extends XRule {
  const XWhenNegative({this.fontColor, this.fillColor});
  final String? fontColor, fillColor;
}

/// Looks different when the number is above [value].
class XWhenGreater extends XRule {
  const XWhenGreater(this.value, {this.fontColor, this.fillColor});
  final num value;
  final String? fontColor, fillColor;
}

class XConditional {
  const XConditional(this.range, this.rules);
  final String range; // "F12:F30"
  final List<XRule> rules;
}

class XListValidation {
  const XListValidation(this.cell, this.source, {this.prompt});
  final String cell; // "C4"
  final String source; // a range reference: 'Cash Flow'!$B$5:$B$64
  final String? prompt;
}

class XLink {
  const XLink(this.cell, this.sheet, this.display);
  final String cell; // "H34"
  final String sheet; // the sheet to jump to
  final String display;
}

enum XChartKind { column, bar, line }

class XSeries {
  const XSeries({required this.name, required this.nameRef, required this.valuesRef, required this.values, required this.color});
  final String name, nameRef, valuesRef;
  final List<num> values;
  final String color; // RGB, e.g. 2EC4B6 (no alpha)
}

/// A chart on a sheet, between two cells. Values come from cell ranges; the numbers are also kept
/// in the chart so previews that do not calculate still draw it.
class XChart {
  const XChart({
    required this.kind,
    required this.title,
    required this.categoriesRef,
    required this.categories,
    required this.series,
    required this.fromRow,
    required this.fromCol,
    required this.toRow,
    required this.toCol,
    this.legend = true,
    this.dataLabels = false,
    this.numberFormat = '#,##0',
  });
  final XChartKind kind;
  final String title, categoriesRef, numberFormat;
  final List<String> categories;
  final List<XSeries> series;
  final int fromRow, fromCol, toRow, toCol;
  final bool legend, dataLabels;
}

class XSheet {
  XSheet(this.name, {this.tabColor, this.showGridLines = true});
  final String name;
  final String? tabColor; // RGB or ARGB
  final bool showGridLines;

  final Map<int, Map<int, XCell>> _cells = {};
  final Map<int, double> columnWidths = {};
  final Map<int, double> rowHeights = {};
  final List<String> merges = [];
  final List<XConditional> conditionals = [];
  final List<XListValidation> validations = [];
  final List<XLink> links = [];
  final List<XChart> charts = [];

  /// Helper columns and rows that formulas use but that are not worth looking at.
  final Set<int> hiddenColumns = {}, hiddenRows = {};
  int freezeRows = 0, freezeCols = 0;
  String? autoFilter; // "A1:K500"
  bool landscape = false;

  /// Zoom in percent.
  int zoom = 100;

  void set(int row, int col, XCell cell) => (_cells[row] ??= {})[col] = cell;
  void text(int row, int col, String text, [XStyle? style]) => set(row, col, XText(text, style));
  void number(int row, int col, num value, [XStyle? style]) => set(row, col, XNum(value, style));
  void formula(int row, int col, String formula, Object? cached, [XStyle? style]) => set(row, col, XFormula(formula, cached, style));
  void blank(int row, int col, XStyle style) => set(row, col, XBlank(style));
  XCell? cellAt(int row, int col) => _cells[row]?[col];

  /// Gives every cell from [col1] to [col2] on [row] the style (keeping cells that already exist).
  void fill(int row, int col1, int col2, XStyle style) {
    for (var c = col1; c <= col2; c++) {
      if (cellAt(row, c) == null) blank(row, c, style);
    }
  }

  void merge(int row1, int col1, int row2, int col2) => merges.add('${xlsxRef(row1, col1)}:${xlsxRef(row2, col2)}');
}

class XWorkbook {
  final List<XSheet> sheets = [];

  XSheet addSheet(String name, {String? tabColor, bool showGridLines = true}) {
    final s = XSheet(name, tabColor: tabColor, showGridLines: showGridLines);
    sheets.add(s);
    return s;
  }

  // ---- registries filled while writing ----
  final _strings = <String, int>{};
  final _stringList = <String>[];
  final _styles = <String, int>{};
  final _styleList = <XStyle>[];
  final _numFmts = <String, int>{};
  final _dxfs = <String>[];

  int _stringId(String s) => _strings.putIfAbsent(s, () {
        _stringList.add(s);
        return _stringList.length - 1;
      });

  int _styleId(XStyle? style) {
    final s = style ?? const XStyle();
    return _styles.putIfAbsent(s.key, () {
      _styleList.add(s);
      return _styleList.length; // 0 is the plain default style written first
    });
  }

  int _numFmtId(String? code) {
    if (code == null || code == 'General') return 0;
    return switch (code) {
      '0' => 1,
      '0.00' => 2,
      '#,##0' => 3,
      '#,##0.00' => 4,
      '0%' => 9,
      '0.00%' => 10,
      _ => _numFmts.putIfAbsent(code, () => 164 + _numFmts.length),
    };
  }

  int _dxf(String xml) {
    final i = _dxfs.indexOf(xml);
    if (i >= 0) return i;
    _dxfs.add(xml);
    return _dxfs.length - 1;
  }

  /// The finished file.
  List<int> build() {
    _strings.clear();
    _stringList.clear();
    _styles.clear();
    _styleList.clear();
    _numFmts.clear();
    _dxfs.clear();

    final archive = Archive();
    void add(String path, String content) {
      final bytes = utf8.encode(content);
      archive.addFile(ArchiveFile(path, bytes.length, bytes));
    }

    // Sheets first, so the registries (strings, styles, formats) are complete.
    final sheetXml = <String>[];
    var chartNo = 0, drawingNo = 0;
    final drawings = <int, (String, List<(int, XChart)>)>{}; // sheet index -> drawing
    for (var i = 0; i < sheets.length; i++) {
      final s = sheets[i];
      final charts = <(int, XChart)>[];
      for (final c in s.charts) {
        charts.add((++chartNo, c));
      }
      if (charts.isNotEmpty) drawings[i] = ('drawing${++drawingNo}', charts);
      sheetXml.add(_sheetXml(s, i == 0, hasDrawing: charts.isNotEmpty));
    }

    final overrides = StringBuffer();
    for (var i = 0; i < sheets.length; i++) {
      overrides.write('<Override PartName="/xl/worksheets/sheet${i + 1}.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>');
    }
    for (final d in drawings.values) {
      overrides.write('<Override PartName="/xl/drawings/${d.$1}.xml" ContentType="application/vnd.openxmlformats-officedocument.drawing+xml"/>');
      for (final c in d.$2) {
        overrides.write('<Override PartName="/xl/charts/chart${c.$1}.xml" ContentType="application/vnd.openxmlformats-officedocument.drawingml.chart+xml"/>');
      }
    }
    add(
      '[Content_Types].xml',
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
      '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
      '<Override PartName="/xl/sharedStrings.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sharedStrings+xml"/>'
      '$overrides</Types>',
    );
    add(
      '_rels/.rels',
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
      '</Relationships>',
    );

    final sheetsTag = StringBuffer(), relTag = StringBuffer();
    for (var i = 0; i < sheets.length; i++) {
      sheetsTag.write('<sheet name="${_esc(sheets[i].name)}" sheetId="${i + 1}" r:id="rId${i + 1}"/>');
      relTag.write('<Relationship Id="rId${i + 1}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet${i + 1}.xml"/>');
    }
    final n = sheets.length;
    add(
      'xl/workbook.xml',
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
      '<bookViews><workbookView xWindow="0" yWindow="0" windowWidth="28800" windowHeight="17000" activeTab="0"/></bookViews>'
      '<sheets>$sheetsTag</sheets><calcPr calcId="191029" fullCalcOnLoad="1"/></workbook>',
    );
    add(
      'xl/_rels/workbook.xml.rels',
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">$relTag'
      '<Relationship Id="rId${n + 1}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
      '<Relationship Id="rId${n + 2}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/sharedStrings" Target="sharedStrings.xml"/>'
      '</Relationships>',
    );

    for (var i = 0; i < sheets.length; i++) {
      add('xl/worksheets/sheet${i + 1}.xml', sheetXml[i]);
      final d = drawings[i];
      if (d != null) {
        add(
          'xl/worksheets/_rels/sheet${i + 1}.xml.rels',
          '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
          '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
          '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/drawing" Target="../drawings/${d.$1}.xml"/>'
          '</Relationships>',
        );
        final anchors = StringBuffer(), rels = StringBuffer();
        var k = 0;
        for (final c in d.$2) {
          k++;
          rels.write('<Relationship Id="rId$k" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/chart" Target="../charts/chart${c.$1}.xml"/>');
          anchors.write(_anchorXml(c.$2, k));
          add('xl/charts/chart${c.$1}.xml', _chartXml(c.$2));
        }
        add(
          'xl/drawings/${d.$1}.xml',
          '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
          '<xdr:wsDr xmlns:xdr="http://schemas.openxmlformats.org/drawingml/2006/spreadsheetDrawing" xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main">$anchors</xdr:wsDr>',
        );
        add(
          'xl/drawings/_rels/${d.$1}.xml.rels',
          '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
          '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">$rels</Relationships>',
        );
      }
    }

    add('xl/styles.xml', _stylesXml());
    add('xl/sharedStrings.xml', _sharedStringsXml());
    return ZipEncoder().encode(archive)!;
  }

  // ---------------------------------------------------------------------------------------------

  String _sheetXml(XSheet s, bool selected, {required bool hasDrawing}) {
    final b = StringBuffer('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">');
    final tab = s.tabColor == null ? '' : '<tabColor rgb="${_argb(s.tabColor!)}"/>';
    final fit = s.landscape ? '<pageSetUpPr fitToPage="1"/>' : '';
    b.write('<sheetPr>$tab$fit</sheetPr>');

    // Size of the used area.
    var maxRow = 0, maxCol = 0;
    for (final r in s._cells.entries) {
      if (r.key > maxRow) maxRow = r.key;
      for (final c in r.value.keys) {
        if (c > maxCol) maxCol = c;
      }
    }
    b.write('<dimension ref="A1:${xlsxRef(maxRow, maxCol)}"/>');

    b.write('<sheetViews><sheetView ${selected ? 'tabSelected="1" ' : ''}${s.showGridLines ? '' : 'showGridLines="0" '}zoomScale="${s.zoom}" zoomScaleNormal="${s.zoom}" workbookViewId="0">');
    if (s.freezeRows > 0 || s.freezeCols > 0) {
      final top = xlsxRef(s.freezeRows, s.freezeCols);
      final pane = s.freezeRows > 0 && s.freezeCols > 0 ? 'bottomRight' : (s.freezeRows > 0 ? 'bottomLeft' : 'topRight');
      b.write('<pane ${s.freezeCols > 0 ? 'xSplit="${s.freezeCols}" ' : ''}${s.freezeRows > 0 ? 'ySplit="${s.freezeRows}" ' : ''}topLeftCell="$top" activePane="$pane" state="frozen"/>'
          '<selection pane="$pane" activeCell="$top" sqref="$top"/>');
    }
    b.write('</sheetView></sheetViews><sheetFormatPr defaultRowHeight="15"/>');

    if (s.columnWidths.isNotEmpty) {
      b.write('<cols>');
      for (final c in s.columnWidths.keys.toList()..sort()) {
        b.write('<col min="${c + 1}" max="${c + 1}" width="${s.columnWidths[c]}" customWidth="1"${s.hiddenColumns.contains(c) ? ' hidden="1"' : ''}/>');
      }
      b.write('</cols>');
    }

    b.write('<sheetData>');
    final rows = {...s._cells.keys, ...s.rowHeights.keys, ...s.hiddenRows}.toList()..sort();
    for (final r in rows) {
      final h = s.rowHeights[r];
      b.write('<row r="${r + 1}"${h == null ? '' : ' ht="$h" customHeight="1"'}${s.hiddenRows.contains(r) ? ' hidden="1"' : ''}>');
      final cells = s._cells[r];
      if (cells != null) {
        for (final c in cells.keys.toList()..sort()) {
          _cellXml(b, r, c, cells[c]!);
        }
      }
      b.write('</row>');
    }
    b.write('</sheetData>');

    if (s.autoFilter != null) b.write('<autoFilter ref="${s.autoFilter}"/>');
    if (s.merges.isNotEmpty) {
      b.write('<mergeCells count="${s.merges.length}">');
      for (final m in s.merges) {
        b.write('<mergeCell ref="$m"/>');
      }
      b.write('</mergeCells>');
    }

    var priority = 1;
    for (final cf in s.conditionals) {
      b.write('<conditionalFormatting sqref="${cf.range}">');
      for (final rule in cf.rules) {
        switch (rule) {
          case XDataBar():
            b.write('<cfRule type="dataBar" priority="${priority++}"><dataBar><cfvo type="num" val="0"/><cfvo type="num" val="${rule.max}"/><color rgb="${_argb(rule.color)}"/></dataBar></cfRule>');
          case XColorScale():
            b.write('<cfRule type="colorScale" priority="${priority++}"><colorScale><cfvo type="min"/><cfvo type="max"/><color rgb="${_argb(rule.low)}"/><color rgb="${_argb(rule.high)}"/></colorScale></cfRule>');
          case XWhenText():
            final id = _dxf(_dxfXml(rule.fontColor, rule.fillColor, rule.bold));
            b.write('<cfRule type="cellIs" dxfId="$id" priority="${priority++}" operator="equal"><formula>"${_esc(rule.text.replaceAll('"', '""'))}"</formula></cfRule>');
          case XWhenNegative():
            final id = _dxf(_dxfXml(rule.fontColor, rule.fillColor, false));
            b.write('<cfRule type="cellIs" dxfId="$id" priority="${priority++}" operator="lessThan"><formula>0</formula></cfRule>');
          case XWhenGreater():
            final id = _dxf(_dxfXml(rule.fontColor, rule.fillColor, false));
            b.write('<cfRule type="cellIs" dxfId="$id" priority="${priority++}" operator="greaterThan"><formula>${rule.value}</formula></cfRule>');
        }
      }
      b.write('</conditionalFormatting>');
    }

    if (s.validations.isNotEmpty) {
      b.write('<dataValidations count="${s.validations.length}">');
      for (final v in s.validations) {
        final prompt = v.prompt == null ? '' : ' promptTitle="" prompt="${_esc(v.prompt!)}"';
        b.write('<dataValidation type="list" allowBlank="0" showInputMessage="${v.prompt == null ? 0 : 1}" showErrorMessage="1" sqref="${v.cell}"$prompt><formula1>${_esc(v.source)}</formula1></dataValidation>');
      }
      b.write('</dataValidations>');
    }

    if (s.links.isNotEmpty) {
      b.write('<hyperlinks>');
      for (final l in s.links) {
        b.write('<hyperlink ref="${l.cell}" location="\'${_esc(l.sheet.replaceAll("'", "''"))}\'!A1" display="${_esc(l.display)}"/>');
      }
      b.write('</hyperlinks>');
    }

    b.write('<pageMargins left="0.5" right="0.5" top="0.6" bottom="0.6" header="0.3" footer="0.3"/>');
    if (s.landscape) b.write('<pageSetup orientation="landscape" fitToWidth="1" fitToHeight="0"/>');
    if (hasDrawing) b.write('<drawing r:id="rId1"/>');
    b.write('</worksheet>');
    return b.toString();
  }

  void _cellXml(StringBuffer b, int r, int c, XCell cell) {
    final ref = xlsxRef(r, c);
    final style = _styleId(cell.style);
    switch (cell) {
      case XText():
        if (cell.text.isEmpty) {
          b.write('<c r="$ref" s="$style"/>');
        } else {
          b.write('<c r="$ref" s="$style" t="s"><v>${_stringId(cell.text)}</v></c>');
        }
      case XNum():
        b.write('<c r="$ref" s="$style"><v>${_num(cell.value)}</v></c>');
      case XDate():
        b.write('<c r="$ref" s="$style"><v>${_serial(cell.date)}</v></c>');
      case XBlank():
        b.write('<c r="$ref" s="$style"/>');
      case XFormula():
        final f = _esc(cell.formula);
        final v = cell.cached;
        if (v is num) {
          b.write('<c r="$ref" s="$style"><f>$f</f><v>${_num(v)}</v></c>');
        } else if (v is String) {
          b.write('<c r="$ref" s="$style" t="str"><f>$f</f><v>${_esc(v)}</v></c>');
        } else {
          b.write('<c r="$ref" s="$style"><f>$f</f></c>');
        }
    }
  }

  String _stylesXml() {
    // Registries are complete once every sheet has been written.
    final fonts = <String>[], fills = <String>[], borders = <String>[];
    final fontIds = <String, int>{}, fillIds = <String, int>{}, borderIds = <String, int>{};
    int font(XStyle s) {
      final x = '<font>${s.bold ? '<b/>' : ''}${s.italic ? '<i/>' : ''}<sz val="${s.size}"/><color rgb="${_argb(s.color)}"/><name val="Calibri"/><family val="2"/></font>';
      return fontIds.putIfAbsent(x, () {
        fonts.add(x);
        return fonts.length - 1;
      });
    }

    int fill(String? color) {
      if (color == null) return 0;
      final x = '<fill><patternFill patternType="solid"><fgColor rgb="${_argb(color)}"/><bgColor indexed="64"/></patternFill></fill>';
      return fillIds.putIfAbsent(x, () {
        fills.add(x);
        return fills.length + 1; // after the two required default fills
      });
    }

    int border(XStyle s) {
      if (s.top == null && s.bottom == null && s.left == null && s.right == null) return 0;
      String edge(String tag, XEdge? e) => e == null ? '<$tag/>' : '<$tag style="${e.style}"><color rgb="${_argb(e.color)}"/></$tag>';
      final x = '<border>${edge('left', s.left)}${edge('right', s.right)}${edge('top', s.top)}${edge('bottom', s.bottom)}<diagonal/></border>';
      return borderIds.putIfAbsent(x, () {
        borders.add(x);
        return borders.length; // after the default empty border
      });
    }

    font(const XStyle()); // font 0 is the workbook default
    final xfs = StringBuffer('<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>');
    for (final s in _styleList) {
      final f = font(s), fl = fill(s.fill), bd = border(s), nf = _numFmtId(s.numFmt);
      final align = (s.h != null || s.v != 'bottom' || s.wrap || s.indent > 0)
          ? '<alignment${s.h == null ? '' : ' horizontal="${s.h}"'} vertical="${s.v}"${s.wrap ? ' wrapText="1"' : ''}${s.indent > 0 ? ' indent="${s.indent}"' : ''}/>'
          : '';
      xfs.write('<xf numFmtId="$nf" fontId="$f" fillId="$fl" borderId="$bd" xfId="0"'
          '${nf != 0 ? ' applyNumberFormat="1"' : ''} applyFont="1"${fl != 0 ? ' applyFill="1"' : ''}${bd != 0 ? ' applyBorder="1"' : ''}${align.isEmpty ? '' : ' applyAlignment="1">$align</xf>'}${align.isEmpty ? '/>' : ''}');
    }

    final numFmts = StringBuffer();
    if (_numFmts.isNotEmpty) {
      numFmts.write('<numFmts count="${_numFmts.length}">');
      _numFmts.forEach((code, id) => numFmts.write('<numFmt numFmtId="$id" formatCode="${_esc(code)}"/>'));
      numFmts.write('</numFmts>');
    }
    return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
        '$numFmts'
        '<fonts count="${fonts.length}">${fonts.join()}</fonts>'
        '<fills count="${fills.length + 2}"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill>${fills.join()}</fills>'
        '<borders count="${borders.length + 1}"><border><left/><right/><top/><bottom/><diagonal/></border>${borders.join()}</borders>'
        '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
        '<cellXfs count="${_styleList.length + 1}">$xfs</cellXfs>'
        '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>'
        '<dxfs count="${_dxfs.length}">${_dxfs.join()}</dxfs>'
        '</styleSheet>';
  }

  String _dxfXml(String? fontColor, String? fillColor, bool bold) =>
      '<dxf>${fontColor == null && !bold ? '' : '<font>${bold ? '<b/>' : ''}${fontColor == null ? '' : '<color rgb="${_argb(fontColor)}"/>'}</font>'}'
      '${fillColor == null ? '' : '<fill><patternFill patternType="solid"><fgColor rgb="${_argb(fillColor)}"/><bgColor rgb="${_argb(fillColor)}"/></patternFill></fill>'}</dxf>';

  String _sharedStringsXml() {
    final b = StringBuffer('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" count="${_stringList.length}" uniqueCount="${_stringList.length}">');
    for (final s in _stringList) {
      b.write('<si><t xml:space="preserve">${_esc(s)}</t></si>');
    }
    b.write('</sst>');
    return b.toString();
  }

  // ---- charts ----------------------------------------------------------------------------------

  String _anchorXml(XChart c, int id) => '<xdr:twoCellAnchor>'
      '<xdr:from><xdr:col>${c.fromCol}</xdr:col><xdr:colOff>0</xdr:colOff><xdr:row>${c.fromRow}</xdr:row><xdr:rowOff>0</xdr:rowOff></xdr:from>'
      '<xdr:to><xdr:col>${c.toCol}</xdr:col><xdr:colOff>0</xdr:colOff><xdr:row>${c.toRow}</xdr:row><xdr:rowOff>0</xdr:rowOff></xdr:to>'
      '<xdr:graphicFrame macro=""><xdr:nvGraphicFramePr><xdr:cNvPr id="${id + 1}" name="Chart $id"/><xdr:cNvGraphicFramePr/></xdr:nvGraphicFramePr>'
      '<xdr:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/></xdr:xfrm>'
      '<a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/chart">'
      '<c:chart xmlns:c="http://schemas.openxmlformats.org/drawingml/2006/chart" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" r:id="rId$id"/>'
      '</a:graphicData></a:graphic></xdr:graphicFrame><xdr:clientData/></xdr:twoCellAnchor>';

  String _chartXml(XChart c) {
    final horizontal = c.kind == XChartKind.bar;
    final isLine = c.kind == XChartKind.line;
    String text(String color, int size, {bool bold = false}) =>
        '<c:txPr><a:bodyPr/><a:lstStyle/><a:p><a:pPr><a:defRPr sz="$size" b="${bold ? 1 : 0}"><a:solidFill><a:srgbClr val="$color"/></a:solidFill><a:latin typeface="Calibri"/></a:defRPr></a:pPr><a:endParaRPr lang="en-US"/></a:p></c:txPr>';

    final ser = StringBuffer();
    for (var i = 0; i < c.series.length; i++) {
      final s = c.series[i];
      ser.write('<c:ser><c:idx val="$i"/><c:order val="$i"/>'
          '<c:tx><c:strRef><c:f>${_esc(s.nameRef)}</c:f><c:strCache><c:ptCount val="1"/><c:pt idx="0"><c:v>${_esc(s.name)}</c:v></c:pt></c:strCache></c:strRef></c:tx>');
      if (isLine) {
        ser.write('<c:spPr><a:ln w="28575" cap="rnd"><a:solidFill><a:srgbClr val="${_rgb(s.color)}"/></a:solidFill><a:round/></a:ln></c:spPr><c:marker><c:symbol val="none"/></c:marker>');
      } else {
        ser.write('<c:spPr><a:solidFill><a:srgbClr val="${_rgb(s.color)}"/></a:solidFill></c:spPr><c:invertIfNegative val="0"/>');
      }
      if (c.dataLabels) {
        ser.write('<c:dLbls><c:numFmt formatCode="${_esc(c.numberFormat)}" sourceLinked="0"/><c:spPr><a:noFill/><a:ln><a:noFill/></a:ln></c:spPr>${text('1B2733', 900)}'
            '<c:showLegendKey val="0"/><c:showVal val="1"/><c:showCatName val="0"/><c:showSerName val="0"/><c:showPercent val="0"/><c:showBubbleSize val="0"/></c:dLbls>');
      }
      ser.write('<c:cat><c:strRef><c:f>${_esc(c.categoriesRef)}</c:f><c:strCache><c:ptCount val="${c.categories.length}"/>');
      for (var k = 0; k < c.categories.length; k++) {
        ser.write('<c:pt idx="$k"><c:v>${_esc(c.categories[k])}</c:v></c:pt>');
      }
      ser.write('</c:strCache></c:strRef></c:cat><c:val><c:numRef><c:f>${_esc(s.valuesRef)}</c:f><c:numCache><c:formatCode>General</c:formatCode><c:ptCount val="${s.values.length}"/>');
      for (var k = 0; k < s.values.length; k++) {
        ser.write('<c:pt idx="$k"><c:v>${_num(s.values[k])}</c:v></c:pt>');
      }
      ser.write('</c:numCache></c:numRef></c:val>${isLine ? '<c:smooth val="0"/>' : ''}</c:ser>');
    }

    const grid = '<c:majorGridlines><c:spPr><a:ln w="6350"><a:solidFill><a:srgbClr val="E3E8EE"/></a:solidFill></a:ln></c:spPr></c:majorGridlines>';
    const axisLine = '<c:spPr><a:ln w="6350"><a:solidFill><a:srgbClr val="C9D3DD"/></a:solidFill></a:ln></c:spPr>';
    final plot = isLine
        ? '<c:lineChart><c:grouping val="standard"/><c:varyColors val="0"/>$ser<c:marker val="1"/><c:axId val="50010"/><c:axId val="50020"/></c:lineChart>'
        : '<c:barChart><c:barDir val="${horizontal ? 'bar' : 'col'}"/><c:grouping val="clustered"/><c:varyColors val="0"/>$ser'
            '<c:gapWidth val="${horizontal ? 45 : 70}"/><c:axId val="50010"/><c:axId val="50020"/></c:barChart>';
    return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<c:chartSpace xmlns:c="http://schemas.openxmlformats.org/drawingml/2006/chart" xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
        '<c:roundedCorners val="0"/><c:chart>'
        '${c.title.isEmpty ? '' : '<c:title><c:tx><c:rich><a:bodyPr/><a:lstStyle/><a:p><a:pPr><a:defRPr sz="1200" b="1"/></a:pPr><a:r><a:rPr lang="en-US" sz="1200" b="1"><a:solidFill><a:srgbClr val="1B2733"/></a:solidFill><a:latin typeface="Calibri"/></a:rPr><a:t>${_esc(c.title)}</a:t></a:r></a:p></c:rich></c:tx><c:overlay val="0"/></c:title>'}'
        '<c:autoTitleDeleted val="${c.title.isEmpty ? 1 : 0}"/><c:plotArea><c:layout/>'
        '$plot'
        '<c:catAx><c:axId val="50010"/><c:scaling><c:orientation val="${horizontal ? 'maxMin' : 'minMax'}"/></c:scaling><c:delete val="0"/><c:axPos val="${horizontal ? 'l' : 'b'}"/>'
        '<c:numFmt formatCode="General" sourceLinked="0"/><c:majorTickMark val="none"/><c:minorTickMark val="none"/><c:tickLblPos val="low"/>$axisLine${text('5B6B7A', 900)}'
        '<c:crossAx val="50020"/><c:crosses val="autoZero"/><c:auto val="1"/><c:lblAlgn val="ctr"/><c:lblOffset val="100"/><c:noMultiLvlLbl val="0"/></c:catAx>'
        '<c:valAx><c:axId val="50020"/><c:scaling><c:orientation val="minMax"/></c:scaling><c:delete val="${horizontal ? 1 : 0}"/><c:axPos val="${horizontal ? 'b' : 'l'}"/>${horizontal ? '' : grid}'
        '<c:numFmt formatCode="${_esc(c.numberFormat)}" sourceLinked="0"/><c:majorTickMark val="none"/><c:minorTickMark val="none"/><c:tickLblPos val="nextTo"/><c:spPr><a:ln><a:noFill/></a:ln></c:spPr>${text('5B6B7A', 900)}'
        '<c:crossAx val="50010"/><c:crosses val="autoZero"/><c:crossBetween val="${isLine ? 'midCat' : 'between'}"/></c:valAx>'
        '<c:spPr><a:noFill/></c:spPr></c:plotArea>'
        '${c.legend ? '<c:legend><c:legendPos val="b"/><c:overlay val="0"/>${text('5B6B7A', 900)}</c:legend>' : ''}'
        '<c:plotVisOnly val="1"/><c:dispBlanksAs val="gap"/></c:chart>'
        '<c:spPr><a:solidFill><a:srgbClr val="FFFFFF"/></a:solidFill><a:ln w="9525"><a:solidFill><a:srgbClr val="DDE5EC"/></a:solidFill></a:ln></c:spPr>'
        '</c:chartSpace>';
  }
}

// ---- helpers ---------------------------------------------------------------------------------

/// "FF2EC4B6" from "2EC4B6" or "FF2EC4B6".
String _argb(String c) => c.length == 6 ? 'FF$c' : c;

/// "2EC4B6" from either form.
String _rgb(String c) => c.length == 8 ? c.substring(2) : c;

/// Days since 1899-12-30, the way spreadsheets count dates (calendar day only, no time).
int _serial(DateTime d) => DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(1899, 12, 30)).inDays;

String _num(num v) {
  if (v is int) return '$v';
  if (v.isNaN || v.isInfinite) return '0';
  final s = v.toString();
  return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
}

/// Characters XML 1.0 does not allow are dropped (they would make the file unreadable); the rest are escaped.
String _esc(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    final ok = r == 0x9 || r == 0xA || r == 0xD || (r >= 0x20 && r <= 0xD7FF) || (r >= 0xE000 && r <= 0xFFFD) || (r >= 0x10000 && r <= 0x10FFFF);
    if (!ok) continue;
    switch (r) {
      case 0x26:
        b.write('&amp;');
      case 0x3C:
        b.write('&lt;');
      case 0x3E:
        b.write('&gt;');
      case 0x22:
        b.write('&quot;');
      default:
        b.writeCharCode(r);
    }
  }
  return b.toString();
}
