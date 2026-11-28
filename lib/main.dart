import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_config.dart';

const kDark = Color(0xFFFB6F92); // utama (app bar, tombol)
const kMid = Color(0xFFFF8FAB); // tombol kirim, ikon
const kMine = Color(0xFFFFC2D1); // gelembung pesan saya
const kBg = Color(0xFFFFE5EC); // latar chat

late SharedPreferences prefs;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  await Firebase.initializeApp(options: firebaseOptions);
  prefs = await SharedPreferences.getInstance();
  runApp(MaterialApp(
    title: 'Rlove',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: kDark, primary: kDark, onPrimary: Colors.white, secondaryContainer: kMine),
      appBarTheme: const AppBarTheme(backgroundColor: kDark, foregroundColor: Colors.white),
    ),
    home: prefs.getString('room') == null ? const SetupScreen() : const ChatScreen(),
  ));
}

String defName(String u) => u == 'u1' ? 'User 1' : 'User 2';
DocumentReference<Map<String, dynamic>> profileRef(String room, String u) =>
    FirebaseFirestore.instance.collection('rooms').doc(room).collection('profiles').doc(u);

// ================= SETUP =================
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});
  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final room = TextEditingController(), name = TextEditingController();
  String me = 'u1';
  bool busy = false;
  String? err;

  Future<void> start() async {
    final code = room.text.trim().toLowerCase();
    if (code.length < 6) {
      setState(() => err = 'Kode ruang minimal 6 karakter');
      return;
    }
    setState(() { busy = true; err = null; });
    try {
      final ref = profileRef(code, me);
      final snap = await ref.get().timeout(const Duration(seconds: 15));
      if (!snap.exists) {
        final n = name.text.trim().isEmpty ? defName(me) : name.text.trim();
        await ref.set({'name': n, 'lastSeen': FieldValue.serverTimestamp()}).timeout(const Duration(seconds: 15));
      }
      await prefs.setString('room', code);
      await prefs.setString('me', me);
      if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ChatScreen()));
    } catch (e) {
      setState(() { busy = false; err = 'Gagal terhubung. Cek internet & pengaturan Firebase.\n$e'; });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(24), children: [
            const SizedBox(height: 30),
            const Icon(Icons.chat_bubble, size: 72, color: kMid),
            const SizedBox(height: 8),
            const Center(child: Text('Rlove', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: kDark))),
            const Center(child: Text('Chat privat untuk berdua')),
            const SizedBox(height: 32),
            TextField(
              controller: room,
              decoration: const InputDecoration(
                labelText: 'Kode ruang (rahasia)',
                helperText: 'Buat sendiri. Harus SAMA di kedua HP. Jangan dibagikan ke orang lain.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Saya adalah:'),
            const SizedBox(height: 6),
            SegmentedButton<String>(
              segments: const [ButtonSegment(value: 'u1', label: Text('User 1')), ButtonSegment(value: 'u2', label: Text('User 2'))],
              selected: {me},
              onSelectionChanged: (v) => setState(() => me = v.first),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text('HP pertama pilih User 1, HP kedua pilih User 2.', style: TextStyle(fontSize: 12, color: Colors.black54)),
            ),
            const SizedBox(height: 16),
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Nama saya (bisa diubah nanti)', border: OutlineInputBorder())),
            if (err != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(err!, style: const TextStyle(color: Colors.red))),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: busy ? null : start,
              style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
              child: busy ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Mulai'),
            ),
          ]),
        ),
      );
}

