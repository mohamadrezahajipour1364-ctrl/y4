import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:local_auth/local_auth.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'banks.dart';
import 'card_model.dart';
import 'storage.dart';

const gold = Color(0xFFD6AD60);
const bg = Color(0xFF0B1220);
const panel = Color(0xFF151F30);

void main() => runApp(const CardYarApp());

class CardYarApp extends StatelessWidget {
  const CardYarApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'کارت‌یار',
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: gold, brightness: Brightness.dark,
        surface: panel,
      ),
      fontFamily: 'Roboto',
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: panel,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: Colors.white.withOpacity(.07)),
        ),
      ),
    ),
    home: const AdSplash(),
  );
}

/// A short, skippable sponsor splash. The most recently downloaded image is
/// kept on-device so the screen still works when the phone is offline.
class AdSplash extends StatefulWidget {
  const AdSplash({super.key});
  @override
  State<AdSplash> createState() => _AdSplashState();
}

class _AdSplashState extends State<AdSplash> {
  static const _baseUrl = 'https://hajipourtechnicalservices.ir/ad/';
  static const _cacheKey = 'cardyar_last_sponsor_image';
  String? _imagePath;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final started = DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_cacheKey);
    if (cached != null && await File(cached).exists() && mounted) {
      setState(() => _imagePath = cached);
    }

    // Keep network work bounded so a slow host never delays app entry.
    try {
      await _downloadRandom(prefs).timeout(const Duration(seconds: 4));
    } catch (_) {
      // Offline, timeout, or unavailable directory: keep the cached image.
    }

    final elapsed = DateTime.now().difference(started);
    final remaining = const Duration(seconds: 5) - elapsed;
    if (remaining > Duration.zero) await Future.delayed(remaining);
    _enterApp();
  }

  Future<void> _downloadRandom(SharedPreferences prefs) async {
    // Missing files are skipped, so the owner can upload any number from 1 to 10.
    final numbers = List<int>.generate(10, (i) => i + 1)..shuffle(Random());
    for (final number in numbers) {
      try {
        final uri = Uri.parse('${_baseUrl}ad$number.jpg');
        final response = await http.get(uri).timeout(const Duration(seconds: 2));
        if (response.statusCode != 200 || response.bodyBytes.isEmpty) continue;
        final dir = await getApplicationSupportDirectory();
        final file = File('${dir.path}/cardyar_sponsor.jpg');
        await file.writeAsBytes(response.bodyBytes, flush: true);
        await prefs.setString(_cacheKey, file.path);
        if (mounted) setState(() => _imagePath = file.path);
        return;
      } catch (_) {
        // Try another filename; if the phone is offline, retain the cached image.
      }
    }
  }

  void _enterApp() {
    if (!mounted || _leaving) return;
    _leaving = true;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const Gate()),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: InkWell(
        onTap: _enterApp,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              const Spacer(),
              Expanded(
                flex: 7,
                child: Center(
                  child: _imagePath == null
                    ? const Icon(Icons.home_repair_service_rounded, size: 88, color: gold)
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Image.file(
                          File(_imagePath!),
                          fit: BoxFit.contain,
                          width: double.infinity,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.home_repair_service_rounded, size: 88, color: gold,
                          ),
                        ),
                      ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'در حال آماده‌سازی کارت‌یار...',
                style: TextStyle(fontSize: 16, color: Colors.white70),
              ),
              const SizedBox(height: 14),
              const ClipRRect(
                borderRadius: BorderRadius.all(Radius.circular(20)),
                child: LinearProgressIndicator(
                  minHeight: 5,
                  backgroundColor: panel,
                  valueColor: AlwaysStoppedAnimation<Color>(gold),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'این برنامه هدیه خدمات فنی حاجی‌پور است',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: gold),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _enterApp,
                child: const Text('ورود به برنامه'),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    ),
  );
}

class Gate extends StatefulWidget {
  const Gate({super.key});
  @override
  State<Gate> createState() => _GateState();
}

