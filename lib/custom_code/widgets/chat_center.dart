// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/custom_code/actions/index.dart'; // Imports custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import '/custom_code/widgets/pdfam_confirm_dialog.dart';
import '/custom_code/widgets/live_stream_view.dart';

import '/custom_code/widgets/sample_kit.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '/custom_code/widgets/private_love_flow.dart';

const Color _gold = Color(0xFFD4AF37);
const Color _navy = Color(0xFF060E1F);
const Color _card = Color(0xFF0C224A);
const Color _muted = Color(0xFFB9C2D6);

Future<Map<String, dynamic>> _fn(String name,
    [Map<String, dynamic> data = const {}]) async {
  final r = await FirebaseFunctions.instanceFor(region: 'us-central1')
      .httpsCallable(name)
      .call(data);
  return Map<String, dynamic>.from(r.data as Map);
}

const String _host = 'chat.stream-io-api.com';

List<Map<String, dynamic>> _list(dynamic v) => [
      for (final e in (v as List? ?? const []))
        Map<String, dynamic>.from(e as Map)
    ];

Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

/// A conversation as returned by Stream.
class PdfamChannel {
  PdfamChannel(Map<String, dynamic> j, this.me) {
    final c = _map(j['channel']);
    id = (c['id'] ?? '').toString();
    name = (c['name'] ?? '').toString();
    lastMessageAt = DateTime.tryParse((c['last_message_at'] ?? '').toString());
    members = _list(j['members']);
    messages = _list(j['messages']);
    unread = 0;
    for (final r in _list(j['read'])) {
      if (_map(r['user'])['id'] == me) {
        unread = (r['unread_messages'] as num? ?? 0).toInt();
      }
    }
  }
  final String me;
  late final String id, name;
  late final DateTime? lastMessageAt;
  late final List<Map<String, dynamic>> members, messages;
  late int unread;
}

/// One Stream connection per signed-in member.
class PdfamChat {
  PdfamChat._(this.uid, this.apiKey, this._token);
  final String uid, apiKey;
  String _token;
  DateTime _issued = DateTime.now();
  String _connection = '';
  WebSocketChannel? _socket;
  Timer? _health;
  bool _closed = false;
  final _events = StreamController<String>.broadcast();
  final unread = ValueNotifier<bool>(false);

  /// Emits the type of every live event.
  Stream<String> get events => _events.stream;

  Future<void> _refreshToken() async {
    if (DateTime.now().difference(_issued).inHours < 20) return;
    _token = (await _fn('getStreamToken'))['token'].toString();
    _issued = DateTime.now();
  }

  Uri _uri(String path) => Uri.https(_host, path, {
        'api_key': apiKey,
        if (_connection.isNotEmpty) 'connection_id': _connection,
      });

  Map<String, String> get _headers =>
      {'authorization': _token, 'stream-auth-type': 'jwt'};

  Future<Map<String, dynamic>> _req(String path,
      [Map<String, dynamic>? body]) async {
    await _refreshToken();
    final r = body == null
        ? await http.get(_uri(path), headers: _headers)
        : await http.post(_uri(path),
            headers: {..._headers, 'content-type': 'application/json'},
            body: jsonEncode(body));
    if (r.statusCode >= 300) throw Exception('chat ${r.statusCode}');
    return _map(jsonDecode(utf8.decode(r.bodyBytes)));
  }

  void _connect() {
    if (_closed) return;
    final url =
        Uri(scheme: 'wss', host: _host, path: '/connect', queryParameters: {
      'json': jsonEncode({
        'user_id': uid,
        'user_details': {'id': uid},
        'server_determines_connection_id': true,
      }),
      'api_key': apiKey,
      'authorization': _token,
      'stream-auth-type': 'jwt',
    });
    void retry() {
      _health?.cancel();
      _connection = '';
      if (!_closed) Timer(const Duration(seconds: 10), _connect);
    }

    try {
      _socket = WebSocketChannel.connect(url);
      _socket!.ready.catchError((_) {});
      _socket!.stream.listen((raw) {
        final e = _map(jsonDecode(raw.toString()));
        final id = (e['connection_id'] ?? '').toString();
        if (id.isNotEmpty && _connection.isEmpty) {
          _connection = id;
          _health = Timer.periodic(
              const Duration(seconds: 25),
              (_) => _socket?.sink.add(jsonEncode([
                    {'type': 'health.check', 'client_id': _connection}
                  ])));
          _events.add('connected');
        }
        final type = (e['type'] ?? '').toString();
        if (type.startsWith('message.') ||
            type.startsWith('notification.') ||
            type.startsWith('channel.')) {
          if (type == 'message.new' || type == 'notification.message_new') {
            checkUnread();
          }
          _events.add(type);
        }
      }, onDone: retry, onError: (_) => retry(), cancelOnError: true);
    } catch (_) {
      retry();
    }
  }

  void close() {
    _closed = true;
    _health?.cancel();
    _socket?.sink.close();
  }

  Future<void> checkUnread() async {
    try {
      final r = await _req('/unread');
      unread.value = ((r['total_unread_count'] as num?) ?? 0) > 0;
    } catch (_) {}
  }

  Future<List<PdfamChannel>> channels() async {
    final r = await _req('/channels', {
      'filter_conditions': {
        'type': 'messaging',
        'members': {
          r'$in': [uid]
        },
      },
      'sort': [
        {'field': 'last_message_at', 'direction': -1}
      ],
      'state': true,
      'watch': _connection.isNotEmpty,
      'limit': 30,
      'message_limit': 1,
    });
    return [for (final c in _list(r['channels'])) PdfamChannel(c, uid)];
  }

  Future<PdfamChannel> channel(String id) async => PdfamChannel(
      await _req('/channels/messaging/$id/query', {
        'state': true,
        'watch': _connection.isNotEmpty,
        'messages': {'limit': 80},
      }),
      uid);

