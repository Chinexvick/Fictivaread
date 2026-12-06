import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/pill_button.dart';
import '../../state/app_state.dart';

const _roses = [Color(0xFF8E2F55), Color(0xFF5B3FA0), Color(0xFF1F7A8C), Color(0xFFB5651D), Color(0xFF2E7D5B), Color(0xFFA23B72)];
Color _tint(String s) => _roses[(s.isEmpty ? 0 : s.codeUnitAt(0) + s.length) % _roses.length];

String _ago(String? iso) {
  final t = DateTime.tryParse('$iso')?.toLocal();
  if (t == null) return '';
  final n = DateTime.now();
  if (t.year == n.year && t.month == n.month && t.day == n.day) return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  if (n.difference(t).inDays < 2) return 'Yesterday';
  return '${t.day}/${t.month}/${t.year % 100}';
}

/// Groups created by authors and readers. Join, create your own, and chat.
class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});
  @override
  State<GroupsScreen> createState() => _GroupsState();
}

class _GroupsState extends State<GroupsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: 2, vsync: this);
  List<Map<String, dynamic>> _all = [];
  bool _loading = true;
  String _q = '';
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _load();
    _t = Timer.periodic(const Duration(seconds: 8), (_) => _load());
  }

  @override
  void dispose() {
    _t?.cancel();
    _tab.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final r = await AppState.I.api('groups', {});
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (r != null) _all = [for (final g in (r['items'] as List? ?? const [])) g as Map<String, dynamic>];
    });
  }

  Future<void> _create() async {
    final name = TextEditingController(), about = TextEditingController();
    final go = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 8, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Create a group', style: FrText.display(size: 24)),
          const SizedBox(height: 12),
          TextField(controller: name, maxLength: 60, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Group name', counterText: '')),
          const SizedBox(height: 10),
          TextField(controller: about, maxLength: 300, maxLines: 3, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'What is this group about?', counterText: '')),
          const SizedBox(height: 14),
          PillButton(label: 'Create group', onPressed: () => Navigator.pop(ctx, true)),
        ]),
      ),
    );
    if (go != true) return;
    final r = await AppState.I.api('group-create', {'name': name.text.trim(), 'about': about.text.trim()});
    if (!mounted) return;
    if (r == null) {
      toast(context, AppState.I.lastError ?? 'Could not create the group.');
      return;
    }
    await _load();
    if (!mounted) return;
    _open({'id': r['id'], 'name': name.text.trim(), 'joined': true});
  }

  void _open(Map<String, dynamic> g) async {
    if (g['joined'] != true) {
      final join = await showModalBottomSheet<bool>(
        context: context,
        builder: (ctx) => Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [_GroupAvatar('${g['name']}', 54), const SizedBox(width: 14), Expanded(child: Text('${g['name']}', style: FrText.display(size: 22)))]),
            const SizedBox(height: 10),
            Text('${g['members'] ?? 0} member${g['members'] == 1 ? '' : 's'} · by ${g['owner'] ?? ''}${g['kind'] == 'author' ? ' (author)' : ''}', style: FrText.body(size: 12.5)),
            const SizedBox(height: 10),
            Text(('${g['about'] ?? ''}').isEmpty ? 'No description yet.' : '${g['about']}', style: FrText.body(size: 14, color: FrColors.ink)),
            const SizedBox(height: 18),
            PillButton(label: 'Join group', onPressed: () => Navigator.pop(ctx, true)),
          ]),
        ),
      );
      if (join != true) return;
      final r = await AppState.I.api('group-join', {'id': g['id']});
      if (!mounted) return;
      if (r == null) {
        toast(context, AppState.I.lastError ?? 'Could not join.');
        return;
      }
    }
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => GroupChatScreen(id: (g['id'] as num).toInt(), name: '${g['name']}')));
    _load();
  }

  Widget _row(Map<String, dynamic> g) {
    final unread = (g['unread'] as num? ?? 0).toInt();
    return InkWell(
      onTap: () => _open(g),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(children: [
          _GroupAvatar('${g['name']}', 54),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text('${g['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 15.5, color: FrColors.ink, weight: FontWeight.w800))),
                Text(_ago(g['last_at'] as String?), style: FrText.body(size: 11.5, color: unread > 0 ? FrColors.plum : FrColors.ink.withValues(alpha: .6))),
              ]),
              const SizedBox(height: 3),
              Row(children: [
                Expanded(child: Text(g['joined'] == true ? ((g['last_body'] ?? 'No messages yet') as String) : '${g['members']} member${g['members'] == 1 ? '' : 's'} · ${g['about'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 13))),
                if (unread > 0) Container(margin: const EdgeInsets.only(left: 8), padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2), decoration: BoxDecoration(color: FrColors.plum, borderRadius: BorderRadius.circular(12)), child: Text(unread > 99 ? '99+' : '$unread', style: FrText.body(size: 11, color: Colors.white, weight: FontWeight.w800))),
                if (g['joined'] != true) Container(margin: const EdgeInsets.only(left: 8), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3), decoration: BoxDecoration(border: Border.all(color: FrColors.plum), borderRadius: BorderRadius.circular(12)), child: Text('Join', style: FrText.body(size: 11.5, color: FrColors.plum, weight: FontWeight.w800))),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.toLowerCase();
    bool hit(Map<String, dynamic> g) => q.isEmpty || '${g['name']}'.toLowerCase().contains(q) || '${g['about']}'.toLowerCase().contains(q);
    final mine = _all.where((g) => g['joined'] == true && hit(g)).toList();
    final more = _all.where((g) => g['joined'] != true && hit(g)).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text('Groups', style: FrText.display(size: 24)),
        bottom: TabBar(controller: _tab, labelColor: FrColors.plum, indicatorColor: FrColors.plum, tabs: [Tab(text: 'My groups (${mine.length})'), const Tab(text: 'Discover')]),
      ),
      floatingActionButton: FloatingActionButton.extended(onPressed: _create, backgroundColor: FrColors.plum, foregroundColor: Colors.white, icon: const Icon(Icons.group_add_rounded), label: const Text('New group')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 4), child: TextField(onChanged: (v) => setState(() => _q = v), decoration: const InputDecoration(hintText: 'Search groups', prefixIcon: Icon(Icons.search_rounded)))),
              Expanded(
                child: TabBarView(controller: _tab, children: [
                  RefreshIndicator(
                    onRefresh: _load,
                    child: mine.isEmpty
                        ? ListView(children: [Padding(padding: const EdgeInsets.all(30), child: EmptyState(Icons.groups_rounded, 'No groups yet', 'Join one from Discover, or create your own.'))])
                        : ListView(padding: const EdgeInsets.only(bottom: 90), children: [for (final g in mine) _row(g)]),
                  ),
                  RefreshIndicator(
                    onRefresh: _load,
                    child: more.isEmpty
                        ? ListView(children: [Padding(padding: const EdgeInsets.all(30), child: EmptyState(Icons.explore_outlined, 'Nothing new to join', 'Create a group and invite readers to it.'))])
                        : ListView(padding: const EdgeInsets.only(bottom: 90), children: [for (final g in more) _row(g)]),
                  ),
                ]),
              ),
            ]),
    );
  }
}