class _GateState extends State<Gate> {
  final store = CardStorage();
  bool loading = true;
  String? pin;
  @override
  void initState() {
    super.initState();
    _init();
  }
  Future<void> _init() async {
    pin = await store.loadPin();
    if (mounted) setState(() => loading = false);
  }
  @override
  Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (pin == null) return PinSetup(store: store);
    return PinGate(store: store, pin: pin!);
  }
}

class PinSetup extends StatefulWidget {
  final CardStorage store;
  const PinSetup({super.key, required this.store});
  @override
  State<PinSetup> createState() => _PinSetupState();
}
class _PinSetupState extends State<PinSetup> {
  final a = TextEditingController();
  final b = TextEditingController();
  String? error;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: Column(
        children: [
          const BrandMark(),
          const SizedBox(height: 28),
          const Text('به کارت‌یار خوش آمدید', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('برای محافظت از کارت‌ها یک رمز چهاررقمی بسازید', style: TextStyle(color: Colors.white60)),
          const SizedBox(height: 26),
          TextField(controller: a, keyboardType: TextInputType.number, obscureText: true, maxLength: 4, decoration: const InputDecoration(labelText: 'رمز چهاررقمی')),
          const SizedBox(height: 12),
          TextField(controller: b, keyboardType: TextInputType.number, obscureText: true, maxLength: 4, decoration: const InputDecoration(labelText: 'تکرار رمز')),
          if (error != null) Text(error!, style: const TextStyle(color: Colors.redAccent)),
          const SizedBox(height: 18),
          GoldButton(text: 'ساخت رمز و ورود', onTap: () async {
            if (a.text.length != 4 || int.tryParse(a.text) == null) {
              setState(() => error = 'رمز باید دقیقاً چهار رقم باشد'); return;
            }
            if (a.text != b.text) { setState(() => error = 'رمزها یکسان نیستند'); return; }
            await widget.store.savePin(a.text);
            if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => Home(store: widget.store)));
          }),
        ],
      )),
    ))),
  );
}

class PinGate extends StatefulWidget {
  final CardStorage store; final String pin;
  const PinGate({super.key, required this.store, required this.pin});
  @override
  State<PinGate> createState() => _PinGateState();
}
class _PinGateState extends State<PinGate> {
  final input = TextEditingController();
  String? error;
  Future<void> unlock() async {
    if (input.text == widget.pin) {
      if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => Home(store: widget.store)));
      return;
    }
    setState(() => error = 'رمز واردشده صحیح نیست');
  }
  Future<void> biometric() async {
    try {
      final auth = LocalAuthentication();
      if (await auth.canCheckBiometrics || await auth.isDeviceSupported()) {
        final ok = await auth.authenticate(localizedReason: 'برای ورود به کارت‌یار احراز هویت کنید');
        if (ok && mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => Home(store: widget.store)));
      }
    } catch (_) {}
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(
      mainAxisSize: MainAxisSize.min, children: [
        const BrandMark(), const SizedBox(height: 28),
        const Text('ورود به کارت‌یار', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
        const SizedBox(height: 22),
        TextField(controller: input, obscureText: true, maxLength: 4, keyboardType: TextInputType.number, textAlign: TextAlign.center, decoration: const InputDecoration(hintText: '••••')),
        if (error != null) Text(error!, style: const TextStyle(color: Colors.redAccent)),
        const SizedBox(height: 12), GoldButton(text: 'ورود', onTap: unlock),
        TextButton.icon(onPressed: biometric, icon: const Icon(Icons.fingerprint), label: const Text('ورود با اثر انگشت')),
      ],
    )))),
  );
}