  Future<void> send(String id, {String text = '', String imageUrl = ''}) async {
    await _req('/channels/messaging/$id/message', {
      'message': {
        if (text.isNotEmpty) 'text': text,
        if (imageUrl.isNotEmpty)
          'attachments': [
            {'type': 'image', 'image_url': imageUrl}
          ],
      }
    });
  }

  Future<String> uploadImage(String id, Uint8List bytes) async {
    await _refreshToken();
    final req = http.MultipartRequest(
        'POST', _uri('/channels/messaging/$id/image'))
      ..headers.addAll(_headers)
      ..files.add(
          http.MultipartFile.fromBytes('file', bytes, filename: 'photo.jpg'));
    final r = await http.Response.fromStream(await req.send());
    if (r.statusCode >= 300) throw Exception('upload ${r.statusCode}');
    return _map(jsonDecode(r.body))['file'].toString();
  }

  Future<void> markRead(String id) async {
    try {
      await _req('/channels/messaging/$id/read', <String, dynamic>{});
      await checkUnread();
    } catch (_) {}
  }
}

PdfamChat? _chat;
Future<PdfamChat>? _connecting;
String _chatUid = '';

Future<PdfamChat> pdfamChatClient() {
  final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  if (uid.isEmpty) return Future.error('signed out');
  if (_chatUid == uid && _connecting != null) return _connecting!;
  _chat?.close();
  _chat = null;
  _chatUid = uid;
  return _connecting = () async {
    try {
      final t = await _fn('getStreamToken');
      final client =
          PdfamChat._(uid, t['apiKey'].toString(), t['token'].toString());
      client._connect();
      client.checkUnread();
      return _chat = client;
    } catch (e) {
      _connecting = null;
      _chatUid = '';
      rethrow;
    }
  }();
}

String _err(Object e) => e is FirebaseFunctionsException
    ? (e.message ?? 'Please try again.')
    : 'Please try again.';

void _say(BuildContext context, String m) {
  if (!context.mounted) return;
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(m)));
}

Future<void> _push(BuildContext context, Widget w) =>
    Navigator.of(context, rootNavigator: true)
        .push<void>(MaterialPageRoute<void>(builder: (_) => w));

/// Keep Stream in step with the profile Block / Unblock buttons.
void pdfamSyncBlock(String otherUid, bool blocked) {
  _fn(blocked ? 'blockUserChat' : 'unblockUserChat', {'otherUid': otherUid})
      .then((_) {}, onError: (_) {});
}

Future<void> pdfamOpenMessages(BuildContext context) =>
    _push(context, const PdfamMessagesScreen());

/// Open (or create) the direct message with a member.
Future<void> pdfamOpenDm(BuildContext context, String handle) async {
  try {
    final r = await _fn('createDmChannel', {'otherHandle': handle});
    if (context.mounted) {
      await _push(context, PdfamThreadScreen(r['channelId'].toString()));
    }
  } catch (e) {
    _say(context, _err(e));
  }
}

InputDecoration _field(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0x99F5F1E6)),
      filled: true,
      fillColor: _card,
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: _gold.withOpacity(0.35))),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _gold)),
    );

BoxDecoration _box([double a = 0.35]) => BoxDecoration(
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: _gold.withOpacity(a)),
    gradient: pdfamCardGradient);

Widget _goldButton(String label, VoidCallback? onTap) => SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
            backgroundColor: _gold,
            foregroundColor: _navy,
            disabledBackgroundColor: _gold.withOpacity(0.35),
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16))),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
    );

PreferredSizeWidget _bar(String title, [List<Widget>? actions]) => AppBar(
      backgroundColor: _navy,
      surfaceTintColor: _navy,
      iconTheme: const IconThemeData(color: _gold),
      elevation: 0,
      title: Text(title,
          style: const TextStyle(
              color: Color(0xFFF5F1E6),
              fontSize: 19,
              fontWeight: FontWeight.w700)),
      actions: actions,
    );

Future<void> _sheet(BuildContext context, Widget child) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          constraints:
              BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.8),
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: _navy,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
              border: Border.all(color: _gold.withOpacity(0.6))),
          child:
              SafeArea(top: false, child: SingleChildScrollView(child: child)),
        ),
      ),
    );

Widget _avatar(String name, String image, [double size = 44]) => Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _card,
        border: Border.all(color: _gold.withOpacity(0.7)),
        image: image.isEmpty
            ? null
            : DecorationImage(image: NetworkImage(image), fit: BoxFit.cover),
      ),
      child: image.isNotEmpty
          ? null
          : Text(
              name.replaceFirst('@', '').isEmpty
                  ? '?'
                  : name.replaceFirst('@', '')[0].toUpperCase(),
              style:
                  const TextStyle(color: _gold, fontWeight: FontWeight.w700)),
    );

/// The other person (DM) or the group name.
(String, String, bool) _title(PdfamChannel ch) {
  if (ch.name.isNotEmpty) return (ch.name, '', true);
  for (final m in ch.members) {
    if (m['user_id'] != ch.me) {
      final u = _map(m['user']);
      return (
        (u['name'] ?? 'Member').toString(),
        (u['image'] ?? '').toString(),
        false
      );
    }
  }
  return ('Conversation', '', false);
}

