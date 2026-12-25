import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

void bmpMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BmpStaffApp());
}

// ---------------------------------------------------------------- identity
const Color kNavy = Color(0xFF10213D);
const Color kGold = Color(0xFFC6A15B);
const Color kBeige = Color(0xFFF5F0E6);
const Color kLine = Color(0xFFE7E0D4);
const Color kGreen = Color(0xFF1E7A4B);
const Color kRed = Color(0xFFB3261E);
const Color kGrey = Color(0xFF6B7280);

// ---------------------------------------------------------------- helpers
String two(int n) => n.toString().padLeft(2, '0');

String fmtDate(String? iso) {
  if (iso == null || iso.isEmpty) return '—';
  try {
    final d = DateTime.parse(iso);
    return '${two(d.day)}/${two(d.month)}/${d.year}';
  } catch (_) {
    return iso;
  }
}

String fmtDateTime(String? iso) {
  if (iso == null || iso.isEmpty) return '—';
  try {
    final d = DateTime.parse(iso).toLocal();
    return '${two(d.day)}/${two(d.month)}/${d.year} - ${two(d.hour)}:${two(d.minute)}';
  } catch (_) {
    return iso;
  }
}

String isoDate(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';

String roleAr(String? r) {
  switch (r) {
    case 'pharmacist':
      return 'صيدلي';
    case 'assistant':
      return 'مساعد';
    case 'cashier':
      return 'كاشير';
  }
  return '—';
}

String branchAr(String? b) {
  switch (b) {
    case 'khosro':
      return 'فرع خسرو';
    case 'haidar':
      return 'فرع حيدر';
  }
  return '—';
}

String leaveKindAr(String? k) {
  switch (k) {
    case 'annual':
      return 'إجازة سنوية';
    case 'sick':
      return 'إجازة مرضية';
    case 'unpaid':
      return 'إجازة بدون راتب';
    case 'other':
      return 'إجازة أخرى';
  }
  return 'إجازة';
}

String leaveStatusAr(String? s) {
  switch (s) {
    case 'pending':
      return 'قيد المراجعة';
    case 'approved':
      return 'مقبولة';
    case 'rejected':
      return 'مرفوضة';
  }
  return '—';
}

Color leaveStatusColor(String? s) {
  switch (s) {
    case 'approved':
      return kGreen;
    case 'rejected':
      return kRed;
  }
  return kGold;
}

String errAr(Object e) {
  if (e is! ApiException) {
    return 'خطأ: ' + e.toString();
  }
  final String m = e.message;
  if (m == 'timeout') {
    return 'السيرفر مش بيرد (timeout). جرّب تاني بعد شوية.';
  }
  if (m.startsWith('network:')) {
    return 'مشكلة اتصال (' + m.substring(8) + '). اتأكد من الشبكة.';
  }
  switch (m) {
    case 'not_found':
      return 'مفيش حساب بالرقم ده.';
    case 'bad_password':
      return 'كلمة السر غلط.';
    case 'inactive':
      return 'الحساب موقوف. كلم الإدارة.';
    case 'unauthorized':
      return 'انتهت الجلسة. سجّل الدخول تاني.';
    case 'forbidden':
      return 'الحساب ده مش حساب مدير.';
    case 'weak_password':
      return 'كلمة السر لازم ٦ حروف أو أرقام على الأقل.';
    case 'bad_phone':
      return 'رقم الموبايل مش صحيح.';
    case 'phone_taken':
      return 'الرقم ده متسجّل لموظف تاني.';
    case 'name_required':
      return 'اكتب الاسم.';
    case 'title_required':
      return 'اكتب العنوان.';
    case 'empty':
      return 'العنوان والنص مطلوبين.';
    case 'owner_exists':
      return 'حساب المدير متعمل بالفعل. سجّل دخول عادي.';
    case 'dates_required':
      return 'اختار تاريخ البداية والنهاية.';
    case 'bad_range':
      return 'تاريخ النهاية قبل البداية.';
    case 'too_many_pending':
      return 'عندك ٥ طلبات لسه بتنتظر. استنى رد المدير.';
    case 'too_large':
      return 'الملف كبير. جرّب صورة أصغر.';
    case 'cannot_disable_owner':
      return 'مينفعش توقف حساب المدير.';
  }
  if (e.code != null) {
    return 'خطأ من السيرفر (' + e.code.toString() + '): ' + m;
  }
  return 'خطأ: ' + m;
}


List<Map<String, dynamic>> asList(dynamic v) {
  if (v is List) {
    return v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
  }
  return const <Map<String, dynamic>>[];
}

Map<String, dynamic> asMap(dynamic v) {
  if (v is Map) return v.cast<String, dynamic>();
  return <String, dynamic>{};
}

// ---------------------------------------------------------------- api
class ApiException implements Exception {
  ApiException(this.message, [this.code]);
  final String message;
  final int? code;
  @override
  String toString() => message;
}

class Api {
  static const String base = 'https://pcciigoxnwvdwxeruoln.supabase.co';
  static const String key = 'sb_publishable_C3CkIlaOzKc0l0bMrCQQow_9RZp63ku';

  static const Map<String, String> _headers = <String, String>{
    'apikey': key,
    'Authorization': 'Bearer $key',
    'Content-Type': 'application/json',
  };

  static Future<Map<String, dynamic>> rpc(
    String fn, [
    Map<String, dynamic> args = const <String, dynamic>{},
  ]) async {
    http.Response res;
    try {
      res = await http
          .post(
            Uri.parse('$base/rest/v1/rpc/$fn'),
            headers: _headers,
            body: jsonEncode(args),
          )
          .timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw ApiException('timeout');
    } catch (e) {
      throw ApiException('network:' + e.runtimeType.toString());
    }
    final String body = utf8.decode(res.bodyBytes);
    dynamic decoded;
    try {
      decoded = jsonDecode(body);
    } catch (_) {
      decoded = null;
    }
    if (res.statusCode >= 400) {
      String msg = 'error';
      if (decoded is Map && decoded['message'] != null) {
        msg = decoded['message'].toString();
      }
      throw ApiException(msg, res.statusCode);
    }
    if (decoded is Map<String, dynamic>) return decoded;
    return <String, dynamic>{'ok': true, 'data': decoded};
  }
}

// ---------------------------------------------------------------- session
class AppSession {
  static String? token;
  static Map<String, dynamic>? me;

  static bool get isOwner => me != null && me!['is_owner'] == true;
  static String get name => (me?['full_name'] ?? '').toString();

  static Future<void> save() async {
    final SharedPreferences p = await SharedPreferences.getInstance();
    if (token == null) {
      await p.remove('staff_token');
      await p.remove('staff_me');
    } else {
      await p.setString('staff_token', token!);
      await p.setString('staff_me', jsonEncode(me));
    }
  }

  static Future<bool> restore() async {
    final SharedPreferences p = await SharedPreferences.getInstance();
    final String? t = p.getString('staff_token');
    if (t == null || t.isEmpty) return false;
    token = t;
    final String? m = p.getString('staff_me');
    if (m != null) {
      try {
        me = asMap(jsonDecode(m));
      } catch (_) {
        me = null;
      }
    }
    try {
      final Map<String, dynamic> r = await Api.rpc('staff_me', <String, dynamic>{'p_token': t});
      me = asMap(r['profile']);
      await save();
      return true;
    } catch (_) {
      return me != null;
    }
  }

  static Future<void> clear() async {
    final String? t = token;
    token = null;
    me = null;
    await save();
    if (t != null) {
      try {
        await Api.rpc('staff_logout', <String, dynamic>{'p_token': t});
      } catch (_) {}
    }
  }
}

// ---------------------------------------------------------------- app
class BmpStaffApp extends StatelessWidget {
  const BmpStaffApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BMP Staff',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: kBeige,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kNavy,
          primary: kNavy,
          secondary: kGold,
          surface: Colors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: kNavy,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: const Color(0x33C6A15B),
          labelTextStyle: WidgetStateProperty.all(
            const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: kNavy),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: kLine),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: kLine),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: kGold, width: 1.4),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: kNavy,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
      builder: (BuildContext context, Widget? child) {
        return Directionality(textDirection: TextDirection.rtl, child: child ?? const SizedBox.shrink());
      },
      home: const BootScreen(),
    );
  }
}

