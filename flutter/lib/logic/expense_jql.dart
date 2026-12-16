/// EndShift v3.6 · Jira Query Language (JQL) Expense Search & Filter Engine
///
/// Supports authentic JQL syntax for filtering & sorting expenses:
///   - Fields (EN/ZH aliases):
///     category / cat / 分类
///     source / platform / 来源 / 平台
///     amount / amt / 金额
///     date / 日期
///     month / 月份
///     title / summary / 商品
///     merchant / counterparty / 商户
///     status / 状态
///     order / orderId / 单号
///     text (full-text across all fields)
///   - Operators: =, !=, ~, !~, >, >=, <, <=, IN (...)
///   - Combinators: AND, OR, NOT, (...)
///   - Sorting: ORDER BY amount|date|category|source [ASC|DESC]
///   - Graceful fallback: plain text without JQL operators runs full-text search
library;

import 'expense.dart';

class JqlResult {
  final List<ExpenseRecord> items;
  final bool isJqlMode;
  final String? error;

  const JqlResult({
    required this.items,
    required this.isJqlMode,
    this.error,
  });
}

enum _TokType {
  ident,
  string,
  number,
  op,
  lparen,
  rparen,
  comma,
  eof,
}

class _Tok {
  final _TokType type;
  final String text;
  const _Tok(this.type, this.text);
}

class ExpenseJql {
  static const List<String> quickExamples = [
    'category = 餐饮 AND amount >= 20',
    'source = 支付宝 ORDER BY amount DESC',
    'category IN (餐饮, 车费) AND amount > 10',
    'title ~ "京东" OR merchant ~ "美团"',
  ];

  /// Escapes a raw CSV cell / string value so it is safe inside JQL double quotes.
  static String escapeValue(String raw) {
    final cleaned = raw
        .replaceAll('\\', '\\\\')
        .replaceAll('"', '\\"')
        .replaceAll('\r', ' ')
        .replaceAll('\n', ' ')
        .trim();
    if (cleaned.isEmpty) return '""';
    final needsQuotes = RegExp(r'[\s,()=!~<>"]').hasMatch(cleaned);
    return needsQuotes ? '"$cleaned"' : cleaned;
  }

  /// Helper to build a valid JQL clause from a category ID or merchant name.
  static String buildCategoryQuery(ExpenseCategory cat) =>
      'category = ${cat.zhLabel}';

  static String buildMerchantQuery(String merchant) =>
      'merchant ~ ${escapeValue(merchant)}';

  /// Executes a JQL (or plain-text) query against [source] expenses.
  static JqlResult query(List<ExpenseRecord> source, String rawInput) {
    final input = rawInput.trim();
    if (input.isEmpty) {
      return JqlResult(items: source, isJqlMode: false);
    }

    // Detect if user wrote JQL syntax vs plain keyword search
    final looksLikeJql = RegExp(
      r'(=|!=|~|!~|>=|<=|>|<|\bIN\b|\bAND\b|\bOR\b|\bNOT\b|\bORDER\s+BY\b)',
      caseSensitive: false,
    ).hasMatch(input);

    if (!looksLikeJql) {
      final needle = input.toLowerCase();
      final filtered = source.where((e) => _matchesFullText(e, needle)).toList();
      return JqlResult(items: filtered, isJqlMode: false);
    }

    try {
      // Split optional trailing ORDER BY clause
      String filterPart = input;
      String? orderField;
      bool orderDesc = true;

      final orderMatch = RegExp(
        r'\bORDER\s+BY\s+([a-zA-Z_\u4e00-\u9fff]+)(?:\s+(ASC|DESC))?\s*$',
        caseSensitive: false,
      ).firstMatch(input);

      if (orderMatch != null) {
        filterPart = input.substring(0, orderMatch.start).trim();
        orderField = orderMatch.group(1)!.toLowerCase();
        orderDesc = (orderMatch.group(2)?.toUpperCase() ?? 'DESC') != 'ASC';
      }

      List<ExpenseRecord> matched;
      if (filterPart.isEmpty) {
        matched = List<ExpenseRecord>.from(source);
      } else {
        final tokens = _tokenize(filterPart);
        final parser = _JqlParser(tokens);
        final predicate = parser.parse();
        matched = source.where(predicate).toList();
      }

      if (orderField != null) {
        matched.sort((a, b) {
          final cmp = _compareField(a, b, orderField!);
          return orderDesc ? -cmp : cmp;
        });
      }

      return JqlResult(items: matched, isJqlMode: true);
    } catch (e) {
      return JqlResult(
        items: const [],
        isJqlMode: true,
        error: e.toString().replaceFirst('FormatException: ', ''),
      );
    }
  }