/// Messages icon for the Home top bar, with a plain gold unread dot.
class ChatCenter extends StatefulWidget {
  const ChatCenter({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  State<ChatCenter> createState() => _ChatCenterState();
}

class _ChatCenterState extends State<ChatCenter> {
  PdfamChat? client;

  @override
  void initState() {
    super.initState();
    pdfamChatClient().then((c) {
      if (mounted) setState(() => client = c);
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => pdfamOpenMessages(context),
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: FlutterFlowTheme.of(context).tertiary,
              border: Border.all(
                  color: FlutterFlowTheme.of(context).primary.withOpacity(0.6)),
            ),
            child:
                const Icon(Icons.chat_bubble_outline, size: 19, color: _gold),
          ),
          if (client != null)
            Positioned(
              right: 1,
              top: 1,
              child: ValueListenableBuilder<bool>(
                valueListenable: client!.unread,
                builder: (_, on, __) => on
                    ? Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                            color: _gold,
                            shape: BoxShape.circle,
                            border: Border.all(color: _navy, width: 1.5)))
                    : const SizedBox.shrink(),
              ),
            ),
        ]),
      );
}

class PdfamMessagesScreen extends StatefulWidget {
  const PdfamMessagesScreen({super.key});

  @override
  State<PdfamMessagesScreen> createState() => _MessagesState();
}

class _MessagesState extends State<PdfamMessagesScreen> {
  List<PdfamChannel>? channels;
  String error = '';
  StreamSubscription? _events;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(const Duration(seconds: 20), (_) => _load());
  }

  Future<void> _load() async {
    try {
      final c = await pdfamChatClient();
      _events ??= c.events.listen((_) => _load());
      final list = await c.channels();
      if (mounted) {
        setState(() {
          channels = list;
          error = '';
        });
      }
    } catch (_) {
      if (mounted && channels == null) {
        setState(() => error = 'Messages are not available right now.');
      }
    }
  }

  @override
  void dispose() {
    _events?.cancel();
    _poll?.cancel();
    super.dispose();
  }

  String _when(DateTime? d) {
    if (d == null) return '';
    final t = d.toLocal(), n = DateTime.now();
    if (t.year == n.year && t.month == n.month && t.day == n.day) {
      final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
      return '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
    }
    return '${t.month}/${t.day}';
  }

  Widget _row(PdfamChannel ch) {
    final (name, image, group) = _title(ch);
    final last = ch.messages.isEmpty ? null : ch.messages.last;
    final preview = last == null
        ? 'Say hello'
        : last['deleted_at'] != null
            ? 'Message removed'
            : (last['text'] ?? '').toString().isNotEmpty
                ? last['text'].toString()
                : 'Photo';
    final unread = ch.unread > 0;
    return GestureDetector(
      onTap: () async {
        await _push(context, PdfamThreadScreen(ch.id));
        _load();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: _box(),
        child: Row(children: [
          group
              ? Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _navy,
                      border: Border.all(color: _gold.withOpacity(0.7))),
                  child:
                      const Icon(Icons.group_outlined, color: _gold, size: 22))
              : _avatar(name, image),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(name,
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(
                            color: Color(0xFFF5F1E6),
                            fontSize: 15,
                            fontWeight: FontWeight.w700))),
                const SizedBox(height: 3),
                Text(preview,
                    maxLines: 2,
                    style: TextStyle(
                        color: unread ? Color(0xFFF5F1E6) : _muted,
                        fontSize: 13)),
              ])),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(_when(ch.lastMessageAt),
                style: const TextStyle(color: _muted, fontSize: 11)),
            const SizedBox(height: 6),
            Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                    color: unread ? _gold : Colors.transparent,
                    shape: BoxShape.circle)),
          ]),
        ]),
      ),
    );
  }

  Future<void> _newMessage() async {
    String? channelId;
    await _sheet(context, _NewMessage((id) => channelId = id));
    if (channelId != null && mounted) {
      await _push(context, PdfamThreadScreen(channelId!));
      _load();
    }
  }

  String _filter = 'all';

  Widget _filterPill(String id, String label) {
    final on = _filter == id;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => _filter = id),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
              color: on ? _gold.withOpacity(0.16) : _card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: on ? _gold : _gold.withOpacity(0.25))),
          child: Text(label,
              style: TextStyle(
                  color: on ? _gold : Color(0xFFF5F1E6),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }

  Widget _sampleRow(String key, Widget leading, String name, String text,
          {Widget? trailing, Widget? tag, required VoidCallback onTap}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: pdfamSampleBox(),
          child: Column(children: [
            pdfamSampleBar(key),
            const SizedBox(height: 10),
            Row(children: [
              leading,
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(name,
                        style: const TextStyle(
                            color: Color(0xFFF5F1E6),
                            fontSize: 15,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(text,
                        style: const TextStyle(color: _muted, fontSize: 12.5)),
                    if (tag != null) ...[const SizedBox(height: 6), tag],
                  ])),
              if (trailing != null) ...[const SizedBox(width: 8), trailing],
            ]),
          ]),
        ),
      );

  Widget _samplePhoto(String file, double size, double radius) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.network(pdfamSampleUrl(file),
            width: size, height: size, fit: BoxFit.cover),
      );

  Future<void> _sampleChat() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: _card,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Expanded(
                        child: Text('Sample Chat Preview',
                            style: TextStyle(
                                color: _gold,
                                fontSize: 16,
                                fontWeight: FontWeight.w700))),
                    IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close, color: _gold)),
                  ]),
                  pdfamSamplePill(),
                  const SizedBox(height: 14),
                  Row(children: [
                    _samplePhoto('sample_chat_family.jpg', 34, 17),
                    const SizedBox(width: 8),
                    const Text('Aunt Sarah',
                        style: TextStyle(
                            color: Color(0xFFF5F1E6),
                            fontWeight: FontWeight.w700)),
                  ]),
                  const SizedBox(height: 10),
                  _samplePhoto('sample_chat_family.jpg', 220, 14),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: _navy, borderRadius: BorderRadius.circular(14)),
                    child: const Text(
                        'Thinking of you all today. Sending dinner over.',
                        style: TextStyle(color: Color(0xFFF5F1E6))),
                  ),
                  const SizedBox(height: 14),
                  _goldButton(
                      '\u2661 Send Love Token',
                      () => pdfamSampleInfo(ctx, 'Send Love Token',
                          'In a real chat this sends a private Love Token to the person you are talking with.')),
                ]),
          ),
        ),
      );

  List<Widget> _samples(bool Function(String) show) {
    final real = channels ?? const <PdfamChannel>[];
    PdfamSampleStore.real('msg_guide', real.any((c) => !_title(c).$3));
    PdfamSampleStore.real('msg_pool', real.any((c) => _title(c).$3));
    return [
      if (_filter != 'group' && show('msg_guide'))
        _sampleRow(
            'msg_guide',
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _navy,
                  border: Border.all(color: _gold)),
              child: const Text('PDFAM',
                  style: TextStyle(
                      color: _gold, fontSize: 9, fontWeight: FontWeight.w800)),
            ),
            'PDFAM Guide',
            'Welcome! Tap here to see how 1-on-1 photo chat works.',
            trailing: _samplePhoto('sample_chat_family.jpg', 46, 8),
            onTap: _sampleChat),
      if (_filter != 'direct' && show('msg_pool'))
        _sampleRow(
            'msg_pool',
            _samplePhoto('sample_feed_sunday_table.jpg', 44, 22),
            'Sample: Family Care Pool',
            'Family Care Pool \u2014 Coordinate meals & private Love Tokens \u2014 zero public dollar totals.',
            tag: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: const Color(0xFF2E7D4F),
                  borderRadius: BorderRadius.circular(8)),
              child: const Text('Active Pool',
                  style: TextStyle(color: Color(0xFFF5F1E6), fontSize: 10.5)),
            ),
            onTap: () => pdfamSampleInfo(context, 'Family Care Pool',
                'This is a sample. Start a group from New Message to coordinate meals and private Love Tokens with your family.')),
    ];
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _navy,
        appBar: AppBar(
          backgroundColor: _navy,
          surfaceTintColor: _navy,
          iconTheme: const IconThemeData(color: _gold),
          elevation: 0,
          titleSpacing: 0,
          title: pdfamTitle('Messages'),
          actions: [
            Center(
              child: GestureDetector(
                onTap: _newMessage,
                child: Container(
                  margin: const EdgeInsets.only(right: 16),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                      color: _gold, borderRadius: BorderRadius.circular(10)),
                  child: const Text('New Message  \u2295',
                      style: TextStyle(
                          color: _navy,
                          fontSize: 13,
                          fontWeight: FontWeight.w800)),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: PdfamSamplesOn(builder: (context, show) {
            if (error.isEmpty && channels == null) {
              return const Center(
                  child: CircularProgressIndicator(color: _gold));
            }
            final shown = [
              for (final c in channels ?? const <PdfamChannel>[])
                if (_filter == 'all' || (_filter == 'group') == _title(c).$3) c
            ];
            final samples = channels == null ? <Widget>[] : _samples(show);
            return ListView(padding: const EdgeInsets.all(16), children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  _filterPill('all', 'All Messages'),
                  _filterPill('group', 'Care Pools'),
                  _filterPill('direct', 'Private Chats'),
                ]),
              ),
              const SizedBox(height: 16),
              if (error.isNotEmpty)
                Text(error, style: const TextStyle(color: _muted)),
              for (final c in shown) _row(c),
              ...samples,
              if (error.isEmpty && shown.isEmpty && samples.isEmpty)
                const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                        'Your conversations with family and friends appear here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: _muted))),
            ]);
          }),
        ),
      );
}