class Home extends StatefulWidget {
  final CardStorage store;
  const Home({super.key, required this.store});
  @override
  State<Home> createState() => _HomeState();
}
class _HomeState extends State<Home> {
  List<BankCard> cards = [];
  bool loading = true;
  String query = '';
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    cards = await widget.store.loadCards();
    if (mounted) setState(() => loading = false);
  }
  Future<void> _save() async { await widget.store.saveCards(cards); if (mounted) setState(() {}); }
  List<BankCard> get visible => cards.where((c) =>
    c.owner.contains(query) || c.number.contains(query) ||
    bankById(c.bankId).name.contains(query)).toList();

  Future<void> _edit([BankCard? card]) async {
    final result = await showModalBottomSheet<BankCard>(
      context: context, isScrollControlled: true, backgroundColor: panel,
      builder: (_) => CardEditor(card: card),
    );
    if (result != null) {
      final i = cards.indexWhere((e) => e.id == result.id);
      if (i < 0) { cards.insert(0, result); } else { cards[i] = result; }
      await _save();
    }
  }

  Future<void> _backup() async {
    final data = await widget.store.exportJson();
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/card-yar-backup.json');
    await file.writeAsString(data);
    await Share.shareXFiles([XFile(file.path)], text: 'پشتیبان کارت‌یار');
  }

  Future<void> _restore() async {
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom, allowedExtensions: ['json'], withData: true,
      );
      if (picked == null || picked.files.isEmpty) return;
      final file = picked.files.single;
      final bytes = file.bytes ?? (file.path != null ? await File(file.path!).readAsBytes() : null);
      if (bytes == null) throw const FormatException('خواندن فایل ممکن نیست');
      final source = utf8.decode(bytes, allowMalformed: false);
      // Validate before replacing the current data.
      jsonDecode(source);
      if (!mounted) return;
      final confirm = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
        backgroundColor: panel, title: const Text('تأیید بازیابی'),
        content: Text('اطلاعات موجود با محتوای فایل «${file.name}» جایگزین شود؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('بازیابی اطلاعات')),
        ],
      ));
      if (confirm == true) {
        await widget.store.importJson(source);
        await _load();
        if (mounted) _snack('پشتیبان با موفقیت بازیابی شد');
      }
    } catch (e) {
      if (mounted) _snack('فایل پشتیبان قابل خواندن نیست یا ساختار معتبری ندارد');
    }
  }

  void _snack(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: bg, elevation: 0,
      title: const Row(children: [BrandMark(small: true), SizedBox(width: 10), Text('کارت‌یار', style: TextStyle(fontWeight: FontWeight.bold))]),
      actions: [
        PopupMenuButton<String>(
          onSelected: (v) => v == 'backup' ? _backup() : _restore(),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'backup', child: Text('خروجی پشتیبان')),
            PopupMenuItem(value: 'restore', child: Text('بازیابی پشتیبان')),
          ],
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      backgroundColor: gold, foregroundColor: bg, onPressed: () => _edit(),
      icon: const Icon(Icons.add), label: const Text('افزودن کارت'),
    ),
    body: loading ? const Center(child: CircularProgressIndicator()) : RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(colors: [Color(0xFF263852), Color(0xFF111B2B)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              border: Border.all(color: gold.withOpacity(.25)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('کیف پول کارت‌های شما', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 8),
              Text('${cards.length} کارت بانکی ذخیره‌شده', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              const Text('یک لمس تا کپی یا اشتراک‌گذاری اطلاعات کارت', style: TextStyle(color: Colors.white60, fontSize: 12)),
            ]),
          ),
          const SizedBox(height: 18),
          TextField(onChanged: (v) => setState(() => query = v.trim()), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'جست‌وجوی بانک، نام یا شماره کارت')),
          const SizedBox(height: 18),
          if (visible.isEmpty)
            const Padding(padding: EdgeInsets.only(top: 42), child: EmptyState())
          else
            ...visible.map((c) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: BankCardTile(
                card: c,
                onEdit: () => _edit(c),
                onDelete: () async {
                  final yes = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
                    backgroundColor: panel, title: const Text('حذف کارت؟'),
                    content: const Text('این کارت از فهرست شما حذف می‌شود.'),
                    actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('انصراف')), TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('حذف'))],
                  ));
                  if (yes == true) { cards.removeWhere((e) => e.id == c.id); await _save(); }
                },
                onCopy: () async {
                  await Clipboard.setData(ClipboardData(text: plainText(c)));
                  if (mounted) _snack('اطلاعات کارت کپی شد');
                },
                onShare: () => shareCard(context, c),
              ),
            )),
          const SizedBox(height: 20),
          const Text('اطلاعات فقط روی همین دستگاه ذخیره می‌شود.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 11)),
        ],
      ),
    ),
  );
}

