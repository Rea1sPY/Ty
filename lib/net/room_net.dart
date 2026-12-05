import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Connection to a room on the relay. The relay only forwards frames; all
/// game rules live on the phones.
class RoomNet {
  WebSocket? _ws;
  Timer? _ping;
  bool _closed = false;

  String myId = '';
  String hostId = '';
  final Set<String> peers = {};

  bool get isHost => myId.isNotEmpty && myId == hostId;
  bool get closed => _closed;

  void Function(String from, Map<String, dynamic> d)? onMsg;
  void Function(String id)? onJoin;
  void Function(String id)? onLeave;
  void Function()? onHostChanged;
  void Function(String reason)? onClosed;

  /// Returns null on success, otherwise a message for the player.
  Future<String?> connect({required String base, required String code, required bool create}) async {
    final uri = '$base/r/$code${create ? '?create=1' : ''}';
    WebSocket ws;
    try {
      ws = await WebSocket.connect(uri).timeout(const Duration(seconds: 12));
    } catch (e) {
      final s = e.toString();
      if (s.contains('404')) return 'اتاقی با این کد پیدا نشد.';
      if (s.contains('409')) return 'این کد قبلاً استفاده شده است. دوباره تلاش کنید.';
      if (s.contains('429')) return 'ظرفیت اتاق تکمیل است.';
      return 'اتصال به سرور آنلاین برقرار نشد. اینترنت و آدرس سرور را بررسی کنید.';
    }
    _ws = ws;
    final hello = Completer<String?>();
    ws.listen(
      (raw) => _onRaw(raw, hello),
      onDone: () => _down(ws, hello),
      onError: (_) => _down(ws, hello),
      cancelOnError: true,
    );
    final r = await hello.future.timeout(const Duration(seconds: 8), onTimeout: () => 'پاسخی از سرور دریافت نشد.');
    if (r == null) {
      _ping = Timer.periodic(const Duration(seconds: 20), (_) => _out({'k': 'ping'}));
    } else {
      await close();
    }
    return r;
  }

  void _onRaw(dynamic raw, Completer<String?> hello) {
    if (raw is! String) return;
    Map<String, dynamic> o;
    try {
      o = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    final id = '${o['id']}';
    switch ('${o['k']}') {
      case 'hello':
        myId = id;
        hostId = '${o['host']}';
        final list = o['peers'];
        if (list is List) peers.addAll(list.map((e) => '$e'));
        if (!hello.isCompleted) hello.complete(null);
      case 'join':
        peers.add(id);
        onJoin?.call(id);
      case 'leave':
        peers.remove(id);
        onLeave?.call(id);
      case 'host':
        hostId = id;
        onHostChanged?.call();
      case 'msg':
        final d = o['d'];
        if (d is Map) onMsg?.call('${o['from']}', Map<String, dynamic>.from(d));
    }
  }

  void _down(WebSocket ws, Completer<String?> hello) {
    if (ws != _ws) return;
    _ping?.cancel();
    if (!hello.isCompleted) hello.complete('اتصال قطع شد.');
    if (!_closed) {
      _closed = true;
      onClosed?.call('ارتباط با سرور قطع شد.');
    }
  }

  void _out(Map<String, dynamic> m) {
    try {
      _ws?.add(jsonEncode(m));
    } catch (_) {}
  }

  void broadcast(Map<String, dynamic> d) => _out({'k': 'bc', 'd': d});

  void sendTo(String id, Map<String, dynamic> d) => _out({'k': 'to', 'to': id, 'd': d});

  Future<void> close() async {
    _closed = true;
    _ping?.cancel();
    try {
      await _ws?.close();
    } catch (_) {}
  }
}