class _NewMessage extends StatefulWidget {
  const _NewMessage(this.onChannel);
  final void Function(String) onChannel;

  @override
  State<_NewMessage> createState() => _NewMessageState();
}

class _NewMessageState extends State<_NewMessage> {
  final handle = TextEditingController(), name = TextEditingController();
  List<String> circle = [];
  final picked = <String>{};
  bool group = false, busy = false;
  String error = '';

  @override
  void initState() {
    super.initState();
    FirebaseFirestore.instance
        .collection('users')
        .doc(FirebaseAuth.instance.currentUser?.uid)
        .collection('legacyCircle')
        .get()
        .then((q) {
      if (mounted) {
        setState(() => circle = q.docs
            .map((d) => (d.data()['handle'] ?? '').toString())
            .where((h) => h.isNotEmpty)
            .toList());
      }
    }).catchError((_) {});
  }

  @override
  void dispose() {
    handle.dispose();
    name.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final r = group
          ? await _fn('createGroupChannel',
              {'name': name.text.trim(), 'handles': picked.toList()})
          : await _fn('createDmChannel', {'otherHandle': handle.text.trim()});
      widget.onChannel(r['channelId'].toString());
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = _err(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(group ? 'New group' : 'New message',
              style: const TextStyle(
                  color: Color(0xFFF5F1E6),
                  fontSize: 18,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          if (!group)
            TextField(
                controller: handle,
                autocorrect: false,
                style: const TextStyle(color: Color(0xFFF5F1E6)),
                decoration: _field('@handle'))
          else ...[
            TextField(
                controller: name,
                maxLength: 60,
                style: const TextStyle(color: Color(0xFFF5F1E6)),
                decoration: _field('Group name')),
            if (circle.isEmpty)
              const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text('Add people to your Legacy Circle first.',
                      style: TextStyle(color: _muted))),
            for (final h in circle)
              CheckboxListTile(
                value: picked.contains(h),
                activeColor: _gold,
                checkColor: _navy,
                contentPadding: EdgeInsets.zero,
                title: Text('@$h',
                    style: const TextStyle(color: Color(0xFFF5F1E6))),
                onChanged: (v) => setState(
                    () => v == true ? picked.add(h) : picked.remove(h)),
              ),
          ],
          if (error.isNotEmpty)
            Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(error,
                    style: const TextStyle(color: Colors.redAccent))),
          const SizedBox(height: 16),
          _goldButton(
              busy ? 'Please wait' : (group ? 'Create group' : 'Start chat'),
              busy ? null : _start),
          Center(
              child: TextButton(
                  onPressed: () => setState(() => group = !group),
                  child: Text(
                      group
                          ? 'Message one person instead'
                          : 'Create a group from your Legacy Circle',
                      style: const TextStyle(color: _gold)))),
        ],
      );
}