String persianDigits(String s) {
  const en = '0123456789'; const fa = '۰۱۲۳۴۵۶۷۸۹';
  for (var i = 0; i < 10; i++) { s = s.replaceAll(en[i], fa[i]); }
  return s;
}
String latinDigits(String s) {
  const fa = '۰۱۲۳۴۵۶۷۸۹'; const ar = '٠١٢٣٤٥٦٧٨٩';
  for (var i = 0; i < 10; i++) {
    s = s.replaceAll(fa[i], '$i').replaceAll(ar[i], '$i');
  }
  return s;
}
String grouped(String s) => s.replaceAll(' ', '').replaceAllMapped(RegExp(r'.{1,4}'), (m) => m[0]!).trim();
String normalizeSheba(String value) {
  final digits = latinDigits(value).toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
  if (digits.isEmpty) return '';
  return digits.startsWith('IR') ? digits : 'IR$digits';
}
bool validIranSheba(String value) {
  final sheba = normalizeSheba(value);
  if (sheba.length != 26 || !RegExp(r'^IR[0-9]{24}$').hasMatch(sheba)) return false;
  final rearranged = '${sheba.substring(4)}1827${sheba.substring(2, 4)}';
  var remainder = 0;
  for (final char in rearranged.split('')) {
    remainder = (remainder * 10 + int.parse(char)) % 97;
  }
  return remainder == 1;
}
String groupedSheba(String value) {
  final v = normalizeSheba(value);
  return v.replaceAllMapped(RegExp(r'.{1,4}'), (m) => m[0]!).trim();
}
String plainText(BankCard c, {String? amount}) {
  final b = bankById(c.bankId);
  final lines = [
    'بانک: ${b.name}',
    'شماره کارت: ${persianDigits(grouped(c.number))}',
    'به نام: ${c.owner}',
  ];
  if (c.iban != null && c.iban!.isNotEmpty) lines.add('شماره شبا: ${persianDigits(groupedSheba(c.iban!))}');
  if (amount != null && amount.trim().isNotEmpty) lines.add('مبلغ: ${persianDigits(amount.trim())} تومان');
  return lines.join('\n');
}