  static bool _matchesFullText(ExpenseRecord e, String needle) {
    final cat = e.effectiveCategory;
    return e.title.toLowerCase().contains(needle) ||
        e.counterparty.toLowerCase().contains(needle) ||
        e.source.toLowerCase().contains(needle) ||
        e.note.toLowerCase().contains(needle) ||
        e.orderId.toLowerCase().contains(needle) ||
        e.date.contains(needle) ||
        cat.name.contains(needle) ||
        cat.zhLabel.contains(needle) ||
        cat.enLabel.toLowerCase().contains(needle);
  }

  static int _compareField(ExpenseRecord a, ExpenseRecord b, String field) {
    switch (field) {
      case 'amount':
      case 'amt':
      case '金额':
        return a.amountCents.compareTo(b.amountCents);
      case 'category':
      case 'cat':
      case '分类':
        return a.effectiveCategory.name.compareTo(b.effectiveCategory.name);
      case 'source':
      case 'platform':
      case '来源':
      case '平台':
        return a.source.compareTo(b.source);
      case 'title':
      case 'summary':
      case '商品':
        return a.title.compareTo(b.title);
      case 'date':
      case '日期':
      default:
        return '${a.date} ${a.time}'.compareTo('${b.date} ${b.time}');
    }
  }

  static List<_Tok> _tokenize(String input) {
    final out = <_Tok>[];
    int i = 0;
    final n = input.length;

    while (i < n) {
      final ch = input[i];
      if (ch == ' ' || ch == '\t' || ch == '\n' || ch == '\r') {
        i++;
        continue;
      }
      if (ch == '(') {
        out.add(const _Tok(_TokType.lparen, '('));
        i++;
        continue;
      }
      if (ch == ')') {
        out.add(const _Tok(_TokType.rparen, ')'));
        i++;
        continue;
      }
      if (ch == ',') {
        out.add(const _Tok(_TokType.comma, ','));
        i++;
        continue;
      }
      // 2-char operators
      if (i + 1 < n) {
        final two = input.substring(i, i + 2);
        if (two == '!=' || two == '!~' || two == '>=' || two == '<=') {
          out.add(_Tok(_TokType.op, two));
          i += 2;
          continue;
        }
      }
      // 1-char operators
      if (ch == '=' || ch == '~' || ch == '>' || ch == '<') {
        out.add(_Tok(_TokType.op, ch));
        i++;
        continue;
      }
      // Quoted string ("..." or '...')
      if (ch == '"' || ch == "'") {
        final quote = ch;
        i++;
        final sb = StringBuffer();
        bool closed = false;
        while (i < n) {
          if (input[i] == '\\' && i + 1 < n) {
            sb.write(input[i + 1]);
            i += 2;
            continue;
          }
          if (input[i] == quote) {
            closed = true;
            i++;
            break;
          }
          sb.write(input[i]);
          i++;
        }
        if (!closed) {
          throw const FormatException('Unclosed quote in JQL');
        }
        out.add(_Tok(_TokType.string, sb.toString()));
        continue;
      }

      // Bare token (identifier, Chinese word, date YYYY-MM-DD, or number)
      final start = i;
      while (i < n &&
          !' \t\n\r(),=!~<>"\''.contains(input[i])) {
        i++;
      }
      final raw = input.substring(start, i);
      if (RegExp(r'^-?\d+(\.\d+)?$').hasMatch(raw)) {
        out.add(_Tok(_TokType.number, raw));
      } else {
        out.add(_Tok(_TokType.ident, raw));
      }
    }
    out.add(const _Tok(_TokType.eof, ''));
    return out;
  }
}