class PdfamThreadScreen extends StatefulWidget {
  const PdfamThreadScreen(this.channelId, {super.key});
  final String channelId;

  @override
  State<PdfamThreadScreen> createState() => _ThreadState();
}

class _ThreadState extends State<PdfamThreadScreen> {
  PdfamChat? chat;
  PdfamChannel? channel;
  StreamSubscription? _events;
  Timer? _poll;
  final input = TextEditingController();
  Set<String> blocked = {};
  bool sending = false;
  String error = '';

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    try {
      final c = await pdfamChatClient();
      final b = await FirebaseFirestore.instance
          .collection('users')
          .doc(c.uid)
          .collection('blocked')
          .get();
      blocked = b.docs.map((d) => d.id).toSet();
      chat = c;
      await _load();
      _events = c.events.listen((t) {
        if (t != 'message.read' && t != 'notification.mark_read') _load();
      });
      _poll = Timer.periodic(const Duration(seconds: 12), (_) => _load());
    } catch (_) {
      if (mounted) setState(() => error = 'Could not open this conversation.');
    }
  }

  Future<void> _load() async {
    try {
      final ch = await chat!.channel(widget.channelId);
      if (!mounted) return;
      setState(() => channel = ch);
      if (ch.unread > 0) chat!.markRead(ch.id);
    } catch (_) {
      if (mounted && channel == null) {
        setState(() => error = 'Could not open this conversation.');
      }
    }
  }

  @override
  void dispose() {
    _events?.cancel();
    _poll?.cancel();
    input.dispose();
    super.dispose();
  }

  Future<void> _send([Uint8List? photo]) async {
    final text = input.text.trim();
    if (channel == null || sending || (photo == null && text.isEmpty)) return;
    setState(() => sending = true);
    try {
      if (photo != null) {
        final url = await chat!.uploadImage(widget.channelId, photo);
        await chat!.send(widget.channelId, imageUrl: url);
      } else {
        await chat!.send(widget.channelId, text: text);
        input.clear();
      }
      await _load();
    } catch (_) {
      _say(context, 'Message not sent. Please try again.');
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _photo() async {
    final x = await ImagePicker().pickImage(
        source: ImageSource.gallery, maxWidth: 1600, imageQuality: 80);
    if (x == null) return;
    await _send(await x.readAsBytes());
  }

  void _options(Map<String, dynamic> m) {
    final sender = _map(m['user']);
    final senderId = (sender['id'] ?? '').toString();
    final handle =
        (sender['name'] ?? 'member').toString().replaceFirst('@', '');
    Widget row(IconData icon, String label, Future<void> Function() run) =>
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: _box(),
          child: ListTile(
            leading: Icon(icon, color: _gold),
            title:
                Text(label, style: const TextStyle(color: Color(0xFFF5F1E6))),
            onTap: () async {
              Navigator.pop(context);
              await run();
            },
          ),
        );
    _sheet(
        context,
        Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Safety Options',
              style: TextStyle(
                  color: Color(0xFFF5F1E6),
                  fontSize: 17,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          row(Icons.flag_outlined, 'Report message', () async {
            try {
              await _fn('reportContent', {'kind': 'chat', 'id': m['id']});
              _say(context, "Thanks, we'll review this.");
            } catch (e) {
              _say(context, _err(e));
            }
          }),
          row(Icons.block_outlined, 'Block @$handle', () async {
            try {
              await _fn('blockUserChat', {'otherUid': senderId});
              _say(context, 'Blocked');
              if (!mounted) return;
              if ((channel?.name ?? '').isEmpty) {
                Navigator.pop(context);
              } else {
                setState(() => blocked.add(senderId));
              }
            } catch (e) {
              _say(context, _err(e));
            }
          }),
          OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                  foregroundColor: Color(0xFFF5F1E6),
                  minimumSize: const Size.fromHeight(48),
                  side: BorderSide(color: _gold.withOpacity(0.5))),
              child: const Text('Cancel')),
        ]));
  }

  void _menu() {
    final ch = channel;
    if (ch == null) return;
    final group = ch.name.isNotEmpty;
    Map<String, dynamic> other = const {};
    for (final m in ch.members) {
      final u = _map(m['user']);
      if (u['id'] != chat!.uid) other = u;
    }
    final handle = (other['name'] ?? 'member').toString().replaceFirst('@', '');
    Widget row(IconData icon, String label, Future<void> Function() run) =>
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: _box(),
          child: ListTile(
            leading: Icon(icon, color: _gold),
            title:
                Text(label, style: const TextStyle(color: Color(0xFFF5F1E6))),
            onTap: () async {
              Navigator.pop(context);
              try {
                await run();
              } catch (e) {
                _say(context, _err(e));
              }
            },
          ),
        );
    _sheet(
        context,
        Column(mainAxisSize: MainAxisSize.min, children: [
          row(Icons.flag_outlined, 'Report', () async {
            Map<String, dynamic>? last;
            for (final m in ch.messages) {
              if (_map(m['user'])['id'] != chat!.uid &&
                  m['deleted_at'] == null) {
                last = m;
              }
            }
            if (last == null) {
              _say(context, 'There is nothing from others to report yet.');
              return;
            }
            await _fn('reportContent', {'kind': 'chat', 'id': last['id']});
            _say(context, "Thanks, we'll review this.");
          }),
          if (group)
            row(Icons.logout, 'Leave group', () async {
              await _fn('leaveGroupChannel', {'channelId': widget.channelId});
              if (mounted) Navigator.pop(context);
            })
          else if (other.isNotEmpty)
            row(Icons.block_outlined, 'Block @$handle', () async {
              await _fn('blockUserChat', {'otherUid': other['id']});
              _say(context, 'Blocked');
              if (mounted) Navigator.pop(context);
            }),
        ]));
  }

  // Newest Care Pool card in this conversation (messages are newest first).
  String _poolIn(List<Map<String, dynamic>> newestFirst) {
    for (final m in newestFirst) {
      final id = (m['care_pool_id'] ?? '').toString();
      if (id.isNotEmpty && m['id'] == 'pool_$id') return id;
    }
    return '';
  }

  Widget _bubble(Map<String, dynamic> m) {
    final sender = _map(m['user']);
    final mine = sender['id'] == chat!.uid;
    final removed = m['deleted_at'] != null || m['type'] == 'deleted';
    final poolId = (m['care_pool_id'] ?? '').toString();
    if (poolId.isNotEmpty && m['id'] == 'pool_$poolId') {
      return _PoolCard(poolId, widget.channelId,
          key: ValueKey('$poolId${m['care_pool_closed']}'));
    }
    final callId = (m['thank_you_call_id'] ?? '').toString();
    final images = [
      for (final a in _list(m['attachments']))
        if (a['type'] == 'image') (a['image_url'] ?? '').toString()
    ];
    final group = channel!.name.isNotEmpty;
    final text = (m['text'] ?? '').toString();
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: mine || removed ? null : () => _options(m),
        child: Container(
          constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.75),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: mine ? _gold : _card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _gold.withOpacity(mine ? 1 : 0.35)),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (group && !mine)
              Text((sender['name'] ?? '').toString(),
                  style: const TextStyle(
                      color: _gold,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700)),
            if (removed)
              Text('Message removed',
                  style: TextStyle(color: mine ? _navy : _muted))
            else ...[
              for (final url in images)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(url,
                        width: 220,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                            Icons.broken_image_outlined,
                            color: _muted)),
                  ),
                ),
              if (text.isNotEmpty)
                Text(text,
                    style: TextStyle(
                        color: mine ? _navy : Color(0xFFF5F1E6),
                        fontSize: 14.5)),
              if (callId.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      color: _navy, borderRadius: BorderRadius.circular(12)),
                  child: PdfamThankYouActions(
                      key: ValueKey('ty$callId'), callId: callId),
                ),
            ],
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ch = channel;
    final visible = (ch?.messages ?? const <Map<String, dynamic>>[])
        .where((m) => !blocked.contains(_map(m['user'])['id']))
        .toList()
        .reversed
        .toList();
    final group = (ch?.name ?? '').isNotEmpty;
    return Scaffold(
      backgroundColor: _navy,
      appBar: _bar(ch == null ? '' : _title(ch).$1, [
        if (ch != null)
          IconButton(
              tooltip: 'Chat options',
              onPressed: _menu,
              icon: const Icon(Icons.more_horiz, color: _gold)),
      ]),
      body: SafeArea(
        child: ch == null
            ? Center(
                child: error.isEmpty
                    ? const CircularProgressIndicator(color: _gold)
                    : Text(error, style: const TextStyle(color: _muted)))
            : Column(children: [
                if (group)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await _sheet(context, _PoolForm(widget.channelId));
                        _load();
                      },
                      style: OutlinedButton.styleFrom(
                          foregroundColor: _gold,
                          minimumSize: const Size.fromHeight(44),
                          side: BorderSide(color: _gold.withOpacity(0.5)),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16))),
                      icon: const Icon(Icons.volunteer_activism_outlined,
                          size: 18),
                      label: const Text('Start a Care Pool'),
                    ),
                  ),
                if (_poolIn(visible).isNotEmpty)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                        maxHeight: (MediaQuery.of(context).size.height -
                                MediaQuery.of(context).viewInsets.bottom) *
                            0.55),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                      child: PdfamPoolTasks(_poolIn(visible),
                          key: ValueKey(_poolIn(visible)),
                          title:
                              (ch.name).isEmpty ? 'Family Care Pool' : ch.name),
                    ),
                  ),
                Expanded(
                    child: ListView.builder(
                        reverse: true,
                        padding: const EdgeInsets.all(16),
                        itemCount: visible.length,
                        itemBuilder: (_, i) => _bubble(visible[i]))),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                  child: Row(children: [
                    IconButton(
                        onPressed: sending ? null : _photo,
                        icon: const Icon(Icons.photo_outlined, color: _gold)),
                    Expanded(
                        child: TextField(
                            controller: input,
                            minLines: 1,
                            maxLines: 4,
                            style: const TextStyle(color: Color(0xFFF5F1E6)),
                            decoration: _field('Message'))),
                    IconButton(
                        onPressed: sending ? null : () => _send(),
                        icon: const Icon(Icons.send_rounded, color: _gold)),
                  ]),
                ),
              ]),
      ),
    );
  }
}