Future<void> shareCard(BuildContext context, BankCard card) async {
  final amountController = TextEditingController();
  final mode = await showModalBottomSheet<String>(
    context: context, isScrollControlled: true, backgroundColor: panel,
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 22),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('اشتراک‌گذاری کارت', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('مبلغ را فقط برای همین اشتراک‌گذاری وارد کنید؛ در اطلاعات کارت ذخیره نمی‌شود.', style: TextStyle(color: Colors.white60, fontSize: 12)),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: const Color(0xFF0D1726), borderRadius: BorderRadius.circular(20), border: Border.all(color: gold.withOpacity(.55))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('مبلغ قابل پرداخت', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: amountController,
              autofocus: true,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
              keyboardType: const TextInputType.numberWithOptions(decimal: false),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩,٬]'))],
              decoration: const InputDecoration(hintText: 'مثلاً ۲,۵۰۰,۰۰۰', suffixText: 'تومان', border: InputBorder.none, filled: false),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        GoldButton(text: 'ارسال پیامکی (فقط متن)', onTap: () => Navigator.pop(ctx, 'sms')),
        const SizedBox(height: 9),
        OutlinedButton.icon(onPressed: () => Navigator.pop(ctx, 'image'), icon: const Icon(Icons.image_outlined), label: const Text('اشتراک‌گذاری تصویری در پیام‌رسان‌ها')),
        const SizedBox(height: 9),
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
      ]),
    ),
  );
  if (mode == null) return;
  final amount = amountController.text.trim().isEmpty ? null : amountController.text.trim();
  if (mode == 'sms') {
    await _sendToNumber(context, card, amount: amount, sms: true);
  } else {
    final choice = await showModalBottomSheet<String>(context: context, backgroundColor: panel, builder: (ctx) => SafeArea(child: Padding(
      padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('روش ارسال را انتخاب کنید', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        const SizedBox(height: 12),
        ListTile(leading: const Icon(Icons.chat), title: const Text('ارسال مستقیم به شماره در واتساپ'), onTap: () => Navigator.pop(ctx, 'whatsapp')),
        ListTile(leading: const Icon(Icons.share), title: const Text('سایر پیام‌رسان‌ها و اشتراک‌گذاری تصویر'), onTap: () => Navigator.pop(ctx, 'image')),
      ]),
    )));
    if (choice == 'whatsapp') await _sendToNumber(context, card, amount: amount, sms: false);
    if (choice == 'image') await shareImage(context, card, amount: amount);
  }
}

Future<void> _sendToNumber(BuildContext context, BankCard card, {String? amount, required bool sms}) async {
  final controller = TextEditingController();
  final recipient = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
    backgroundColor: panel, title: Text(sms ? 'شماره گیرنده پیامک' : 'شماره گیرنده واتساپ'),
    content: TextField(controller: controller, autofocus: true, keyboardType: TextInputType.phone,
      decoration: const InputDecoration(hintText: 'مثلاً 09123456789', labelText: 'شماره موبایل')),
    actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
      FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('ادامه'))],
  ));
  if (recipient == null || recipient.isEmpty) return;
  var digits = latinDigits(recipient).replaceAll(RegExp(r'[^0-9+]'), '');
  if (digits.startsWith('0')) digits = '+98${digits.substring(1)}';
  if (!digits.startsWith('+')) digits = '+$digits';
  final body = plainText(card, amount: amount);
  final Uri uri = sms
      ? Uri(scheme: 'sms', path: digits, queryParameters: {'body': body})
      : Uri.https('wa.me', digits.replaceAll('+', ''), {'text': body});
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('برنامه مناسب برای ارسال پیدا نشد')));
  }
}

Future<void> shareImage(BuildContext context, BankCard card, {String? amount}) async {
  final key = GlobalKey();
  final overlay = Overlay.of(context);
  late OverlayEntry entry;
  entry = OverlayEntry(builder: (_) => Positioned(
    left: -10000, top: 0,
    child: Material(color: Colors.transparent, child: RepaintBoundary(
      key: key,
      child: SizedBox(width: 1080, height: 624, child: ShareArtwork(card: card, amount: amount)),
    )),
  ));
  overlay.insert(entry);
  await Future.delayed(const Duration(milliseconds: 250));
  try {
    final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2.5);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final bytes = data!.buffer.asUint8List();
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/card-yar-share.png');
    await file.writeAsBytes(bytes);
    entry.remove();
    await Share.shareXFiles([XFile(file.path, mimeType: 'image/png')], text: 'اطلاعات کارت بانکی');
  } catch (_) {
    entry.remove();
    await Share.share(plainText(card, amount: amount));
  }
}

class ShareArtwork extends StatelessWidget {
  final BankCard card;
  final String? amount;
  const ShareArtwork({super.key, required this.card, this.amount});