typedef _ExpPred = bool Function(ExpenseRecord e);

class _JqlParser {
  final List<_Tok> tokens;
  int pos = 0;

  _JqlParser(this.tokens);

  _Tok get _cur => tokens[pos];

  _Tok _advance() => tokens[pos++];

  bool _matchKeyword(String kw) {
    if (_cur.type == _TokType.ident && _cur.text.toUpperCase() == kw) {
      _advance();
      return true;
    }
    return false;
  }

  _ExpPred parse() {
    final expr = _parseOr();
    if (_cur.type != _TokType.eof) {
      throw FormatException('Unexpected token "${_cur.text}"');
    }
    return expr;
  }

  _ExpPred _parseOr() {
    var left = _parseAnd();
    while (_matchKeyword('OR')) {
      final right = _parseAnd();
      final prev = left;
      left = (e) => prev(e) || right(e);
    }
    return left;
  }

  _ExpPred _parseAnd() {
    var left = _parseNot();
    while (_matchKeyword('AND')) {
      final right = _parseNot();
      final prev = left;
      left = (e) => prev(e) && right(e);
    }
    return left;
  }

  _ExpPred _parseNot() {
    if (_matchKeyword('NOT')) {
      final inner = _parseNot();
      return (e) => !inner(e);
    }
    return _parsePrimary();
  }

  _ExpPred _parsePrimary() {
    if (_cur.type == _TokType.lparen) {
      _advance();
      final inner = _parseOr();
      if (_cur.type != _TokType.rparen) {
        throw const FormatException('Missing closing ")"');
      }
      _advance();
      return inner;
    }
    return _parseComparison();
  }

  _ExpPred _parseComparison() {
    if (_cur.type != _TokType.ident && _cur.type != _TokType.string) {
      throw FormatException('Expected field name, got "${_cur.text}"');
    }
    final field = _advance().text.toLowerCase();

    // Handle NOT IN (...) or IN (...)
    bool negatedIn = false;
    if (_matchKeyword('NOT')) {
      if (!_matchKeyword('IN')) {
        throw FormatException('Expected IN after NOT for field "$field"');
      }
      negatedIn = true;
    } else if (_matchKeyword('IN')) {
      negatedIn = false;
    } else {
      if (_cur.type != _TokType.op) {
        throw FormatException('Expected operator after "$field"');
      }
      final op = _advance().text;
      final val = _expectValue();
      return (e) => _evalOp(e, field, op, val);
    }

    if (_cur.type != _TokType.lparen) {
      throw const FormatException('Expected "(" after IN');
    }
    _advance();
    final vals = <String>[];
    if (_cur.type != _TokType.rparen) {
      vals.add(_expectValue());
      while (_cur.type == _TokType.comma) {
        _advance();
        vals.add(_expectValue());
      }
    }
    if (_cur.type != _TokType.rparen) {
      throw const FormatException('Expected ")" after IN list');
    }
    _advance();
    return (e) {
      final hit = vals.any((v) => _evalOp(e, field, '=', v));
      return negatedIn ? !hit : hit;
    };
  }

  String _expectValue() {
    if (_cur.type == _TokType.string ||
        _cur.type == _TokType.number ||
        _cur.type == _TokType.ident) {
      return _advance().text;
    }
    throw FormatException('Expected value, got "${_cur.text}"');
  }