class _PoolForm extends StatefulWidget {
  const _PoolForm(this.channelId);
  final String channelId;

  @override
  State<_PoolForm> createState() => _PoolFormState();
}

class _PoolFormState extends State<_PoolForm> {
  final purpose = TextEditingController();
  List<Map<String, dynamic>>? members;
  String recipient = '', error = '';
  DateTime? end;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _fn('getThreadMembers', {'channelId': widget.channelId}).then((r) {
      if (mounted) {
        setState(() => members = [
              for (final m in r['members'] as List)
                Map<String, dynamic>.from(m as Map)
            ]);
      }
    }).catchError((e) {
      if (mounted) {
        setState(() {
          members = [];
          error = _err(e as Object);
        });
      }
    });
  }

  @override
  void dispose() {
    purpose.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    setState(() {
      busy = true;
      error = '';
    });
    try {
      await _fn('createCarePool', {
        'channelId': widget.channelId,
        'recipientUid': recipient,
        'purpose': purpose.text.trim(),
        'endDate': end == null ? '' : end!.toIso8601String().substring(0, 10),
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = _err(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready =
        (members ?? []).where((m) => m['payoutsReady'] == true).toList();
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Start a Care Pool',
              style: TextStyle(
                  color: Color(0xFFF5F1E6),
                  fontSize: 18,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          if (members == null)
            const Center(child: CircularProgressIndicator(color: _gold))
          else if (ready.isEmpty)
            const Text(
                'No one in this chat has finished setting up payouts yet.',
                style: TextStyle(color: _muted))
          else ...[
            const Text('Who is it for?', style: TextStyle(color: _muted)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final m in ready)
                ChoiceChip(
                  label: Text(m['handle'].toString()),
                  selected: recipient == m['uid'],
                  showCheckmark: false,
                  selectedColor: _gold,
                  backgroundColor: _card,
                  labelStyle: TextStyle(
                      color: recipient == m['uid'] ? _navy : Color(0xFFF5F1E6)),
                  onSelected: (_) =>
                      setState(() => recipient = m['uid'].toString()),
                ),
            ]),
            const SizedBox(height: 16),
            TextField(
                controller: purpose,
                maxLength: 140,
                style: const TextStyle(color: Color(0xFFF5F1E6)),
                decoration: _field('Purpose, e.g. meals this week')),
            TextButton.icon(
              onPressed: () async {
                final now = DateTime.now();
                final d = await showDatePicker(
                    context: context,
                    initialDate: now.add(const Duration(days: 14)),
                    firstDate: now,
                    lastDate: now.add(const Duration(days: 365)));
                if (d != null && mounted) setState(() => end = d);
              },
              icon: const Icon(Icons.event_outlined, color: _gold, size: 18),
              label: Text(
                  end == null
                      ? 'Add an end date (optional)'
                      : 'Ends ${end!.month}/${end!.day}/${end!.year}',
                  style: const TextStyle(color: _gold)),
            ),
          ],
          if (error.isNotEmpty)
            Text(error, style: const TextStyle(color: Colors.redAccent)),
          const SizedBox(height: 16),
          if (ready.isNotEmpty)
            _goldButton(busy ? 'Please wait' : 'Start Care Pool',
                busy || recipient.isEmpty ? null : _create),
        ]);
  }
}