  @override
  Widget build(BuildContext context) {
    final bank = bankById(card.bankId);
    final hasSheba = card.iban != null && card.iban!.isNotEmpty;
    final hasAmount = amount != null && amount!.trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(38),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF070D18), Color(0xFF172A43), Color(0xFF0B1423)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 42, vertical: 30),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color.lerp(bank.color, const Color(0xFF17263A), .68)!,
              const Color(0xFF142238),
              const Color(0xFF0D192B),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(34),
          border: Border.all(color: bank.color.withOpacity(.8), width: 3),
          boxShadow: const [
            BoxShadow(color: Colors.black54, blurRadius: 34, offset: Offset(0, 18)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                BankLogo(bank: bank, size: 66),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(bank.name, style: const TextStyle(
                        color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900,
                      )),
                      const SizedBox(height: 3),
                      const Text('BANK CARD', style: TextStyle(
                        color: Colors.white70, fontSize: 15, letterSpacing: 3,
                        fontWeight: FontWeight.w800,
                      )),
                    ],
                  ),
                ),
                const Text('کارت‌یار', style: TextStyle(
                  color: gold, fontSize: 25, fontWeight: FontWeight.w900,
                )),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const _CardChip(),
                const Spacer(),
                Icon(Icons.contactless_rounded, color: Colors.white.withOpacity(.72), size: 38),
              ],
            ),
            const SizedBox(height: 9),
            const Text('شماره کارت', style: TextStyle(
              color: Colors.white70, fontSize: 20, fontWeight: FontWeight.w800,
            )),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(persianDigits(grouped(card.number)), style: const TextStyle(
                color: Colors.white, fontSize: 47, letterSpacing: 2.1,
                fontWeight: FontWeight.w900,
              )),
            ),
            if (hasSheba) ...[
              const SizedBox(height: 5),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text('شبا  ${persianDigits(groupedSheba(card.iban!))}', style: const TextStyle(
                  color: Colors.white, fontSize: 22, letterSpacing: .5,
                  fontWeight: FontWeight.w800,
                )),
              ),
            ],
            const Spacer(),
            Container(height: 1, color: Colors.white.withOpacity(.22)),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('صاحب حساب', style: TextStyle(
                        color: Colors.white70, fontSize: 18, fontWeight: FontWeight.w800,
                      )),
                      const SizedBox(height: 4),
                      Text(card.owner, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900,
                        )),
                    ],
                  ),
                ),
                if (hasAmount) ...[
                  const SizedBox(width: 18),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('مبلغ قابل پرداخت', style: TextStyle(
                        color: Colors.white70, fontSize: 17, fontWeight: FontWeight.w800,
                      )),
                      const SizedBox(height: 4),
                      Text('${persianDigits(amount!.trim())} تومان', style: const TextStyle(
                        color: gold, fontSize: 27, fontWeight: FontWeight.w900,
                      )),
                    ],
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CardChip extends StatelessWidget {
  const _CardChip();
  @override
  Widget build(BuildContext context) => Container(
    width: 66,
    height: 48,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFFF4E0A7), Color(0xFFB88C43), Color(0xFFE7CB86)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(9),
      border: Border.all(color: const Color(0xFFFFE9B3), width: 1.3),
    ),
    child: Padding(
      padding: const EdgeInsets.all(5),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFF8C6A31), width: 1.2),
          borderRadius: BorderRadius.circular(5),
        ),
        child: const Center(
          child: Icon(Icons.memory_rounded, color: Color(0xFF8C6A31), size: 25),
        ),
      ),
    ),
  );
}