class BmpLogo extends StatelessWidget {
  const BmpLogo({super.key, this.size = 46});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: size,
      padding: EdgeInsets.symmetric(horizontal: size * 0.26),
      decoration: BoxDecoration(
        border: Border.all(color: kGold, width: 2),
        borderRadius: BorderRadius.circular(size * 0.42),
      ),
      alignment: Alignment.center,
      child: Text(
        'BMP',
        style: TextStyle(
          color: kGold,
          fontWeight: FontWeight.w900,
          fontSize: size * 0.34,
          letterSpacing: 1.5,
        ),
      ),
    );
  }
}

Widget goldButton(String label, VoidCallback? onTap, {bool busy = false}) {
  return FilledButton(
    onPressed: busy ? null : onTap,
    child: busy
        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
        : Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
  );
}

// ---------------------------------------------------------------- boot
class BootScreen extends StatefulWidget {
  const BootScreen({super.key});
  @override
  State<BootScreen> createState() => _BootScreenState();
}

class _BootScreenState extends State<BootScreen> {
  @override
  void initState() {
    super.initState();
    _go();
  }

  Future<void> _go() async {
    final bool ok = await AppSession.restore();
    if (!mounted) return;
    setState(() {});
    if (ok && AppSession.token != null && AppSession.me != null) {
      if (AppSession.me!['must_change'] == true) {
        _push(const ChangePasswordScreen(firstRun: true));
      } else {
        _push(const HomeShell());
      }
    }
  }

  void _push(Widget w) {
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => w));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNavy,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const BmpLogo(size: 70),
            const SizedBox(height: 18),
            const Text('تطبيق الموظفين', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 26),
            SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(strokeWidth: 2.4, color: kGold, backgroundColor: Colors.white24),
            ),
            const SizedBox(height: 30),
            TextButton(
              onPressed: () => _push(const LoginScreen()),
              child: const Text('الدخول', style: TextStyle(color: kGold)),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- login
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController phone = TextEditingController();
  final TextEditingController pass = TextEditingController();
  bool busy = false;
  bool obscure = true;
  String? error;

  @override
  void dispose() {
    phone.dispose();
    pass.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final Map<String, dynamic> r = await Api.rpc('staff_login', <String, dynamic>{
        'p_phone': phone.text.trim(),
        'p_password': pass.text,
      });
      if (r['ok'] != true) {
        setState(() {
          busy = false;
          error = errAr(ApiException((r['error'] ?? 'error').toString()));
        });
        return;
      }
      AppSession.token = (r['token'] ?? '').toString();
      AppSession.me = asMap(r['profile']);
      await AppSession.save();
      if (!mounted) return;
      if (AppSession.me!['must_change'] == true) {
        _go(const ChangePasswordScreen(firstRun: true));
      } else {
        _go(const HomeShell());
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        error = errAr(e);
      });
    }
  }

  void _go(Widget w) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => w),
      (Route<dynamic> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 30, 22, 22),
          children: <Widget>[
            Center(
              child: Column(
                children: <Widget>[
                  const BmpLogo(size: 62),
                  const SizedBox(height: 12),
                  const Text('BMP PHARMACIES', style: TextStyle(color: kNavy, fontWeight: FontWeight.w800, letterSpacing: 2, fontSize: 13)),
                  const SizedBox(height: 4),
                  const Text('تطبيق الموظفين', style: TextStyle(color: kGrey, fontSize: 13)),
                  const SizedBox(height: 26),
                ],
              ),
            ),
            const Text('تسجيل الدخول', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kNavy)),
            const SizedBox(height: 6),
            const Text('ادخل برقم الموبايل وكلمة السر اللي اداهم لك المدير.', style: TextStyle(color: kGrey, fontSize: 13)),
            const SizedBox(height: 18),
            TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(labelText: 'رقم الموبايل', hintText: '01xxxxxxxxx', prefixIcon: Icon(Icons.phone_outlined)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pass,
              obscureText: obscure,
              decoration: InputDecoration(
                labelText: 'كلمة السر',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => obscure = !obscure),
                  icon: Icon(obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                ),
              ),
            ),
            if (error != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(error!, style: const TextStyle(color: kRed, fontSize: 13)),
            ],
            const SizedBox(height: 18),
            goldButton('دخول', _login, busy: busy),
            const SizedBox(height: 10),
            TextButton(
              onPressed: busy ? null : () => _go(const SetupOwnerScreen()),
              child: const Text('أول مرة؟ إنشاء حساب المدير', style: TextStyle(color: kNavy)),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- owner setup
class SetupOwnerScreen extends StatefulWidget {
  const SetupOwnerScreen({super.key});
  @override
  State<SetupOwnerScreen> createState() => _SetupOwnerScreenState();
}

class _SetupOwnerScreenState extends State<SetupOwnerScreen> {
  final TextEditingController name = TextEditingController();
  final TextEditingController phone = TextEditingController();
  final TextEditingController pass = TextEditingController();
  final TextEditingController pass2 = TextEditingController();
  bool busy = false;
  String? error;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    pass.dispose();
    pass2.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (pass.text != pass2.text) {
      setState(() => error = 'كلمتين السر مش زي بعض.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final Map<String, dynamic> r = await Api.rpc('app_bootstrap_owner', <String, dynamic>{
        'p_name': name.text.trim(),
        'p_phone': phone.text.trim(),
        'p_password': pass.text,
      });
      if (r['ok'] != true) {
        setState(() {
          busy = false;
          error = errAr(ApiException((r['error'] ?? 'error').toString()));
        });
        return;
      }
      AppSession.token = (r['token'] ?? '').toString();
      AppSession.me = asMap(r['profile']);
      await AppSession.save();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const HomeShell()),
        (Route<dynamic> route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        error = errAr(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إنشاء حساب المدير')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          const Text(
            'ده بيتعمل مرة واحدة بس. الاسم والرقم وكلمة السر بتاعتك إنت كمدير، وبعدها إنت اللي تضيف الموظفين.',
            style: TextStyle(color: kGrey, fontSize: 13, height: 1.6),
          ),
          const SizedBox(height: 18),
          TextField(controller: name, decoration: const InputDecoration(labelText: 'اسمك', prefixIcon: Icon(Icons.person_outline))),
          const SizedBox(height: 12),
          TextField(
            controller: phone,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(labelText: 'رقم موبايلك', hintText: '01xxxxxxxxx', prefixIcon: Icon(Icons.phone_outlined)),
          ),
          const SizedBox(height: 12),
          TextField(controller: pass, obscureText: true, decoration: const InputDecoration(labelText: 'كلمة السر', prefixIcon: Icon(Icons.lock_outline))),
          const SizedBox(height: 12),
          TextField(controller: pass2, obscureText: true, decoration: const InputDecoration(labelText: 'تأكيد كلمة السر', prefixIcon: Icon(Icons.lock_outline))),
          if (error != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(error!, style: const TextStyle(color: kRed, fontSize: 13)),
          ],
          const SizedBox(height: 18),
          goldButton('إنشاء الحساب', _create, busy: busy),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- change password
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, this.firstRun = false});
  final bool firstRun;
  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final TextEditingController oldPass = TextEditingController();
  final TextEditingController newPass = TextEditingController();
  final TextEditingController newPass2 = TextEditingController();
  bool busy = false;
  String? error;

  @override
  void dispose() {
    oldPass.dispose();
    newPass.dispose();
    newPass2.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (newPass.text != newPass2.text) {
      setState(() => error = 'كلمتين السر الجديدة مش زي بعض.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final Map<String, dynamic> r = await Api.rpc('staff_change_password', <String, dynamic>{
        'p_token': AppSession.token,
        'p_old': oldPass.text,
        'p_new': newPass.text,
      });
      if (r['ok'] != true) {
        setState(() {
          busy = false;
          error = errAr(ApiException((r['error'] ?? 'error').toString()));
        });
        return;
      }
      AppSession.me = asMap(<String, dynamic>{...?AppSession.me, 'must_change': false});
      await AppSession.save();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const HomeShell()),
        (Route<dynamic> route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        error = errAr(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تغيير كلمة السر')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          if (widget.firstRun)
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: Text(
                'أول دخول: اختار كلمة سر جديدة لنفسك بدل اللي المدير اداهالك.',
                style: TextStyle(color: kGrey, fontSize: 13, height: 1.6),
              ),
            ),
          TextField(controller: oldPass, obscureText: true, decoration: const InputDecoration(labelText: 'كلمة السر الحالية', prefixIcon: Icon(Icons.lock_outline))),
          const SizedBox(height: 12),
          TextField(controller: newPass, obscureText: true, decoration: const InputDecoration(labelText: 'كلمة السر الجديدة', prefixIcon: Icon(Icons.lock_reset))),
          const SizedBox(height: 12),
          TextField(controller: newPass2, obscureText: true, decoration: const InputDecoration(labelText: 'تأكيد كلمة السر الجديدة', prefixIcon: Icon(Icons.lock_reset))),
          if (error != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(error!, style: const TextStyle(color: kRed, fontSize: 13)),
          ],
          const SizedBox(height: 18),
          goldButton('حفظ', _save, busy: busy),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- shared bits
final ValueNotifier<int> kRefresh = ValueNotifier<int>(0);
void refreshAll() => kRefresh.value++;

class LoadingBox extends StatelessWidget {
  const LoadingBox({super.key});
  @override
  Widget build(BuildContext context) => const Center(
        child: Padding(
          padding: EdgeInsets.all(36),
          child: CircularProgressIndicator(color: kNavy),
        ),
      );
}

class EmptyBox extends StatelessWidget {
  const EmptyBox({super.key, required this.text, this.icon = Icons.inbox_outlined});
  final String text;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 42, color: const Color(0xFFB9B2A4)),
              const SizedBox(height: 10),
              Text(text, textAlign: TextAlign.center, style: const TextStyle(color: kGrey, fontSize: 13.5, height: 1.6)),
            ],
          ),
        ),
      );
}

