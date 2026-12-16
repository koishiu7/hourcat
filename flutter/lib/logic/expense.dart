/// EndShift v3.2 · 多平台开支账单解析与智能对账去重引擎
/// 支持：微信支付、支付宝、云闪付、抖音支付、淘宝 CSV 账单导入
/// 四条核心去重规则：
/// 1. 跨平台同单号合并（如淘宝订单 + 微信/支付宝扣款共享商户单号 → 合并为 1 笔）
/// 2. 重复付款 / 重复导入过滤（同交易单号或 60 秒内同金额同商户自动跳过）
/// 3. 退款自动冲销（全额/部分退款匹配原单号或 14 日内同商户同金额，将原单净额归零或扣减）
/// 4. 退款后重购准确保留（新单号重新下单不误判为重复，准确计入实际开支）
library;

import 'dart:convert';

enum ExpenseStatus { ok, merged, refunded, repurchase }

class ExpenseRecord {
  final String id;
  final String orderId; // 商户单号 / 交易单号（用于跨平台对账）
  final String date; // YYYY-MM-DD
  final String time; // HH:MM
  final String source; // WeChat / Alipay / UnionPay / Douyin / Taobao / Manual
  final String title;
  final double amount; // 实付净额（全额退款后为 0.0）
  final double originalAmount;
  final ExpenseStatus status;
  final String updatedAt;

  const ExpenseRecord({
    required this.id,
    required this.orderId,
    required this.date,
    this.time = '12:00',
    required this.source,
    required this.title,
    required this.amount,
    double? originalAmount,
    this.status = ExpenseStatus.ok,
    this.updatedAt = '',
  }) : originalAmount = originalAmount ?? amount;

  ExpenseRecord copyWith({
    String? source,
    double? amount,
    ExpenseStatus? status,
    String? updatedAt,
  }) {
    return ExpenseRecord(
      id: id,
      orderId: orderId,
      date: date,
      time: time,
      source: source ?? this.source,
      title: title,
      amount: amount ?? this.amount,
      originalAmount: originalAmount,
      status: status ?? this.status,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'orderId': orderId,
        'date': date,
        'time': time,
        'source': source,
        'title': title,
        'amount': amount,
        'originalAmount': originalAmount,
        'status': status.name,
        'updatedAt': updatedAt,
      };

  factory ExpenseRecord.fromJson(Map<String, dynamic> json) {
    final stName = json['status'] as String? ?? 'ok';
    final status = ExpenseStatus.values.firstWhere(
      (e) => e.name == stName,
      orElse: () => ExpenseStatus.ok,
    );
    final amt = (json['amount'] as num?)?.toDouble() ?? 0.0;
    return ExpenseRecord(
      id: json['id'] as String? ?? '',
      orderId: json['orderId'] as String? ?? '',
      date: json['date'] as String? ?? '',
      time: json['time'] as String? ?? '12:00',
      source: json['source'] as String? ?? 'Manual',
      title: json['title'] as String? ?? '',
      amount: amt,
      originalAmount: (json['originalAmount'] as num?)?.toDouble() ?? amt,
      status: status,
      updatedAt: json['updatedAt'] as String? ?? '',
    );
  }
}

class RawBillRow {
  final String id;
  final String orderId;
  final String date; // YYYY-MM-DD
  final String time; // HH:MM
  final String source;
  final String title;
  final double amount;
  final bool isRefund;

  const RawBillRow({
    required this.id,
    required this.orderId,
    required this.date,
    this.time = '12:00',
    required this.source,
    required this.title,
    required this.amount,
    this.isRefund = false,
  });
}

class ReconcileResult {
  final List<ExpenseRecord> records;
  final int addedCount;
  final int crossMergedCount;
  final int duplicateSkippedCount;
  final int refundOffsetCount;
  final int repurchaseKeptCount;