class _PoolCard extends StatefulWidget {
  const _PoolCard(this.poolId, this.channelId, {super.key});
  final String poolId, channelId;

  @override
  State<_PoolCard> createState() => _PoolCardState();
}

class _PoolCardState extends State<_PoolCard> {
  Map<String, dynamic>? pool;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _fn('getCarePoolSummary', {'poolId': widget.poolId});
      if (mounted) {
        setState(() {
          pool = r;
          failed = r['channelId'] != widget.channelId;
        });
      }
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  Future<void> _contribute() async {
    pdfamPoolId = widget.poolId;
    await _push(
        context,
        Scaffold(
          backgroundColor: _navy,
          appBar: _bar('Contribute'),
          body: SafeArea(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: PrivateLoveFlow(
                    preselected: true,
                    preUid: pool!['recipientUid'].toString(),
                    preHandle: pool!['recipientHandle'].toString(),
                    preAvatar: '',
                    preVerified: true,
                  ))),
        ));
    pdfamPoolId = '';
    _load();
  }

  @override
  Widget build(BuildContext context) {
    if (failed) return const SizedBox.shrink();
    final p = pool;
    if (p == null) {
      return const Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator(color: _gold)));
    }
    final open = p['open'] == true;
    final total = p['totalCents'];
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: _box(0.7),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.volunteer_activism_outlined, color: _gold, size: 20),
          const SizedBox(width: 8),
          Expanded(
              child: Text('Care Pool for ${p['recipientHandle']}',
                  style: const TextStyle(
                      color: Color(0xFFF5F1E6),
                      fontSize: 15,
                      fontWeight: FontWeight.w700))),
        ]),
        const SizedBox(height: 8),
        Text(p['purpose'].toString(),
            style: const TextStyle(color: Color(0xFFF5F1E6), fontSize: 14)),
        if ((p['endDate'] ?? '').toString().isNotEmpty)
          Text('Ends ${p['endDate']}',
              style: const TextStyle(color: _muted, fontSize: 12)),
        if (total != null) ...[
          const SizedBox(height: 8),
          Text(
              'Received so far: \$${((total as num) / 100).toStringAsFixed(2)} (only you and ${p['isRecipient'] == true ? 'the organizer' : 'the recipient'} see this)',
              style: const TextStyle(color: _gold, fontSize: 12.5)),
        ],
        const SizedBox(height: 12),
        if (!open)
          const Text('This Care Pool is closed.',
              style: TextStyle(color: _muted))
        else if (p['isRecipient'] != true)
          _goldButton('Contribute', _contribute),
        if (open && p['isOrganizer'] == true)
          Center(
              child: TextButton(
                  onPressed: () async {
                    try {
                      await _fn('closeCarePool', {'poolId': widget.poolId});
                      _load();
                    } catch (e) {
                      _say(context, _err(e));
                    }
                  },
                  child: const Text('Close pool',
                      style: TextStyle(color: _muted)))),
      ]),
    );
  }
}

/// Task checklist for one Care Pool. All reads and writes go through callables.
class PdfamPoolTasks extends StatefulWidget {
  const PdfamPoolTasks(this.poolId, {super.key, required this.title});
  final String poolId, title;

  @override
  State<PdfamPoolTasks> createState() => _PoolTasksState();
}

