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
import '/custom_code/widgets/sample_kit.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import '/custom_code/widgets/profile_sections.dart';

const Color _gold = Color(0xFFD4AF37);
const Color _navy = Color(0xFF060E1F);
const Color _card = Color(0xFF0C224A);
const Color _muted = Color(0xFFB9C2D6);

const List<(String, String)> _topics = [
  ('everyday_life', 'Everyday Life'),
  ('good_vibes', 'Good Vibes & Wins'),
  ('food', 'Food'),
  ('music_fun', 'Music & Fun'),
  ('community_local', 'Community & Local'),
  ('family_stories', 'Family Stories'),
  ('grief_healing', 'Grief & Healing'),
  ('legacy_planning', 'Legacy Planning'),
  ('faith_calm', 'Faith & Calm'),
];

const Map<String, String> _topicLabels = {
  'everyday_life': 'Everyday Life',
  'good_vibes': 'Good Vibes & Wins',
  'food': 'Food',
  'music_fun': 'Music & Fun',
  'community_local': 'Community & Local',
  'family_stories': 'Family Stories',
  'grief_healing': 'Grief & Healing',
  'legacy_planning': 'Legacy Planning',
  'faith_calm': 'Faith & Calm',
};

/// Bumped after a post is created so any open feed reloads.
final ValueNotifier<int> pdfamFeedRefresh = ValueNotifier<int>(0);

/// Opens the Share a Thought sheet. Returns the topic posted to, or null.
Future<String?> pdfamOpenShareThought(BuildContext context,
    {String topic = 'everyday_life', XFile? photo}) async {
  final posted = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    useSafeArea: true,
    backgroundColor: _navy,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => PdfamShareThoughtSheet(
        initialPhoto: photo,
        initialTopic:
            _topicLabels.containsKey(topic) ? topic : 'everyday_life'),
  );
  if (posted != null) pdfamFeedRefresh.value++;
  return posted;
}

String _ago(int ms) {
  if (ms <= 0) return 'just now';
  final d = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(ms));
  if (d.inMinutes < 1) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours}h ago';
  if (d.inDays < 30) return '${d.inDays}d ago';
  return '${d.inDays ~/ 30}mo ago';
}

FirebaseFunctions get _fns =>
    FirebaseFunctions.instanceFor(region: 'us-central1');

/// Community Topics feed. Reads go through the listTopicPosts callable, which
/// applies private-profile, Legacy Circle and block rules.
class TopicFeedView extends StatefulWidget {
  const TopicFeedView({super.key, this.width, this.height, this.topic});
  final double? width, height;
  final String? topic;
  @override
  State<TopicFeedView> createState() => _TopicFeedViewState();
}