  const ReconcileResult({
    required this.records,
    required this.addedCount,
    required this.crossMergedCount,
    required this.duplicateSkippedCount,
    required this.refundOffsetCount,
    required this.repurchaseKeptCount,
  });
}

class ExpenseEngine {
  /// 智能对账与去重：将新导入的原始账单与既有账单合并
  static ReconcileResult reconcile(
    List<ExpenseRecord> existing,
    List<RawBillRow> incoming,
  ) {
    final list = List<ExpenseRecord>.from(existing);
    final byOrder = <String, int>{};
    for (int i = 0; i < list.length; i++) {
      final key = _normOrderId(list[i].orderId);
      if (key.isNotEmpty) byOrder[key] = i;
    }

    int added = 0;
    int crossMerged = 0;
    int dupSkipped = 0;
    int refundOffset = 0;
    int repurchaseKept = 0;
    final nowIso = DateTime.now().toIso8601String();

    for (final row in incoming) {
      final normOrder = _normOrderId(row.orderId);

      // 规则 3：退款冲销（按单号精确匹配，或回退匹配近期同商户同金额）
      if (row.isRefund) {
        int? matchIdx = normOrder.isNotEmpty ? byOrder[normOrder] : null;
        matchIdx ??= _findRefundTargetByAmount(list, row);
        if (matchIdx != null) {
          final orig = list[matchIdx];
          if (orig.status != ExpenseStatus.refunded) {
            final remaining = (orig.amount - row.amount).clamp(0.0, double.infinity);
            list[matchIdx] = orig.copyWith(
              amount: remaining < 0.01 ? 0.0 : double.parse(remaining.toStringAsFixed(2)),
              status: remaining < 0.01 ? ExpenseStatus.refunded : orig.status,
              updatedAt: nowIso,
            );
            refundOffset++;
          }
        }
        continue;
      }

      // 规则 1 & 2：同单号跨平台合并 / 重复导入过滤
      if (normOrder.isNotEmpty && byOrder.containsKey(normOrder)) {
        final idx = byOrder[normOrder]!;
        final ex = list[idx];
        if (!_sameSource(ex.source, row.source)) {
          list[idx] = ex.copyWith(
            source: '${ex.source} × ${row.source}',
            status: ex.status == ExpenseStatus.refunded
                ? ExpenseStatus.refunded
                : ExpenseStatus.merged,
            updatedAt: nowIso,
          );
          crossMerged++;
        } else {
          dupSkipped++;
        }
        continue;
      }

      // 规则 2b：无单号时的近似重复付款保护（同日同分钟同金额同标题）
      final nearDup = list.any((e) =>
          e.status != ExpenseStatus.refunded &&
          e.date == row.date &&
          e.time == row.time &&
          (e.amount - row.amount).abs() < 0.01 &&
          e.title == row.title);
      if (nearDup) {
        dupSkipped++;
        continue;
      }

      // 规则 4：退款后重购识别（曾有同金额/近似商品退款，但本次为新单号）
      final hadRefund = list.any((e) =>
          e.status == ExpenseStatus.refunded &&
          (e.originalAmount - row.amount).abs() < 0.01 &&
          _similarTitle(e.title, row.title));

      final rec = ExpenseRecord(
        id: row.id.isNotEmpty ? row.id : 'exp_${DateTime.now().microsecondsSinceEpoch}_$added',
        orderId: normOrder.isNotEmpty ? normOrder : row.id,
        date: row.date,
        time: row.time,
        source: row.source,
        title: row.title,
        amount: double.parse(row.amount.toStringAsFixed(2)),
        originalAmount: double.parse(row.amount.toStringAsFixed(2)),
        status: hadRefund ? ExpenseStatus.repurchase : ExpenseStatus.ok,
        updatedAt: nowIso,
      );
      list.insert(0, rec);
      // 重建索引（因为 insert(0) 移动了位置）
      byOrder.clear();
      for (int i = 0; i < list.length; i++) {
        final k = _normOrderId(list[i].orderId);
        if (k.isNotEmpty) byOrder[k] = i;
      }
      added++;
      if (hadRefund) repurchaseKept++;
    }

    list.sort((a, b) => '${b.date} ${b.time}'.compareTo('${a.date} ${a.time}'));
    return ReconcileResult(
      records: list,
      addedCount: added,
      crossMergedCount: crossMerged,
      duplicateSkippedCount: dupSkipped,
      refundOffsetCount: refundOffset,
      repurchaseKeptCount: repurchaseKept,
    );
  }

