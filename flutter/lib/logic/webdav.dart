/// EndShift v3.2 · WebDAV 静默自动同步客户端（坚果云 / Alist / Nextcloud / NAS）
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
      remotePath.trim().isNotEmpty;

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
      enabled: json['enabled'] as bool? ?? false,
      autoSync: json['autoSync'] as bool? ?? true,
      serverUrl: json['serverUrl'] as String? ?? 'https://dav.jianguoyun.com/dav/',
      username: json['username'] as String? ?? '',
      password: json['password'] as String? ?? '',
      remotePath: json['remotePath'] as String? ?? '/EndShift/endshift_backup.json',
      lastSyncAt: json['lastSyncAt'] as String? ?? '',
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
  static const Duration _timeout = Duration(seconds: 12);

  static Map<String, String> _authHeaders(WebDavConfig cfg) {
    final token = base64Encode(utf8.encode('${cfg.username.trim()}:${cfg.password}'));
    return {
      'Authorization': 'Basic $token',
      'User-Agent': 'EndShift/3.2.0',
    };
  }

  static Uri _resolveUri(String base, String relPath) {
    final b = base.trim().endsWith('/') ? base.trim() : '${base.trim()}/';
    final r = relPath.trim().startsWith('/') ? relPath.trim().substring(1) : relPath.trim();
    return Uri.parse('$b$r');
  }

  /// 测试连接（OPTIONS / PROPFIND）
  static Future<WebDavResult> testConnection(WebDavConfig cfg) async {
    if (!cfg.isConfigured) {
      return const WebDavResult(false, 'Missing server URL or credentials');
    }
    try {
      final uri = Uri.parse(cfg.serverUrl.trim());
      final req = http.Request('OPTIONS', uri)..headers.addAll(_authHeaders(cfg));
      final streamed = await req.send().timeout(_timeout);
      if (streamed.statusCode >= 200 && streamed.statusCode < 400) {
        return WebDavResult(true, 'Connected (${streamed.statusCode})');
      }
      return WebDavResult(false, 'HTTP ${streamed.statusCode}');
    } catch (e) {
      return WebDavResult(false, e.toString());
    }
  }

  /// 确保父目录存在（MKCOL），忽略 405 已存在
  static Future<void> _ensureParentDir(WebDavConfig cfg) async {
    final clean = cfg.remotePath.trim().startsWith('/')
        ? cfg.remotePath.trim().substring(1)
        : cfg.remotePath.trim();
    final parts = clean.split('/');
    if (parts.length <= 1) return;
    final dirPath = parts.sublist(0, parts.length - 1).join('/');
    try {
      final uri = _resolveUri(cfg.serverUrl, '$dirPath/');
      final req = http.Request('MKCOL', uri)..headers.addAll(_authHeaders(cfg));
      await req.send().timeout(_timeout);
    } catch (_) {
      // 忽略目录已存在或服务器不允许 MKCOL
    }
  }

  /// 上传 JSON 备份文件（PUT）
  static Future<WebDavResult> uploadBackup(WebDavConfig cfg, String jsonContent) async {
    if (!cfg.isConfigured) {
      return const WebDavResult(false, 'WebDAV not configured');
    }
    try {
      await _ensureParentDir(cfg);
      final uri = _resolveUri(cfg.serverUrl, cfg.remotePath);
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
      final uri = _resolveUri(cfg.serverUrl, cfg.remotePath);
      final res = await http.get(uri, headers: _authHeaders(cfg)).timeout(_timeout);
      if (res.statusCode == 200) {
        return WebDavResult(true, 'Downloaded', body: utf8.decode(res.bodyBytes));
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