class ErrorBox extends StatelessWidget {
  const ErrorBox({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.wifi_off_rounded, size: 38, color: kGrey),
              const SizedBox(height: 10),
              Text(message, textAlign: TextAlign.center, style: const TextStyle(color: kNavy, fontSize: 13.5, height: 1.6)),
              if (onRetry != null) TextButton(onPressed: onRetry, child: const Text('جرّب تاني')),
            ],
          ),
        ),
      );
}

class CardBox extends StatelessWidget {
  const CardBox({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color = Colors.white});
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kLine),
        ),
        child: child,
      );
}

class InfoLine extends StatelessWidget {
  const InfoLine({super.key, required this.label, required this.value, this.valueColor});
  final String label;
  final String value;
  final Color? valueColor;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(width: 108, child: Text(label, style: const TextStyle(color: kGrey, fontSize: 12.5))),
            Expanded(
              child: Text(
                value,
                style: TextStyle(color: valueColor ?? kNavy, fontSize: 13.5, fontWeight: FontWeight.w600, height: 1.5),
              ),
            ),
          ],
        ),
      );
}

class StatCard extends StatelessWidget {
  const StatCard({super.key, required this.value, required this.label, this.color = kNavy});
  final String value;
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kLine),
        ),
        child: Column(
          children: <Widget>[
            Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color)),
            const SizedBox(height: 4),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, color: kGrey, height: 1.4)),
          ],
        ),
      );
}

class Pill extends StatelessWidget {
  const Pill({super.key, required this.text, required this.color});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Text(text, style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w700)),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10, top: 4),
        child: Row(
          children: <Widget>[
            Container(width: 4, height: 16, decoration: BoxDecoration(color: kGold, borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kNavy))),
            if (trailing != null) trailing!,
          ],
        ),
      );
}

// ---------------------------------------------------------------- shell
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int idx = 0;

  Future<void> _logout() async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('تسجيل الخروج'),
        content: const Text('متأكد إنك عايز تخرج؟'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('رجوع')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('خروج')),
        ],
      ),
    );
    if (ok != true) return;
    await AppSession.clear();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (Route<dynamic> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool owner = AppSession.isOwner;
    final List<Widget> tabs = owner
        ? <Widget>[const OwnerHomeTab(), const OwnerStaffTab(), const OwnerLeavesTab(), const AnnouncementsTab(owner: true)]
        : <Widget>[const MyProfileTab(), const MyLeavesTab(), const AnnouncementsTab(owner: false), const MyNotesTab()];
    final List<NavigationDestination> dest = owner
        ? const <NavigationDestination>[
            NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'الرئيسية'),
            NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups), label: 'الموظفين'),
            NavigationDestination(icon: Icon(Icons.event_available_outlined), selectedIcon: Icon(Icons.event_available), label: 'الإجازات'),
            NavigationDestination(icon: Icon(Icons.campaign_outlined), selectedIcon: Icon(Icons.campaign), label: 'التعميمات'),
          ]
        : const <NavigationDestination>[
            NavigationDestination(icon: Icon(Icons.badge_outlined), selectedIcon: Icon(Icons.badge), label: 'ملفي'),
            NavigationDestination(icon: Icon(Icons.event_note_outlined), selectedIcon: Icon(Icons.event_note), label: 'إجازاتي'),
            NavigationDestination(icon: Icon(Icons.campaign_outlined), selectedIcon: Icon(Icons.campaign), label: 'التعميمات'),
            NavigationDestination(icon: Icon(Icons.notifications_outlined), selectedIcon: Icon(Icons.notifications), label: 'تنبيهاتي'),
          ];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: <Widget>[
            const BmpLogo(size: 34),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(AppSession.name, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                Text(owner ? 'مدير' : roleAr((AppSession.me?['role'] ?? '').toString()),
                    style: const TextStyle(fontSize: 11, color: Color(0xFFC6A15B))),
              ],
            ),
          ],
        ),
        actions: <Widget>[
          IconButton(onPressed: _logout, icon: const Icon(Icons.logout), tooltip: 'خروج'),
        ],
      ),
      body: IndexedStack(index: idx, children: tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: idx,
        onDestinationSelected: (int i) => setState(() => idx = i),
        destinations: dest,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
    );
  }
}

// ---------------------------------------------------------------- owner: dashboard
class OwnerHomeTab extends StatefulWidget {
  const OwnerHomeTab({super.key});
  @override
  State<OwnerHomeTab> createState() => _OwnerHomeTabState();
}

class _OwnerHomeTabState extends State<OwnerHomeTab> {
  Map<String, dynamic>? data;
  String? error;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    kRefresh.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    kRefresh.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      loading = data == null;
      error = null;
    });
    try {
      final Map<String, dynamic> r = await Api.rpc('owner_dashboard', <String, dynamic>{'p_token': AppSession.token});
      if (!mounted) return;
      setState(() {
        data = asMap(r['data']);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = errAr(e);
        loading = false;
      });
    }
  }

  Future<void> _decide(String id, bool approve) async {
    try {
      await Api.rpc('owner_leave_decide', <String, dynamic>{'p_token': AppSession.token, 'p_id': id, 'p_approve': approve});
      refreshAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errAr(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const LoadingBox();
    if (error != null) return ErrorBox(message: error!, onRetry: _load);
    final Map<String, dynamic> d = data ?? <String, dynamic>{};
    final List<Map<String, dynamic>> leaves = asList(d['leaves']);
    final List<Map<String, dynamic>> anns = asList(d['recent_announcements']);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: StatCard(value: '${d['staff_active'] ?? 0}', label: 'موظف شغّال')),
              const SizedBox(width: 10),
              Expanded(child: StatCard(value: '${d['staff_total'] ?? 0}', label: 'إجمالي الموظفين')),
              const SizedBox(width: 10),
              Expanded(child: StatCard(value: '${d['pending_leaves'] ?? 0}', label: 'طلب إجازة', color: kGold)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(child: StatCard(value: '${d['khosro'] ?? 0}', label: 'خسرو')),
              const SizedBox(width: 10),
              Expanded(child: StatCard(value: '${d['haidar'] ?? 0}', label: 'حيدر')),
              const SizedBox(width: 10),
              Expanded(child: StatCard(value: '${d['unread_total'] ?? 0}', label: 'قراءة ناقصة', color: kRed)),
            ],
          ),
          const SizedBox(height: 20),
          const SectionTitle('طلبات إجازة بتنتظر'),
          if (leaves.isEmpty)
            const CardBox(child: Text('مفيش طلبات جديدة.', style: TextStyle(color: kGrey, fontSize: 13)))
          else
            ...leaves.take(6).map((Map<String, dynamic> l) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: CardBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text((l['full_name'] ?? '').toString(),
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: kNavy)),
                            ),
                            Pill(text: branchAr((l['branch'] ?? '').toString()), color: kNavy),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${leaveKindAr((l['kind'] ?? '').toString())} · ${fmtDate((l['from_date'] ?? '').toString())} ← ${fmtDate((l['to_date'] ?? '').toString())}',
                          style: const TextStyle(fontSize: 12.5, color: kGrey),
                        ),
                        if ((l['reason'] ?? '').toString().isNotEmpty) ...<Widget>[
                          const SizedBox(height: 6),
                          Text((l['reason'] ?? '').toString(), style: const TextStyle(fontSize: 12.5, color: kNavy, height: 1.5)),
                        ],
                        const SizedBox(height: 10),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _decide((l['id'] ?? '').toString(), false),
                                icon: const Icon(Icons.close, size: 18),
                                label: const Text('رفض'),
                                style: OutlinedButton.styleFrom(foregroundColor: kRed),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: () => _decide((l['id'] ?? '').toString(), true),
                                icon: const Icon(Icons.check, size: 18),
                                label: const Text('موافقة'),
                                style: FilledButton.styleFrom(backgroundColor: kGreen),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )),
          const SizedBox(height: 14),
          const SectionTitle('آخر التعميمات'),
          if (anns.isEmpty)
            const CardBox(child: Text('لسه مفيش تعميمات.', style: TextStyle(color: kGrey, fontSize: 13)))
          else
            ...anns.map((Map<String, dynamic> a) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: CardBox(
                    child: Row(
                      children: <Widget>[
                        const Icon(Icons.campaign_outlined, color: kGold, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text((a['title'] ?? '').toString(),
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: kNavy)),
                              const SizedBox(height: 3),
                              Text(fmtDateTime((a['created_at'] ?? '').toString()),
                                  style: const TextStyle(fontSize: 11.5, color: kGrey)),
                            ],
                          ),
                        ),
                        Pill(
                          text: '${a['read_count'] ?? 0}/${a['total_staff'] ?? 0}',
                          color: (a['read_count'] ?? 0) == (a['total_staff'] ?? 0) ? kGreen : kGold,
                        ),
                      ],
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- owner: staff
class OwnerStaffTab extends StatefulWidget {
  const OwnerStaffTab({super.key});
  @override
  State<OwnerStaffTab> createState() => _OwnerStaffTabState();
}

