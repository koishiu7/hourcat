/// EndShift v3.3 · Daily Task Log & Local Android SMS-to-Task Parser
/// All SMS parsing runs 100% locally on-device; nothing is uploaded except optional user WebDAV backup.
library;

import 'dart:convert';
import 'package:flutter/services.dart';
import 'pay.dart';

enum TaskCategory { pickup, travel, bill, schedule, general }

class TaskItem {
  final String id;
  final String date; // YYYY-MM-DD
  final String time; // HH:MM (optional, empty if all-day)
  final String title;
  final String detail;
  final TaskCategory category;
  final String source; // manual / sms
  final String sourceHash; // deduplication key for SMS imports
  final bool done;
  final String createdAt;

  const TaskItem({
    required this.id,
    required this.date,
    this.time = '',
    required this.title,
    this.detail = '',
    this.category = TaskCategory.general,
    this.source = 'manual',
    this.sourceHash = '',
    this.done = false,
    this.createdAt = '',
  });

  TaskItem copyWith({
    String? date,
    String? time,
    String? title,
    String? detail,
    TaskCategory? category,
    bool? done,
  }) {
    return TaskItem(
      id: id,
      date: date ?? this.date,
      time: time ?? this.time,
      title: title ?? this.title,
      detail: detail ?? this.detail,
      category: category ?? this.category,
      source: source,
      sourceHash: sourceHash,
      done: done ?? this.done,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'time': time,
        'title': title,
        'detail': detail,
        'category': category.name,
        'source': source,
        'sourceHash': sourceHash,
        'done': done,
        'createdAt': createdAt,
      };

  factory TaskItem.fromJson(Map<String, dynamic> json) {
    final catName = json['category']?.toString() ?? 'general';
    final category = TaskCategory.values.firstWhere(
      (e) => e.name == catName,
      orElse: () => TaskCategory.general,
    );
    return TaskItem(
      id: json['id']?.toString() ?? '',
      date: json['date']?.toString() ?? Pay.dateKey(DateTime.now()),
      time: json['time']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      detail: json['detail']?.toString() ?? '',
      category: category,
      source: json['source']?.toString() ?? 'manual',
      sourceHash: json['sourceHash']?.toString() ?? '',
      done: json['done'] == true,
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}

class RawSmsMessage {
  final String id;
  final String address;
  final String body;
  final DateTime receivedAt;

  const RawSmsMessage({
    required this.id,
    required this.address,
    required this.body,
    required this.receivedAt,
  });
}

class SmsParseBatchResult {
  final List<TaskItem> tasks;
  final int scannedCount;
  final int addedCount;
  final int skippedDuplicateCount;

  const SmsParseBatchResult({
    required this.tasks,
    required this.scannedCount,
    required this.addedCount,
    required this.skippedDuplicateCount,
  });
}

class SmsTaskParser {
  /// Extract actionable tasks from a single SMS message (returns null if non-actionable e.g. pure OTP / ad).
  static TaskItem? parseMessage(RawSmsMessage msg) {
    final body = msg.body.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (body.length < 6) return null;

    // Filter out pure verification codes (验证码) that have no pickup/schedule/travel context
    final isOtpOnly = RegExp(r'(验证码|校验码|动态码|verification code|one-time)', caseSensitive: false)
            .hasMatch(body) &&
        !RegExp(r'(取件|驿站|快递|丰巢|菜鸟|车次|航班|预约|还款)').hasMatch(body);
    if (isOtpOnly) return null;

    final senderTag = _extractBracketSender(body) ?? msg.address.trim();
    final hash = msg.id.startsWith('paste_') ? _stableHash('paste|$body') : _stableHash('${msg.id}|${msg.receivedAt.millisecondsSinceEpoch}|$body');
    final defaultDate = Pay.dateKey(msg.receivedAt);

    // 1. Express / Delivery Pickup Code (快递取件码)
    final pickupCodeMatch = RegExp(
      r'(?:取件码|提货码|取货码|凭码|取件号|领取码)[^\wA-Za-z0-9]{0,4}([A-Za-z0-9]{1,4}(?:[-—][A-Za-z0-9]{1,5}){1,3}|[A-Za-z0-9]{4,10})',
    ).firstMatch(body);
    final isPickup = pickupCodeMatch != null ||
        RegExp(r'(菜鸟驿站|丰巢|妈妈驿站|兔喜|快递柜|已到站|已放入|请凭|取包裹)').hasMatch(body);
    if (isPickup) {
      final code = pickupCodeMatch?.group(1) ??
          RegExp(r'\b(\d{1,3}-\d{1,3}-\d{3,5})\b').firstMatch(body)?.group(1) ??
          '';
      final station = senderTag.isNotEmpty ? senderTag : '快递驿站';
      final title = code.isNotEmpty ? '取件 · $station [$code]' : '取件 · $station';
      return TaskItem(
        id: 'sms_${msg.receivedAt.millisecondsSinceEpoch}_${hash.substring(0, 6)}',
        date: defaultDate,
        time: '${Pay.pad2(msg.receivedAt.hour)}:${Pay.pad2(msg.receivedAt.minute)}',
        title: title,
        detail: body,
        category: TaskCategory.pickup,
        source: 'sms',
        sourceHash: hash,
        createdAt: DateTime.now().toIso8601String(),
      );
    }

    // 2. Travel / Train / Flight (12306 / 高铁 / 航班)
    final trainMatch = RegExp(r'\b([GDCZTKLY]\d{1,4})次?').firstMatch(body);
    final flightMatch = RegExp(r'\b([A-Z]{2}\d{3,4})\b').firstMatch(body);
    final isTravel = trainMatch != null ||
        (flightMatch != null && RegExp(r'(航班|登机|起飞|值机|flight|boarding)', caseSensitive: false).hasMatch(body)) ||
        RegExp(r'(12306|铁路|火车票|动车|高铁|航班起飞|登机口)').hasMatch(body);
    if (isTravel) {
      final code = trainMatch?.group(1) ?? flightMatch?.group(1) ?? '';
      final targetDate = _extractDate(body, msg.receivedAt) ?? defaultDate;
      final targetTime = _extractTime(body) ?? '';
      final title = code.isNotEmpty ? '出行 · $code' : '出行 · ${senderTag.isNotEmpty ? senderTag : "行程提醒"}';
      return TaskItem(
        id: 'sms_${msg.receivedAt.millisecondsSinceEpoch}_${hash.substring(0, 6)}',
        date: targetDate,
        time: targetTime,
        title: title,
        detail: body,
        category: TaskCategory.travel,
        source: 'sms',
        sourceHash: hash,
        createdAt: DateTime.now().toIso8601String(),
      );
    }

    // 3. Bills / Repayment / Utility Due (还款 / 账单 / 缴费)
    final isBill = RegExp(r'(最后还款日|到期还款|账单金额|应还|花呗|白条|信用卡.*还款|水费|电费|燃气费|话费余额不足|欠费|缴费提醒)')
        .hasMatch(body);
    if (isBill) {
      final amtMatch = RegExp(r'(?:人民币|RMB|¥|￥|金额|应还)[^\d]{0,4}(\d+(?:,\d{3})*(?:\.\d{1,2})?)').firstMatch(body);
      final amt = amtMatch != null ? ' ¥${amtMatch.group(1)}' : '';
      final targetDate = _extractDate(body, msg.receivedAt) ?? defaultDate;
      final bank = senderTag.isNotEmpty ? senderTag : '账单缴费';
      return TaskItem(
        id: 'sms_${msg.receivedAt.millisecondsSinceEpoch}_${hash.substring(0, 6)}',
        date: targetDate,
        time: '',
        title: '缴费 · $bank$amt',
        detail: body,
        category: TaskCategory.bill,
        source: 'sms',
        sourceHash: hash,
        createdAt: DateTime.now().toIso8601String(),
      );
    }

    // 4. Appointments / Meetings / Interviews / Medical (预约 / 挂号 / 会议 / 面试)
    final isSchedule = RegExp(
      r'(预约成功|挂号成功|就诊|复诊|面试通知|会议提醒|体检|办理业务|appointment|interview|meeting)',
      caseSensitive: false,
    ).hasMatch(body);
    if (isSchedule) {
      final targetDate = _extractDate(body, msg.receivedAt) ?? defaultDate;
      final targetTime = _extractTime(body) ?? '';
      final org = senderTag.isNotEmpty ? senderTag : '日程提醒';
      return TaskItem(
        id: 'sms_${msg.receivedAt.millisecondsSinceEpoch}_${hash.substring(0, 6)}',
        date: targetDate,
        time: targetTime,
        title: '日程 · $org',
        detail: body,
        category: TaskCategory.schedule,
        source: 'sms',
        sourceHash: hash,
        createdAt: DateTime.now().toIso8601String(),
      );
    }

    return null;
  }

  /// Parse multiple SMS messages and merge into existing tasks with deduplication.
  static SmsParseBatchResult mergeFromSms(
    List<TaskItem> existing,
    List<RawSmsMessage> messages, {
    Set<String> dismissedHashes = const {},
  }) {
    final list = List<TaskItem>.from(existing);
    final seenHashes = <String>{
      for (final t in list)
        if (t.sourceHash.isNotEmpty) t.sourceHash,
      ...dismissedHashes,
    };

    int added = 0;
    int skipped = 0;

    for (final msg in messages) {
      final parsed = parseMessage(msg);
      if (parsed == null) continue;
      if (parsed.sourceHash.isNotEmpty && seenHashes.contains(parsed.sourceHash)) {
        skipped++;
        continue;
      }
      list.add(parsed);
      if (parsed.sourceHash.isNotEmpty) seenHashes.add(parsed.sourceHash);
      added++;
    }

    list.sort(_compareTasks);
    return SmsParseBatchResult(
      tasks: list,
      scannedCount: messages.length,
      addedCount: added,
      skippedDuplicateCount: skipped,
    );
  }

  /// Parse pasted SMS text (supports one or multiple messages separated by blank lines).
  static SmsParseBatchResult mergeFromPastedText(
    List<TaskItem> existing,
    String rawText, {
    DateTime? now,
    Set<String> dismissedHashes = const {},
  }) {
    final ts = now ?? DateTime.now();
    final blocks = rawText
        .split(RegExp(r'\n\s*\n'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (blocks.isEmpty) {
      return SmsParseBatchResult(
        tasks: existing,
        scannedCount: 0,
        addedCount: 0,
        skippedDuplicateCount: 0,
      );
    }
    final msgs = <RawSmsMessage>[];
    for (int i = 0; i < blocks.length; i++) {
      msgs.add(RawSmsMessage(
        id: 'paste_$i',
        address: '',
        body: blocks[i],
        receivedAt: ts,
      ));
    }
    final res = mergeFromSms(existing, msgs, dismissedHashes: dismissedHashes);
    // If user explicitly pasted a single note that didn't match SMS keywords, create a general task so it's never lost
    if (res.addedCount == 0 && res.skippedDuplicateCount == 0 && blocks.length == 1) {
      final txt = blocks.first;
      final hash = _stableHash('paste|$txt');
      final already = existing.any((t) => t.sourceHash == hash) || dismissedHashes.contains(hash);
      if (already) {
        return SmsParseBatchResult(
          tasks: existing,
          scannedCount: 1,
          addedCount: 0,
          skippedDuplicateCount: 1,
        );
      }
      final targetDate = _extractDate(txt, ts) ?? Pay.dateKey(ts);
      final targetTime = _extractTime(txt) ?? '';
      final item = TaskItem(
        id: 'task_${ts.millisecondsSinceEpoch}',
        date: targetDate,
        time: targetTime,
        title: txt.length > 36 ? '${txt.substring(0, 36)}…' : txt,
        detail: txt.length > 36 ? txt : '',
        category: TaskCategory.general,
        source: 'sms',
        sourceHash: hash,
        createdAt: ts.toIso8601String(),
      );
      final next = List<TaskItem>.from(existing)..add(item)..sort(_compareTasks);
      return SmsParseBatchResult(
        tasks: next,
        scannedCount: 1,
        addedCount: 1,
        skippedDuplicateCount: 0,
      );
    }
    return res;
  }

  static int _compareTasks(TaskItem a, TaskItem b) {
    if (a.done != b.done) return a.done ? 1 : -1;
    final dc = b.date.compareTo(a.date);
    if (dc != 0) return dc;
    return a.time.compareTo(b.time);
  }

  static String? _extractBracketSender(String body) {
    final m = RegExp(r'【([^】]{2,16})】').firstMatch(body) ??
        RegExp(r'\[([^\]]{2,16})\]').firstMatch(body);
    return m?.group(1)?.trim();
  }

  static String? _extractDate(String body, DateTime ref) {
    final full = RegExp(r'(20\d{2})[-/.年](\d{1,2})[-/.月](\d{1,2})').firstMatch(body);
    if (full != null) {
      final y = int.parse(full.group(1)!);
      final m = int.parse(full.group(2)!);
      final d = int.parse(full.group(3)!);
      if (m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        return '$y-${Pay.pad2(m)}-${Pay.pad2(d)}';
      }
    }
    final md = RegExp(r'(\d{1,2})月(\d{1,2})[日号]').firstMatch(body);
    if (md != null) {
      final m = int.parse(md.group(1)!);
      final d = int.parse(md.group(2)!);
      if (m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        var y = ref.year;
        if (m < ref.month - 2) y += 1;
        return '$y-${Pay.pad2(m)}-${Pay.pad2(d)}';
      }
    }
    if (body.contains('明天') || body.contains('明日')) {
      return Pay.dateKey(ref.add(const Duration(days: 1)));
    }
    if (body.contains('后天')) {
      return Pay.dateKey(ref.add(const Duration(days: 2)));
    }
    return null;
  }

  static String? _extractTime(String body) {
    final m = RegExp(r'\b([01]?\d|2[0-3]):([0-5]\d)\b').firstMatch(body);
    if (m != null) {
      return '${Pay.pad2(int.parse(m.group(1)!))}:${m.group(2)!}';
    }
    return null;
  }

  static String _stableHash(String input) {
    final bytes = utf8.encode(input);
    var h = 2166136261;
    for (final b in bytes) {
      h ^= b;
      h = (h * 16777619) & 0xFFFFFFFF;
    }
    return h.toRadixString(16).padLeft(8, '0');
  }
}

class NativeSmsResponse {
  final bool ok;
  final bool permissionDenied;
  final List<RawSmsMessage> messages;
  final String? error;

  const NativeSmsResponse({
    required this.ok,
    this.permissionDenied = false,
    this.messages = const [],
    this.error,
  });
}

class NativePickedFile {
  final bool ok;
  final bool cancelled;
  final String name;
  final String content;
  final String? error;

  const NativePickedFile({
    required this.ok,
    this.cancelled = false,
    this.name = '',
    this.content = '',
    this.error,
  });
}

/// Lightweight Android native bridge (zero external plugin build overhead).
class NativeBridge {
  static const MethodChannel _ch = MethodChannel('com.koishiu.hourcat/native');

  /// Read recent inbox SMS on Android (requests READ_SMS permission at runtime if needed).
  static Future<NativeSmsResponse> readRecentSms({int days = 7}) async {
    try {
      final res = await _ch.invokeMethod<dynamic>('readRecentSms', {'days': days});
      if (res is Map) {
        final status = res['status']?.toString() ?? '';
        if (status == 'denied') {
          return const NativeSmsResponse(ok: false, permissionDenied: true);
        }
        if (status == 'ok') {
          final rawList = (res['messages'] as List? ?? []);
          final msgs = <RawSmsMessage>[];
          for (final item in rawList) {
            if (item is Map) {
              final ms = (item['dateMs'] as num?)?.toInt() ??
                  DateTime.now().millisecondsSinceEpoch;
              msgs.add(RawSmsMessage(
                id: item['id']?.toString() ?? '',
                address: item['address']?.toString() ?? '',
                body: item['body']?.toString() ?? '',
                receivedAt: DateTime.fromMillisecondsSinceEpoch(ms),
              ));
            }
          }
          return NativeSmsResponse(ok: true, messages: msgs);
        }
        return NativeSmsResponse(ok: false, error: res['error']?.toString());
      }
      return const NativeSmsResponse(ok: false, error: 'Unsupported platform');
    } on MissingPluginException {
      return const NativeSmsResponse(ok: false, error: 'SMS sync is supported on Android');
    } catch (e) {
      return NativeSmsResponse(ok: false, error: e.toString());
    }
  }

  /// Pick a local .json or .csv text file via Android SAF (auto-handles UTF-8 & GB18030).
  static Future<NativePickedFile> pickTextFile() async {
    try {
      final res = await _ch.invokeMethod<dynamic>('pickTextFile');
      if (res is Map) {
        final status = res['status']?.toString() ?? '';
        if (status == 'cancelled') {
          return const NativePickedFile(ok: false, cancelled: true);
        }
        if (status == 'ok') {
          return NativePickedFile(
            ok: true,
            name: res['name']?.toString() ?? '',
            content: res['content']?.toString() ?? '',
          );
        }
        return NativePickedFile(ok: false, error: res['error']?.toString());
      }
      return const NativePickedFile(ok: false, error: 'Unsupported platform');
    } on MissingPluginException {
      return const NativePickedFile(ok: false, error: 'File picker is supported on Android');
    } catch (e) {
      return NativePickedFile(ok: false, error: e.toString());
    }
  }

  /// Launch installed Google Tasks app or fall back to https://tasks.google.com/
  static Future<bool> openGoogleTasks() async {
    try {
      final raw = await _ch.invokeMethod<dynamic>('openGoogleTasks');
      if (raw is Map && raw['status']?.toString() == 'ok') return true;
      return false;
    } catch (_) {
      return false;
    }
  }
}