// ================= CHAT =================
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  late final String room = prefs.getString('room')!;
  late final String me = prefs.getString('me')!;
  String get other => me == 'u1' ? 'u2' : 'u1';
  late final msgs = FirebaseFirestore.instance.collection('rooms').doc(room).collection('messages');
  final input = TextEditingController();
  final scroll = ScrollController();
  Timer? tick;
  int n = 0;
  bool resumed = true;
  DateTime lastTyping = DateTime(2000);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ping();
    tick = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted) return;
      n++;
      if (resumed && n % 10 == 0) ping();
      setState(() {}); // segarkan status mengetik / online
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    tick?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    resumed = s == AppLifecycleState.resumed;
    ping();
  }

  void ping() => profileRef(room, me).set({'lastSeen': FieldValue.serverTimestamp()}, SetOptions(merge: true)).catchError((_) {});

  void send() {
    final t = input.text.trim();
    if (t.isEmpty) return;
    input.clear();
    msgs.add({'from': me, 'text': t, 'ts': FieldValue.serverTimestamp(), 'read': false}).catchError((_) => msgs.doc());
    profileRef(room, me).set({'typing': Timestamp(0, 0)}, SetOptions(merge: true)).catchError((_) {});
    if (scroll.hasClients) scroll.animateTo(0, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
  }

  void onTyping(String _) {
    if (DateTime.now().difference(lastTyping).inSeconds < 3) return;
    lastTyping = DateTime.now();
    profileRef(room, me).set({'typing': FieldValue.serverTimestamp()}, SetOptions(merge: true)).catchError((_) {});
  }

  void markRead(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    if (!resumed) return;
    final un = docs.where((d) => d.data()['from'] == other && d.data()['read'] != true).toList();
    if (un.isEmpty) return;
    final b = FirebaseFirestore.instance.batch();
    for (final d in un) {
      b.update(d.reference, {'read': true});
    }
    b.commit().catchError((_) {});
  }

  String status(Map<String, dynamic> d) {
    final now = DateTime.now();
    final ty = (d['typing'] as Timestamp?)?.toDate();
    if (ty != null && now.difference(ty).inSeconds < 5) return 'sedang mengetik...';
    final ls = (d['lastSeen'] as Timestamp?)?.toDate();
    if (ls == null) return '';
    if (now.difference(ls).inSeconds < 45) return 'online';
    final f = DateUtils.isSameDay(ls, now) ? 'hari ini ${DateFormat('HH:mm').format(ls)}' : DateFormat('dd/MM HH:mm').format(ls);
    return 'terakhir dilihat $f';
  }

  Future<void> rename() async {
    final cur = (await profileRef(room, me).get()).data()?['name'] as String? ?? defName(me);
    if (!mounted) return;
    final c = TextEditingController(text: cur);
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Ubah nama saya'),
        content: TextField(controller: c, autofocus: true, maxLength: 30, decoration: const InputDecoration(labelText: 'Nama')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok == true && c.text.trim().isNotEmpty) {
      await profileRef(room, me).set({'name': c.text.trim()}, SetOptions(merge: true));
    }
  }

  Future<void> leave() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Keluar dari ruang?'),
        content: const Text('Pesan tetap tersimpan. Anda bisa masuk lagi dengan kode ruang yang sama.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Keluar')),
        ],
      ),
    );
    if (ok != true) return;
    await prefs.remove('room');
    await prefs.remove('me');
    if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const SetupScreen()));
  }

  Future<void> deleteMsg(DocumentReference ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Hapus pesan ini?'),
        content: const Text('Pesan akan terhapus untuk kedua pihak.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok == true) await ref.delete();
  }

  DateTime tsOf(Map<String, dynamic> d) => (d['ts'] as Timestamp?)?.toDate() ?? DateTime.now();

  String dayLabel(DateTime d) {
    final now = DateTime.now();
    if (DateUtils.isSameDay(d, now)) return 'Hari ini';
    if (DateUtils.isSameDay(d, now.subtract(const Duration(days: 1)))) return 'Kemarin';
    return DateFormat('d MMMM yyyy', 'id_ID').format(d);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        titleSpacing: 0,
        title: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: profileRef(room, other).snapshots(),
          builder: (_, s) {
            final d = s.data?.data();
            final name = (d?['name'] as String?) ?? defName(other);
            final st = d == null ? 'belum bergabung' : status(d);
            return Row(children: [
              CircleAvatar(backgroundColor: Colors.white24, child: Text(name.isEmpty ? '?' : name[0].toUpperCase(), style: const TextStyle(color: Colors.white))),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, style: const TextStyle(fontSize: 17), overflow: TextOverflow.ellipsis),
                  if (st.isNotEmpty) Text(st, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal)),
                ]),
              ),
            ]);
          },
        ),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) => v == 'name' ? rename() : leave(),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'name', child: Text('Ubah nama saya')),
              PopupMenuItem(value: 'leave', child: Text('Keluar ruang')),
            ],
          ),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: msgs.orderBy('ts', descending: true).limit(200).snapshots(),
            builder: (_, s) {
              if (s.hasError) return Center(child: Text('Error: ${s.error}'));
              if (!s.hasData) return const Center(child: CircularProgressIndicator());
              final docs = s.data!.docs;
              WidgetsBinding.instance.addPostFrameCallback((_) => markRead(docs));
              if (docs.isEmpty) return const Center(child: Text('Belum ada pesan. Sapa dulu 👋'));
              return ListView.builder(
                controller: scroll,
                reverse: true,
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: docs.length,
                itemBuilder: (_, i) {
                  final d = docs[i].data();
                  final t = tsOf(d);
                  final older = i + 1 < docs.length ? tsOf(docs[i + 1].data()) : null;
                  final header = older == null || !DateUtils.isSameDay(older, t);
                  final mine = d['from'] == me;
                  return Column(children: [
                    if (header)
                      Container(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(color: Colors.white70, borderRadius: BorderRadius.circular(8)),
                        child: Text(dayLabel(t), style: const TextStyle(fontSize: 12)),
                      ),
                    Bubble(
                      text: (d['text'] ?? '') as String,
                      mine: mine,
                      time: t,
                      pending: docs[i].metadata.hasPendingWrites,
                      read: d['read'] == true,
                      onLongPress: mine ? () => deleteMsg(docs[i].reference) : null,
                    ),
                  ]);
                },
              );
            },
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: TextField(
                  controller: input,
                  onChanged: onTyping,
                  minLines: 1,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Ketik pesan',
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              CircleAvatar(
                radius: 24,
                backgroundColor: kMid,
                child: IconButton(icon: const Icon(Icons.send, color: Colors.white), onPressed: send),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class Bubble extends StatelessWidget {
  final String text;
  final bool mine, pending, read;
  final DateTime time;
  final VoidCallback? onLongPress;
  const Bubble({super.key, required this.text, required this.mine, required this.time, required this.pending, required this.read, this.onLongPress});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: onLongPress,
        child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
          margin: const EdgeInsets.symmetric(vertical: 2, horizontal: 8),
          padding: const EdgeInsets.fromLTRB(10, 6, 8, 4),
          decoration: BoxDecoration(
            color: mine ? kMine : Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(12),
              topRight: const Radius.circular(12),
              bottomLeft: Radius.circular(mine ? 12 : 2),
              bottomRight: Radius.circular(mine ? 2 : 12),
            ),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
            Align(alignment: Alignment.centerLeft, child: SelectableText(text, style: const TextStyle(fontSize: 16))),
            const SizedBox(height: 2),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text(DateFormat('HH:mm').format(time), style: const TextStyle(fontSize: 11, color: Colors.black54)),
              if (mine) ...[
                const SizedBox(width: 4),
                Icon(pending ? Icons.access_time : (read ? Icons.done_all : Icons.done), size: 15,
                    color: read && !pending ? const Color(0xFF34B7F1) : Colors.black45),
              ],
            ]),
          ]),
        ),
      ),
    );
  }
}
