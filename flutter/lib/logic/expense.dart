/// EndShift v3.4 · 多平台开支账单解析与四步清洗对账引擎
/// 支持：微信支付、支付宝、云闪付、抖音支付、淘宝 CSV 账单导入
/// 四步清洗管道：
/// 1. 字段清洗与预处理（去 BOM/制表符/引号，扫描最多 60 行定位真表头，整数分精确核算，跳过不计收支与内部流转）
/// 2. 幂等重复保护（交易单号/商户单号去重 + 无单号时间/金额/交易对方指纹兜底）
/// 3. 状态过滤 + 同单号退款抵消（全额归零、部分退款保留净额并标注「已抵扣退款 ¥xx」）
/// 4. 无关联单号「反复买退」30 天 1-to-1 栈配对消除（仅保留真正买下的那一笔）
library;

enum ExpenseStatus { ok, merged, refunded, repurchase }

class ExpenseRecord {
  final String id;
  final String orderId; // 商户单号 / 交易单号（用于跨平台对账）
  final String tradeNo; // 平台交易流水号（幂等重复导入保护）
  final String date; // YYYY-MM-DD
  final String time; // HH:MM
  final String source; // WeChat Pay / Alipay / UnionPay / Douyin / Taobao / Manual
  final String title;
  final String counterparty; // 交易对方（用于无单号买退配对）
  final String note; // 备注（如「已抵扣退款 ¥xx.xx」）
  final double amount; // 实付净额（全额退款后为 0.0）
  final double originalAmount;
  final ExpenseStatus status;
  final String updatedAt;

  const ExpenseRecord({
    required this.id,
    required this.orderId,
    this.tradeNo = '',
    required this.date,
    this.time = '12:00',
    required this.source,
    required this.title,
    this.counterparty = '',
    this.note = '',
    required this.amount,
    double? originalAmount,
    this.status = ExpenseStatus.ok,
    this.updatedAt = '',
  }) : originalAmount = originalAmount ?? amount;

  int get amountCents => (amount * 100).round();
  int get originalAmountCents => (originalAmount * 100).round();

  ExpenseRecord copyWith({
    String? source,
    String? note,
    double? amount,
    ExpenseStatus? status,
    String? updatedAt,
  }) {
    return ExpenseRecord(
      id: id,
      orderId: orderId,
      tradeNo: tradeNo,
      date: date,
      time: time,
      source: source ?? this.source,
      title: title,
      counterparty: counterparty,
      note: note ?? this.note,
      amount: amount ?? this.amount,
      originalAmount: originalAmount,
      status: status ?? this.status,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'orderId': orderId,
        'tradeNo': tradeNo,
        'date': date,
        'time': time,
        'source': source,
        'title': title,
        'counterparty': counterparty,
        'note': note,
        'amount': amount,
        'originalAmount': originalAmount,
        'status': status.name,
        'updatedAt': updatedAt,
      };

  factory ExpenseRecord.fromJson(Map<String, dynamic> json) {
    final stName = json['status']?.toString() ?? 'ok';
    final status = ExpenseStatus.values.firstWhere(
      (e) => e.name == stName,
      orElse: () => ExpenseStatus.ok,
    );
    final amt = (json['amount'] as num?)?.toDouble() ?? 0.0;
    return ExpenseRecord(
      id: json['id']?.toString() ?? '',
      orderId: json['orderId']?.toString() ?? '',
      tradeNo: json['tradeNo']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      time: json['time']?.toString() ?? '12:00',
      source: json['source']?.toString() ?? 'Manual',
      title: json['title']?.toString() ?? '',
      counterparty: json['counterparty']?.toString() ?? '',
      note: json['note']?.toString() ?? '',
      amount: amt,
      originalAmount: (json['originalAmount'] as num?)?.toDouble() ?? amt,
      status: status,
      updatedAt: json['updatedAt']?.toString() ?? '',
    );
  }
}

class RawBillRow {
  final String id;
  final String orderId; // 商户单号（跨平台合并与退款关联首选）
  final String tradeNo; // 平台交易流水号（精确幂等去重）
  final String date; // YYYY-MM-DD
  final String time; // HH:MM
  final String source;
  final String title;
  final String counterparty;
  final double amount;
  final bool isRefund;

