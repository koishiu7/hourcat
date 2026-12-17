/// EndShift v4.0 · 财务账户、资产负债表、三侧收支天平与银行动账短信本地解析引擎
library;

import 'expense.dart';
import 'pay.dart';

enum AccountType {
  debitCard('储蓄卡', 'Debit Card', '儲蓄卡'),
  creditCard('信用卡', 'Credit Card', '信用卡'),
  ewallet('微信/支付宝', 'E-Wallet', '電子錢包'),
  investment('投资账户', 'Investment', '投資帳戶'),
  loan('花呗/贷款', 'Credit Line', '信貸/負債');

  final String zhLabel;
  final String enLabel;
  final String twLabel;

  const AccountType(this.zhLabel, this.enLabel, this.twLabel);

  bool get isLiability =>
      this == AccountType.creditCard || this == AccountType.loan;

  bool get isInvestment => this == AccountType.investment;

  bool get isLiquidAsset =>
      this == AccountType.debitCard || this == AccountType.ewallet;

  static AccountType fromId(String? id) {
    for (final t in AccountType.values) {
      if (t.name == id) return t;
    }
    return AccountType.debitCard;
  }
}

class FinanceAccount {
  final String id;
  final String name;
  final String bankName;
  final String last4;
  final AccountType type;
  final double balance; // 对于储蓄/投资为正资产；对于信用卡/贷款为当前欠款
  final double? creditLimit;
  final String updatedAt;

  const FinanceAccount({
    required this.id,
    required this.name,
    this.bankName = '',
    this.last4 = '',
    required this.type,
    required this.balance,
    this.creditLimit,
    this.updatedAt = '',
  });

  FinanceAccount copyWith({
    String? id,
    String? name,
    String? bankName,
    String? last4,
    AccountType? type,
    double? balance,
    double? creditLimit,
    String? updatedAt,
  }) {
    return FinanceAccount(
      id: id ?? this.id,
      name: name ?? this.name,
      bankName: bankName ?? this.bankName,
      last4: last4 ?? this.last4,
      type: type ?? this.type,
      balance: balance ?? this.balance,
      creditLimit: creditLimit ?? this.creditLimit,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'bankName': bankName,
        'last4': last4,
        'type': type.name,
        'balance': balance,
        if (creditLimit != null) 'creditLimit': creditLimit,
        'updatedAt': updatedAt,
      };

  factory FinanceAccount.fromJson(Map<String, dynamic> j) {
    return FinanceAccount(
      id: j['id']?.toString() ?? '',
      name: j['name']?.toString() ?? '',
      bankName: j['bankName']?.toString() ?? '',
      last4: j['last4']?.toString() ?? '',
      type: AccountType.fromId(j['type']?.toString()),
      balance: (j['balance'] as num?)?.toDouble() ?? 0.0,
      creditLimit: (j['creditLimit'] as num?)?.toDouble(),
      updatedAt: j['updatedAt']?.toString() ?? '',
    );
  }
}

/// 三侧收支天平（收入 / 开支 / 投资）+ 资产负债汇总
class FinanceBalanceSummary {
  final String month;
  final double salaryIncome;
  final double extraIncome;
  final double monthlyExpense;
  final double monthlyInvestment;
  final double monthlyBudget;
  final double liquidAssets;
  final double investmentAssets;
  final double totalLiabilities;

  const FinanceBalanceSummary({
    required this.month,
    required this.salaryIncome,
    required this.extraIncome,
    required this.monthlyExpense,
    required this.monthlyInvestment,
    required this.monthlyBudget,
    required this.liquidAssets,
    required this.investmentAssets,
    required this.totalLiabilities,
  });

  double get totalIncome => salaryIncome + extraIncome;
  double get netCashSurplus => totalIncome - monthlyExpense;
  double get freeCashAfterInvest =>
      totalIncome - monthlyExpense - monthlyInvestment;
  double get budgetRemaining => monthlyBudget - monthlyExpense;
  double get budgetUsageRatio =>
      monthlyBudget > 0 ? (monthlyExpense / monthlyBudget) : 0.0;
  bool get isOverBudget => monthlyBudget > 0 && monthlyExpense > monthlyBudget;

  double get totalAssets => liquidAssets + investmentAssets;
  double get netWorth => totalAssets - totalLiabilities;