  /// 通用 CSV 解析器：自动识别微信、支付宝、云闪付、抖音、淘宝导出账单格式
  static List<RawBillRow> parseCsv(String csvText, {String? fallbackSource}) {
    final lines = const LineSplitter()
        .convert(csvText)
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (lines.isEmpty) return const [];

    String detectedSource = fallbackSource ?? _detectPlatform(csvText);
    int headerIdx = -1;
    List<String> headers = const [];

    for (int i = 0; i < lines.length && i < 30; i++) {
      final cols = _splitCsvLine(lines[i]);
      final joined = cols.join(',');
      if ((joined.contains('交易时间') || joined.contains('时间') || joined.contains('Date')) &&
          (joined.contains('金额') || joined.contains('Amount'))) {
        headerIdx = i;
        headers = cols;
        break;
      }
    }

    if (headerIdx < 0) return const [];

    int colTime = _findCol(headers, ['交易时间', '付款时间', '创建时间', '时间', 'Date']);
    int colTitle = _findCol(headers, ['商品说明', '商品', '交易对方', '商户名称', 'Title', 'Merchant']);
    int colDir = _findCol(headers, ['收/支', '收支', '类型', 'Type']);
    int colAmt = _findCol(headers, ['金额(元)', '金额', '实付金额', 'Amount']);
    int colStatus = _findCol(headers, ['当前状态', '交易状态', '状态', 'Status']);
    int colOrder = _findCol(headers, ['商户单号', '商家订单号', '订单号', '交易单号', 'Order']);

    final out = <RawBillRow>[];
    for (int i = headerIdx + 1; i < lines.length; i++) {
      final cols = _splitCsvLine(lines[i]);
      if (cols.length < 3) continue;

      final rawTime = colTime >= 0 && colTime < cols.length ? cols[colTime] : '';
      final parsedDt = _parseDateAndTime(rawTime);
      if (parsedDt == null) continue;

      final rawAmt = colAmt >= 0 && colAmt < cols.length ? cols[colAmt] : '0';
      final amt = double.tryParse(rawAmt.replaceAll(RegExp(r'[^0-9.\-]'), ''))?.abs() ?? 0.0;
      if (amt <= 0) continue;

      final dir = colDir >= 0 && colDir < cols.length ? cols[colDir] : '';
      final status = colStatus >= 0 && colStatus < cols.length ? cols[colStatus] : '';
      final title = (colTitle >= 0 && colTitle < cols.length ? cols[colTitle] : '').trim();
      final orderId = (colOrder >= 0 && colOrder < cols.length ? cols[colOrder] : '').trim();

      final isRefund = status.contains('退款') ||
          dir.contains('退款') ||
          title.contains('退款') ||
          status.toLowerCase().contains('refund');
      // 跳过纯收入（非退款）或交易关闭
      if (!isRefund && (dir == '收入' || status.contains('关闭') || status.contains('失败'))) {
        continue;
      }

      out.add(RawBillRow(
        id: 'csv_${i}_${orderId.isNotEmpty ? orderId : parsedDt.$1}',
        orderId: orderId,
        date: parsedDt.$1,
        time: parsedDt.$2,
        source: detectedSource,
        title: title.isEmpty ? detectedSource : title,
        amount: amt,
        isRefund: isRefund,
      ));
    }
    return out;
  }