class _GroupAvatar extends StatelessWidget {
  const _GroupAvatar(this.name, this.size);
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: _tint(name), shape: BoxShape.circle),
        child: Text(name.isEmpty ? '?' : name[0].toUpperCase(), style: FrText.display(size: size * .42, color: Colors.white)),
      );
}

/// WhatsApp-style chat: swipe a message to the right to reply, press and hold to react.
class GroupChatScreen extends StatefulWidget {
  const GroupChatScreen({super.key, required this.id, required this.name});
  final int id;
  final String name;
  @override
  State<GroupChatScreen> createState() => _ChatState();
}

class _ChatState extends State<GroupChatScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  List<Map<String, dynamic>> _msgs = [];
  Map<String, dynamic>? _group, _replying;
  Timer? _t;
  bool _first = true, _sending = false;
  int _lastId = 0;
  String? _me;
  static const _emojis = ['👍', '❤️', '😂', '😮', '😢', '🙏'];

  @override
  void initState() {
    super.initState();
    _load();
    _t = Timer.periodic(const Duration(seconds: 3), (_) => _load());
  }

  @override
  void dispose() {
    _t?.cancel();
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final r = await AppState.I.api('group-msgs', {'id': widget.id});
    if (!mounted || r == null) return;
    final items = [for (final m in (r['items'] as List? ?? const [])) m as Map<String, dynamic>];
    final newest = items.isEmpty ? 0 : (items.last['id'] as num).toInt();
    final grew = newest > _lastId;
    setState(() {
      _msgs = items;
      _group = r['group'] as Map<String, dynamic>?;
      _me = '${r['me']}';
      _lastId = newest;
    });
    if (_first || grew) {
      _first = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
      });
    }
  }

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    final rt = _replying?['id'];
    _text.clear();
    setState(() => _replying = null);
    final r = await AppState.I.api('group-send', {'id': widget.id, 'body': body, if (rt != null) 'replyTo': rt});
    if (!mounted) return;
    setState(() => _sending = false);
    if (r == null) {
      toast(context, AppState.I.lastError ?? 'Message not sent.');
      _text.text = body;
      return;
    }
    _load();
  }

  Future<void> _react(Map<String, dynamic> m, String e) async {
    await AppState.I.api('group-react', {'msgId': m['id'], 'emoji': e});
    _load();
  }

  void _actions(Map<String, dynamic> m) {
    final owner = _group?['owner_id'] != null && _group?['owner_id'] == _me;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 18),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 14)]),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              for (final e in _emojis)
                GestureDetector(onTap: () { Navigator.pop(ctx); _react(m, e); }, child: Padding(padding: const EdgeInsets.all(6), child: Text(e, style: const TextStyle(fontSize: 28)))),
            ]),
          ),
          const SizedBox(height: 10),
          Container(
            margin: const EdgeInsets.fromLTRB(18, 0, 18, 12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
            child: Column(children: [
              ListTile(leading: const Icon(Icons.reply_rounded), title: const Text('Reply'), onTap: () { Navigator.pop(ctx); setState(() => _replying = m); }),
              ListTile(leading: const Icon(Icons.copy_rounded), title: const Text('Copy'), onTap: () { Navigator.pop(ctx); Clipboard.setData(ClipboardData(text: '${m['body']}')); toast(context, 'Copied'); }),
              if (m['mine'] == true || owner)
                ListTile(leading: const Icon(Icons.delete_outline_rounded, color: Color(0xFFE5484D)), title: const Text('Delete', style: TextStyle(color: Color(0xFFE5484D))), onTap: () async { Navigator.pop(ctx); await AppState.I.api('group-delete-msg', {'msgId': m['id']}); _load(); }),
            ]),
          ),
        ]),
      ),
    );
  }

  Future<void> _leave() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Leave this group?'),
        content: Text(_group?['owner_id'] == _me ? 'You created this group, so leaving closes it for everyone.' : 'You can join again later.'),
        actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Stay')), TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Leave'))],
      ),
    );
    if (ok != true) return;
    await AppState.I.api('group-leave', {'id': widget.id});
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6EFF2),
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(children: [
          _GroupAvatar(widget.name, 38),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 16, color: FrColors.ink, weight: FontWeight.w800)),
            Text('${_group?['members'] ?? ''} member${_group?['members'] == 1 ? '' : 's'}', style: FrText.body(size: 11.5)),
          ])),
        ]),
        actions: [
          PopupMenuButton<String>(onSelected: (v) { if (v == 'leave') _leave(); if (v == 'info') showDialog(context: context, builder: (d) => AlertDialog(title: Text(widget.name), content: Text(('${_group?['about'] ?? ''}').isEmpty ? 'No description.' : '${_group?['about']}'), actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('Close'))])); }, itemBuilder: (_) => const [PopupMenuItem(value: 'info', child: Text('Group info')), PopupMenuItem(value: 'leave', child: Text('Leave group'))]),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: _msgs.isEmpty
              ? Center(child: Text('Say hello 👋', style: FrText.body(size: 15)))
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
                  itemCount: _msgs.length,
                  itemBuilder: (_, i) {
                    final m = _msgs[i];
                    final prev = i > 0 ? _msgs[i - 1] : null;
                    final sameSender = prev != null && prev['name'] == m['name'] && prev['mine'] == m['mine'];
                    return _Bubble(msg: m, showName: !sameSender, onReply: () => setState(() => _replying = m), onMenu: () => _actions(m), onReact: (e) => _react(m, e));
                  },
                ),
        ),
        if (_replying != null)
          Container(
            color: const Color(0xFFEFE3E8),
            padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
            child: Row(children: [
              Container(width: 4, height: 38, decoration: BoxDecoration(color: FrColors.plum, borderRadius: BorderRadius.circular(2))),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_replying!['mine'] == true ? 'You' : '${_replying!['name']}', style: FrText.body(size: 12.5, color: FrColors.plum, weight: FontWeight.w800)),
                Text('${_replying!['body']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 13)),
              ])),
              IconButton(onPressed: () => setState(() => _replying = null), icon: const Icon(Icons.close_rounded)),
            ]),
          ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26)),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(controller: _text, minLines: 1, maxLines: 5, maxLength: 1500, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(hintText: 'Message', border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false, counterText: '')),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _send,
                child: Container(width: 48, height: 48, decoration: const BoxDecoration(color: FrColors.plum, shape: BoxShape.circle), child: const Icon(Icons.send_rounded, color: Colors.white, size: 22)),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Bubble extends StatefulWidget {
  const _Bubble({required this.msg, required this.showName, required this.onReply, required this.onMenu, required this.onReact});
  final Map<String, dynamic> msg;
  final bool showName;
  final VoidCallback onReply, onMenu;
  final void Function(String) onReact;
  @override
  State<_Bubble> createState() => _BubbleState();
}