class _OwnerStaffTabState extends State<OwnerStaffTab> {
  List<Map<String, dynamic>> items = <Map<String, dynamic>>[];
  bool loading = true;
  String? error;
  String query = '';
  final TextEditingController search = TextEditingController();

  @override
  void initState() {
    super.initState();
    kRefresh.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    kRefresh.removeListener(_load);
    search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => error = null);
    try {
      final Map<String, dynamic> r = await Api.rpc('owner_staff_list', <String, dynamic>{'p_token': AppSession.token});
      if (!mounted) return;
      setState(() {
        items = asList(r['items']);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = errAr(e);
        loading = false;
      });
    }
  }

  void _openStaff(Map<String, dynamic> s) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => StaffDetailScreen(staffId: (s['id'] ?? '').toString())))
        .then((_) => refreshAll());
  }

  void _addStaff() {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const StaffFormScreen())).then((_) => refreshAll());
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> shown = items.where((Map<String, dynamic> s) {
      if (query.isEmpty) return true;
      final String n = (s['full_name'] ?? '').toString();
      final String p = (s['phone'] ?? '').toString();
      return n.contains(query) || p.contains(query);
    }).toList();
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addStaff,
        backgroundColor: kNavy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('موظف جديد'),
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: TextField(
              controller: search,
              onChanged: (String v) => setState(() => query = v.trim()),
              decoration: const InputDecoration(
                hintText: 'دوّر باسم أو رقم',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
            ),
          ),
          Expanded(
            child: loading
                ? const LoadingBox()
                : error != null
                    ? ErrorBox(message: error!, onRetry: _load)
                    : shown.isEmpty
                        ? const EmptyBox(text: 'مفيش موظفين لسه.\nاضغط «موظف جديد» وضيف أول واحد.', icon: Icons.groups_outlined)
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                              itemCount: shown.length,
                              separatorBuilder: (BuildContext c, int i) => const SizedBox(height: 10),
                              itemBuilder: (BuildContext ctx, int i) {
                                final Map<String, dynamic> s = shown[i];
                                final bool ownerRow = s['is_owner'] == true;
                                final bool active = (s['status'] ?? 'active') == 'active';
                                final String nm = (s['full_name'] ?? '?').toString();
                                return InkWell(
                                  onTap: () => _openStaff(s),
                                  borderRadius: BorderRadius.circular(16),
                                  child: CardBox(
                                    child: Row(
                                      children: <Widget>[
                                        CircleAvatar(
                                          radius: 21,
                                          backgroundColor: ownerRow ? kNavy : const Color(0x22C6A15B),
                                          child: Text(
                                            nm.isEmpty ? '?' : nm.substring(0, 1),
                                            style: TextStyle(
                                              color: ownerRow ? kGold : kNavy,
                                              fontWeight: FontWeight.w900,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: <Widget>[
                                              Row(
                                                children: <Widget>[
                                                  Flexible(
                                                    child: Text(
                                                      nm,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: kNavy),
                                                    ),
                                                  ),
                                                  if (ownerRow) ...<Widget>[
                                                    const SizedBox(width: 6),
                                                    const Pill(text: 'مدير', color: kGold),
                                                  ],
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                '${roleAr((s['role'] ?? '').toString())} · ${branchAr((s['branch'] ?? '').toString())}',
                                                style: const TextStyle(fontSize: 12, color: kGrey),
                                              ),
                                              const SizedBox(height: 4),
                                              Row(
                                                children: <Widget>[
                                                  const Icon(Icons.phone_outlined, size: 13, color: kGrey),
                                                  const SizedBox(width: 4),
                                                  Text((s['phone'] ?? '').toString(),
                                                      textDirection: TextDirection.ltr,
                                                      style: const TextStyle(fontSize: 12, color: kGrey)),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: <Widget>[
                                            Pill(text: active ? 'شغّال' : 'موقوف', color: active ? kGreen : kRed),
                                            const SizedBox(height: 8),
                                            if ((s['pending_leaves'] ?? 0) != 0)
                                              Pill(text: '${s['pending_leaves']} إجازة', color: kGold),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- owner: staff detail
class StaffDetailScreen extends StatefulWidget {
  const StaffDetailScreen({super.key, required this.staffId});
  final String staffId;
  @override
  State<StaffDetailScreen> createState() => _StaffDetailScreenState();
}

class _StaffDetailScreenState extends State<StaffDetailScreen> {
  Map<String, dynamic>? profile;
  List<Map<String, dynamic>> notes = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> leaves = <Map<String, dynamic>>[];
  bool hasContract = false;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => error = null);
    try {
      final Map<String, dynamic> r = await Api.rpc('owner_staff_detail', <String, dynamic>{
        'p_token': AppSession.token,
        'p_staff_id': widget.staffId,
      });
      if (!mounted) return;
      setState(() {
        profile = asMap(r['profile']);
        notes = asList(r['notes']);
        leaves = asList(r['leaves']);
        hasContract = r['has_contract'] == true;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = errAr(e);
        loading = false;
      });
    }
  }

  Future<void> _addNote(String kind) async {
    final TextEditingController title = TextEditingController();
    final TextEditingController body = TextEditingController();
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(kind == 'warning' ? 'إنذار جديد' : 'مكافأة جديدة'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(controller: title, decoration: const InputDecoration(labelText: 'العنوان')),
            const SizedBox(height: 10),
            TextField(controller: body, maxLines: 3, decoration: const InputDecoration(labelText: 'التفاصيل (اختياري)')),
          ],
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Api.rpc('owner_note_add', <String, dynamic>{
        'p_token': AppSession.token,
        'p_staff_id': widget.staffId,
        'p_kind': kind,
        'p_title': title.text.trim(),
        'p_body': body.text.trim(),
      });
      await _load();
      refreshAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errAr(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic> p = profile ?? <String, dynamic>{};
    return Scaffold(
      appBar: AppBar(
        title: Text((p['full_name'] ?? 'ملف الموظف').toString()),
        actions: <Widget>[
          IconButton(
            tooltip: 'تعديل',
            icon: const Icon(Icons.edit_outlined),
            onPressed: loading
                ? null
                : () {
                    Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => StaffFormScreen(initial: p)))
                        .then((_) => _load());
                  },
          ),
        ],
      ),
      body: loading
          ? const LoadingBox()
          : error != null
              ? ErrorBox(message: error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
                    children: <Widget>[
                      CardBox(
                        child: Column(
                          children: <Widget>[
                            InfoLine(label: 'الاسم', value: (p['full_name'] ?? '—').toString()),
                            InfoLine(label: 'الموبايل', value: (p['phone'] ?? '—').toString()),
                            InfoLine(label: 'الوظيفة', value: roleAr((p['role'] ?? '').toString())),
                            InfoLine(label: 'الفرع', value: branchAr((p['branch'] ?? '').toString())),
                            InfoLine(label: 'تاريخ التعيين', value: fmtDate((p['hire_date'] ?? '').toString())),
                            InfoLine(label: 'الشيفت', value: (p['shift'] ?? '').toString().isEmpty ? '—' : (p['shift'] ?? '').toString()),
                            InfoLine(
                              label: 'الحالة',
                              value: (p['status'] ?? 'active') == 'active' ? 'شغّال' : 'موقوف',
                              valueColor: (p['status'] ?? 'active') == 'active' ? kGreen : kRed,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      const SectionTitle('العقد'),
                      ContractCard(
                        staffId: widget.staffId,
                        canUpload: true,
                        hasContract: hasContract,
                        onChanged: _load,
                      ),
                      const SizedBox(height: 18),
                      SectionTitle(
                        'الإنذارات والمكافآت',
                        trailing: PopupMenuButton<String>(
                          icon: const Icon(Icons.add_circle_outline, color: kNavy),
                          onSelected: _addNote,
                          itemBuilder: (BuildContext ctx) => const <PopupMenuEntry<String>>[
                            PopupMenuItem<String>(value: 'warning', child: Text('إنذار')),
                            PopupMenuItem<String>(value: 'bonus', child: Text('مكافأة')),
                          ],
                        ),
                      ),
                      if (notes.isEmpty)
                        const CardBox(child: Text('مفيش إنذارات أو مكافآت.', style: TextStyle(color: kGrey, fontSize: 13)))
                      else
                        ...notes.map((Map<String, dynamic> n) {
                          final bool warn = (n['kind'] ?? '') == 'warning';
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: CardBox(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Icon(warn ? Icons.warning_amber_rounded : Icons.emoji_events_outlined,
                                      color: warn ? kRed : kGreen, size: 20),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text((n['title'] ?? '').toString(),
                                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: kNavy)),
                                        if ((n['body'] ?? '').toString().isNotEmpty) ...<Widget>[
                                          const SizedBox(height: 4),
                                          Text((n['body'] ?? '').toString(),
                                              style: const TextStyle(fontSize: 12.5, color: kGrey, height: 1.5)),
                                        ],
                                        const SizedBox(height: 4),
                                        Text(fmtDateTime((n['created_at'] ?? '').toString()),
                                            style: const TextStyle(fontSize: 11, color: kGrey)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      const SizedBox(height: 18),
                      const SectionTitle('الإجازات'),
                      if (leaves.isEmpty)
                        const CardBox(child: Text('مفيش طلبات إجازة.', style: TextStyle(color: kGrey, fontSize: 13)))
                      else
                        ...leaves.map((Map<String, dynamic> l) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: CardBox(
                                child: Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(leaveKindAr((l['kind'] ?? '').toString()),
                                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: kNavy)),
                                          const SizedBox(height: 4),
                                          Text(
                                              '${fmtDate((l['from_date'] ?? '').toString())} ← ${fmtDate((l['to_date'] ?? '').toString())}',
                                              style: const TextStyle(fontSize: 12, color: kGrey)),
                                        ],
                                      ),
                                    ),
                                    Pill(
                                        text: leaveStatusAr((l['status'] ?? '').toString()),
                                        color: leaveStatusColor((l['status'] ?? '').toString())),
                                  ],
                                ),
                              ),
                            )),
                    ],
                  ),
                ),
    );
  }
}

// ---------------------------------------------------------------- owner: staff form
class StaffFormScreen extends StatefulWidget {
  const StaffFormScreen({super.key, this.initial});
  final Map<String, dynamic>? initial;
  @override
  State<StaffFormScreen> createState() => _StaffFormScreenState();
}

class _StaffFormScreenState extends State<StaffFormScreen> {
  late final TextEditingController name;
  late final TextEditingController phone;
  late final TextEditingController shift;
  final TextEditingController pass = TextEditingController();
  String role = 'assistant';
  String branch = 'khosro';
  String status = 'active';
  DateTime? hireDate;
  bool busy = false;
  String? error;

  bool get isEdit => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final Map<String, dynamic> i = widget.initial ?? <String, dynamic>{};
    name = TextEditingController(text: (i['full_name'] ?? '').toString());
    phone = TextEditingController(text: (i['phone'] ?? '').toString());
    shift = TextEditingController(text: (i['shift'] ?? '').toString());
    role = (i['role'] ?? 'assistant').toString();
    branch = (i['branch'] ?? 'khosro').toString();
    status = (i['status'] ?? 'active').toString();
    final String hd = (i['hire_date'] ?? '').toString();
    if (hd.isNotEmpty) {
      try {
        hireDate = DateTime.parse(hd);
      } catch (_) {
        hireDate = null;
      }
    }
  }

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    shift.dispose();
    pass.dispose();
    super.dispose();
  }

  Future<void> _pickHire() async {
    final DateTime now = DateTime.now();
    final DateTime? d = await showDatePicker(
      context: context,
      initialDate: hireDate ?? now,
      firstDate: DateTime(now.year - 15),
      lastDate: DateTime(now.year + 2),
    );
    if (d != null) setState(() => hireDate = d);
  }

  Future<void> _save() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final Map<String, dynamic> r = await Api.rpc('owner_staff_save', <String, dynamic>{
        'p_token': AppSession.token,
        'p_id': isEdit ? widget.initial!['id'] : null,
        'p_full_name': name.text.trim(),
        'p_phone': phone.text.trim(),
        'p_role': role,
        'p_branch': branch,
        'p_hire_date': hireDate == null ? null : isoDate(hireDate!),
        'p_shift': shift.text.trim(),
        'p_status': status,
        'p_password': pass.text.isEmpty ? null : pass.text,
      });
      if (r['ok'] != true) {
        setState(() {
          busy = false;
          error = errAr(ApiException((r['error'] ?? 'error').toString()));
        });
        return;
      }
      refreshAll();
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        error = errAr(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'تعديل بيانات موظف' : 'موظف جديد')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
        children: <Widget>[
          TextField(controller: name, decoration: const InputDecoration(labelText: 'الاسم بالكامل', prefixIcon: Icon(Icons.person_outline))),
          const SizedBox(height: 12),
          TextField(
            controller: phone,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(labelText: 'رقم الموبايل', hintText: '01xxxxxxxxx', prefixIcon: Icon(Icons.phone_outlined)),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: role,
            decoration: const InputDecoration(labelText: 'الوظيفة', prefixIcon: Icon(Icons.work_outline)),
            items: const <DropdownMenuItem<String>>[
              DropdownMenuItem<String>(value: 'pharmacist', child: Text('صيدلي')),
              DropdownMenuItem<String>(value: 'assistant', child: Text('مساعد')),
              DropdownMenuItem<String>(value: 'cashier', child: Text('كاشير')),
            ],
            onChanged: (String? v) => setState(() => role = v ?? 'assistant'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: branch,
            decoration: const InputDecoration(labelText: 'الفرع', prefixIcon: Icon(Icons.storefront_outlined)),
            items: const <DropdownMenuItem<String>>[
              DropdownMenuItem<String>(value: 'khosro', child: Text('فرع خسرو')),
              DropdownMenuItem<String>(value: 'haidar', child: Text('فرع حيدر')),
            ],
            onChanged: (String? v) => setState(() => branch = v ?? 'khosro'),
          ),
          const SizedBox(height: 12),
          TextField(
              controller: shift,
              decoration: const InputDecoration(
                  labelText: 'الشيفت', hintText: 'مثال: ٤ عصرًا - ١٢ بالليل', prefixIcon: Icon(Icons.schedule_outlined))),
          const SizedBox(height: 12),
          InkWell(
            onTap: _pickHire,
            borderRadius: BorderRadius.circular(14),
            child: InputDecorator(
              decoration: const InputDecoration(labelText: 'تاريخ التعيين', prefixIcon: Icon(Icons.calendar_today_outlined)),
              child: Text(hireDate == null ? 'اختار التاريخ' : fmtDate(isoDate(hireDate!)),
                  style: TextStyle(color: hireDate == null ? kGrey : kNavy, fontSize: 13.5)),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: status,
            decoration: const InputDecoration(labelText: 'الحالة', prefixIcon: Icon(Icons.toggle_on_outlined)),
            items: const <DropdownMenuItem<String>>[
              DropdownMenuItem<String>(value: 'active', child: Text('شغّال')),
              DropdownMenuItem<String>(value: 'inactive', child: Text('موقوف')),
            ],
            onChanged: (String? v) => setState(() => status = v ?? 'active'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: pass,
            obscureText: true,
            decoration: InputDecoration(
              labelText: isEdit ? 'كلمة سر جديدة (اختياري)' : 'كلمة السر المؤقتة',
              helperText: isEdit ? 'سيبه فاضي لو مش عايز تغيّرها' : '٦ حروف على الأقل، والموظف يغيّرها أول دخول',
              prefixIcon: const Icon(Icons.lock_outline),
            ),
          ),
          if (error != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(error!, style: const TextStyle(color: kRed, fontSize: 13)),
          ],
          const SizedBox(height: 18),
          goldButton(isEdit ? 'حفظ التعديلات' : 'إضافة الموظف', _save, busy: busy),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- owner: leaves
class OwnerLeavesTab extends StatefulWidget {
  const OwnerLeavesTab({super.key});
  @override
  State<OwnerLeavesTab> createState() => _OwnerLeavesTabState();
}

class _OwnerLeavesTabState extends State<OwnerLeavesTab> {
  String filter = 'pending';
  List<Map<String, dynamic>> items = <Map<String, dynamic>>[];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    kRefresh.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    kRefresh.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => error = null);
    try {
      final Map<String, dynamic> r = await Api.rpc('owner_leave_list', <String, dynamic>{
        'p_token': AppSession.token,
        'p_status': filter,
      });
      if (!mounted) return;
      setState(() {
        items = asList(r['items']);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = errAr(e);
        loading = false;
      });
    }
  }

  Future<void> _decide(String id, bool approve) async {
    try {
      await Api.rpc('owner_leave_decide', <String, dynamic>{'p_token': AppSession.token, 'p_id': id, 'p_approve': approve});
      await _load();
      refreshAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errAr(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    const List<List<String>> opts = <List<String>>[
      <String>['pending', 'بتنتظر'],
      <String>['approved', 'مقبولة'],
      <String>['rejected', 'مرفوضة'],
      <String>['all', 'الكل'],
    ];
    return Column(
      children: <Widget>[
        SizedBox(
          height: 54,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            children: opts.map((List<String> o) {
              final bool on = filter == o[0];
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ChoiceChip(
                  label: Text(o[1]),
                  selected: on,
                  onSelected: (_) {
                    setState(() {
                      filter = o[0];
                      loading = true;
                    });
                    _load();
                  },
                  selectedColor: kNavy,
                  labelStyle: TextStyle(color: on ? Colors.white : kNavy, fontSize: 12.5),
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: kLine),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: loading
              ? const LoadingBox()
              : error != null
                  ? ErrorBox(message: error!, onRetry: _load)
                  : items.isEmpty
                      ? const EmptyBox(text: 'مفيش طلبات هنا.', icon: Icons.event_available_outlined)
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                            itemCount: items.length,
                            separatorBuilder: (BuildContext c, int i) => const SizedBox(height: 10),
                            itemBuilder: (BuildContext ctx, int i) {
                              final Map<String, dynamic> l = items[i];
                              final String st = (l['status'] ?? '').toString();
                              return CardBox(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Row(
                                      children: <Widget>[
                                        Expanded(
                                          child: Text((l['full_name'] ?? '').toString(),
                                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: kNavy)),
                                        ),
                                        Pill(text: leaveStatusAr(st), color: leaveStatusColor(st)),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '${leaveKindAr((l['kind'] ?? '').toString())} · ${fmtDate((l['from_date'] ?? '').toString())} ← ${fmtDate((l['to_date'] ?? '').toString())}',
                                      style: const TextStyle(fontSize: 12.5, color: kGrey),
                                    ),
                                    const SizedBox(height: 4),
                                    Text('${branchAr((l['branch'] ?? '').toString())} · ${roleAr((l['role'] ?? '').toString())}',
                                        style: const TextStyle(fontSize: 12, color: kGrey)),
                                    if ((l['reason'] ?? '').toString().isNotEmpty) ...<Widget>[
                                      const SizedBox(height: 6),
                                      Text((l['reason'] ?? '').toString(),
                                          style: const TextStyle(fontSize: 12.5, color: kNavy, height: 1.5)),
                                    ],
                                    if (st == 'pending') ...<Widget>[
                                      const SizedBox(height: 10),
                                      Row(
                                        children: <Widget>[
                                          Expanded(
                                            child: OutlinedButton(
                                              onPressed: () => _decide((l['id'] ?? '').toString(), false),
                                              style: OutlinedButton.styleFrom(foregroundColor: kRed),
                                              child: const Text('رفض'),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: FilledButton(
                                              onPressed: () => _decide((l['id'] ?? '').toString(), true),
                                              style: FilledButton.styleFrom(backgroundColor: kGreen),
                                              child: const Text('موافقة'),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- announcements
class AnnouncementsTab extends StatefulWidget {
  const AnnouncementsTab({super.key, required this.owner});
  final bool owner;
  @override
  State<AnnouncementsTab> createState() => _AnnouncementsTabState();
}

class _AnnouncementsTabState extends State<AnnouncementsTab> {
  List<Map<String, dynamic>> items = <Map<String, dynamic>>[];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    kRefresh.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    kRefresh.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => error = null);
    try {
      final Map<String, dynamic> r = widget.owner
          ? await Api.rpc('owner_announcement_list', <String, dynamic>{'p_token': AppSession.token})
          : await Api.rpc('staff_announcements', <String, dynamic>{'p_token': AppSession.token});
      if (!mounted) return;
      setState(() {
        items = asList(r['items']);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = errAr(e);
        loading = false;
      });
    }
  }

  Future<void> _markRead(String id) async {
    try {
      await Api.rpc('staff_announce_read', <String, dynamic>{'p_token': AppSession.token, 'p_id': id});
      await _load();
      refreshAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errAr(e))));
    }
  }

  void _showReaders(Map<String, dynamic> a) {
    final List<Map<String, dynamic>> readers = asList(a['readers']);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: kBeige,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (BuildContext ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text((a['title'] ?? '').toString(),
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kNavy)),
            const SizedBox(height: 4),
            Text('قرأوه: ${readers.length} من ${a['total_staff'] ?? 0}',
                style: const TextStyle(fontSize: 12.5, color: kGrey)),
            const SizedBox(height: 12),
            if (readers.isEmpty)
              const Text('لسه محدش قرأه.', style: TextStyle(fontSize: 13, color: kGrey))
            else
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: readers
                      .map((Map<String, dynamic> r) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: <Widget>[
                                const Icon(Icons.check_circle, color: kGreen, size: 17),
                                const SizedBox(width: 8),
                                Expanded(
                                    child: Text((r['name'] ?? '').toString(),
                                        style: const TextStyle(fontSize: 13.5, color: kNavy))),
                                Text(fmtDateTime((r['read_at'] ?? '').toString()),
                                    style: const TextStyle(fontSize: 11, color: kGrey)),
                              ],
                            ),
                          ))
                      .toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget body = loading
        ? const LoadingBox()
        : error != null
            ? ErrorBox(message: error!, onRetry: _load)
            : items.isEmpty
                ? const EmptyBox(text: 'مفيش تعميمات لسه.', icon: Icons.campaign_outlined)
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
                      itemCount: items.length,
                      separatorBuilder: (BuildContext c, int i) => const SizedBox(height: 10),
                      itemBuilder: (BuildContext ctx, int i) {
                        final Map<String, dynamic> a = items[i];
                        final bool unread = widget.owner ? false : (a['read_at'] == null);
                        return CardBox(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Icon(unread ? Icons.mark_email_unread_outlined : Icons.campaign_outlined,
                                      color: unread ? kGold : kGrey, size: 19),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text((a['title'] ?? '').toString(),
                                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: kNavy)),
                                  ),
                                  if (widget.owner)
                                    Pill(
                                      text: '${a['read_count'] ?? 0}/${a['total_staff'] ?? 0}',
                                      color: (a['read_count'] ?? 0) == (a['total_staff'] ?? 0) ? kGreen : kGold,
                                    )
                                  else
                                    Pill(text: unread ? 'جديد' : 'مقروء', color: unread ? kGold : kGreen),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text((a['body'] ?? '').toString(),
                                  style: const TextStyle(fontSize: 13, color: kNavy, height: 1.7)),
                              const SizedBox(height: 8),
                              Text(fmtDateTime((a['created_at'] ?? '').toString()),
                                  style: const TextStyle(fontSize: 11, color: kGrey)),
                              if (widget.owner) ...<Widget>[
                                const SizedBox(height: 6),
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: TextButton.icon(
                                    onPressed: () => _showReaders(a),
                                    icon: const Icon(Icons.people_outline, size: 18),
                                    label: const Text('مين قرأ'),
                                  ),
                                ),
                              ] else if (unread) ...<Widget>[
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    onPressed: () => _markRead((a['id'] ?? '').toString()),
                                    icon: const Icon(Icons.check, size: 18),
                                    label: const Text('قرأت وأوافق'),
                                    style: FilledButton.styleFrom(backgroundColor: kGreen),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  );
    if (!widget.owner) return body;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => const AnnouncementFormScreen()))
              .then((_) => _load());
        },
        backgroundColor: kNavy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('تعميم جديد'),
      ),
      body: body,
    );
  }
}

class AnnouncementFormScreen extends StatefulWidget {
  const AnnouncementFormScreen({super.key});
  @override
  State<AnnouncementFormScreen> createState() => _AnnouncementFormScreenState();
}

class _AnnouncementFormScreenState extends State<AnnouncementFormScreen> {
  final TextEditingController title = TextEditingController();
  final TextEditingController body = TextEditingController();
  bool busy = false;
  String? error;

  @override
  void dispose() {
    title.dispose();
    body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final Map<String, dynamic> r = await Api.rpc('owner_announcement_create', <String, dynamic>{
        'p_token': AppSession.token,
        'p_title': title.text.trim(),
        'p_body': body.text.trim(),
      });
      if (r['ok'] != true) {
        setState(() {
          busy = false;
          error = errAr(ApiException((r['error'] ?? 'error').toString()));
        });
        return;
      }
      refreshAll();
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        error = errAr(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تعميم جديد')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: <Widget>[
          const Text('أي تعميم هنا هيظهر لكل الموظفين الشغّالين، ولازم كل واحد يضغط «قرأت وأوافق».',
              style: TextStyle(color: kGrey, fontSize: 12.5, height: 1.6)),
          const SizedBox(height: 16),
          TextField(controller: title, decoration: const InputDecoration(labelText: 'العنوان')),
          const SizedBox(height: 12),
          TextField(
            controller: body,
            maxLines: 8,
            decoration: const InputDecoration(labelText: 'النص', alignLabelWithHint: true),
          ),
          if (error != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(error!, style: const TextStyle(color: kRed, fontSize: 13)),
          ],
          const SizedBox(height: 18),
          goldButton('نشر التعميم', _save, busy: busy),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- staff: profile
class MyProfileTab extends StatefulWidget {
  const MyProfileTab({super.key});
  @override
  State<MyProfileTab> createState() => _MyProfileTabState();
}

class _MyProfileTabState extends State<MyProfileTab> {
  Map<String, dynamic> p = <String, dynamic>{};
  bool hasContract = false;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    kRefresh.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    kRefresh.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => error = null);
    try {
      final Map<String, dynamic> r = await Api.rpc('staff_me', <String, dynamic>{'p_token': AppSession.token});
      final Map<String, dynamic> c = await Api.rpc('staff_contract_mine', <String, dynamic>{'p_token': AppSession.token});
      if (!mounted) return;
      setState(() {
        p = asMap(r['profile']);
        AppSession.me = p;
        hasContract = c['has'] == true;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = errAr(e);
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const LoadingBox();
    if (error != null) return ErrorBox(message: error!, onRetry: _load);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 30),
        children: <Widget>[
          Center(
            child: Column(
              children: <Widget>[
                CircleAvatar(
                  radius: 34,
                  backgroundColor: kNavy,
                  child: Text(
                    (p['full_name'] ?? '?').toString().isEmpty ? '?' : (p['full_name'] ?? '?').toString().substring(0, 1),
                    style: const TextStyle(color: kGold, fontSize: 26, fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(height: 10),
                Text((p['full_name'] ?? '').toString(),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: kNavy)),
                const SizedBox(height: 4),
                Text('${roleAr((p['role'] ?? '').toString())} · ${branchAr((p['branch'] ?? '').toString())}',
                    style: const TextStyle(fontSize: 12.5, color: kGrey)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          CardBox(
            child: Column(
              children: <Widget>[
                InfoLine(label: 'الموبايل', value: (p['phone'] ?? '—').toString()),
                InfoLine(label: 'تاريخ التعيين', value: fmtDate((p['hire_date'] ?? '').toString())),
                InfoLine(label: 'الشيفت', value: (p['shift'] ?? '').toString().isEmpty ? '—' : (p['shift'] ?? '').toString()),
                InfoLine(
                  label: 'الحالة',
                  value: (p['status'] ?? 'active') == 'active' ? 'شغّال' : 'موقوف',
                  valueColor: (p['status'] ?? 'active') == 'active' ? kGreen : kRed,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionTitle('عقد العمل'),
          ContractCard(staffId: '', canUpload: false, hasContract: hasContract, onChanged: _load),
          const SizedBox(height: 22),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const ChangePasswordScreen()))
                  .then((_) => _load());
            },
            icon: const Icon(Icons.lock_reset),
            label: const Text('تغيير كلمة السر'),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- staff: leaves
class MyLeavesTab extends StatefulWidget {
  const MyLeavesTab({super.key});
  @override
  State<MyLeavesTab> createState() => _MyLeavesTabState();
}

class _MyLeavesTabState extends State<MyLeavesTab> {
  List<Map<String, dynamic>> items = <Map<String, dynamic>>[];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    kRefresh.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    kRefresh.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => error = null);
    try {
      final Map<String, dynamic> r = await Api.rpc('staff_leave_mine', <String, dynamic>{'p_token': AppSession.token});
      if (!mounted) return;
      setState(() {
        items = asList(r['items']);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = errAr(e);
        loading = false;
      });
    }
  }

  Future<void> _cancel(String id) async {
    try {
      await Api.rpc('staff_leave_cancel', <String, dynamic>{'p_token': AppSession.token, 'p_id': id});
      await _load();
      refreshAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errAr(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget body = loading
        ? const LoadingBox()
        : error != null
            ? ErrorBox(message: error!, onRetry: _load)
            : items.isEmpty
                ? const EmptyBox(text: 'مفيش طلبات إجازة.\nاضغط «طلب إجازة» وابعت أول طلب.', icon: Icons.event_note_outlined)
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
                      itemCount: items.length,
                      separatorBuilder: (BuildContext c, int i) => const SizedBox(height: 10),
                      itemBuilder: (BuildContext ctx, int i) {
                        final Map<String, dynamic> l = items[i];
                        final String st = (l['status'] ?? '').toString();
                        return CardBox(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(leaveKindAr((l['kind'] ?? '').toString()),
                                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: kNavy)),
                                  ),
                                  Pill(text: leaveStatusAr(st), color: leaveStatusColor(st)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${fmtDate((l['from_date'] ?? '').toString())} ← ${fmtDate((l['to_date'] ?? '').toString())}',
                                style: const TextStyle(fontSize: 12.5, color: kGrey),
                              ),
                              if ((l['reason'] ?? '').toString().isNotEmpty) ...<Widget>[
                                const SizedBox(height: 6),
                                Text((l['reason'] ?? '').toString(),
                                    style: const TextStyle(fontSize: 12.5, color: kNavy, height: 1.5)),
                              ],
                              if (st == 'pending') ...<Widget>[
                                const SizedBox(height: 6),
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: TextButton(
                                    onPressed: () => _cancel((l['id'] ?? '').toString()),
                                    child: const Text('إلغاء الطلب', style: TextStyle(color: kRed)),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  );
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final bool? ok = await showModalBottomSheet<bool>(
            context: context,
            isScrollControlled: true,
            backgroundColor: kBeige,
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
            builder: (BuildContext ctx) => const LeaveFormSheet(),
          );
          if (ok == true) {
            await _load();
            refreshAll();
          }
        },
        backgroundColor: kNavy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('طلب إجازة'),
      ),
      body: body,
    );
  }
}

class LeaveFormSheet extends StatefulWidget {
  const LeaveFormSheet({super.key});
  @override
  State<LeaveFormSheet> createState() => _LeaveFormSheetState();
}

class _LeaveFormSheetState extends State<LeaveFormSheet> {
  String kind = 'annual';
  DateTime? from;
  DateTime? to;
  final TextEditingController reason = TextEditingController();
  bool busy = false;
  String? error;

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  Future<void> _pick(bool isFrom) async {
    final DateTime now = DateTime.now();
    final DateTime? d = await showDatePicker(
      context: context,
      initialDate: (isFrom ? from : to) ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (d == null) return;
    setState(() {
      if (isFrom) {
        from = d;
        if (to == null || to!.isBefore(d)) to = d;
      } else {
        to = d;
      }
    });
  }

  Future<void> _send() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final Map<String, dynamic> r = await Api.rpc('staff_leave_create', <String, dynamic>{
        'p_token': AppSession.token,
        'p_kind': kind,
        'p_from': from == null ? null : isoDate(from!),
        'p_to': to == null ? null : isoDate(to!),
        'p_reason': reason.text.trim(),
      });
      if (r['ok'] != true) {
        setState(() {
          busy = false;
          error = errAr(ApiException((r['error'] ?? 'error').toString()));
        });
        return;
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        error = errAr(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 18,
        right: 18,
        top: 18,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text('طلب إجازة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: kNavy)),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            value: kind,
            decoration: const InputDecoration(labelText: 'نوع الإجازة'),
            items: const <DropdownMenuItem<String>>[
              DropdownMenuItem<String>(value: 'annual', child: Text('إجازة سنوية')),
              DropdownMenuItem<String>(value: 'sick', child: Text('إجازة مرضية')),
              DropdownMenuItem<String>(value: 'unpaid', child: Text('بدون راتب')),
              DropdownMenuItem<String>(value: 'other', child: Text('أخرى')),
            ],
            onChanged: (String? v) => setState(() => kind = v ?? 'annual'),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: InkWell(
                  onTap: () => _pick(true),
                  borderRadius: BorderRadius.circular(14),
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'من'),
                    child: Text(from == null ? 'اختار' : fmtDate(isoDate(from!)),
                        style: TextStyle(fontSize: 13.5, color: from == null ? kGrey : kNavy)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  onTap: () => _pick(false),
                  borderRadius: BorderRadius.circular(14),
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'إلى'),
                    child: Text(to == null ? 'اختار' : fmtDate(isoDate(to!)),
                        style: TextStyle(fontSize: 13.5, color: to == null ? kGrey : kNavy)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: reason,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'السبب (اختياري)', alignLabelWithHint: true),
          ),
          if (error != null) ...<Widget>[
            const SizedBox(height: 10),
            Text(error!, style: const TextStyle(color: kRed, fontSize: 13)),
          ],
          const SizedBox(height: 16),
          goldButton('إرسال الطلب', _send, busy: busy),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- staff: notes
class MyNotesTab extends StatefulWidget {
  const MyNotesTab({super.key});
  @override
  State<MyNotesTab> createState() => _MyNotesTabState();
}

class _MyNotesTabState extends State<MyNotesTab> {
  List<Map<String, dynamic>> items = <Map<String, dynamic>>[];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    kRefresh.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    kRefresh.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => error = null);
    try {
      final Map<String, dynamic> r = await Api.rpc('staff_notes_mine', <String, dynamic>{'p_token': AppSession.token});
      if (!mounted) return;
      setState(() {
        items = asList(r['items']);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = errAr(e);
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const LoadingBox();
    if (error != null) return ErrorBox(message: error!, onRetry: _load);
    if (items.isEmpty) return const EmptyBox(text: 'مفيش إنذارات أو مكافآت.', icon: Icons.notifications_none);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        itemCount: items.length,
        separatorBuilder: (BuildContext c, int i) => const SizedBox(height: 10),
        itemBuilder: (BuildContext ctx, int i) {
          final Map<String, dynamic> n = items[i];
          final bool warn = (n['kind'] ?? '') == 'warning';
          return CardBox(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(warn ? Icons.warning_amber_rounded : Icons.emoji_events_outlined,
                    color: warn ? kRed : kGreen, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text((n['title'] ?? '').toString(),
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: kNavy)),
                          ),
                          Pill(text: warn ? 'إنذار' : 'مكافأة', color: warn ? kRed : kGreen),
                        ],
                      ),
                      if ((n['body'] ?? '').toString().isNotEmpty) ...<Widget>[
                        const SizedBox(height: 5),
                        Text((n['body'] ?? '').toString(),
                            style: const TextStyle(fontSize: 12.5, color: kNavy, height: 1.6)),
                      ],
                      const SizedBox(height: 5),
                      Text(fmtDateTime((n['created_at'] ?? '').toString()),
                          style: const TextStyle(fontSize: 11, color: kGrey)),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------- contract card
class ContractCard extends StatefulWidget {
  const ContractCard({
    super.key,
    required this.staffId,
    required this.canUpload,
    required this.hasContract,
    required this.onChanged,
  });
  final String staffId;
  final bool canUpload;
  final bool hasContract;
  final VoidCallback onChanged;

  @override
  State<ContractCard> createState() => _ContractCardState();
}

class _ContractCardState extends State<ContractCard> {
  bool busy = false;

  Future<void> _view() async {
    setState(() => busy = true);
    try {
      final Map<String, dynamic> r = widget.canUpload
          ? await Api.rpc('owner_contract_get', <String, dynamic>{'p_token': AppSession.token, 'p_staff_id': widget.staffId})
          : await Api.rpc('staff_contract_mine', <String, dynamic>{'p_token': AppSession.token});
      if (!mounted) return;
      setState(() => busy = false);
      if (r['has'] != true) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('مفيش عقد مرفوع.')));
        return;
      }
      final bytes = base64Decode((r['data'] ?? '').toString());
      if (!mounted) return;
      showDialog<void>(
        context: context,
        builder: (BuildContext ctx) => Dialog(
          insetPadding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const SizedBox(width: 12),
                  const Expanded(child: Text('صورة العقد', style: TextStyle(fontWeight: FontWeight.w700))),
                  IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close)),
                ],
              ),
              Flexible(child: InteractiveViewer(child: Image.memory(bytes, fit: BoxFit.contain))),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errAr(e))));
    }
  }

  Future<void> _upload() async {
    final ImagePicker picker = ImagePicker();
    XFile? f;
    try {
      f = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1800, imageQuality: 70);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('مش عارف أفتح الصور على الجهاز.')));
      return;
    }
    if (f == null) return;
    setState(() => busy = true);
    try {
      final bytes = await f.readAsBytes();
      final String b64 = base64Encode(bytes);
      final Map<String, dynamic> r = await Api.rpc('owner_set_contract', <String, dynamic>{
        'p_token': AppSession.token,
        'p_staff_id': widget.staffId,
        'p_mime': 'image/jpeg',
        'p_data': b64,
      });
      if (!mounted) return;
      setState(() => busy = false);
      if (r['ok'] != true) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errAr(ApiException((r['error'] ?? 'error').toString())))));
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم رفع العقد.')));
      widget.onChanged();
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errAr(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return CardBox(
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(widget.hasContract ? Icons.description : Icons.description_outlined,
                  color: widget.hasContract ? kGreen : kGrey, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.hasContract ? 'العقد مرفوع' : 'مفيش عقد مرفوع',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: widget.hasContract ? kNavy : kGrey,
                  ),
                ),
              ),
              if (widget.hasContract)
                TextButton(onPressed: busy ? null : _view, child: const Text('عرض')),
            ],
          ),
          if (widget.canUpload) ...<Widget>[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: busy ? null : _upload,
                icon: const Icon(Icons.upload_file, size: 18),
                label: Text(widget.hasContract ? 'استبدال صورة العقد' : 'رفع صورة العقد'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