class CardEditor extends StatefulWidget {
  final BankCard? card;
  const CardEditor({super.key, this.card});
  @override
  State<CardEditor> createState() => _CardEditorState();
}
class _CardEditorState extends State<CardEditor> {
  late TextEditingController owner, number, iban, title;
  String bankId = 'mellat';
  @override
  void initState() {
    super.initState();
    final c = widget.card;
    owner = TextEditingController(text: c?.owner ?? '');
    number = TextEditingController(text: c?.number ?? '');
    iban = TextEditingController(text: c?.iban ?? '');
    title = TextEditingController(text: c?.title ?? '');
    bankId = c?.bankId ?? 'mellat';
  }
  @override
  void dispose() {
    owner.dispose(); number.dispose(); iban.dispose(); title.dispose();
    super.dispose();
  }
  Future<void> _scanCard() async {
    try {
      final photo = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 85);
      if (photo == null) return;
      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      try {
        final result = await recognizer.processImage(InputImage.fromFilePath(photo.path));
        final candidates = result.text.replaceAll(RegExp(r'[^0-9۰-۹٠-٩]'), ' ')
            .split(RegExp(r'\s+')).map((v) => latinDigits(v).replaceAll(RegExp(r'\D'), ''))
            .where((v) => v.length == 16).toList();
        if (candidates.isNotEmpty) {
          setState(() { number.text = candidates.first; });
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('شماره کارت شناسایی شد؛ لطفاً قبل از ذخیره بررسی کنید.')));
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('شماره ۱۶ رقمی پیدا نشد؛ کارت را واضح‌تر و مستقیم عکس بگیرید.')));
        }
      } finally { await recognizer.close(); }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اسکن کارت انجام نشد. مجوز دوربین را بررسی کنید.')));
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 24),
    child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Text(widget.card == null ? 'افزودن کارت بانکی' : 'ویرایش کارت', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 18),
      OutlinedButton.icon(
        onPressed: _scanCard,
        icon: const Icon(Icons.document_scanner_outlined),
        label: const Text('اسکن شماره کارت با دوربین'),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        value: bankId, decoration: const InputDecoration(labelText: 'بانک'),
        items: banks.map((b) => DropdownMenuItem(value: b.id, child: Row(children: [
          BankLogo(bank: b, size: 24),
          const SizedBox(width: 10), Text(b.name),
        ]))).toList(),
        onChanged: (v) => setState(() => bankId = v ?? 'other'),
      ),
      const SizedBox(height: 12),
      TextField(controller: number, keyboardType: TextInputType.number, maxLength: 19, decoration: const InputDecoration(labelText: 'شماره کارت ۱۶ رقمی', prefixIcon: Icon(Icons.credit_card))),
      const SizedBox(height: 12),
      TextField(controller: owner, decoration: const InputDecoration(labelText: 'نام صاحب حساب', prefixIcon: Icon(Icons.person_outline))),
      const SizedBox(height: 12),
      TextField(
        controller: iban,
        textCapitalization: TextCapitalization.characters,
        keyboardType: TextInputType.text,
        maxLength: 29,
        textDirection: TextDirection.ltr,
        decoration: const InputDecoration(labelText: 'شماره شبا (اختیاری)', hintText: 'IRxxxxxxxxxxxxxxxxxxxxxxxx', prefixIcon: Icon(Icons.account_balance_wallet_outlined), helperText: 'با IR و ۲۴ رقم وارد کنید'),
      ),
      const SizedBox(height: 12),
      TextField(controller: title, decoration: const InputDecoration(labelText: 'عنوان دلخواه (اختیاری)', prefixIcon: Icon(Icons.label_outline))),
      const SizedBox(height: 18),
      GoldButton(text: 'ذخیره کارت', onTap: () {
        final digits = latinDigits(number.text).replaceAll(RegExp(r'\D'), '');
        final rawSheba = iban.text.trim().isEmpty ? null : normalizeSheba(iban.text);
        if (digits.length != 16 || owner.text.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('شماره کارت باید ۱۶ رقم و نام صاحب حساب الزامی است.')));
          return;
        }
        if (rawSheba != null && !validIranSheba(rawSheba)) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('شماره شبا معتبر نیست؛ باید IR و ۲۴ رقم صحیح باشد.')));
          return;
        }
        Navigator.pop(context, BankCard(
          id: widget.card?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
          bankId: bankId, owner: owner.text.trim(), number: digits,
          iban: rawSheba,
          title: title.text.trim().isEmpty ? null : title.text.trim(),
        ));
      }),
    ])),
  );
}