class _BubbleState extends State<_Bubble> {
  double _dx = 0;
  bool _fired = false;

  @override
  Widget build(BuildContext context) {
    final m = widget.msg;
    final mine = m['mine'] == true;
    final deleted = m['deleted'] == true;
    final reply = m['reply'] as Map<String, dynamic>?;
    final rx = [for (final r in (m['reactions'] as List? ?? const [])) r as Map<String, dynamic>];
    final t = DateTime.tryParse('${m['at']}')?.toLocal();
    final time = t == null ? '' : '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    final bubble = Container(
      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .78),
      margin: EdgeInsets.only(top: widget.showName ? 8 : 2, bottom: rx.isEmpty ? 0 : 12),
      padding: const EdgeInsets.fromLTRB(10, 7, 10, 6),
      decoration: BoxDecoration(
        color: mine ? const Color(0xFFF8D9E4) : Colors.white,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(!mine && widget.showName ? 4 : 16), topRight: Radius.circular(mine && widget.showName ? 4 : 16), bottomLeft: const Radius.circular(16), bottomRight: const Radius.circular(16)),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 2, offset: Offset(0, 1))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        if (!mine && widget.showName) Text('${m['name']}', style: FrText.body(size: 12.5, color: _tint('${m['name']}'), weight: FontWeight.w800)),
        if (reply != null && !deleted)
          Container(
            margin: const EdgeInsets.only(top: 3, bottom: 5),
            padding: const EdgeInsets.fromLTRB(8, 5, 8, 5),
            decoration: BoxDecoration(color: Colors.black.withValues(alpha: .06), borderRadius: BorderRadius.circular(8), border: const Border(left: BorderSide(color: FrColors.plum, width: 3))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${reply['name']}', style: FrText.body(size: 11.5, color: FrColors.plum, weight: FontWeight.w800)),
              Text(reply['deleted'] == true ? 'This message was deleted' : '${reply['body']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: FrText.body(size: 12.5)),
            ]),
          ),
        Wrap(alignment: WrapAlignment.end, crossAxisAlignment: WrapCrossAlignment.end, children: [
          Text(deleted ? '🚫 This message was deleted' : '${m['body']}', style: FrText.body(size: 14.5, color: deleted ? FrColors.line : FrColors.ink)),
          const SizedBox(width: 10),
          Padding(padding: const EdgeInsets.only(top: 4), child: Text(time, style: FrText.body(size: 10.5))),
        ]),
      ]),
    );
    final withReacts = Stack(clipBehavior: Clip.none, children: [
      bubble,
      if (rx.isNotEmpty)
        Positioned(
          bottom: 0,
          left: mine ? null : 8,
          right: mine ? 8 : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: FrColors.line), boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 3)]),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (final r in rx) GestureDetector(onTap: () => widget.onReact('${r['emoji']}'), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: Text('${r['emoji']}${(r['n'] as num) > 1 ? ' ${r['n']}' : ''}', style: TextStyle(fontSize: 13, fontWeight: r['mine'] == true ? FontWeight.w800 : FontWeight.w500)))),
            ]),
          ),
        ),
    ]);
    return GestureDetector(
      onLongPress: deleted ? null : widget.onMenu,
      onHorizontalDragUpdate: deleted ? null : (d) {
        setState(() => _dx = (_dx + d.delta.dx).clamp(0, 80));
        if (_dx > 56 && !_fired) {
          _fired = true;
          HapticFeedback.lightImpact();
          widget.onReply();
        }
      },
      onHorizontalDragEnd: (_) => setState(() {
        _dx = 0;
        _fired = false;
      }),
      onHorizontalDragCancel: () => setState(() {
        _dx = 0;
        _fired = false;
      }),
      child: Stack(alignment: Alignment.centerLeft, children: [
        if (_dx > 8) Padding(padding: const EdgeInsets.only(left: 6), child: Opacity(opacity: (_dx / 56).clamp(0, 1), child: const CircleAvatar(radius: 15, backgroundColor: Colors.black12, child: Icon(Icons.reply_rounded, size: 18, color: FrColors.ink)))),
        Transform.translate(offset: Offset(_dx, 0), child: Align(alignment: mine ? Alignment.centerRight : Alignment.centerLeft, child: withReacts)),
      ]),
    );
  }
}