  const RawBillRow({
    required this.id,
    required this.orderId,
    this.tradeNo = '',
    required this.date,
    this.time = '12:00',
    required this.source,
    required this.title,
    this.counterparty = '',
    required this.amount,
    this.isRefund = false,
  });

  int get amountCents => (amount * 100).round();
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
  static const List<String> _internalTransferKeywords = [
    '零钱通',
    '余额宝',
    '朝朝宝',
    '余利宝',
    '理财通',
    '信用卡还款',
    '花呗还款',
    '白条还款',
    '零钱提现',
    '零钱充值',
    '银行卡转入',
    '银行卡转出',
    '余额提现',
    '余额充值',
  ];

  /// 智能对账与四步清洗管道：将新导入的原始账单与既有账单合并
  static ReconcileResult reconcile(
    List<ExpenseRecord> existing,
    List<RawBillRow> incoming,
  ) {
    final list = List<ExpenseRecord>.from(existing);

    // 关键修复：微信/支付宝导出的 CSV 默认按时间倒序（最新在前，退款排在原消费前面）。
    // 先按时间正序（旧 → 新，同一分钟内消费先于退款）排序后再执行对账，确保退款必能匹配到原单！
    final sortedIncoming = List<RawBillRow>.from(incoming)
      ..sort((a, b) {
        final cmp = '${a.date} ${a.time}'.compareTo('${b.date} ${b.time}');
        if (cmp != 0) return cmp;
        if (a.isRefund == b.isRefund) return 0;
        return a.isRefund ? 1 : -1;
      });

    final seenTradeNos = <String>{};
    for (final e in list) {
      final tn = _normOrderId(e.tradeNo);
      if (tn.isNotEmpty) seenTradeNos.add(tn);
    }

    int added = 0;
    int crossMerged = 0;
    int dupSkipped = 0;
    int refundOffset = 0;
    int repurchaseKept = 0;
    final nowIso = DateTime.now().toIso8601String();

    for (final row in sortedIncoming) {
      final normOrder = _normOrderId(row.orderId);
      final normTrade = _normOrderId(row.tradeNo);
      final rowCents = row.amountCents;
      if (rowCents <= 0) continue;

      // 步 2a：交易流水号幂等保护（重复导入同一份或重叠时间段 CSV 直接跳过）
      if (normTrade.isNotEmpty && seenTradeNos.contains(normTrade)) {
        dupSkipped++;
        continue;
      }

      // 步 3 & 4：退款冲销（先精确/前缀匹配商户单号，再 30 天内同交易对方+同金额 1-to-1 LIFO 栈配对）
      if (row.isRefund) {
        int? matchIdx = _findRefundTargetByOrder(list, normOrder);
        matchIdx ??= _findRefundTargetByLifoPairing(list, row);
        if (matchIdx != null) {
          final orig = list[matchIdx];
          if (orig.status != ExpenseStatus.refunded && orig.amountCents > 0) {
            final remainingCents = (orig.amountCents - rowCents).clamp(0, 1 << 30);
            final refundedCents = orig.originalAmountCents - remainingCents;
            final isFullRefund = remainingCents == 0;
            final partialNote = isFullRefund
                ? ''
                : '已抵扣退款 ¥${(refundedCents / 100.0).toStringAsFixed(2)}';
            list[matchIdx] = orig.copyWith(
              amount: remainingCents / 100.0,
              status: isFullRefund ? ExpenseStatus.refunded : orig.status,
              note: partialNote,
              updatedAt: nowIso,
            );
            refundOffset++;
          }
        }
        if (normTrade.isNotEmpty) seenTradeNos.add(normTrade);
        continue;
      }

      // 步 2b：同商户单号跨平台合并 / 同平台重复导入过滤
      final existingOrderIdx = _findByOrder(list, normOrder);
      if (existingOrderIdx != null) {
        final ex = list[existingOrderIdx];
        if (!_sameSource(ex.source, row.source)) {
          list[existingOrderIdx] = ex.copyWith(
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
        if (normTrade.isNotEmpty) seenTradeNos.add(normTrade);
        continue;
      }

      // 步 2c：仅在无交易单号且无商户单号时才启用兜底指纹去重（避免误删同分钟两笔独立消费）
      final nearDup = normTrade.isEmpty &&
          normOrder.isEmpty &&
          list.any((e) =>
              e.status != ExpenseStatus.refunded &&
              e.date == row.date &&
              e.time == row.time &&
              e.amountCents == rowCents &&
              _sameCounterpartyOrTitle(e, row));
      if (nearDup) {
        dupSkipped++;
        continue;
      }

      // 步 4b：退款后重购识别（曾有同金额/近似商品退款，但本次为新单号或新流水）
      final hadRefund = list.any((e) =>
          e.status == ExpenseStatus.refunded &&
          e.originalAmountCents == rowCents &&
          _sameCounterpartyOrTitle(e, row));

      final rec = ExpenseRecord(
        id: row.id.isNotEmpty
            ? row.id
            : 'exp_${DateTime.now().microsecondsSinceEpoch}_$added',
        orderId: normOrder.isNotEmpty ? normOrder : (normTrade.isNotEmpty ? normTrade : row.id),
        tradeNo: normTrade,
        date: row.date,
        time: row.time,
        source: row.source,
        title: row.title,
        counterparty: row.counterparty,
        amount: rowCents / 100.0,
        originalAmount: rowCents / 100.0,
        status: hadRefund ? ExpenseStatus.repurchase : ExpenseStatus.ok,
        updatedAt: nowIso,
      );
      list.add(rec);
      if (normTrade.isNotEmpty) seenTradeNos.add(normTrade);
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

  /// 通用 CSV/XLSX 导出文本解析器：精准兼容微信支付、支付宝、云闪付、抖音、淘宝真实导出格式
  static List<RawBillRow> parseCsv(String csvText, {String? fallbackSource}) {
    final cleanText = csvText.replaceAll('\uFEFF', '');
    final rawRows = _parseCsvRows(cleanText);
    if (rawRows.isEmpty) return const [];

    final detectedSource = fallbackSource ?? _detectPlatform(cleanText);
    int headerIdx = -1;
    List<String> headers = const [];

    // 微信前约 16 行、支付宝前 4~25 行为说明摘要与 ---- 分隔线，向下扫描最多 100 行定位真表头
    for (int i = 0; i < rawRows.length && i < 100; i++) {
      final cols = rawRows[i];
      if (cols.length < 3) continue;
      final firstCell = cols.first;
      if (firstCell.startsWith('---') || firstCell.startsWith('===')) continue;
      final joined = cols.join(',');
      final hasTime = joined.contains('交易时间') ||
          joined.contains('交易创建时间') ||
          joined.contains('付款时间') ||
          joined.contains('创建时间') ||
          joined.contains('时间') ||
          joined.contains('Date');
      final hasAmt = joined.contains('金额') ||
          joined.contains('实付') ||
          joined.contains('Amount');
      if (hasTime && hasAmt) {
        headerIdx = i;
        headers = cols;
        break;
      }
    }

    if (headerIdx < 0) return const [];

    final colTime = _findCol(headers, ['交易时间', '付款时间', '交易创建时间', '创建时间', '时间', 'Date']);
    final colTradeType = _findCol(headers, ['交易类型', '交易分类', '分类', 'Category']);
    final colGoods = _findCol(headers, ['商品说明', '商品名称', '商品', 'Title']);
    final colCounterparty = _findCol(headers, ['交易对方', '商户名称', '商户', 'Merchant']);
    final colDir = _findCol(headers, ['收/支', '收支', '资金流向', 'Type']);
    final colAmt = _findCol(headers, ['金额(元)', '金额（元）', '金额', '实付金额', 'Amount']);
    final colStatus = _findCol(headers, ['当前状态', '交易状态', '资金状态', '状态', 'Status']);
    final colMerchantOrder = _findCol(headers, ['商户单号', '商家订单号', '商户订单号', '订单号', 'Order']);
    final colTradeNo = _findCol(headers, ['交易单号', '交易订单号', '交易号', '流水号']);

    final out = <RawBillRow>[];
    for (int i = headerIdx + 1; i < rawRows.length; i++) {
      final cols = List<String>.from(rawRows[i]);
      if (cols.length < 3) continue;
      if (cols.first.startsWith('---') || cols.first.startsWith('===')) continue;

      // 容错修复：部分非标 CSV 导出未给千分位金额加引号（如 ¥1,299.00 被拆成两列），自动合并还原
      if (colAmt >= 0 &&
          colAmt + 1 < cols.length &&
          RegExp(r'^[¥￥\-\+]?\d{1,3}$').hasMatch(cols[colAmt].trim()) &&
          RegExp(r'^\d{3}(\.\d{1,2})?$').hasMatch(cols[colAmt + 1].trim())) {
        cols[colAmt] = '${cols[colAmt].trim()}${cols[colAmt + 1].trim()}';
        cols.removeAt(colAmt + 1);
      }

      final rawTime = _cell(cols, colTime);
      final parsedDt = _parseDateAndTime(rawTime);
      if (parsedDt == null) continue;

      final rawAmt = _cell(cols, colAmt)
          .replaceAll('¥', '')
          .replaceAll('￥', '')
          .replaceAll(',', '')
          .replaceAll(' ', '')
          .replaceAll('\u3000', '');
      final amt = double.tryParse(rawAmt.replaceAll(RegExp(r'[^0-9.\-]'), ''))?.abs() ?? 0.0;
      if ((amt * 100).round() <= 0) continue;

      final dir = _cell(cols, colDir);
      final tradeType = _cell(cols, colTradeType);
      final status = _cell(cols, colStatus);
      final goods = _cell(cols, colGoods);
      final counterparty = _cell(cols, colCounterparty);
      final merchantOrder = _normOrderId(_cell(cols, colMerchantOrder));
      final tradeNo = _normOrderId(_cell(cols, colTradeNo));

      final combinedLabel = '$goods $counterparty $tradeType'.trim();

      // 优先识别退款行（支付宝真实导出的退款行常见「收/支=不计收支」且「交易状态=退款成功」）
      final isRefund = status.contains('退款成功') ||
          status.contains('已退款') ||
          status.contains('退款') ||
          status.contains('退回') ||
          dir.contains('退款') ||
          tradeType.contains('退款') ||
          goods.contains('退款') ||
          status.toLowerCase().contains('refund');

      // 原消费单若已被平台直接标记为「交易关闭 / 失败 / 对方已退还」，直接跳过
      if (status.contains('交易关闭') ||
          status.contains('已关闭') ||
          status.contains('失败') ||
          status.contains('对方已退还')) {
        continue;
      }

      // 微信/支付宝原消费单若状态已是「已全额退款」且为支出行，跳过原支出行；
      // 若是退款入账行（收入/不计收支）则保留用于冲销未标记原单
      if (status.contains('已全额退款') &&
          (dir == '支出' || dir.toLowerCase() == 'expense')) {
        continue;
      }

      // 部分退款原消费行（支出 + 已部分退款 / 部分退款）必须保留，后续由对应退款行扣减净额
      final isActualSpendWithPartialRefund =
          (dir == '支出' || dir.toLowerCase() == 'expense') &&
              (status.contains('部分退款') || status.contains('已部分退款'));
      final effectiveRefund = isRefund && !isActualSpendWithPartialRefund;

      // 跳过「不计收支 / 中性交易」与内部资金流转（仅当不是退款行时跳过）
      if (!effectiveRefund) {
        final isNonCashFlow = dir.contains('不计收支') ||
            dir.contains('其他') ||
            dir.contains('中性') ||
            dir == '/' ||
            dir == '-';
        if (isNonCashFlow || _isInternalTransfer(combinedLabel)) {
          continue;
        }
        // 跳过纯收入（工资、红包收款、转账收款等非退款收入）
        if (dir == '收入' || dir.toLowerCase() == 'income') {
          continue;
        }
      }

      // 组合友好标题（微信扫码/转账常见商品为 "/"，回退到交易对方或交易类型）
      String displayTitle;
      if (goods.isNotEmpty && goods != '/' && goods != '-') {
        displayTitle = goods;
      } else if (counterparty.isNotEmpty && counterparty != '/' && counterparty != '-') {
        displayTitle = counterparty;
      } else if (tradeType.isNotEmpty && tradeType != '/' && tradeType != '-') {
        displayTitle = tradeType;
      } else {
        displayTitle = detectedSource;
      }

      final primaryOrder = merchantOrder.isNotEmpty ? merchantOrder : tradeNo;
      out.add(RawBillRow(
        id: 'csv_${i}_${primaryOrder.isNotEmpty ? primaryOrder : parsedDt.$1}',
        orderId: primaryOrder,
        tradeNo: tradeNo,
        date: parsedDt.$1,
        time: parsedDt.$2,
        source: detectedSource,
        title: displayTitle,
        counterparty: (counterparty != '/' && counterparty != '-') ? counterparty : '',
        amount: amt,
        isRefund: effectiveRefund,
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

  static bool _isInternalTransfer(String text) {
    for (final k in _internalTransferKeywords) {
      if (text.contains(k)) return true;
    }
    return false;
  }

  static String _cell(List<String> cols, int idx) {
    if (idx < 0 || idx >= cols.length) return '';
    return cols[idx].replaceAll('\t', '').replaceAll('\u3000', '').trim();
  }

  static String _normOrderId(String raw) {
    final cleaned = raw
        .trim()
        .replaceAll('\t', '')
        .replaceAll('"', '')
        .replaceAll("'", '')
        .replaceAll(' ', '')
        .toUpperCase();
    if (cleaned == '/' || cleaned == '-') return '';
    return cleaned;
  }

  static int? _findByOrder(List<ExpenseRecord> list, String normOrder) {
    if (normOrder.isEmpty) return null;
    for (int i = 0; i < list.length; i++) {
      if (_normOrderId(list[i].orderId) == normOrder) return i;
    }
    return null;
  }

  /// 精确或前缀匹配商户单号（兼容支付宝/微信退款单号携带原单号前缀）
  static int? _findRefundTargetByOrder(List<ExpenseRecord> list, String normOrder) {
    if (normOrder.isEmpty) return null;
    // 1. 精确匹配（优先从最近一条往前找未退款单）
    for (int i = list.length - 1; i >= 0; i--) {
      final e = list[i];
      if (e.status != ExpenseStatus.refunded && _normOrderId(e.orderId) == normOrder) {
        return i;
      }
    }
    // 2. 前缀包含匹配（长度 >= 8 防止误匹配短串）
    if (normOrder.length >= 8) {
      for (int i = list.length - 1; i >= 0; i--) {
        final e = list[i];
        final eo = _normOrderId(e.orderId);
        if (e.status != ExpenseStatus.refunded &&
            eo.length >= 8 &&
            (normOrder.startsWith(eo) || eo.startsWith(normOrder))) {
          return i;
        }
      }
    }
    return null;
  }

  /// 步 4：无关联单号时的 1-to-1 LIFO 栈配对消除（30 天窗口）
  /// 遇到未关联退款时，向前消掉最近一笔「同交易对方/近似商品 + 同整数分金额 + 0 <= 退款日 - 消费日 <= 30 天」的未抵消消费
  static int? _findRefundTargetByLifoPairing(List<ExpenseRecord> list, RawBillRow refund) {
    final refundDt = DateTime.tryParse(refund.date);
    final refundCents = refund.amountCents;
    int? bestIdx;
    String bestStamp = '';

    for (int i = 0; i < list.length; i++) {
      final e = list[i];
      if (e.status == ExpenseStatus.refunded || e.amountCents != refundCents) continue;
      if (!_sameCounterpartyOrTitle(e, refund)) continue;

      if (refundDt != null) {
        final spendDt = DateTime.tryParse(e.date);
        if (spendDt != null) {
          final diffDays = refundDt.difference(spendDt).inDays;
          if (diffDays < 0 || diffDays > 30) continue;
        }
      }

      final stamp = '${e.date} ${e.time}';
      if (bestIdx == null || stamp.compareTo(bestStamp) >= 0) {
        bestIdx = i;
        bestStamp = stamp;
      }
    }
    return bestIdx;
  }

  static bool _sameSource(String a, String b) =>
      a.toLowerCase().contains(b.toLowerCase()) ||
      b.toLowerCase().contains(a.toLowerCase());

  static bool _sameCounterpartyOrTitle(ExpenseRecord e, RawBillRow row) {
    if (e.counterparty.isNotEmpty &&
        row.counterparty.isNotEmpty &&
        _similarTitle(e.counterparty, row.counterparty)) {
      return true;
    }
    final cleanRefundTitle = row.title
        .replaceAll('Refund:', '')
        .replaceAll('退款-', '')
        .replaceAll('退款:', '')
        .replaceAll('退款', '')
        .trim();
    return _similarTitle(e.title, cleanRefundTitle);
  }

  static bool _similarTitle(String a, String b) {
    final ca = a.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\u4e00-\u9fa5]'), '');
    final cb = b.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\u4e00-\u9fa5]'), '');
    if (ca.isEmpty || cb.isEmpty) return false;
    final pA = ca.length < 4 ? ca : ca.substring(0, 4);
    final pB = cb.length < 4 ? cb : cb.substring(0, 4);
    return cb.contains(pA) || ca.contains(pB);
  }

  static String _detectPlatform(String text) {
    if (text.contains('微信支付') || text.contains('WeChat')) return 'WeChat Pay';
    if (text.contains('支付宝') || text.contains('Alipay')) return 'Alipay';
    if (text.contains('云闪付') || text.contains('UnionPay')) return 'UnionPay';
    if (text.contains('抖音') || text.contains('Douyin')) return 'Douyin';
    if (text.contains('淘宝') || text.contains('Taobao')) return 'Taobao';
    return 'Bill CSV';
  }

  /// 按关键词优先级匹配列索引（先精确匹配，再包含匹配；避免微信「交易类型」抢占「收/支」或支付宝「交易订单号」抢占「商家订单号」）
  static int _findCol(List<String> headers, List<String> keys) {
    final normHeaders = headers
        .map((h) => h.replaceAll('\t', '').replaceAll('\u3000', '').trim())
        .toList();
    for (final k in keys) {
      for (int i = 0; i < normHeaders.length; i++) {
        if (normHeaders[i] == k) return i;
      }
    }
    for (final k in keys) {
      for (int i = 0; i < normHeaders.length; i++) {
        if (normHeaders[i].contains(k)) return i;
      }
    }
    return -1;
  }

  /// RFC-4180 多行安全 CSV 解析器（兼容带引号换行、双引号转义 ""、制表符与全角空格）
  static List<List<String>> _parseCsvRows(String input) {
    final rows = <List<String>>[];
    var row = <String>[];
    final cell = StringBuffer();
    bool inQuotes = false;

    void flushCell() {
      row.add(cell.toString().replaceAll('\t', '').replaceAll('\u3000', '').trim());
      cell.clear();
    }

    void flushRow() {
      flushCell();
      if (row.any((c) => c.isNotEmpty)) {
        rows.add(row);
      }
      row = <String>[];
    }

    for (int i = 0; i < input.length; i++) {
      final ch = input[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < input.length && input[i + 1] == '"') {
            cell.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else if (ch == '\r') {
          // ignore CR inside quoted cell
        } else if (ch == '\n') {
          cell.write(' ');
        } else {
          cell.write(ch);
        }
      } else {
        if (ch == '"') {
          inQuotes = true;
        } else if (ch == ',') {
          flushCell();
        } else if (ch == '\r') {
          if (i + 1 < input.length && input[i + 1] == '\n') i++;
          flushRow();
        } else if (ch == '\n') {
          flushRow();
        } else {
          cell.write(ch);
        }
      }
    }
    if (cell.isNotEmpty || row.isNotEmpty) {
      flushRow();
    }
    return rows;
  }

  static (String, String)? _parseDateAndTime(String raw) {
    final cleaned = raw.trim();
    final m = RegExp(r'(\d{4})[-/\.](\d{1,2})[-/\.](\d{1,2})(?:[\sT]+(\d{1,2}):(\d{2}))?')
        .firstMatch(cleaned);
    if (m != null) {
      final y = m.group(1)!;
      final mo = m.group(2)!.padLeft(2, '0');
      final d = m.group(3)!.padLeft(2, '0');
      final hh = (m.group(4) ?? '12').padLeft(2, '0');
      final mm = m.group(5) ?? '00';
      return ('$y-$mo-$d', '$hh:$mm');
    }
    // 兼容微信 .xlsx 中可能以 Excel 序列号存储的日期时间（如 46372.5104）
    final serial = double.tryParse(cleaned);
    if (serial != null && serial > 30000 && serial < 70000) {
      final days = serial.floor();
      final frac = serial - days;
      final base = DateTime.utc(1899, 12, 30).add(Duration(days: days));
      final totalMin = (frac * 24 * 60).round();
      final hh = (totalMin ~/ 60).clamp(0, 23).toString().padLeft(2, '0');
      final mm = (totalMin % 60).clamp(0, 59).toString().padLeft(2, '0');
      final y = base.year.toString().padLeft(4, '0');
      final mo = base.month.toString().padLeft(2, '0');
      final d = base.day.toString().padLeft(2, '0');
      return ('$y-$mo-$d', '$hh:$mm');
    }
    return null;
  }
}