class BankCardTile extends StatelessWidget {
  final BankCard card;
  final VoidCallback onEdit, onDelete, onCopy, onShare;
  const BankCardTile({super.key, required this.card, required this.onEdit, required this.onDelete, required this.onCopy, required this.onShare});
  @override
  Widget build(BuildContext context) {
    final bank = bankById(card.bankId);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(colors: [bank.color.withOpacity(.42), panel, const Color(0xFF111A29)], begin: Alignment.topRight, end: Alignment.bottomLeft),
        border: Border.all(color: bank.color.withOpacity(.35)),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          BankLogo(bank: bank, size: 42),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(bank.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            if (card.title != null) Text(card.title!, style: const TextStyle(color: Colors.white54, fontSize: 11)),
          ])),
          PopupMenuButton<String>(onSelected: (v) => v == 'edit' ? onEdit() : onDelete(), itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('ویرایش')),
            PopupMenuItem(value: 'delete', child: Text('حذف')),
          ]),
        ]),
        const SizedBox(height: 24),
        Text(persianDigits(grouped(card.number)), style: const TextStyle(fontSize: 21, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
        if (card.iban != null && card.iban!.isNotEmpty) ...[
          const SizedBox(height: 7),
          Text('شبا: ${persianDigits(groupedSheba(card.iban!))}', style: const TextStyle(fontSize: 12, color: Colors.white60)),
        ],
        const SizedBox(height: 12),
        Row(children: [
          const Icon(Icons.person_outline, size: 17, color: Colors.white54),
          const SizedBox(width: 6),
          Expanded(child: Text(card.owner, style: const TextStyle(color: Colors.white70))),
          IconButton(onPressed: onCopy, tooltip: 'کپی', icon: const Icon(Icons.copy_rounded, color: gold)),
          IconButton(onPressed: onShare, tooltip: 'اشتراک‌گذاری', icon: const Icon(Icons.share_rounded, color: gold)),
        ]),
      ]),
    );
  }
}

class BankLogo extends StatelessWidget {
  final BankInfo bank;
  final double size;
  const BankLogo({super.key, required this.bank, required this.size});
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(size * .22),
    child: Image.asset(
      'assets/banks/${bank.id}.png',
      width: size, height: size, fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Container(
        width: size, height: size,
        decoration: BoxDecoration(color: bank.color, borderRadius: BorderRadius.circular(size * .22)),
        alignment: Alignment.center,
        child: Text(bank.short, textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white, fontSize: size * .22, fontWeight: FontWeight.w900)),
      ),
    ),
  );
}

class BrandMark extends StatelessWidget {
  final bool small;
  const BrandMark({super.key, this.small = false});
  @override
  Widget build(BuildContext context) => Container(
    width: small ? 38 : 76, height: small ? 38 : 76,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(small ? 12 : 23),
      gradient: const LinearGradient(colors: [Color(0xFFF0D18B), gold, Color(0xFF9B7135)]),
      boxShadow: [BoxShadow(color: gold.withOpacity(.18), blurRadius: 20)],
    ),
    child: Icon(Icons.account_balance_wallet_rounded, color: bg, size: small ? 22 : 42),
  );
}
class GoldButton extends StatelessWidget {
  final String text; final VoidCallback onTap;
  const GoldButton({super.key, required this.text, required this.onTap});
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 52, child: FilledButton(
      style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: bg, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
      onPressed: onTap, child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
    ),
  );
}
class EmptyState extends StatelessWidget {
  const EmptyState({super.key});
  @override
  Widget build(BuildContext context) => Column(children: [
    Icon(Icons.credit_card_off_outlined, size: 58, color: gold.withOpacity(.7)),
    const SizedBox(height: 14),
    const Text('هنوز کارتی ثبت نکرده‌اید', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
    const SizedBox(height: 6),
    const Text('با دکمه افزودن کارت، اولین کارت بانکی خود را ذخیره کنید.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54)),
  ]);
}