class _PoolTasksState extends State<PdfamPoolTasks> {
  List<Map<String, dynamic>>? tasks;
  bool canManage = false, failed = false, open = true, busy = false;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(const Duration(seconds: 20), (_) => _load());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await _fn('listPoolTasks', {'poolId': widget.poolId});
      if (!mounted) return;
      setState(() {
        canManage = r['canManage'] == true;
        tasks = [
          for (final t in r['tasks'] as List)
            Map<String, dynamic>.from(t as Map)
        ];
        failed = false;
      });
    } catch (_) {
      if (mounted && tasks == null) setState(() => failed = true);
    }
  }

  Future<void> _run(String fn, Map<String, dynamic> data) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await _fn(fn, {'poolId': widget.poolId, ...data});
    } catch (e) {
      if (mounted) _say(context, _err(e));
    }
    await _load();
    if (mounted) setState(() => busy = false);
  }

  Future<void> _add() async {
    final input = TextEditingController();
    String? title;
    await _sheet(
        context,
        Builder(
          builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Add a task',
                style: TextStyle(
                    color: Color(0xFFF5F1E6),
                    fontSize: 17,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 14),
            TextField(
                controller: input,
                autofocus: true,
                maxLength: 100,
                style: const TextStyle(color: Color(0xFFF5F1E6)),
                decoration: _field('e.g. Tuesday dinner')),
            const SizedBox(height: 8),
            _goldButton('Add task', () {
              title = input.text.trim();
              Navigator.pop(ctx);
            }),
          ]),
        ));
    if ((title ?? '').isNotEmpty) await _run('addPoolTask', {'title': title});
  }

  Future<void> _delete(Map<String, dynamic> t) async {
    final ok = await pdfamConfirm(context,
        title: 'Delete this task?',
        message: '"${t['title']}" will be removed from the checklist.',
        confirmLabel: 'Delete',
        isDestructive: true);
    if (ok) await _run('deletePoolTask', {'taskId': t['id']});
  }

  Widget _link(String label, VoidCallback onTap) => GestureDetector(
        onTap: busy ? null : onTap,
        child: Container(
          margin: const EdgeInsets.only(top: 6, right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _gold)),
          child: Text(label,
              style: const TextStyle(
                  color: _gold, fontSize: 12, fontWeight: FontWeight.w700)),
        ),
      );

  Widget _task(IconData icon, String title, String status, String who,
          [List<Widget> actions = const []]) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: _gold, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style:
                      const TextStyle(color: Color(0xFFF5F1E6), fontSize: 14)),
              Text(
                  status == 'Assigned' ? '$status $who' : '$status \u00b7 $who',
                  style: const TextStyle(color: _muted, fontSize: 12)),
              if (actions.isNotEmpty) Wrap(children: actions),
            ]),
          ),
        ]),
      );

  List<Widget> _rows() => [
        for (final t in tasks!)
          _task(
              t['status'] == 'done'
                  ? Icons.check_box
                  : (t['status'] == 'assigned'
                      ? Icons.person_pin_outlined
                      : Icons.hourglass_bottom),
              t['title'].toString(),
              t['status'] == 'done'
                  ? 'Done'
                  : (t['status'] == 'assigned' ? 'Assigned' : 'Open'),
              (t['assigneeHandle'] ?? '').toString().isEmpty
                  ? 'Needs volunteer'
                  : (t['status'] == 'done'
                      ? t['assigneeHandle'].toString()
                      : 'to ${t['assigneeHandle']}'),
              [
                if (t['status'] == 'open')
                  _link('Volunteer',
                      () => _run('claimPoolTask', {'taskId': t['id']})),
                if (t['canComplete'] == true && t['status'] == 'assigned')
                  _link('Mark done',
                      () => _run('completePoolTask', {'taskId': t['id']})),
                if (canManage) _link('Delete', () => _delete(t)),
              ]),
      ];

  // Only the organizer sees the example, until the first real task exists.
  Widget _empty() {
    const none =
        Text('No tasks yet.', style: TextStyle(color: _muted, fontSize: 13));
    if (!canManage) return none;
    return PdfamSamplesOn(
      builder: (context, show) => !show('pool_tasks')
          ? none
          : Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(10),
              decoration: pdfamSampleBox(),
              child: Column(children: [
                pdfamSampleBar('pool_tasks'),
                const SizedBox(height: 10),
                _task(Icons.hourglass_bottom, 'Sample: Tuesday dinner', 'Open',
                    'Needs volunteer'),
              ]),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (failed) return const SizedBox.shrink();
    if (tasks != null && canManage) {
      PdfamSampleStore.real('pool_tasks', tasks!.isNotEmpty);
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: _box(0.7),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => open = !open),
          child: Row(children: [
            const Icon(Icons.group, color: _gold, size: 20),
            const SizedBox(width: 8),
            Expanded(
                child: Text(widget.title,
                    style: const TextStyle(
                        color: Color(0xFFF5F1E6),
                        fontSize: 15,
                        fontWeight: FontWeight.w700))),
            Icon(open ? Icons.expand_less : Icons.expand_more, color: _muted),
          ]),
        ),
        if (open) ...[
          const SizedBox(height: 12),
          if (tasks == null)
            const Center(child: CircularProgressIndicator(color: _gold))
          else if (tasks!.isEmpty)
            _empty()
          else
            ..._rows(),
          if (canManage) _link('Add a task', _add),
          const Divider(color: Color(0x33D4AF37), height: 22),
          const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.lock_outline, color: _muted, size: 16),
            SizedBox(width: 8),
            Expanded(
                child: Text(
                    'Private Care Pool \u2022 100% Confidential \u2022 Zero Public Dollar Totals',
                    style: TextStyle(color: _muted, fontSize: 11.5))),
          ]),
        ],
      ]),
    );
  }
}
