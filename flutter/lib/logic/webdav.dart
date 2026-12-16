/// EndShift v3.3 · WebDAV 静默自动同步客户端（坚果云 / Alist / Nextcloud / NAS）
/// 凭据仅保存在本机 SharedPreferences，绝不随备份 JSON 上传。
library;

import 'dart:convert';
import 'package:http/http.dart' as http;

class WebDavConfig {
  final bool enabled;
  final bool autoSync;
  final String serverUrl; // e.g. https://dav.jianguoyun.com/dav/
  final String username;
  final String password;
  final String remotePath; // e.g. /EndShift/endshift_backup.json
  final String lastSyncAt;

  const WebDavConfig({
    this.enabled = false,
    this.autoSync = true,
    this.serverUrl = 'https://dav.jianguoyun.com/dav/',
    this.username = '',
    this.password = '',
    this.remotePath = '/EndShift/endshift_backup.json',
    this.lastSyncAt = '',
  });

  bool get isConfigured =>
      serverUrl.trim().isNotEmpty &&
      username.trim().isNotEmpty &&
      password.trim().isNotEmpty &&
      (remotePath.trim().isNotEmpty || serverUrl.trim().toLowerCase().endsWith('.json'));

  WebDavConfig copyWith({
    bool? enabled,
    bool? autoSync,
    String? serverUrl,
    String? username,
    String? password,
    String? remotePath,
    String? lastSyncAt,
  }) {
    return WebDavConfig(
      enabled: enabled ?? this.enabled,
      autoSync: autoSync ?? this.autoSync,
      serverUrl: serverUrl ?? this.serverUrl,
      username: username ?? this.username,
      password: password ?? this.password,
      remotePath: remotePath ?? this.remotePath,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
    );
  }

  Map<String, dynamic> toLocalJson() => {
        'enabled': enabled,
        'autoSync': autoSync,
        'serverUrl': serverUrl,
        'username': username,
        'password': password,
        'remotePath': remotePath,
        'lastSyncAt': lastSyncAt,
      };

  factory WebDavConfig.fromLocalJson(Map<String, dynamic>? json) {
    if (json == null) return const WebDavConfig();
    return WebDavConfig(
      enabled: json['enabled'] == true,
      autoSync: json['autoSync'] != false,
      serverUrl: json['serverUrl']?.toString() ?? 'https://dav.jianguoyun.com/dav/',
      username: json['username']?.toString() ?? '',
      password: json['password']?.toString() ?? '',
      remotePath: json['remotePath']?.toString() ?? '/EndShift/endshift_backup.json',
      lastSyncAt: json['lastSyncAt']?.toString() ?? '',
    );
  }
}

class WebDavResult {
  final bool ok;
  final String message;
  final String? body;
  const WebDavResult(this.ok, this.message, {this.body});
}

class WebDavClient {
  static const Duration _timeout = Duration(seconds: 15);

  static Map<String, String> _authHeaders(WebDavConfig cfg) {
    final token = base64Encode(utf8.encode('${cfg.username.trim()}:${cfg.password}'));
    return {
      'Authorization': 'Basic $token',
      'User-Agent': 'EndShift/3.3.0',
    };
  }

  /// 智能拼接 WebDAV 目标 URI：
  /// 1. 若 serverUrl 本身已以 .json 结尾，直接使用该完整地址；
  /// 2. 防止 serverUrl 尾段与 remotePath 首段重复（如 /dav/EndShift/ + /EndShift/backup.json）。
  static Uri resolveTargetUri(String base, String relPath) {
    final rawBase = base.trim();
    if (rawBase.toLowerCase().endsWith('.json')) {
      return Uri.parse(rawBase);
    }
    final b = rawBase.endsWith('/') ? rawBase : '$rawBase/';
    var r = relPath.trim();
    if (r.startsWith('/')) r = r.substring(1);
    if (r.isEmpty) r = 'endshift_backup.json';

    final baseUri = Uri.parse(b);
    final baseSegs = baseUri.pathSegments.where((s) => s.isNotEmpty).toList();
    final relSegs = r.split('/').where((s) => s.isNotEmpty).toList();
    if (baseSegs.isNotEmpty && relSegs.length > 1 && baseSegs.last == relSegs.first) {
      relSegs.removeAt(0);
    }
    return Uri.parse('$b${relSegs.join('/')}');
  }