class _TopicFeedViewState extends State<TopicFeedView> {
  String _topic = 'everyday_life';
  List<Map<String, dynamic>> _posts = [];
  bool _loading = true;
  String _error = '';
  bool _ads = false;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    final t = (widget.topic ?? '').trim();
    if (t == 'all') {
      _topic = 'all';
    } else if (_topics.any((e) => e.$1 == t)) {
      _topic = t;
    }
    pdfamFeedRefresh.addListener(_onRefresh);
    _loadAds();
    _load();
  }

  bool get _home => widget.topic == 'all';

  void _onRefresh() {
    if (mounted) _load();
  }

  @override
  void dispose() {
    pdfamFeedRefresh.removeListener(_onRefresh);
    super.dispose();
  }

  void _sendLove(Map<String, dynamic> p) {
    context.pushNamed('SendLoveTokenPage', queryParameters: <String, String>{
      'preselected': 'true',
      'preUid': (p['author_uid'] ?? '').toString(),
      'preHandle': (p['handle'] ?? '').toString(),
      'preAvatar': (p['photo_url'] ?? '').toString(),
      'preVerified': 'false',
    });
  }

  final Set<String> _encouraged = <String>{};

  Future<void> _encourage(Map<String, dynamic> p) async {
    final id = (p['id'] ?? '').toString();
    if (p['encouraged'] == true || !_encouraged.add(id)) return;
    setState(() {});
    try {
      await _fns.httpsCallable('encouragePost').call(<String, dynamic>{
        'postId': id,
      });
      p['encouraged'] = true;
    } catch (_) {
      _encouraged.remove(id);
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Could not send that. Please try again.')));
    }
  }

  Widget _action(IconData icon, String label, VoidCallback onTap,
          {bool filled = false}) =>
      Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            height: 40,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: filled ? _gold : null,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _gold),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: 17, color: filled ? _navy : _gold),
                const SizedBox(width: 6),
                Text(label,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                        color: filled ? _navy : _gold,
                        fontSize: 13,
                        fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        ),
      );

  Widget _pill(String label, VoidCallback onTap, {bool strong = false}) =>
      Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: strong ? _gold : Color(0xFFF5F1E6).withOpacity(0.35)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                        color: strong ? _gold : Color(0xFFF5F1E6),
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
              ),
            ),
          ),
        ),
      );

  Widget _sampleCard(String key, String file, String caption, String topic) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: pdfamSampleBox(),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            pdfamSamplePhoto(file, key, aspect: 16 / 10, replace: () async {
              await pdfamOpenShareThought(context, topic: topic);
              if (mounted) _load();
            }),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(caption,
                        style: const TextStyle(
                            color: Color(0xFFF5F1E6), fontSize: 14)),
                    const SizedBox(height: 10),
                    Row(children: [
                      _action(
                          Icons.favorite_border,
                          'Encourage',
                          () => pdfamSampleInfo(context, 'Encourage',
                              'On a real post this privately lets the person know you are thinking of them. No counts are ever shown.')),
                      const SizedBox(width: 10),
                      _action(
                          Icons.monetization_on_outlined,
                          'Send Love Token',
                          () => pdfamSampleInfo(context, 'Send Love Token',
                              'On a real post this sends a private Love Token to the person who shared it. No totals are ever shown.')),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      _pill(
                          'Share',
                          () => pdfamSampleInfo(context, 'Share',
                              'On a real post this opens your phone share sheet so you can pass the moment to family.')),
                    ]),
                  ]),
            ),
          ]),
        ),
      );

  Widget _sampleFeed() => PdfamSamplesOn(builder: (context, show) {
        final mine = _posts.any(
            (p) => p['author_uid'] == FirebaseAuth.instance.currentUser?.uid);
        PdfamSampleStore.real('feed_table', mine);
        PdfamSampleStore.real('feed_grandma', mine);
        return Column(children: [
          if (show('feed_table') &&
              (_topic == 'all' || _topic == 'everyday_life'))
            _sampleCard('feed_table', 'sample_feed_sunday_table.jpg',
                'Sunday family table \u2014 Everyday Life', 'everyday_life'),
          if (show('feed_grandma') &&
              (_topic == 'all' || _topic == 'family_stories'))
            _sampleCard('feed_grandma', 'sample_feed_grandma_wisdom.jpg',
                "Grandma's wisdom \u2014 Family Stories", 'family_stories'),
        ]);
      });

  /// Home feed card: photo first, then text and two quiet actions.
  Widget _homeCard(Map<String, dynamic> p) {
    final img = (p['image_url'] ?? '').toString();
    final handle = (p['handle'] ?? '').toString();
    final topic = _topicLabels[p['topic']] ?? '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _gold.withOpacity(0.35), width: 1),
            gradient: pdfamCardGradient),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            _avatar(handle, (p['photo_url'] ?? '').toString(), 40),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text('@$handle',
                          maxLines: 1,
                          softWrap: false,
                          style: const TextStyle(
                              color: Color(0xFFF5F1E6),
                              fontSize: 14,
                              fontWeight: FontWeight.w600)),
                    ),
                    Text(
                        [
                          if (topic.isNotEmpty) topic,
                          _ago((p['created_at'] as num?)?.toInt() ?? 0)
                        ].join(' · '),
                        style: const TextStyle(color: _muted, fontSize: 11.5)),
                  ]),
            ),
            if (p['audience'] == 'circle')
              const Padding(
                padding: EdgeInsets.only(right: 4),
                child: Icon(Icons.lock_outline, color: _muted, size: 15),
              ),
            _menu(p),
          ]),
          if (img.isNotEmpty) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => _open(p),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(img,
                    width: double.infinity,
                    height: 220,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                        width: double.infinity,
                        height: 220,
                        alignment: Alignment.center,
                        color: _navy,
                        child:
                            const Icon(Icons.image_outlined, color: _muted))),
              ),
            ),
          ],
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => _open(p),
            child: Text(
                (p['text'] ?? '').toString().length > 220
                    ? '${(p['text'] ?? '').toString().substring(0, (p['text'] ?? '').toString().lastIndexOf(' ', 200).clamp(1, 200))}  Read more'
                    : (p['text'] ?? '').toString(),
                style: const TextStyle(
                    color: Color(0xFFF5F1E6), fontSize: 14, height: 1.45)),
          ),
          const SizedBox(height: 12),
          if (p['mine'] != true) ...[
            Row(children: [
              if (p['encouraged'] == true || _encouraged.contains(p['id']))
                _action(Icons.favorite, 'Encouraged', () {}, filled: true)
              else
                _action(
                    Icons.favorite_border, 'Encourage', () => _encourage(p)),
              const SizedBox(width: 10),
              _action(Icons.monetization_on_outlined, 'Send Love Token',
                  () => _sendLove(p)),
            ]),
            const SizedBox(height: 8),
          ],
          Row(children: [
            _pill('Share', () {
              Share.share('@$handle on PDFAM: ${(p['text'] ?? '').toString()}');
            }),
          ]),
          if (p['audience'] == 'circle')
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Center(
                child: Text('Shared with Family Circle',
                    style: TextStyle(color: _muted, fontSize: 11.5)),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _homeBody() {
    final items = <Widget>[];
    for (var i = 0; i < _posts.length; i++) {
      items.add(_homeCard(_posts[i]));
      if (_ads && (i + 1) % 8 == 0) items.add(_adSlot());
    }
    final pills = [
      ('all', 'All'),
      _topics.first,
      _topics.firstWhere((t) => t.$1 == 'family_stories'),
      ..._topics.skip(1).where((t) => t.$1 != 'family_stories'),
    ];
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final t in pills)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Semantics(
                    button: true,
                    selected: _topic == t.$1,
                    label: t.$2,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        if (_topic == t.$1) return;
                        setState(() => _topic = t.$1);
                        _load();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: _topic == t.$1 ? _gold : _card,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: _topic == t.$1
                                  ? _gold
                                  : _gold.withOpacity(0.35)),
                        ),
                        child: Text(t.$2,
                            style: TextStyle(
                                color:
                                    _topic == t.$1 ? _navy : Color(0xFFF5F1E6),
                                fontSize: 13,
                                fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 20),
          if (!_loading && _error.isEmpty) _sampleFeed(),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator(color: _gold)),
            )
          else if (_error.isNotEmpty)
            Center(
              child: Column(children: [
                Text(_error,
                    style: const TextStyle(color: _muted, fontSize: 14)),
                TextButton(
                    onPressed: _load,
                    child: const Text('Try again',
                        style: TextStyle(color: _gold))),
              ]),
            )
          else if (_posts.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
              child: Center(
                child: Text(
                    'No posts here yet. Share something encouraging to start the conversation.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted, fontSize: 14, height: 1.4)),
              ),
            )
          else
            ...items,
        ]);
  }

  Future<void> _loadAds() async {
    try {
      final s = await FirebaseFirestore.instance
          .collection('config')
          .doc('ads')
          .get();
      if (mounted) setState(() => _ads = s.data()?['enabled'] == true);
    } catch (_) {}
  }

  Future<void> _load() async {
    final gen = ++_gen;
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final r = await _fns
          .httpsCallable('listTopicPosts')
          .call(<String, dynamic>{'topic': _topic});
      final list =
          (Map<String, dynamic>.from(r.data as Map)['posts'] as List?) ??
              const [];
      if (gen != _gen) return;
      _posts = [for (final e in list) Map<String, dynamic>.from(e as Map)];
    } catch (_) {
      if (gen != _gen) return;
      _error = 'Could not load posts. Please try again.';
    }
    if (mounted) setState(() => _loading = false);
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _report(Map<String, dynamic> p) async {
    final me = FirebaseAuth.instance.currentUser?.uid ?? '';
    String reason = 'Inappropriate';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => _pdfamDialog(
            ctx,
            PdfamDialog(
              title: const Text('Report this post'),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                for (final r in const [
                  'Inappropriate',
                  'Spam',
                  'Harassment',
                  'Other'
                ])
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                        reason == r
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: _gold),
                    title: Text(r,
                        style: const TextStyle(color: Color(0xFFF5F1E6))),
                    onTap: () => set(() => reason = r),
                  ),
              ]),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Cancel')),
                TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Report')),
              ],
            )),
      ),
    );
    if (ok != true) return;
    try {
      await FirebaseFirestore.instance
          .collection('contentReports')
          .add(<String, dynamic>{
        'reporter_uid': me,
        'owner_uid': p['author_uid'],
        'item_path': 'topicPosts/${p['id']}',
        'reason': reason,
        'created_at': FieldValue.serverTimestamp(),
      });
      _snack("Thanks, we'll review this.");
    } catch (_) {
      _snack('Could not send your report. Please try again.');
    }
  }

  Future<void> _block(Map<String, dynamic> p) async {
    final done = await pdfamBlockMember(context, p['author_uid'].toString());
    if (done && mounted) {
      setState(
          () => _posts.removeWhere((e) => e['author_uid'] == p['author_uid']));
    }
  }

  Future<void> _delete(Map<String, dynamic> p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => _pdfamDialog(
          ctx,
          PdfamDialog(
            title: const Text('Delete this post?'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel')),
              TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Delete')),
            ],
          )),
    );
    if (ok != true) return;
    try {
      await _fns
          .httpsCallable('deleteTopicPost')
          .call(<String, dynamic>{'postId': p['id']});
      if (mounted)
        setState(() => _posts.removeWhere((e) => e['id'] == p['id']));
      _snack('Post deleted');
    } catch (_) {
      _snack('Could not delete. Please try again.');
    }
  }

  void _safetySheet(Map<String, dynamic> p, {VoidCallback? after}) {
    final mine = p['mine'] == true;
    final handle = (p['handle'] ?? '').toString();
    Widget opt(IconData icon, String title, String sub, VoidCallback onTap) =>
        GestureDetector(
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _gold.withOpacity(0.35), width: 0.8),
                gradient: pdfamCardGradient),
            child: Row(children: [
              Icon(icon, color: _gold, size: 22),
              const SizedBox(width: 14),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(title,
                        style: const TextStyle(
                            color: Color(0xFFF5F1E6),
                            fontSize: 15,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(sub,
                        style: const TextStyle(color: _muted, fontSize: 12.5)),
                  ])),
            ]),
          ),
        );
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: _navy,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          border: Border.all(color: _gold.withOpacity(0.6), width: 0.8),
        ),
        padding: const EdgeInsets.all(16),
        child: SafeArea(
          top: false,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Safety Options',
                style: TextStyle(
                    color: Color(0xFFF5F1E6),
                    fontSize: 17,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            if (mine)
              opt(Icons.delete_outline, 'Delete post',
                  'Remove this post from the community', () {
                Navigator.pop(ctx);
                after?.call();
                _delete(p);
              })
            else ...[
              opt(Icons.flag_outlined, 'Report post',
                  'Flag inappropriate behavior to the PDFAM team', () {
                Navigator.pop(ctx);
                after?.call();
                _report(p);
              }),
              opt(
                  Icons.block_outlined,
                  handle.isEmpty ? 'Block member' : 'Block @$handle',
                  "They won't be able to see your posts or message you", () {
                Navigator.pop(ctx);
                after?.call();
                _block(p);
              }),
            ],
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                    foregroundColor: Color(0xFFF5F1E6),
                    side: BorderSide(color: _gold.withOpacity(0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16))),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _menu(Map<String, dynamic> p, {VoidCallback? after}) => IconButton(
        tooltip: 'More',
        icon: const Icon(Icons.more_horiz, color: _muted, size: 20),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        onPressed: () => _safetySheet(p, after: after),
      );

  Widget _avatar(String handle, [String photo = '', double size = 36]) =>
      Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _navy,
          border: Border.all(color: _gold.withOpacity(0.7)),
          image: photo.isEmpty
              ? null
              : DecorationImage(image: NetworkImage(photo), fit: BoxFit.cover),
        ),
        child: photo.isNotEmpty
            ? null
            : Text(handle.isEmpty ? '?' : handle[0].toUpperCase(),
                style: TextStyle(
                    color: _gold,
                    fontSize: size * 0.42,
                    fontWeight: FontWeight.w700)),
      );

  Widget _thumb(String url, double size) => ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(url,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
                width: size,
                height: size,
                color: _navy,
                child: const Icon(Icons.image_outlined, color: _muted))),
      );

  Widget _postCard(Map<String, dynamic> p) {
    final img = (p['image_url'] ?? '').toString();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _open(p),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _gold.withOpacity(0.35), width: 1),
              gradient: pdfamCardGradient),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _avatar((p['handle'] ?? '').toString(),
                (p['photo_url'] ?? '').toString()),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Flexible(
                      child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('@${p['handle']}',
                              maxLines: 1,
                              softWrap: false,
                              style: const TextStyle(
                                  color: _gold,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700))),
                    ),
                    const SizedBox(width: 8),
                    Text(_ago((p['created_at'] as num?)?.toInt() ?? 0),
                        style: const TextStyle(color: _muted, fontSize: 12)),
                    if (p['audience'] == 'circle') ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.lock_outline, color: _muted, size: 13),
                    ],
                  ]),
                  const SizedBox(height: 6),
                  Text((p['text'] ?? '').toString(),
                      style: const TextStyle(
                          color: Color(0xFFF5F1E6), fontSize: 14, height: 1.4)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(children: [
              _menu(p),
              if (img.isNotEmpty) _thumb(img, 64),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _adSlot() => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Color(0xFFF5F1E6).withOpacity(0.10)),
              gradient: pdfamCardGradient),
          child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sponsored',
                    style: TextStyle(
                        color: _muted, fontSize: 11, letterSpacing: 0.6)),
                SizedBox(height: 4),
                Text('A gentle message from a community partner',
                    style: TextStyle(color: Color(0xFFF5F1E6), fontSize: 14)),
              ]),
        ),
      );

  void _open(Map<String, dynamic> p) {
    final img = (p['image_url'] ?? '').toString();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: _navy,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.85,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 12, 24),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              _avatar((p['handle'] ?? '').toString(),
                  (p['photo_url'] ?? '').toString()),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('@${p['handle']}',
                          style: const TextStyle(
                              color: _gold,
                              fontSize: 15,
                              fontWeight: FontWeight.w700)),
                      Text(_ago((p['created_at'] as num?)?.toInt() ?? 0),
                          style: const TextStyle(color: _muted, fontSize: 12)),
                    ]),
              ),
              _menu(p, after: () => Navigator.of(ctx).pop()),
              IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(ctx).pop(),
                  icon: const Icon(Icons.close, color: _gold)),
            ]),
            const SizedBox(height: 12),
            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text((p['text'] ?? '').toString(),
                            style: const TextStyle(
                                color: Color(0xFFF5F1E6),
                                fontSize: 16,
                                height: 1.5)),
                        if (img.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.network(img,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const SizedBox.shrink())),
                        ],
                      ]),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Future<void> _share() async {
    final posted = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: _navy,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => PdfamShareThoughtSheet(
          initialTopic:
              _topicLabels.containsKey(_topic) ? _topic : 'everyday_life'),
    );
    if (posted != null && mounted) {
      setState(() => _topic = posted);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_home) return _homeBody();
    final items = <Widget>[];
    for (var i = 0; i < _posts.length; i++) {
      items.add(_postCard(_posts[i]));
      if (_ads && (i + 1) % 8 == 0) items.add(_adSlot());
    }
    return Stack(children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final t in _topics)
            Semantics(
              button: true,
              selected: _topic == t.$1,
              label: t.$2,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  if (_topic == t.$1) return;
                  setState(() => _topic = t.$1);
                  _load();
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: _topic == t.$1 ? _gold : _card,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color:
                            _topic == t.$1 ? _gold : _gold.withOpacity(0.35)),
                  ),
                  child: Text(t.$2,
                      style: TextStyle(
                          color: _topic == t.$1 ? _navy : Color(0xFFF5F1E6),
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 14),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: _gold))
              : _error.isNotEmpty
                  ? Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(_error,
                            style:
                                const TextStyle(color: _muted, fontSize: 14)),
                        TextButton(
                            onPressed: _load,
                            child: const Text('Try again',
                                style: TextStyle(color: _gold))),
                      ]),
                    )
                  : _posts.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 24),
                            child: Text(
                                'No thoughts here yet. Be the first to share something encouraging.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: _muted, fontSize: 14, height: 1.4)),
                          ),
                        )
                      : RefreshIndicator(
                          color: _gold,
                          onRefresh: _load,
                          child: ListView(
                              padding: const EdgeInsets.only(bottom: 96),
                              children: items),
                        ),
        ),
      ]),
      Positioned(
        left: 0,
        right: 0,
        bottom: 20,
        child: Center(
          child: Material(
            color: _gold,
            borderRadius: BorderRadius.circular(28),
            elevation: 6,
            child: InkWell(
              borderRadius: BorderRadius.circular(28),
              onTap: _share,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.add, color: _navy, size: 20),
                  SizedBox(width: 6),
                  Text('Share Thought',
                      style: TextStyle(
                          color: _navy,
                          fontSize: 15,
                          fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}

class PdfamShareThoughtSheet extends StatefulWidget {
  const PdfamShareThoughtSheet(
      {super.key, required this.initialTopic, this.initialPhoto});
  final String initialTopic;
  final XFile? initialPhoto;
  @override
  State<PdfamShareThoughtSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<PdfamShareThoughtSheet> {
  final _text = TextEditingController();
  late String _topic = widget.initialTopic;
  String _audience = 'community';
  late XFile? _photo = widget.initialPhoto;
  bool _busy = false;
  String _error = '';

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<String> _upload(XFile f) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final n = f.name.toLowerCase();
    final dot = n.lastIndexOf('.');
    var ext = dot >= 0 && n.length - dot <= 6 ? n.substring(dot + 1) : 'jpg';
    if (!RegExp(r'^[a-z0-9]+$').hasMatch(ext)) ext = 'jpg';
    final ref = FirebaseStorage.instance
        .ref('users/$uid/topics/${DateTime.now().millisecondsSinceEpoch}.$ext');
    final ct = f.mimeType ??
        (ext == 'png'
            ? 'image/png'
            : ext == 'webp'
                ? 'image/webp'
                : 'image/jpeg');
    await ref.putData(await f.readAsBytes(), SettableMetadata(contentType: ct));
    return ref.getDownloadURL();
  }

  Future<void> _post() async {
    final text = _text.text.trim();
    if (text.isEmpty && _photo == null) {
      setState(() => _error = 'Add a photo or write something first.');
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final url = _photo == null ? '' : await _upload(_photo!);
      await _fns.httpsCallable('createTopicPost').call(<String, dynamic>{
        'topic': _topic,
        'audience': _audience,
        'text': text,
        if (url.isNotEmpty) 'image_url': url,
      });
      if (mounted) Navigator.of(context).pop(_topic);
    } on FirebaseFunctionsException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message ?? 'Could not post. Please try again.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Could not post. Please try again.';
        });
      }
    }
  }

  InputDecoration _dec(String hint) => InputDecoration(
        counterText: '',
        hintText: hint,
        hintStyle: const TextStyle(color: _muted),
        filled: true,
        fillColor: _card,
        contentPadding: const EdgeInsets.all(14),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: _gold.withOpacity(0.35))),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: _gold.withOpacity(0.35))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _gold)),
      );

  Widget _label(String s) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child: Text(s, style: const TextStyle(color: _muted, fontSize: 13)),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Expanded(
                child: Text('Share a Thought',
                    style: TextStyle(
                        color: Color(0xFFF5F1E6),
                        fontSize: 18,
                        fontWeight: FontWeight.w700))),
            IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: _gold)),
          ]),
          _label('Topic (optional)'),
          DropdownButtonFormField<String>(
            value: _topic,
            dropdownColor: _card,
            iconEnabledColor: _gold,
            style: const TextStyle(color: Color(0xFFF5F1E6), fontSize: 15),
            decoration: _dec(''),
            items: [
              for (final t in _topics)
                DropdownMenuItem(value: t.$1, child: Text(t.$2)),
            ],
            onChanged: (v) => setState(() => _topic = v ?? _topic),
          ),
          _label('Caption (optional)'),
          TextField(
            controller: _text,
            maxLines: 5,
            maxLength: 1000,
            style: const TextStyle(color: Color(0xFFF5F1E6), fontSize: 15),
            decoration:
                _dec('Write something encouraging for the community...'),
          ),
          const SizedBox(height: 10),
          if (_photo != null)
            FutureBuilder(
              future: _photo!.readAsBytes(),
              builder: (_, snap) => snap.hasData
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.memory(snap.data!,
                            height: 150,
                            width: double.infinity,
                            fit: BoxFit.cover),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          Row(children: [
            OutlinedButton.icon(
              onPressed: _busy
                  ? null
                  : () async {
                      final p = await ImagePicker().pickImage(
                          source: ImageSource.gallery,
                          maxWidth: 1600,
                          imageQuality: 82);
                      if (p != null) setState(() => _photo = p);
                    },
              icon: const Icon(Icons.image_outlined, color: _gold, size: 18),
              label: Text(_photo == null ? 'Add photo' : 'Photo chosen',
                  style: const TextStyle(color: _gold)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: _gold),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
            ),
            if (_photo != null)
              IconButton(
                  tooltip: 'Remove photo',
                  onPressed: () => setState(() => _photo = null),
                  icon: const Icon(Icons.close, color: _muted)),
          ]),
          _label('Audience'),
          DropdownButtonFormField<String>(
            value: _audience,
            dropdownColor: _card,
            iconEnabledColor: _gold,
            style: const TextStyle(color: Color(0xFFF5F1E6), fontSize: 15),
            decoration: _dec(''),
            items: const [
              DropdownMenuItem(
                  value: 'community', child: Text('Community Feed')),
              DropdownMenuItem(value: 'circle', child: Text('Legacy Circle')),
            ],
            onChanged: (v) => setState(() => _audience = v ?? _audience),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(_error,
                style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
          ],
          const SizedBox(height: 20),
          SizedBox(
            height: 52,
            child: Material(
              color: _busy ? _gold.withOpacity(0.5) : _gold,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _busy ? null : _post,
                child: Center(
                  child: _busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: _navy))
                      : const Text('Post to Topic Feed',
                          style: TextStyle(
                              color: _navy,
                              fontSize: 16,
                              fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Navy dialog with a thin gold border, matching the rest of the app.
Widget _pdfamDialog(BuildContext ctx, Widget dialog) {
  const gold = Color(0xFFD4AF37);
  return Theme(
    data: Theme.of(ctx).copyWith(
      dialogBackgroundColor: const Color(0xFF0C224A),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFF0C224A),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: gold.withOpacity(0.5))),
        titleTextStyle: const TextStyle(
            color: Color(0xFFF5F1E6),
            fontSize: 18,
            fontWeight: FontWeight.w700),
        contentTextStyle:
            const TextStyle(color: Color(0xB3F5F1E6), fontSize: 14),
      ),
      textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: gold)),
    ),
    child: dialog,
  );
}