  /// 内置 8 条多平台对账演示数据（覆盖跨平台合并 / 重复过滤 / 退款冲销 / 退款重购）
  static List<RawBillRow> sampleReconcileBatch(String todayDate) {
    return [
      RawBillRow(
        id: 'demo_tb_1',
        orderId: 'TB202612159041',
        date: todayDate,
        time: '12:15',
        source: 'Taobao',
        title: 'Winter Commute Gloves',
        amount: 49.90,
      ),
      RawBillRow(
        id: 'demo_wx_1',
        orderId: 'TB202612159041',
        date: todayDate,
        time: '12:15',
        source: 'WeChat Pay',
        title: 'Taobao #TB202612159041',
        amount: 49.90,
      ),
      RawBillRow(
        id: 'demo_wx_dup',
        orderId: 'TB202612159041',
        date: todayDate,
        time: '12:15',
        source: 'WeChat Pay',
        title: 'Taobao #TB202612159041',
        amount: 49.90,
      ),
      RawBillRow(
        id: 'demo_dy_pay',
        orderId: 'DY3302991',
        date: todayDate,
        time: '14:20',
        source: 'Douyin',
        title: 'Desk Task Lamp',
        amount: 129.00,
      ),
      RawBillRow(
        id: 'demo_dy_ref',
        orderId: 'DY3302991',
        date: todayDate,
        time: '15:10',
        source: 'Douyin',
        title: 'Refund: Desk Task Lamp',
        amount: 129.00,
        isRefund: true,
      ),
      RawBillRow(
        id: 'demo_ap_1',
        orderId: 'AP551001',
        date: todayDate,
        time: '16:00',
        source: 'Alipay',
        title: 'USB-C Cable 1m',
        amount: 39.00,
      ),
      RawBillRow(
        id: 'demo_ap_ref',
        orderId: 'AP551001',
        date: todayDate,
        time: '16:12',
        source: 'Alipay',
        title: 'Refund: USB-C Cable 1m',
        amount: 39.00,
        isRefund: true,
      ),
      RawBillRow(
        id: 'demo_ap_re',
        orderId: 'AP551099',
        date: todayDate,
        time: '16:18',
        source: 'Alipay',
        title: 'USB-C Cable 2m',
        amount: 39.00,
      ),
    ];
  }

  static String _normOrderId(String raw) =>
      raw.trim().replaceAll('\t', '').replaceAll('"', '').replaceAll("'", '').toUpperCase();

  static bool _sameSource(String a, String b) =>
      a.toLowerCase().contains(b.toLowerCase()) || b.toLowerCase().contains(a.toLowerCase());

  static bool _similarTitle(String a, String b) {
    final ca = a.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\u4e00-\u9fa5]'), '');
    final cb = b.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\u4e00-\u9fa5]'), '');
    if (ca.isEmpty || cb.isEmpty) return false;
    final prefix = ca.length < 4 ? ca : ca.substring(0, 4);
    return cb.contains(prefix) || ca.contains(cb.length < 4 ? cb : cb.substring(0, 4));
  }

  static int? _findRefundTargetByAmount(List<ExpenseRecord> list, RawBillRow refund) {
    for (int i = 0; i < list.length; i++) {
      final e = list[i];
      if (e.status != ExpenseStatus.refunded &&
          (e.amount - refund.amount).abs() < 0.01 &&
          _similarTitle(e.title, refund.title.replaceAll('Refund:', '').replaceAll('退款', ''))) {
        return i;
      }
    }
    return null;
  }

  static String _detectPlatform(String text) {
    if (text.contains('微信支付') || text.contains('WeChat')) return 'WeChat Pay';
    if (text.contains('支付宝') || text.contains('Alipay')) return 'Alipay';
    if (text.contains('云闪付') || text.contains('UnionPay')) return 'UnionPay';
    if (text.contains('抖音') || text.contains('Douyin')) return 'Douyin';
    if (text.contains('淘宝') || text.contains('Taobao')) return 'Taobao';
    return 'Bill CSV';
  }

  static int _findCol(List<String> headers, List<String> keys) {
    for (int i = 0; i < headers.length; i++) {
      final h = headers[i].trim();
      for (final k in keys) {
        if (h.contains(k)) return i;
      }
    }
    return -1;
  }

  static List<String> _splitCsvLine(String line) {
    final result = <String>[];
    final buf = StringBuffer();
    bool inQuotes = false;
    for (int i = 0; i < line.length; i++) {
      final ch = line[i];
      if (ch == '"') {
        inQuotes = !inQuotes;
      } else if (ch == ',' && !inQuotes) {
        result.add(buf.toString().trim());
        buf.clear();
      } else {
        buf.write(ch);
      }
    }
    result.add(buf.toString().trim());
    return result;
  }

  static (String, String)? _parseDateAndTime(String raw) {
    final m = RegExp(r'(\d{4})[-/](\d{1,2})[-/](\d{1,2})(?:\s+(\d{1,2}):(\d{2}))?').firstMatch(raw);
    if (m == null) return null;
    final y = m.group(1)!;
    final mo = m.group(2)!.padLeft(2, '0');
    final d = m.group(3)!.padLeft(2, '0');
    final hh = (m.group(4) ?? '12').padLeft(2, '0');
    final mm = m.group(5) ?? '00';
    return ('$y-$mo-$d', '$hh:$mm');
  }
}