  /// 测试连接（优先 PROPFIND Depth:0 校验鉴权，回退 OPTIONS）
  static Future<WebDavResult> testConnection(WebDavConfig cfg) async {
    if (!cfg.isConfigured) {
      return const WebDavResult(false, 'Missing server URL or credentials');
    }
    try {
      final rawUrl = cfg.serverUrl.trim();
      final uri = rawUrl.toLowerCase().endsWith('.json')
          ? Uri.parse(rawUrl.substring(0, rawUrl.lastIndexOf('/') + 1))
          : Uri.parse(rawUrl);

      final propReq = http.Request('PROPFIND', uri)
        ..headers.addAll({
          ..._authHeaders(cfg),
          'Depth': '0',
        });
      final streamed = await propReq.send().timeout(_timeout);
      if (streamed.statusCode == 401 || streamed.statusCode == 403) {
        return WebDavResult(false, 'Auth failed (HTTP ${streamed.statusCode})');
      }
      if (streamed.statusCode >= 200 && streamed.statusCode < 400) {
        return WebDavResult(true, 'Connected (${streamed.statusCode})');
      }

      // 回退 OPTIONS
      final optReq = http.Request('OPTIONS', uri)..headers.addAll(_authHeaders(cfg));
      final optStreamed = await optReq.send().timeout(_timeout);
      if (optStreamed.statusCode >= 200 && optStreamed.statusCode < 400) {
        return WebDavResult(true, 'Connected (${optStreamed.statusCode})');
      }
      return WebDavResult(false, 'HTTP ${optStreamed.statusCode}');
    } catch (e) {
      return WebDavResult(false, e.toString());
    }
  }

  /// 逐级确保父目录存在（MKCOL），忽略 405 已存在
  static Future<void> _ensureParentDirs(WebDavConfig cfg, Uri targetUri) async {
    final baseRaw = cfg.serverUrl.trim();
    if (baseRaw.toLowerCase().endsWith('.json')) return;
    final baseUri = Uri.parse(baseRaw.endsWith('/') ? baseRaw : '$baseRaw/');
    final baseSegs = baseUri.pathSegments.where((s) => s.isNotEmpty).toList();
    final targetSegs = targetUri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (targetSegs.length <= baseSegs.length + 1) return;

    for (int i = baseSegs.length + 1; i < targetSegs.length; i++) {
      final dirPath = '/${targetSegs.sublist(0, i).join('/')}/';
      final dirUri = targetUri.replace(path: dirPath);
      try {
        final req = http.Request('MKCOL', dirUri)..headers.addAll(_authHeaders(cfg));
        await req.send().timeout(_timeout);
      } catch (_) {
        // 目录已存在或服务器不允许 MKCOL
      }
    }
  }

  /// 上传 JSON 备份文件（PUT）
  static Future<WebDavResult> uploadBackup(WebDavConfig cfg, String jsonContent) async {
    if (!cfg.isConfigured) {
      return const WebDavResult(false, 'WebDAV not configured');
    }
    try {
      final uri = resolveTargetUri(cfg.serverUrl, cfg.remotePath);
      await _ensureParentDirs(cfg, uri);
      final res = await http
          .put(
            uri,
            headers: {
              ..._authHeaders(cfg),
              'Content-Type': 'application/json; charset=utf-8',
            },
            body: utf8.encode(jsonContent),
          )
          .timeout(_timeout);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return WebDavResult(true, 'Uploaded (${res.statusCode})');
      }
      if (res.statusCode == 401 || res.statusCode == 403) {
        return WebDavResult(false, 'Auth failed (HTTP ${res.statusCode})');
      }
      return WebDavResult(false, 'Upload failed: HTTP ${res.statusCode}');
    } catch (e) {
      return WebDavResult(false, e.toString());
    }
  }

  /// 拉取远程 JSON 备份文件（GET）
  static Future<WebDavResult> downloadBackup(WebDavConfig cfg) async {
    if (!cfg.isConfigured) {
      return const WebDavResult(false, 'WebDAV not configured');
    }
    try {
      final uri = resolveTargetUri(cfg.serverUrl, cfg.remotePath);
      final res = await http.get(uri, headers: _authHeaders(cfg)).timeout(_timeout);
      if (res.statusCode == 200) {
        final decoded = utf8.decode(res.bodyBytes, allowMalformed: true).trim();
        if (decoded.isEmpty) {
          return const WebDavResult(false, 'Remote backup file is empty');
        }
        return WebDavResult(true, 'Downloaded', body: decoded);
      }
      if (res.statusCode == 401 || res.statusCode == 403) {
        return WebDavResult(false, 'Auth failed (HTTP ${res.statusCode})');
      }
      if (res.statusCode == 404) {
        return const WebDavResult(false, 'Remote backup not found (404)');
      }
      return WebDavResult(false, 'Download failed: HTTP ${res.statusCode}');
    } catch (e) {
      return WebDavResult(false, e.toString());
    }
  }
}