  static FinanceBalanceSummary compute({
    required String month,
    required List<WorkRecord> records,
    required PaySettings settings,
    required List<ExpenseRecord> expenses,
    required List<FinanceAccount> accounts,
    required double monthlyBudget,
    double? manualInvestment,
    DayType Function(String)? dayTypeResolver,
  }) {
    final summary = Pay.summarize(
      records,
      month,
      settings,
      dayTypeResolver: dayTypeResolver,
    );
    final salaryIncome = summary.netPay;

    double expSum = 0;
    double invSum = 0;
    for (final e in expenses) {
      if (e.isExcludedSavings) continue;
      if (!e.date.startsWith(month)) continue;
      final cat = e.effectiveCategory;
      if (cat == ExpenseCategory.investment) {
        invSum += e.amount;
      } else {
        expSum += e.amount;
      }
    }

    double liquid = 0;
    double invest = 0;
    double liab = 0;
    for (final a in accounts) {
      if (a.type.isLiability) {
        liab += a.balance;
      } else if (a.type.isInvestment) {
        invest += a.balance;
      } else {
        liquid += a.balance;
      }
    }

    return FinanceBalanceSummary(
      month: month,
      salaryIncome: salaryIncome,
      extraIncome: 0,
      monthlyExpense: expSum,
      monthlyInvestment: manualInvestment ?? invSum,
      monthlyBudget: monthlyBudget,
      liquidAssets: liquid,
      investmentAssets: invest,
      totalLiabilities: liab,
    );
  }
}

class ParsedBankSms {
  final String bankName;
  final String last4;
  final bool isIncome;
  final bool isCreditCard;
  final double amount;
  final double? balanceAfter;
  final String summary;

  const ParsedBankSms({
    required this.bankName,
    required this.last4,
    required this.isIncome,
    required this.isCreditCard,
    required this.amount,
    this.balanceAfter,
    required this.summary,
  });
}

/// 纯端侧银行动账短信解析器（无需密码或联网授权）
class BankSmsParser {
  static final RegExp _bankTagRe = RegExp(r'【([^】]{2,12})】');
  static final RegExp _last4Re = RegExp(r'(?:尾号|末四位|卡号)\s*\*?\s*(\d{4})');
  static final RegExp _amountRe = RegExp(
    r'(?:消费|支出|扣款|付款|转出|取款|支付|入账|转入|收入|存入|代发工资|退款|人民币|RMB|￥|¥)\s*([0-9,]+\.?\d{0,2})\s*元?',
  );
  static final RegExp _balanceRe = RegExp(
    r'(?:余额|可用余额|活期余额|当前余额)\s*(?:为|人民币|RMB|￥|¥)?\s*([0-9,]+\.?\d{0,2})\s*元?',
  );

  static ParsedBankSms? parse(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;

    // 拦截验证码短信
    if (text.contains('验证码') || text.contains('校验码') || text.contains('动态密码')) {
      return null;
    }

    final hasBankHint = text.contains('银行') ||
        text.contains('尾号') ||
        text.contains('信用卡') ||
        text.contains('储蓄卡') ||
        text.contains('余额');
    if (!hasBankHint) return null;

    final bankMatch = _bankTagRe.firstMatch(text);
    final bankName = bankMatch?.group(1)?.trim() ?? '银行账户';
    final last4Match = _last4Re.firstMatch(text);
    final last4 = last4Match?.group(1) ?? '';

    final amtMatch = _amountRe.firstMatch(text);
    if (amtMatch == null) return null;
    final amount =
        double.tryParse((amtMatch.group(1) ?? '').replaceAll(',', '')) ?? 0.0;
    if (amount <= 0) return null;

    final balMatch = _balanceRe.firstMatch(text);
    final balanceAfter = balMatch != null
        ? double.tryParse((balMatch.group(1) ?? '').replaceAll(',', ''))
        : null;

    final isIncome = text.contains('入账') ||
        text.contains('转入') ||
        text.contains('收入') ||
        text.contains('代发工资') ||
        text.contains('退款') ||
        text.contains('存入');
    final isCreditCard = text.contains('信用卡');

    return ParsedBankSms(
      bankName: bankName,
      last4: last4,
      isIncome: isIncome,
      isCreditCard: isCreditCard,
      amount: amount,
      balanceAfter: balanceAfter,
      summary: '$bankName${last4.isNotEmpty ? '($last4)' : ''} '
          '${isIncome ? '+' : '-'}¥${amount.toStringAsFixed(2)}',
    );
  }
}