  static bool _evalOp(ExpenseRecord e, String field, String op, String val) {
    final normVal = val.toLowerCase().trim();

    // Numeric field: amount
    if (field == 'amount' || field == 'amt' || field == '金额') {
      final target = double.tryParse(val.replaceAll('¥', '').replaceAll(',', ''));
      if (target == null) return false;
      final a = e.amount;
      switch (op) {
        case '=':
          return (a - target).abs() < 0.005;
        case '!=':
          return (a - target).abs() >= 0.005;
        case '>':
          return a > target;
        case '>=':
          return a >= target - 0.0001;
        case '<':
          return a < target;
        case '<=':
          return a <= target + 0.0001;
        default:
          return false;
      }
    }

    // Category field (matches enum name, zhLabel, enLabel, or zh short prefix like 餐饮/出行/购物)
    if (field == 'category' || field == 'cat' || field == '分类') {
      final cat = e.effectiveCategory;
      bool eq() =>
          cat.name == normVal ||
          cat.zhLabel == val.trim() ||
          cat.zhShort == val.trim() ||
          cat.enLabel.toLowerCase() == normVal ||
          cat.zhLabel.contains(val.trim());
      switch (op) {
        case '=':
        case '~':
          return eq();
        case '!=':
        case '!~':
          return !eq();
        default:
          return false;
      }
    }

    // Source / platform field (matches Alipay/支付宝, WeChat Pay/微信支付/微信, etc.)
    if (field == 'source' || field == 'platform' || field == '来源' || field == '平台') {
      final s = e.source.toLowerCase();
      final zhSource = _sourceZh(e.source);
      bool matchesEq() =>
          s == normVal ||
          zhSource == val.trim() ||
          s.contains(normVal) ||
          zhSource.contains(val.trim());
      switch (op) {
        case '=':
        case '~':
          return matchesEq();
        case '!=':
        case '!~':
          return !matchesEq();
        default:
          return false;
      }
    }

    // Full-text field
    if (field == 'text') {
      final hit = ExpenseJql._matchesFullText(e, normVal);
      return (op == '!=' || op == '!~') ? !hit : hit;
    }

    // String / date fields
    final actual = _extractStringField(e, field);
    final actualLower = actual.toLowerCase();

    switch (op) {
      case '=':
        return actualLower == normVal;
      case '!=':
        return actualLower != normVal;
      case '~':
        return actualLower.contains(normVal);
      case '!~':
        return !actualLower.contains(normVal);
      case '>':
        return actual.compareTo(val) > 0;
      case '>=':
        return actual.compareTo(val) >= 0;
      case '<':
        return actual.compareTo(val) < 0;
      case '<=':
        return actual.compareTo(val) <= 0;
      default:
        return false;
    }
  }

  static String _sourceZh(String raw) {
    final s = raw.toLowerCase();
    if (s.contains('wechat')) return '微信支付';
    if (s.contains('alipay')) return '支付宝';
    if (s.contains('unionpay')) return '云闪付';
    if (s.contains('douyin')) return '抖音支付';
    if (s.contains('taobao')) return '淘宝';
    if (s.contains('manual')) return '手动记账';
    return raw;
  }

  static String _extractStringField(ExpenseRecord e, String field) {
    switch (field) {
      case 'date':
      case '日期':
        return e.date;
      case 'month':
      case '月份':
        return e.date.length >= 7 ? e.date.substring(0, 7) : e.date;
      case 'title':
      case 'summary':
      case '商品':
        return e.title;
      case 'merchant':
      case 'counterparty':
      case '商户':
        return e.counterparty.isNotEmpty ? e.counterparty : e.title;
      case 'status':
      case '状态':
        return e.status.name;
      case 'order':
      case 'orderid':
      case '单号':
        return e.orderId.isNotEmpty ? e.orderId : e.tradeNo;
      case 'note':
      case '备注':
        return e.note;
      default:
        return e.title;
    }
  }
}
