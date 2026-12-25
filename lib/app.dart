import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

void bmpMain() {
  WidgetsFlutterBinding.ensureInitialized();
  StaffPush.start();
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
    case 'bad_status':
      return 'حالة الطلب غير صحيحة.';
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
    case 'already_in':
      return 'إنت مسجّل حضور النهاردة بالفعل.';
    case 'no_check_in':
      return 'مسجّلتش حضور النهاردة لسه.';
    case 'no_location':
      return 'موقع الفرع مش متسجل. المدير لازم يحدده الأول.';
    case 'not_assigned':
      return 'الاختبار ده مش متاح لحسابك.';
    case 'already_done':
      return 'إنت حلّيت الاختبار ده قبل كده.';
    case 'no_questions':
      return 'الاختبار لازم يكون فيه سؤال واحد على الأقل.';
    case 'bad_role':
      return 'اختار وظيفة صحيحة.';
    case 'incomplete':
      return 'جاوب على كل المواقف الأول.';
    case 'photo_required':
      return 'المهمة دي محتاجة صورة إثبات.';
    case 'no_days':
      return 'اختار يوم واحد على الأقل.';
    case 'bad_frequency':
      return 'اختار تكرار صحيح.';
    case 'bad_shift':
      return 'اختار شيفت صحيح.';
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
      StaffPush.register();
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
      StaffPush.register();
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
      StaffPush.register();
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
        ? <Widget>[
            const OwnerHomeTab(),
            const OwnerOrdersTab(),
            const OwnerStaffTab(),
            const OwnerAttendanceTab(),
            const OwnerQuizTab(),
            const PerformanceTab(),
          ]
        : <Widget>[
            const StaffOrdersTab(),
            const StaffTasksTab(),
            const StaffAttendanceTab(),
            const MyLeavesTab(),
            const StaffQuizTab(),
            const MyPerformanceTab(),
          ];
    final List<NavigationDestination> dest = owner
        ? const <NavigationDestination>[
            NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'الرئيسية'),
            NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'الطلبات'),
            NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups), label: 'الموظفين'),
            NavigationDestination(icon: Icon(Icons.fingerprint), selectedIcon: Icon(Icons.fingerprint), label: 'الحضور'),
            NavigationDestination(icon: Icon(Icons.quiz_outlined), selectedIcon: Icon(Icons.quiz), label: 'الاختبارات'),
            NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: 'الأداء'),
          ]
        : <NavigationDestination>[
            NavigationDestination(
              icon: ValueListenableBuilder<int>(
                valueListenable: kOrdersBadge,
                builder: (BuildContext c, int n, Widget? w) => Badge(
                  isLabelVisible: n > 0,
                  label: Text('$n'),
                  child: const Icon(Icons.receipt_long_outlined),
                ),
              ),
              selectedIcon: const Icon(Icons.receipt_long),
              label: 'الطلبات',
            ),
            const NavigationDestination(icon: Icon(Icons.checklist_outlined), selectedIcon: Icon(Icons.checklist), label: 'مهامي'),
            NavigationDestination(icon: Icon(Icons.fingerprint), selectedIcon: Icon(Icons.fingerprint), label: 'حضور'),
            NavigationDestination(icon: Icon(Icons.event_note_outlined), selectedIcon: Icon(Icons.event_note), label: 'إجازات'),
            NavigationDestination(icon: Icon(Icons.quiz_outlined), selectedIcon: Icon(Icons.quiz), label: 'اختبارات'),
            NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: 'أدائي'),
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
          IconButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const CardScanScreen(),
            )),
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: 'مسح كارت',
          ),
          if (!owner)
            IconButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const _MyProfileScreen(),
              )),
              icon: const Icon(Icons.badge_outlined),
              tooltip: 'ملفي',
            ),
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
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => const OwnerLeavesScreen()))
                      .then((_) => refreshAll()),
                  icon: const Icon(Icons.event_note, size: 18),
                  label: const Text('كل الإجازات'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => const OwnerAnnouncementsScreen()))
                      .then((_) => refreshAll()),
                  icon: const Icon(Icons.campaign_outlined, size: 18),
                  label: const Text('التعميمات'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => const AssessmentScreen()))
                      .then((_) => refreshAll()),
                  icon: const Icon(Icons.assignment_outlined, size: 18),
                  label: const Text('التقييم المبدئي'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => const OwnerTasksScreen()))
                      .then((_) => refreshAll()),
                  icon: const Icon(Icons.checklist_outlined, size: 18),
                  label: const Text('المهام اليومية'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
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
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const MyAssessmentScreen()))
                  .then((_) => refreshAll());
            },
            icon: const Icon(Icons.assignment_outlined),
            label: const Text('التقييم المبدئي'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const AnnouncementsScreen()))
                  .then((_) => refreshAll());
            },
            icon: const Icon(Icons.campaign_outlined),
            label: const Text('التعميمات'),
          ),
          const SizedBox(height: 10),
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

// ---------------------------------------------------------------- gps helpers
void showMsg(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

Future<Position?> readPosition(BuildContext context) async {
  try {
    final bool on = await Geolocator.isLocationServiceEnabled();
    if (!on) {
      if (context.mounted) showMsg(context, 'خدمة الموقع مقفولة في الموبايل. افتحها وجرّب تاني.');
      return null;
    }
    LocationPermission p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) {
      p = await Geolocator.requestPermission();
    }
    if (p == LocationPermission.denied || p == LocationPermission.deniedForever) {
      if (context.mounted) showMsg(context, 'التطبيق محتاج إذن الموقع عشان يسجّل الحضور.');
      return null;
    }
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 30)),
    );
  } catch (e) {
    if (context.mounted) showMsg(context, 'مش قادر أجيب موقعك (' + e.runtimeType.toString() + ').');
    return null;
  }
}

String monthNow() {
  final DateTime n = DateTime.now();
  return '${n.year}-${two(n.month)}';
}

String monthShift(String ym, int delta) {
  final List<String> p = ym.split('-');
  final int y = int.tryParse(p[0]) ?? DateTime.now().year;
  final int m = int.tryParse(p[1]) ?? DateTime.now().month;
  final DateTime d = DateTime(y, m + delta, 1);
  return '${d.year}-${two(d.month)}';
}

String monthLabel(String ym) {
  final List<String> p = ym.split('-');
  final int m = int.tryParse(p.length > 1 ? p[1] : '1') ?? 1;
  const List<String> names = <String>['يناير','فبراير','مارس','أبريل','مايو','يونيو','يوليو','أغسطس','سبتمبر','أكتوبر','نوفمبر','ديسمبر'];
  return '${names[(m - 1).clamp(0, 11)]} ${p[0]}';
}

String timeAr(String? iso) {
  if (iso == null || iso.isEmpty) return '—';
  try {
    final DateTime d = DateTime.parse(iso).toLocal();
    return '${two(d.hour)}:${two(d.minute)}';
  } catch (_) {
    return '—';
  }
}

String attStatusAr(String? s) {
  switch (s) {
    case 'present':
      return 'حاضر';
    case 'late':
      return 'متأخر';
    case 'absent':
      return 'غايب';
  }
  return '—';
}

Color attStatusColor(String? s) {
  switch (s) {
    case 'present':
      return kGreen;
    case 'late':
      return kGold;
    case 'absent':
      return kRed;
  }
  return kGrey;
}

// ---------------------------------------------------------------- staff: attendance
class StaffAttendanceTab extends StatefulWidget {
  const StaffAttendanceTab({super.key});
  @override
  State<StaffAttendanceTab> createState() => _StaffAttendanceTabState();
}

class _StaffAttendanceTabState extends State<StaffAttendanceTab> {
  Map<String, dynamic>? today;
  List<Map<String, dynamic>> items = <Map<String, dynamic>>[];
  int present = 0;
  int late = 0;
  bool loading = true;
  bool busy = false;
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
      final Map<String, dynamic> t = await Api.rpc('staff_attendance_today', <String, dynamic>{'p_token': AppSession.token});
      final Map<String, dynamic> m = await Api.rpc('staff_attendance_mine',
          <String, dynamic>{'p_token': AppSession.token, 'p_month': monthNow()});
      if (!mounted) return;
      setState(() {
        today = t;
        items = asList(m['items']);
        present = (m['present'] as num?)?.toInt() ?? 0;
        late = (m['late'] as num?)?.toInt() ?? 0;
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

  Future<void> _punch(bool isIn) async {
    setState(() => busy = true);
    final Position? pos = await readPosition(context);
    if (pos == null) {
      if (mounted) setState(() => busy = false);
      return;
    }
    try {
      final Map<String, dynamic> r = await Api.rpc(isIn ? 'staff_check_in' : 'staff_check_out', <String, dynamic>{
        'p_token': AppSession.token,
        'p_lat': pos.latitude,
        'p_lng': pos.longitude,
      });
      if (!mounted) return;
      setState(() => busy = false);
      if (r['ok'] != true) {
        showMsg(context, errAr(ApiException((r['error'] ?? 'error').toString())));
        await _load();
        return;
      }
      final int? dist = (r['dist'] as num?)?.toInt();
      final bool inRange = r['in_range'] == true;
      String msg = isIn ? 'تم تسجيل الحضور' : 'تم تسجيل الانصراف';
      if (dist != null) msg += ' · المسافة من الفرع ${dist} متر';
      if (!inRange) msg += ' · إنت بره نطاق الفرع';
      if (isIn && r['late'] == true) msg += ' · متأخر ${r['late_min']} دقيقة';
      showMsg(context, msg);
      await _load();
      refreshAll();
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      showMsg(context, errAr(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const LoadingBox();
    if (error != null) return ErrorBox(message: error!, onRetry: _load);
    final Map<String, dynamic> t = today ?? <String, dynamic>{};
    final Map<String, dynamic> row = asMap(t['row']);
    final bool hasIn = row['in_at'] != null;
    final bool hasOut = row['out_at'] != null;
    final bool hasLoc = t['has_location'] == true;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
        children: <Widget>[
          CardBox(
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(hasIn ? Icons.check_circle : Icons.access_time,
                        color: hasIn ? kGreen : kGrey, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        hasOut
                            ? 'سجّلت حضور ${timeAr((row['in_at'] ?? '').toString())} وانصراف ${timeAr((row['out_at'] ?? '').toString())}'
                            : hasIn
                                ? 'سجّلت حضور ${timeAr((row['in_at'] ?? '').toString())}'
                                : 'لسه ما سجّلتش حضور النهاردة',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kNavy),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (!hasLoc)
                  const Text('موقع الفرع مش متسجل عند المدير، فالمسافة مش هتتحسب.',
                      style: TextStyle(fontSize: 12, color: kRed, height: 1.5))
                else
                  Text('شيفت الفرع بيبدأ ${t['shift_start'] ?? ''} · نطاق ${t['radius'] ?? 0} متر',
                      style: const TextStyle(fontSize: 12, color: kGrey)),
                if (hasIn && row['late'] == true) ...<Widget>[
                  const SizedBox(height: 6),
                  Text('متأخر ${row['late_min']} دقيقة', style: const TextStyle(fontSize: 12, color: kGold, fontWeight: FontWeight.w700)),
                ],
                if (hasIn && row['in_dist'] != null) ...<Widget>[
                  const SizedBox(height: 6),
                  Text('مسافة الحضور ${row['in_dist']} متر', style: const TextStyle(fontSize: 12, color: kGrey)),
                ],
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: busy || hasIn ? null : () => _punch(true),
                        icon: const Icon(Icons.login, size: 18),
                        label: const Text('تسجيل حضور'),
                        style: FilledButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size(0, 50)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: busy || !hasIn || hasOut ? null : () => _punch(false),
                        icon: const Icon(Icons.logout, size: 18),
                        label: const Text('تسجيل انصراف'),
                        style: FilledButton.styleFrom(backgroundColor: kNavy, minimumSize: const Size(0, 50)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SectionTitle('الشهر ده · ${monthLabel(monthNow())}',
              trailing: Text('حضور $present · تأخير $late', style: const TextStyle(fontSize: 12, color: kGrey))),
          if (items.isEmpty)
            const CardBox(child: Text('مفيش تسجيلات الشهر ده.', style: TextStyle(color: kGrey, fontSize: 13)))
          else
            ...items.map((Map<String, dynamic> a) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: CardBox(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: <Widget>[
                        SizedBox(
                          width: 82,
                          child: Text(fmtDate((a['date'] ?? '').toString()),
                              style: const TextStyle(fontSize: 12.5, color: kNavy, fontWeight: FontWeight.w700)),
                        ),
                        Expanded(
                          child: Text(
                            '${timeAr((a['in_at'] ?? '').toString())} → ${timeAr((a['out_at'] ?? '').toString())}',
                            style: const TextStyle(fontSize: 12.5, color: kGrey),
                          ),
                        ),
                        if (a['late'] == true) const Pill(text: 'متأخر', color: kGold),
                      ],
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- owner: attendance
class OwnerAttendanceTab extends StatefulWidget {
  const OwnerAttendanceTab({super.key});
  @override
  State<OwnerAttendanceTab> createState() => _OwnerAttendanceTabState();
}

class _OwnerAttendanceTabState extends State<OwnerAttendanceTab> {
  bool monthView = false;
  DateTime day = DateTime.now();
  String month = monthNow();
  List<Map<String, dynamic>> items = <Map<String, dynamic>>[];
  int daysElapsed = 0;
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
      if (monthView) {
        final Map<String, dynamic> r = await Api.rpc('owner_attendance_month',
            <String, dynamic>{'p_token': AppSession.token, 'p_month': month});
        if (!mounted) return;
        setState(() {
          items = asList(r['items']);
          daysElapsed = (r['days_elapsed'] as num?)?.toInt() ?? 0;
          loading = false;
        });
      } else {
        final Map<String, dynamic> r = await Api.rpc('owner_attendance_day',
            <String, dynamic>{'p_token': AppSession.token, 'p_date': isoDate(day)});
        if (!mounted) return;
        setState(() {
          items = asList(r['items']);
          loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = errAr(e);
        loading = false;
      });
    }
  }

  Future<void> _pickDay() async {
    final DateTime now = DateTime.now();
    final DateTime? d = await showDatePicker(
      context: context,
      initialDate: day,
      firstDate: DateTime(now.year - 1),
      lastDate: now,
    );
    if (d == null) return;
    setState(() => day = d);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> khosro = items.where((Map<String, dynamic> m) => m['branch'] == 'khosro').toList();
    final List<Map<String, dynamic>> haidar = items.where((Map<String, dynamic> m) => m['branch'] == 'haidar').toList();
    final int present = items.where((Map<String, dynamic> m) => m['status'] == 'present').length;
    final int late = items.where((Map<String, dynamic> m) => m['status'] == 'late').length;
    final int absent = items.where((Map<String, dynamic> m) => m['status'] == 'absent').length;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => const BranchSettingsScreen()))
              .then((_) => _load());
        },
        backgroundColor: kNavy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.pin_drop_outlined),
        label: const Text('مواقع الفروع'),
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: SegmentedButton<bool>(
                    segments: const <ButtonSegment<bool>>[
                      ButtonSegment<bool>(value: false, label: Text('يوم')),
                      ButtonSegment<bool>(value: true, label: Text('شهر')),
                    ],
                    selected: <bool>{monthView},
                    onSelectionChanged: (Set<bool> v) {
                      setState(() {
                        monthView = v.first;
                        loading = true;
                      });
                      _load();
                    },
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: <Widget>[
                IconButton(
                  onPressed: () {
                    setState(() {
                      if (monthView) {
                        month = monthShift(month, -1);
                      } else {
                        day = day.subtract(const Duration(days: 1));
                      }
                      loading = true;
                    });
                    _load();
                  },
                  icon: const Icon(Icons.chevron_right),
                ),
                Expanded(
                  child: Center(
                    child: TextButton(
                      onPressed: monthView ? null : _pickDay,
                      child: Text(monthView ? monthLabel(month) : fmtDate(isoDate(day)),
                          style: const TextStyle(fontWeight: FontWeight.w800, color: kNavy)),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    setState(() {
                      if (monthView) {
                        month = monthShift(month, 1);
                      } else {
                        day = day.add(const Duration(days: 1));
                      }
                      loading = true;
                    });
                    _load();
                  },
                  icon: const Icon(Icons.chevron_left),
                ),
              ],
            ),
          ),
          Expanded(
            child: loading
                ? const LoadingBox()
                : error != null
                    ? ErrorBox(message: error!, onRetry: _load)
                    : items.isEmpty
                        ? const EmptyBox(text: 'مفيش موظفين شغّالين.', icon: Icons.groups_outlined)
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                              children: <Widget>[
                                if (!monthView)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Row(
                                      children: <Widget>[
                                        Expanded(child: StatCard(value: '$present', label: 'حاضر', color: kGreen)),
                                        const SizedBox(width: 8),
                                        Expanded(child: StatCard(value: '$late', label: 'متأخر', color: kGold)),
                                        const SizedBox(width: 8),
                                        Expanded(child: StatCard(value: '$absent', label: 'غايب', color: kRed)),
                                      ],
                                    ),
                                  ),
                                if (monthView)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Text('عدد أيام الشهر لحد النهاردة: $daysElapsed',
                                        style: const TextStyle(fontSize: 12, color: kGrey)),
                                  ),
                                if (khosro.isNotEmpty) ...<Widget>[
                                  const SectionTitle('فرع خسرو'),
                                  ...khosro.map(_row),
                                  const SizedBox(height: 12),
                                ],
                                if (haidar.isNotEmpty) ...<Widget>[
                                  const SectionTitle('فرع حيدر'),
                                  ...haidar.map(_row),
                                ],
                              ],
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _row(Map<String, dynamic> m) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: CardBox(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text((m['full_name'] ?? '').toString(),
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: kNavy)),
                  const SizedBox(height: 3),
                  Text(
                    monthView
                        ? 'حضور ${m['present_days'] ?? 0} · تأخير ${m['late_days'] ?? 0} · من غير حضور ${(daysElapsed - ((m['present_days'] as num?)?.toInt() ?? 0)).clamp(0, 31)}'
                        : '${timeAr((m['in_at'] ?? '').toString())} → ${timeAr((m['out_at'] ?? '').toString())}'
                            '${m['in_dist'] == null ? '' : ' · ${m['in_dist']} م'}',
                    style: const TextStyle(fontSize: 11.5, color: kGrey),
                  ),
                ],
              ),
            ),
            if (!monthView)
              Pill(text: attStatusAr((m['status'] ?? '').toString()), color: attStatusColor((m['status'] ?? '').toString()))
            else
              Pill(text: '${m['present_days'] ?? 0} يوم', color: kNavy),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- owner: branch locations
class BranchSettingsScreen extends StatefulWidget {
  const BranchSettingsScreen({super.key});
  @override
  State<BranchSettingsScreen> createState() => _BranchSettingsScreenState();
}

class _BranchSettingsScreenState extends State<BranchSettingsScreen> {
  List<Map<String, dynamic>> branches = <Map<String, dynamic>>[];
  bool loading = true;
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => error = null);
    try {
      final Map<String, dynamic> r = await Api.rpc('owner_branches', <String, dynamic>{'p_token': AppSession.token});
      if (!mounted) return;
      setState(() {
        branches = asList(r['items']);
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

  Future<void> _setHere(Map<String, dynamic> b) async {
    final TextEditingController start = TextEditingController(text: (b['shift_start'] ?? '09:00').toString());
    final TextEditingController grace = TextEditingController(text: (b['late_grace_min'] ?? 15).toString());
    final TextEditingController radius = TextEditingController(text: (b['radius_m'] ?? 150).toString());
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text('إعدادات ${branchAr((b['code'] ?? '').toString())}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(controller: start, decoration: const InputDecoration(labelText: 'بداية الشيفت (HH:MM)')),
            const SizedBox(height: 8),
            TextField(controller: grace, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'سماح التأخير (دقائق)')),
            const SizedBox(height: 8),
            TextField(controller: radius, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'نطاق الفرع (متر)')),
          ],
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('احفظ الموقع')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => busy = true);
    final Position? pos = await readPosition(context);
    if (pos == null) {
      if (mounted) setState(() => busy = false);
      return;
    }
    try {
      final Map<String, dynamic> r = await Api.rpc('owner_set_branch', <String, dynamic>{
        'p_token': AppSession.token,
        'p_branch': (b['code'] ?? '').toString(),
        'p_lat': pos.latitude,
        'p_lng': pos.longitude,
        'p_radius': int.tryParse(radius.text.trim()) ?? 150,
        'p_shift_start': start.text.trim(),
        'p_grace': int.tryParse(grace.text.trim()) ?? 15,
      });
      if (!mounted) return;
      setState(() => busy = false);
      if (r['ok'] != true) {
        showMsg(context, errAr(ApiException((r['error'] ?? 'error').toString())));
        return;
      }
      showMsg(context, 'تم حفظ موقع الفرع من مكانك الحالي.');
      await _load();
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      showMsg(context, errAr(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مواقع الفروع')),
      body: loading
          ? const LoadingBox()
          : error != null
              ? ErrorBox(message: error!, onRetry: _load)
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: <Widget>[
                    const Text(
                      'قف جوه الفرع واضغط «حدد موقعي» عشان التطبيق يسجّل مكان الفرع، وبعدها حضور الموظفين بيتقاس بالمسافة من المكان ده.',
                      style: TextStyle(fontSize: 12.5, color: kGrey, height: 1.7),
                    ),
                    const SizedBox(height: 14),
                    ...branches.map((Map<String, dynamic> b) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: CardBox(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Text(branchAr((b['code'] ?? '').toString()),
                                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: kNavy)),
                                    ),
                                    Pill(
                                      text: b['lat'] == null ? 'مفيش موقع' : 'موقع متسجل',
                                      color: b['lat'] == null ? kRed : kGreen,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                InfoLine(label: 'الإحداثيات',
                                    value: b['lat'] == null ? '—' : '${b['lat']}, ${b['lng']}'),
                                InfoLine(label: 'بداية الشيفت', value: (b['shift_start'] ?? '—').toString()),
                                InfoLine(label: 'سماح التأخير', value: '${b['late_grace_min'] ?? 0} دقيقة'),
                                InfoLine(label: 'نطاق الفرع', value: '${b['radius_m'] ?? 0} متر'),
                                InfoLine(label: 'موظفين', value: '${b['staff_count'] ?? 0}'),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    onPressed: busy ? null : () => _setHere(b),
                                    icon: const Icon(Icons.my_location, size: 18),
                                    label: Text(b['lat'] == null ? 'حدد موقع الفرع من هنا' : 'تحديث الموقع من مكاني'),
                                  ),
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

// ---------------------------------------------------------------- quizzes
class OwnerQuizTab extends StatefulWidget {
  const OwnerQuizTab({super.key});
  @override
  State<OwnerQuizTab> createState() => _OwnerQuizTabState();
}

class _OwnerQuizTabState extends State<OwnerQuizTab> {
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
      final Map<String, dynamic> r = await Api.rpc('owner_quiz_list', <String, dynamic>{'p_token': AppSession.token});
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
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => const QuizEditorScreen()))
              .then((_) => _load());
        },
        backgroundColor: kNavy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('اختبار جديد'),
      ),
      body: loading
          ? const LoadingBox()
          : error != null
              ? ErrorBox(message: error!, onRetry: _load)
              : items.isEmpty
                  ? const EmptyBox(text: 'مفيش اختبارات لسه.\nاعمل أول اختبار واضغط «اختبار جديد».', icon: Icons.quiz_outlined)
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
                        itemCount: items.length,
                        separatorBuilder: (BuildContext c, int i) => const SizedBox(height: 10),
                        itemBuilder: (BuildContext ctx, int i) {
                          final Map<String, dynamic> q = items[i];
                          final String role = (q['role_target'] ?? '').toString();
                          return InkWell(
                            onTap: () {
                              Navigator.of(context)
                                  .push(MaterialPageRoute<void>(
                                      builder: (_) => QuizResultsScreen(
                                          quizId: (q['id'] ?? '').toString(), title: (q['title'] ?? '').toString())))
                                  .then((_) => _load());
                            },
                            borderRadius: BorderRadius.circular(16),
                            child: CardBox(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      Expanded(
                                        child: Text((q['title'] ?? '').toString(),
                                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kNavy)),
                                      ),
                                      Pill(text: role.isEmpty ? 'لكل الوظائف' : roleAr(role), color: kNavy),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${q['question_count'] ?? 0} سؤال · نجاح من ${q['pass_mark']}% · تم حلّه ${q['attempt_count'] ?? 0} مرة · نجح ${q['passed_count'] ?? 0}',
                                    style: const TextStyle(fontSize: 12, color: kGrey, height: 1.5),
                                  ),
                                  if ((q['attempt_count'] ?? 0) != 0) ...<Widget>[
                                    const SizedBox(height: 4),
                                    Text('متوسط الدرجات ${q['avg_percent'] ?? 0}%',
                                        style: const TextStyle(fontSize: 12, color: kGreen, fontWeight: FontWeight.w700)),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}

class QuizEditorScreen extends StatefulWidget {
  const QuizEditorScreen({super.key, this.quizId});
  final String? quizId;
  @override
  State<QuizEditorScreen> createState() => _QuizEditorScreenState();
}

class _QuizEditorScreenState extends State<QuizEditorScreen> {
  final TextEditingController title = TextEditingController();
  final TextEditingController description = TextEditingController();
  final TextEditingController passMark = TextEditingController(text: '60');
  String roleTarget = '';
  List<Map<String, dynamic>> questions = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> staff = <Map<String, dynamic>>[];
  Set<String> assigned = <String>{};
  bool loading = true;
  bool busy = false;
  String? error;

  bool get isEdit => widget.quizId != null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    passMark.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final Map<String, dynamic> s = await Api.rpc('owner_staff_list', <String, dynamic>{'p_token': AppSession.token});
      if (isEdit) {
        final Map<String, dynamic> r = await Api.rpc('owner_quiz_get',
            <String, dynamic>{'p_token': AppSession.token, 'p_id': widget.quizId});
        final Map<String, dynamic> q = asMap(r['quiz']);
        title.text = (q['title'] ?? '').toString();
        description.text = (q['description'] ?? '').toString();
        passMark.text = (q['pass_mark'] ?? 60).toString();
        roleTarget = (q['role_target'] ?? '').toString();
        questions = asList(r['questions']).map((Map<String, dynamic> e) {
          final List<dynamic> opts = (e['options'] as List?) ?? <dynamic>[];
          return <String, dynamic>{
            'kind': (e['kind'] ?? 'mcq').toString(),
            'text': (e['text'] ?? '').toString(),
            'options': opts.map((dynamic o) => o.toString()).toList(),
            'correct_index': (e['correct_index'] as num?)?.toInt() ?? 0,
          };
        }).toList();
        final List<dynamic> asg = (r['assigned'] as List?) ?? <dynamic>[];
        assigned = asg.map((dynamic e) => e.toString()).toSet();
      }
      if (!mounted) return;
      setState(() {
        staff = asList(s['items']).where((Map<String, dynamic> m) => m['is_owner'] != true).toList();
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

  void _addQuestion() {
    setState(() {
      questions.add(<String, dynamic>{
        'kind': 'mcq',
        'text': '',
        'options': <String>['', '', '', ''],
        'correct_index': 0,
      });
    });
  }

  Future<void> _save() async {
    setState(() {
      busy = true;
      error = null;
    });
    final List<Map<String, dynamic>> payload = questions
        .map((Map<String, dynamic> q) => <String, dynamic>{
              'kind': q['kind'],
              'text': q['text'],
              'options': q['kind'] == 'tf' ? <String>['صح', 'خطأ'] : q['options'],
              'correct_index': q['correct_index'],
            })
        .toList();
    try {
      final Map<String, dynamic> r = await Api.rpc('owner_quiz_save', <String, dynamic>{
        'p_token': AppSession.token,
        'p_id': widget.quizId,
        'p_title': title.text.trim(),
        'p_description': description.text.trim(),
        'p_pass_mark': int.tryParse(passMark.text.trim()) ?? 60,
        'p_role_target': roleTarget.isEmpty ? null : roleTarget,
        'p_questions': payload,
      });
      if (!mounted) return;
      if (r['ok'] != true) {
        setState(() {
          busy = false;
          error = errAr(ApiException((r['error'] ?? 'error').toString()));
        });
        return;
      }
      final String id = (r['id'] ?? widget.quizId ?? '').toString();
      if (id.isNotEmpty) {
        await Api.rpc('owner_quiz_assign',
            <String, dynamic>{'p_token': AppSession.token, 'p_id': id, 'p_staff_ids': assigned.toList()});
      }
      if (!mounted) return;
      setState(() => busy = false);
      refreshAll();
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
    if (loading) {
      return Scaffold(appBar: AppBar(title: const Text('اختبار')), body: const LoadingBox());
    }
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'تعديل اختبار' : 'اختبار جديد')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
        children: <Widget>[
          TextField(controller: title, decoration: const InputDecoration(labelText: 'عنوان الاختبار')),
          const SizedBox(height: 10),
          TextField(controller: description, maxLines: 2, decoration: const InputDecoration(labelText: 'وصف قصير (اختياري)')),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: passMark,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'درجة النجاح %'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: roleTarget,
                  decoration: const InputDecoration(labelText: 'لمين'),
                  items: const <DropdownMenuItem<String>>[
                    DropdownMenuItem<String>(value: '', child: Text('كل الوظائف')),
                    DropdownMenuItem<String>(value: 'pharmacist', child: Text('صيدلي')),
                    DropdownMenuItem<String>(value: 'assistant', child: Text('مساعد')),
                    DropdownMenuItem<String>(value: 'cashier', child: Text('كاشير')),
                  ],
                  onChanged: (String? v) => setState(() => roleTarget = v ?? ''),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SectionTitle('الأسئلة (${questions.length})',
              trailing: TextButton.icon(
                onPressed: _addQuestion,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('سؤال'),
              )),
          if (questions.isEmpty)
            const CardBox(child: Text('ضيف أول سؤال.', style: TextStyle(fontSize: 13, color: kGrey)))
          else
            ...List<Widget>.generate(questions.length, (int i) => _questionCard(i)),
          const SizedBox(height: 16),
          if (staff.isNotEmpty) ...<Widget>[
            const SectionTitle('تخصيص لموظفين معيّنين (اختياري)'),
            CardBox(
              child: Column(
                children: staff.map((Map<String, dynamic> m) {
                  final String id = (m['id'] ?? '').toString();
                  return CheckboxListTile(
                    value: assigned.contains(id),
                    onChanged: (bool? v) {
                      setState(() {
                        if (v == true) {
                          assigned.add(id);
                        } else {
                          assigned.remove(id);
                        }
                      });
                    },
                    title: Text((m['full_name'] ?? '').toString(), style: const TextStyle(fontSize: 13)),
                    subtitle: Text('${roleAr((m['role'] ?? '').toString())} · ${branchAr((m['branch'] ?? '').toString())}',
                        style: const TextStyle(fontSize: 11)),
                    dense: true,
                    controlAffinity: ListTileControlAffinity.leading,
                  );
                }).toList(),
              ),
            ),
          ],
          if (error != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(error!, style: const TextStyle(color: kRed, fontSize: 13)),
          ],
          const SizedBox(height: 18),
          goldButton('حفظ الاختبار', _save, busy: busy),
        ],
      ),
    );
  }

  Widget _questionCard(int i) {
    final Map<String, dynamic> q = questions[i];
    final bool tf = q['kind'] == 'tf';
    final List<String> opts = (q['options'] as List).map((dynamic e) => e.toString()).toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: CardBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text('سؤال ${i + 1}', style: const TextStyle(fontWeight: FontWeight.w800, color: kNavy, fontSize: 13)),
                const Spacer(),
                DropdownButton<String>(
                  value: (q['kind'] ?? 'mcq').toString(),
                  underline: const SizedBox.shrink(),
                  items: const <DropdownMenuItem<String>>[
                    DropdownMenuItem<String>(value: 'mcq', child: Text('اختيار من متعدد', style: TextStyle(fontSize: 12))),
                    DropdownMenuItem<String>(value: 'tf', child: Text('صح أو خطأ', style: TextStyle(fontSize: 12))),
                  ],
                  onChanged: (String? v) {
                    setState(() {
                      q['kind'] = v ?? 'mcq';
                      if (q['kind'] == 'tf') {
                        q['options'] = <String>['صح', 'خطأ'];
                        q['correct_index'] = 0;
                      } else if ((q['options'] as List).length < 2) {
                        q['options'] = <String>['', '', '', ''];
                        q['correct_index'] = 0;
                      }
                    });
                  },
                ),
                IconButton(
                  onPressed: () => setState(() => questions.removeAt(i)),
                  icon: const Icon(Icons.delete_outline, color: kRed, size: 20),
                ),
              ],
            ),
            TextFormField(
              initialValue: (q['text'] ?? '').toString(),
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'نص السؤال', isDense: true),
              onChanged: (String v) => q['text'] = v,
            ),
            const SizedBox(height: 8),
            ...List<Widget>.generate(opts.length, (int oi) {
              return Row(
                children: <Widget>[
                  Radio<int>(
                    value: oi,
                    groupValue: (q['correct_index'] as num?)?.toInt() ?? 0,
                    onChanged: (int? v) => setState(() => q['correct_index'] = v ?? 0),
                    activeColor: kGreen,
                  ),
                  Expanded(
                    child: tf
                        ? Text(opts[oi], style: const TextStyle(fontSize: 13))
                        : TextFormField(
                            initialValue: opts[oi],
                            decoration: InputDecoration(labelText: 'اختيار ${oi + 1}', isDense: true),
                            onChanged: (String v) => (q['options'] as List)[oi] = v,
                          ),
                  ),
                ],
              );
            }),
            if (!tf)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () => setState(() => (q['options'] as List).add('')),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('اختيار زيادة'),
                ),
              ),
            const Text('علّم على الإجابة الصح', style: TextStyle(fontSize: 11, color: kGrey)),
          ],
        ),
      ),
    );
  }
}

class QuizResultsScreen extends StatefulWidget {
  const QuizResultsScreen({super.key, required this.quizId, required this.title});
  final String quizId;
  final String title;
  @override
  State<QuizResultsScreen> createState() => _QuizResultsScreenState();
}

class _QuizResultsScreenState extends State<QuizResultsScreen> {
  List<Map<String, dynamic>> items = <Map<String, dynamic>>[];
  List<dynamic> assigned = <dynamic>[];
  int passMark = 60;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final Map<String, dynamic> r = await Api.rpc('owner_quiz_results',
          <String, dynamic>{'p_token': AppSession.token, 'p_id': widget.quizId});
      if (!mounted) return;
      setState(() {
        items = asList(r['items']);
        assigned = (r['assigned'] as List?) ?? <dynamic>[];
        passMark = ((asMap(r['quiz'])['pass_mark'] as num?)?.toInt()) ?? 60;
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

  Future<void> _reset(String staffId) async {
    try {
      await Api.rpc('owner_quiz_reset',
          <String, dynamic>{'p_token': AppSession.token, 'p_id': widget.quizId, 'p_staff_id': staffId});
      await _load();
    } catch (e) {
      if (!mounted) return;
      showMsg(context, errAr(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: <Widget>[
          IconButton(
            tooltip: 'تعديل',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {
              Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => QuizEditorScreen(quizId: widget.quizId)))
                  .then((_) => _load());
            },
          ),
        ],
      ),
      body: loading
          ? const LoadingBox()
          : error != null
              ? ErrorBox(message: error!, onRetry: _load)
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: <Widget>[
                    CardBox(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('درجة النجاح $passMark%', style: const TextStyle(fontWeight: FontWeight.w800, color: kNavy)),
                          const SizedBox(height: 6),
                          Text(
                            assigned.isEmpty
                                ? 'مخصّص لكل الموظفين حسب الوظيفة.'
                                : 'مخصّص لـ: ${assigned.join(' · ')}',
                            style: const TextStyle(fontSize: 12.5, color: kGrey, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const SectionTitle('النتائج'),
                    if (items.isEmpty)
                      const CardBox(child: Text('لسه محدش حلّ الاختبار.', style: TextStyle(fontSize: 13, color: kGrey)))
                    else
                      ...items.map((Map<String, dynamic> a) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: CardBox(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              child: Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text((a['full_name'] ?? '').toString(),
                                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: kNavy)),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${a['score']}/${a['total']} · ${fmtDateTime((a['submitted_at'] ?? '').toString())}',
                                          style: const TextStyle(fontSize: 11.5, color: kGrey),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Pill(
                                    text: '${a['percent']}%',
                                    color: a['passed'] == true ? kGreen : kRed,
                                  ),
                                  IconButton(
                                    tooltip: 'تصفير المحاولة',
                                    icon: const Icon(Icons.refresh, size: 18),
                                    onPressed: () => _reset((a['staff_id'] ?? '').toString()),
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

// ---------------------------------------------------------------- staff: quizzes
class StaffQuizTab extends StatefulWidget {
  const StaffQuizTab({super.key});
  @override
  State<StaffQuizTab> createState() => _StaffQuizTabState();
}

class _StaffQuizTabState extends State<StaffQuizTab> {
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
      final Map<String, dynamic> r = await Api.rpc('staff_quizzes', <String, dynamic>{'p_token': AppSession.token});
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
    if (items.isEmpty) {
      return const EmptyBox(text: 'مفيش اختبارات متاحة لك دلوقتي.', icon: Icons.quiz_outlined);
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        itemCount: items.length,
        separatorBuilder: (BuildContext c, int i) => const SizedBox(height: 10),
        itemBuilder: (BuildContext ctx, int i) {
          final Map<String, dynamic> q = items[i];
          final bool done = q['percent'] != null;
          return InkWell(
            onTap: () {
              Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => QuizTakeScreen(quizId: (q['id'] ?? '').toString())))
                  .then((_) => _load());
            },
            borderRadius: BorderRadius.circular(16),
            child: CardBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text((q['title'] ?? '').toString(),
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kNavy)),
                      ),
                      if (done)
                        Pill(
                          text: '${q['percent']}%',
                          color: q['passed'] == true ? kGreen : kRed,
                        )
                      else
                        const Pill(text: 'لسه', color: kGold),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('${q['question_count'] ?? 0} سؤال · نجاح من ${q['pass_mark']}%',
                      style: const TextStyle(fontSize: 12, color: kGrey)),
                  if ((q['description'] ?? '').toString().isNotEmpty) ...<Widget>[
                    const SizedBox(height: 6),
                    Text((q['description'] ?? '').toString(),
                        style: const TextStyle(fontSize: 12.5, color: kNavy, height: 1.5)),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class QuizTakeScreen extends StatefulWidget {
  const QuizTakeScreen({super.key, required this.quizId});
  final String quizId;
  @override
  State<QuizTakeScreen> createState() => _QuizTakeScreenState();
}

class _QuizTakeScreenState extends State<QuizTakeScreen> {
  Map<String, dynamic> quiz = <String, dynamic>{};
  List<Map<String, dynamic>> questions = <Map<String, dynamic>>[];
  Map<String, int> answers = <String, int>{};
  Map<String, dynamic>? attempt;
  bool loading = true;
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final Map<String, dynamic> r = await Api.rpc('staff_quiz_get',
          <String, dynamic>{'p_token': AppSession.token, 'p_id': widget.quizId});
      if (!mounted) return;
      setState(() {
        quiz = asMap(r['quiz']);
        questions = asList(r['questions']);
        attempt = r['attempt'] == null ? null : asMap(r['attempt']);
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

  Future<void> _submit() async {
    if (answers.length < questions.length) {
      showMsg(context, 'جاوب على كل الأسئلة الأول.');
      return;
    }
    setState(() => busy = true);
    try {
      final List<Map<String, dynamic>> payload = answers.entries
          .map((MapEntry<String, int> e) => <String, dynamic>{'q': e.key, 'a': e.value})
          .toList();
      final Map<String, dynamic> r = await Api.rpc('staff_quiz_submit',
          <String, dynamic>{'p_token': AppSession.token, 'p_id': widget.quizId, 'p_answers': payload});
      if (!mounted) return;
      setState(() => busy = false);
      if (r['ok'] != true) {
        showMsg(context, errAr(ApiException((r['error'] ?? 'error').toString())));
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (BuildContext ctx) => AlertDialog(
          title: Text(r['passed'] == true ? 'نجحت' : 'لسه'),
          content: Text('درجتك ${r['score']} من ${r['total']} · ${r['percent']}%'),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('تمام')),
          ],
        ),
      );
      await _load();
      refreshAll();
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      showMsg(context, errAr(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text((quiz['title'] ?? 'اختبار').toString())),
      body: loading
          ? const LoadingBox()
          : error != null
              ? ErrorBox(message: error!, onRetry: _load)
              : attempt != null
                  ? ListView(
                      padding: const EdgeInsets.all(20),
                      children: <Widget>[
                        CardBox(
                          child: Column(
                            children: <Widget>[
                              Icon(attempt!['passed'] == true ? Icons.emoji_events : Icons.replay_circle_filled,
                                  size: 46, color: attempt!['passed'] == true ? kGreen : kGold),
                              const SizedBox(height: 10),
                              Text('${attempt!['percent']}%',
                                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: kNavy)),
                              const SizedBox(height: 4),
                              Text('${attempt!['score']} من ${attempt!['total']}',
                                  style: const TextStyle(fontSize: 13, color: kGrey)),
                              const SizedBox(height: 8),
                              Text(attempt!['passed'] == true ? 'نجحت في الاختبار' : 'للأسف مش وصلت لدرجة النجاح',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: attempt!['passed'] == true ? kGreen : kRed)),
                              const SizedBox(height: 4),
                              Text(fmtDateTime((attempt!['submitted_at'] ?? '').toString()),
                                  style: const TextStyle(fontSize: 11.5, color: kGrey)),
                            ],
                          ),
                        ),
                      ],
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
                      children: <Widget>[
                        Text('${questions.length} سؤال · درجة النجاح ${quiz['pass_mark'] ?? 60}%',
                            style: const TextStyle(fontSize: 12.5, color: kGrey)),
                        const SizedBox(height: 12),
                        ...List<Widget>.generate(questions.length, (int i) {
                          final Map<String, dynamic> q = questions[i];
                          final String id = (q['id'] ?? '').toString();
                          final List<dynamic> opts = (q['options'] as List?) ?? <dynamic>[];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: CardBox(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text('${i + 1}. ${q['text']}',
                                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: kNavy, height: 1.5)),
                                  const SizedBox(height: 6),
                                  ...List<Widget>.generate(opts.length, (int oi) {
                                    return RadioListTile<int>(
                                      value: oi,
                                      groupValue: answers[id],
                                      onChanged: (int? v) => setState(() => answers[id] = v ?? 0),
                                      title: Text(opts[oi].toString(), style: const TextStyle(fontSize: 13)),
                                      dense: true,
                                      contentPadding: EdgeInsets.zero,
                                      activeColor: kGreen,
                                    );
                                  }),
                                ],
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 10),
                        goldButton('تسليم الإجابات', _submit, busy: busy),
                      ],
                    ),
    );
  }
}

// ---------------------------------------------------------------- performance
class PerfBar extends StatelessWidget {
  const PerfBar({super.key, required this.label, required this.value});
  final String label;
  final int value;

  Color get _tone => value >= 80 ? kGreen : (value >= 60 ? kGold : kRed);

  @override
  Widget build(BuildContext context) {
    return CardBox(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 120,
            child: Text(label, style: const TextStyle(fontSize: 12.5, color: kNavy, fontWeight: FontWeight.w700)),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (value.clamp(0, 100)) / 100,
                minHeight: 8,
                backgroundColor: const Color(0xFFEDE7DA),
                valueColor: AlwaysStoppedAnimation<Color>(_tone),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text('$value', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: _tone)),
        ],
      ),
    );
  }
}

class PerfCard extends StatelessWidget {
  const PerfCard({super.key, required this.p});
  final Map<String, dynamic> p;

  Color _tone(int v) => v >= 80 ? kGreen : (v >= 60 ? kGold : kRed);

  @override
  Widget build(BuildContext context) {
    final int total = (p['total'] as num?)?.toInt() ?? 0;
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text((p['full_name'] ?? '').toString(),
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kNavy)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: _tone(total), borderRadius: BorderRadius.circular(20)),
                child: Text('$total',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('${roleAr((p['role'] ?? '').toString())} · ${branchAr((p['branch'] ?? '').toString())}',
              style: const TextStyle(fontSize: 11.5, color: kGrey)),
          const SizedBox(height: 10),
          _bar('الحضور', (p['attendance_score'] as num?)?.toInt() ?? 0,
              '${p['present_days'] ?? 0} حضور · ${p['late_days'] ?? 0} تأخير · ${p['days_elapsed'] ?? 0} يوم'),
          const SizedBox(height: 8),
          _bar('الاختبارات', (p['quiz_avg'] as num?)?.toInt() ?? 0, '${p['quiz_count'] ?? 0} اختبار'),
          const SizedBox(height: 8),
          _bar('الالتزام', (p['discipline_score'] as num?)?.toInt() ?? 0,
              '${p['warnings'] ?? 0} إنذار · ${p['bonuses'] ?? 0} مكافأة'),
          if (p['assessment_overall'] != null) ...<Widget>[
            const Divider(height: 22, color: kLine),
            Row(
              children: <Widget>[
                const Icon(Icons.assignment_outlined, size: 16, color: kGrey),
                const SizedBox(width: 6),
                const Text('التقييم المبدئي',
                    style: TextStyle(fontSize: 12, color: kGrey, fontWeight: FontWeight.w700)),
                const Spacer(),
                Text('${p['assessment_overall']}% · ${p['assessment_band'] ?? ''}',
                    style: const TextStyle(fontSize: 12.5, color: kNavy, fontWeight: FontWeight.w800)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _bar(String label, int value, String hint) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            SizedBox(width: 74, child: Text(label, style: const TextStyle(fontSize: 12, color: kNavy, fontWeight: FontWeight.w700))),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (value.clamp(0, 100)) / 100,
                  minHeight: 7,
                  backgroundColor: const Color(0xFFEDE7DA),
                  valueColor: AlwaysStoppedAnimation<Color>(_tone(value)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text('$value', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: kNavy)),
          ],
        ),
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsets.only(right: 4),
          child: Text(hint, style: const TextStyle(fontSize: 10.5, color: kGrey)),
        ),
      ],
    );
  }
}

class PerformanceTab extends StatefulWidget {
  const PerformanceTab({super.key});
  @override
  State<PerformanceTab> createState() => _PerformanceTabState();
}

class _PerformanceTabState extends State<PerformanceTab> {
  String month = monthNow();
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
      final Map<String, dynamic> r = await Api.rpc('owner_performance',
          <String, dynamic>{'p_token': AppSession.token, 'p_month': month});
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
    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            IconButton(
              onPressed: () {
                setState(() {
                  month = monthShift(month, -1);
                  loading = true;
                });
                _load();
              },
              icon: const Icon(Icons.chevron_right),
            ),
            Expanded(
              child: Center(
                child: Text(monthLabel(month),
                    style: const TextStyle(fontWeight: FontWeight.w800, color: kNavy, fontSize: 14)),
              ),
            ),
            IconButton(
              onPressed: () {
                setState(() {
                  month = monthShift(month, 1);
                  loading = true;
                });
                _load();
              },
              icon: const Icon(Icons.chevron_left),
            ),
          ],
        ),
        Expanded(
          child: loading
              ? const LoadingBox()
              : error != null
                  ? ErrorBox(message: error!, onRetry: _load)
                  : items.isEmpty
                      ? const EmptyBox(text: 'مفيش موظفين شغّالين.', icon: Icons.insights_outlined)
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: items.length,
                            separatorBuilder: (BuildContext c, int i) => const SizedBox(height: 10),
                            itemBuilder: (BuildContext ctx, int i) => PerfCard(p: items[i]),
                          ),
                        ),
        ),
      ],
    );
  }
}

class MyPerformanceTab extends StatefulWidget {
  const MyPerformanceTab({super.key});
  @override
  State<MyPerformanceTab> createState() => _MyPerformanceTabState();
}

class _MyPerformanceTabState extends State<MyPerformanceTab> {
  String month = monthNow();
  Map<String, dynamic> data = <String, dynamic>{};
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
      final Map<String, dynamic> r = await Api.rpc('staff_performance',
          <String, dynamic>{'p_token': AppSession.token, 'p_month': month});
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

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            IconButton(
              onPressed: () {
                setState(() {
                  month = monthShift(month, -1);
                  loading = true;
                });
                _load();
              },
              icon: const Icon(Icons.chevron_right),
            ),
            Expanded(
              child: Center(
                child: Text(monthLabel(month),
                    style: const TextStyle(fontWeight: FontWeight.w800, color: kNavy, fontSize: 14)),
              ),
            ),
            IconButton(
              onPressed: () {
                setState(() {
                  month = monthShift(month, 1);
                  loading = true;
                });
                _load();
              },
              icon: const Icon(Icons.chevron_left),
            ),
          ],
        ),
        Expanded(
          child: loading
              ? const LoadingBox()
              : error != null
                  ? ErrorBox(message: error!, onRetry: _load)
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      children: <Widget>[
                        PerfCard(p: data),
                        const SizedBox(height: 14),
                        const Text(
                          'الدرجة بتتجمع من الحضور (٤٠٪) + درجات الاختبارات (٤٠٪) + الالتزام بالإنذارات والمكافآت (٢٠٪).',
                          style: TextStyle(fontSize: 11.5, color: kGrey, height: 1.7),
                        ),
                      ],
                    ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- extra screens
class AnnouncementsScreen extends StatelessWidget {
  const AnnouncementsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('التعميمات')),
      body: const AnnouncementsTab(owner: false),
    );
  }
}

class OwnerAnnouncementsScreen extends StatelessWidget {
  const OwnerAnnouncementsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('التعميمات')),
      body: const AnnouncementsTab(owner: true),
    );
  }
}

class OwnerLeavesScreen extends StatelessWidget {
  const OwnerLeavesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإجازات')),
      body: const OwnerLeavesTab(),
    );
  }
}

// ---------------------------------------------------------------- initial assessment
class AssessmentScreen extends StatefulWidget {
  const AssessmentScreen({super.key});
  @override
  State<AssessmentScreen> createState() => _AssessmentScreenState();
}

class _AssessmentScreenState extends State<AssessmentScreen> {
  List<Map<String, dynamic>> items = <Map<String, dynamic>>[];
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
      final Map<String, dynamic> r = await Api.rpc('owner_assessment_overview', <String, dynamic>{'p_token': AppSession.token});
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

  Future<void> _sendAll() async {
    final int missing = items.where((Map<String, dynamic> m) => m['assigned_at'] == null).length;
    try {
      final Map<String, dynamic> r = await Api.rpc('owner_assessment_send_all', <String, dynamic>{'p_token': AppSession.token});
      final int added = (r['added'] as num?)?.toInt() ?? 0;
      if (!mounted) return;
      if (missing == 0 || added == 0) {
        showMsg(context, 'كل الموظفين عندهم التقييم بالفعل.');
      } else {
        showMsg(context, 'تم إرسال التقييم لـ $added موظف.');
      }
      await _load();
    } catch (e) {
      if (!mounted) return;
      showMsg(context, errAr(e));
    }
  }

  Future<void> _send(String staffId, String name) async {
    try {
      final Map<String, dynamic> r = await Api.rpc('owner_assessment_send',
          <String, dynamic>{'p_token': AppSession.token, 'p_staff_id': staffId});
      if (!mounted) return;
      if (r['ok'] == true) {
        showMsg(context, 'تم إرسال التقييم لـ $name.');
      } else {
        showMsg(context, errAr(ApiException((r['error'] ?? 'error').toString())));
      }
      await _load();
    } catch (e) {
      if (!mounted) return;
      showMsg(context, errAr(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final int taken = items.where((Map<String, dynamic> m) => m['taken_at'] != null).length;
    return Scaffold(
      appBar: AppBar(title: const Text('التقييم المبدئي')),
      body: loading
          ? const LoadingBox()
          : error != null
              ? ErrorBox(message: error!, onRetry: _load)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
                  children: <Widget>[
                    CardBox(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('$taken من ${items.length} حلّوا التقييم',
                              style: const TextStyle(fontWeight: FontWeight.w800, color: kNavy, fontSize: 14)),
                          const SizedBox(height: 6),
                          const Text(
                            '١٦ موقف من شغل الصيدلية. الموظف بياخده مرة واحدة، والدرجات بتتحسب على السيرفر.',
                            style: TextStyle(fontSize: 12, color: kGrey, height: 1.6),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _sendAll,
                              icon: const Icon(Icons.send, size: 18),
                              label: const Text('إرسال لكل الموظفين'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const SectionTitle('الموظفين'),
                    ...items.map((Map<String, dynamic> m) {
                      final bool isTaken = m['taken_at'] != null;
                      final bool isSent = m['assigned_at'] != null;
                      final String sid = (m['staff_id'] ?? '').toString();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          onTap: isTaken
                              ? () {
                                  Navigator.of(context)
                                      .push(MaterialPageRoute<void>(
                                          builder: (_) => AssessmentResultScreen(
                                              staffId: sid, name: (m['full_name'] ?? '').toString())))
                                      .then((_) => _load());
                                }
                              : null,
                          borderRadius: BorderRadius.circular(16),
                          child: CardBox(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text((m['full_name'] ?? '').toString(),
                                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: kNavy)),
                                      const SizedBox(height: 3),
                                      Text('${roleAr((m['role'] ?? '').toString())} · ${branchAr((m['branch'] ?? '').toString())}',
                                          style: const TextStyle(fontSize: 11.5, color: kGrey)),
                                    ],
                                  ),
                                ),
                                if (isTaken)
                                  Pill(text: '${m['overall']}% · ${m['band']}', color: kGreen)
                                else if (isSent)
                                  const Pill(text: 'متبعت · لم يحلّه', color: kGold)
                                else
                                  TextButton(
                                    onPressed: () => _send(sid, (m['full_name'] ?? '').toString()),
                                    child: const Text('إرسال'),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
    );
  }
}

class AssessmentResultScreen extends StatefulWidget {
  const AssessmentResultScreen({super.key, required this.staffId, required this.name});
  final String staffId;
  final String name;
  @override
  State<AssessmentResultScreen> createState() => _AssessmentResultScreenState();
}

class _AssessmentResultScreenState extends State<AssessmentResultScreen> {
  Map<String, dynamic> data = <String, dynamic>{};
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
      final Map<String, dynamic> r = await Api.rpc('owner_assessment_result',
          <String, dynamic>{'p_token': AppSession.token, 'p_staff_id': widget.staffId});
      if (!mounted) return;
      setState(() {
        data = r;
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

  Future<void> _reset() async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('إعادة التقييم'),
        content: const Text('هيتمسح التقييم الحالي والموظف يقدر يعمله تاني. متأكد؟'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('امسح')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Api.rpc('owner_assessment_reset', <String, dynamic>{'p_token': AppSession.token, 'p_staff_id': widget.staffId});
      await _load();
    } catch (e) {
      if (!mounted) return;
      showMsg(context, errAr(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool taken = data['taken'] == true;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.name),
        actions: <Widget>[
          if (taken)
            IconButton(onPressed: _reset, icon: const Icon(Icons.refresh), tooltip: 'إعادة التقييم'),
        ],
      ),
      body: loading
          ? const LoadingBox()
          : error != null
              ? ErrorBox(message: error!, onRetry: _load)
              : !taken
                  ? const EmptyBox(text: 'الموظف لسه ما حلّش التقييم.', icon: Icons.assignment_outlined)
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
                      children: <Widget>[
                        CardBox(
                          child: Column(
                            children: <Widget>[
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  Text('${data['overall']}%',
                                      style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: kNavy)),
                                  const SizedBox(width: 10),
                                  Pill(text: (data['band'] ?? '').toString(), color: kGold),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text('تم ${fmtDateTime((data['submitted_at'] ?? '').toString())}',
                                  style: const TextStyle(fontSize: 11.5, color: kGrey)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        const SectionTitle('المحاور'),
                        PerfBar(label: 'التعامل مع الناس', value: (data['people'] as num?)?.toInt() ?? 0),
                        const SizedBox(height: 10),
                        PerfBar(label: 'التصرف في المواقف', value: (data['judgment'] as num?)?.toInt() ?? 0),
                        const SizedBox(height: 10),
                        PerfBar(label: 'تحمل المسؤولية', value: (data['responsibility'] as num?)?.toInt() ?? 0),
                        const SizedBox(height: 10),
                        PerfBar(label: 'الشغل تحت ضغط', value: (data['pressure'] as num?)?.toInt() ?? 0),
                        const SizedBox(height: 18),
                        const SectionTitle('إجاباته موقف موقف'),
                        ...asList(data['items']).map((Map<String, dynamic> it) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: CardBox(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text('${it['position']}. ${it['scenario']}',
                                        style: const TextStyle(fontSize: 12.5, color: kGrey, height: 1.6)),
                                    const SizedBox(height: 6),
                                    Text((it['chosen_text'] ?? '').toString(),
                                        style: const TextStyle(fontSize: 13, color: kNavy, fontWeight: FontWeight.w700, height: 1.6)),
                                  ],
                                ),
                              ),
                            )),
                      ],
                    ),
    );
  }
}

class MyAssessmentScreen extends StatefulWidget {
  const MyAssessmentScreen({super.key});
  @override
  State<MyAssessmentScreen> createState() => _MyAssessmentScreenState();
}

class _MyAssessmentScreenState extends State<MyAssessmentScreen> {
  Map<String, dynamic> data = <String, dynamic>{};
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
      final Map<String, dynamic> r = await Api.rpc('staff_assessment_state', <String, dynamic>{'p_token': AppSession.token});
      if (!mounted) return;
      setState(() {
        data = r;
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
    return Scaffold(
      appBar: AppBar(title: const Text('التقييم المبدئي')),
      body: loading
          ? const LoadingBox()
          : error != null
              ? ErrorBox(message: error!, onRetry: _load)
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: <Widget>[
                    if (data['taken'] == true) ...<Widget>[
                      CardBox(
                        child: Column(
                          children: <Widget>[
                            Text((data['band'] ?? '').toString(),
                                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: kNavy)),
                            const SizedBox(height: 6),
                            Text('${data['overall']}%',
                                style: const TextStyle(fontSize: 16, color: kGrey, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      const SectionTitle('أقوى نقطة'),
                      CardBox(
                        child: Row(
                          children: <Widget>[
                            const Icon(Icons.trending_up, color: kGreen),
                            const SizedBox(width: 10),
                            Expanded(child: Text((data['strongest_label'] ?? '').toString(),
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kNavy))),
                            Pill(text: '${data['strongest_score']}%', color: kGreen),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      const SectionTitle('أضعف نقطة'),
                      CardBox(
                        child: Row(
                          children: <Widget>[
                            const Icon(Icons.trending_down, color: kGold),
                            const SizedBox(width: 10),
                            Expanded(child: Text((data['weakest_label'] ?? '').toString(),
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kNavy))),
                            Pill(text: '${data['weakest_score']}%', color: kGold),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text('تم ${fmtDateTime((data['submitted_at'] ?? '').toString())}',
                          style: const TextStyle(fontSize: 11.5, color: kGrey)),
                    ] else if (data['assigned'] == true) ...<Widget>[
                      const CardBox(
                        child: Text(
                          'التقييم المبدئي: ١٦ موقف من شغل الصيدلية. اختار أقرب تصرف ليك في كل موقف. بتعمله مرة واحدة، ومفيش وقت محدد، ومش هتقدر ترجع تغيّر إجابة بعد ما تعدّي الموقف.',
                          style: TextStyle(fontSize: 13, color: kNavy, height: 1.8),
                        ),
                      ),
                      const SizedBox(height: 16),
                      goldButton('ابدأ التقييم', () async {
                        await Navigator.of(context).push(
                            MaterialPageRoute<void>(builder: (_) => const AssessmentTakeScreen()));
                        await _load();
                      }),
                    ] else
                      const EmptyBox(text: 'التقييم مش مطلوب منك دلوقتي.', icon: Icons.assignment_outlined),
                  ],
                ),
    );
  }
}

class AssessmentTakeScreen extends StatefulWidget {
  const AssessmentTakeScreen({super.key});
  @override
  State<AssessmentTakeScreen> createState() => _AssessmentTakeScreenState();
}

class _AssessmentTakeScreenState extends State<AssessmentTakeScreen> {
  List<Map<String, dynamic>> items = <Map<String, dynamic>>[];
  final Map<int, int> answers = <int, int>{};
  int index = 0;
  bool loading = true;
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final Map<String, dynamic> r = await Api.rpc('staff_assessment_items', <String, dynamic>{'p_token': AppSession.token});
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

  Future<void> _submit() async {
    setState(() => busy = true);
    try {
      final List<Map<String, dynamic>> payload = answers.entries
          .map((MapEntry<int, int> e) => <String, dynamic>{'item': e.key, 'option': e.value})
          .toList();
      final Map<String, dynamic> r = await Api.rpc('staff_assessment_submit',
          <String, dynamic>{'p_token': AppSession.token, 'p_answers': payload});
      if (!mounted) return;
      setState(() => busy = false);
      if (r['ok'] != true) {
        showMsg(context, errAr(ApiException((r['error'] ?? 'error').toString())));
        return;
      }
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (BuildContext ctx) => AlertDialog(
          title: Text((r['band'] ?? '').toString()),
          content: Text('درجتك الإجمالية ${r['overall']}%'),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('تمام')),
          ],
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      refreshAll();
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      showMsg(context, errAr(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Scaffold(appBar: AppBar(title: const Text('التقييم المبدئي')), body: const LoadingBox());
    }
    if (error != null) {
      return Scaffold(
          appBar: AppBar(title: const Text('التقييم المبدئي')),
          body: ErrorBox(message: error!, onRetry: _load));
    }
    if (items.isEmpty) {
      return Scaffold(
          appBar: AppBar(title: const Text('التقييم المبدئي')),
          body: const EmptyBox(text: 'مفيش مواقف متاحة.', icon: Icons.assignment_outlined));
    }
    final Map<String, dynamic> it = items[index];
    final int pos = (it['position'] as num?)?.toInt() ?? index + 1;
    final List<dynamic> opts = (it['options'] as List?) ?? <dynamic>[];
    final bool last = index == items.length - 1;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, dynamic result) async {
        if (didPop) return;
        final bool? leave = await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => AlertDialog(
            title: const Text('تخرج؟'),
            content: const Text('لو خرجت هتبدأ التقييم من الأول.'),
            actions: <Widget>[
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('أكمل')),
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('خروج')),
            ],
          ),
        );
        if (leave == true && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('موقف ${index + 1} من ${items.length}'),
          automaticallyImplyLeading: false,
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (index + 1) / items.length,
                minHeight: 6,
                backgroundColor: const Color(0xFFEDE7DA),
                valueColor: const AlwaysStoppedAnimation<Color>(kGold),
              ),
            ),
            const SizedBox(height: 18),
            Text((it['scenario'] ?? '').toString(),
                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: kNavy, height: 1.8)),
            const SizedBox(height: 16),
            ...List<Widget>.generate(opts.length, (int oi) {
              final bool sel = answers[pos] == oi;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  onTap: () => setState(() => answers[pos] = oi),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: sel ? const Color(0x1AC6A15B) : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: sel ? kGold : kLine, width: sel ? 1.6 : 1),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(sel ? Icons.radio_button_checked : Icons.radio_button_off,
                            size: 20, color: sel ? kGold : kGrey),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(opts[oi].toString(),
                              style: TextStyle(
                                  fontSize: 13.5,
                                  color: kNavy,
                                  height: 1.6,
                                  fontWeight: sel ? FontWeight.w700 : FontWeight.w400)),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 10),
            goldButton(
              last ? 'تسليم التقييم' : 'التالي',
              answers[pos] == null ? null : () {
                if (last) {
                  _submit();
                } else {
                  setState(() => index = index + 1);
                }
              },
              busy: busy,
            ),
            const SizedBox(height: 8),
            const Text('مش هتقدر ترجع تغيّر إجابتك بعد ما تعدّي الموقف.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: kGrey)),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- daily tasks
String freqAr(String? f) {
  switch (f) {
    case 'daily':
      return 'كل يوم';
    case 'weekdays':
      return 'أيام محددة';
    case 'weekly':
      return 'مرة في الأسبوع';
  }
  return '—';
}

String shiftAr(String? s) => s == 'evening' ? 'مسائي' : 'صباحي';

String dowAr(int d) {
  const List<String> names = <String>['الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت'];
  return (d >= 0 && d < 7) ? names[d] : '';
}

String daysAr(dynamic wd) {
  if (wd is! List || wd.isEmpty) return '';
  return wd.map((dynamic e) => dowAr((e as num).toInt())).join(' · ');
}

class OwnerTasksScreen extends StatefulWidget {
  const OwnerTasksScreen({super.key});
  @override
  State<OwnerTasksScreen> createState() => _OwnerTasksScreenState();
}

class _OwnerTasksScreenState extends State<OwnerTasksScreen> {
  int mode = 0; // 0 day, 1 templates, 2 month
  String branch = 'khosro';
  DateTime day = DateTime.now();
  String month = monthNow();
  List<Map<String, dynamic>> items = <Map<String, dynamic>>[];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => error = null);
    try {
      List<Map<String, dynamic>> res = <Map<String, dynamic>>[];
      if (mode == 0) {
        final Map<String, dynamic> r = await Api.rpc('owner_task_day',
            <String, dynamic>{'p_token': AppSession.token, 'p_date': isoDate(day), 'p_branch': branch});
        res = asList(r['items']);
      } else if (mode == 1) {
        final Map<String, dynamic> r = await Api.rpc('owner_task_list',
            <String, dynamic>{'p_token': AppSession.token, 'p_branch': branch});
        res = asList(r['items']);
      } else {
        final Map<String, dynamic> r = await Api.rpc('owner_task_month',
            <String, dynamic>{'p_token': AppSession.token, 'p_month': month});
        res = asList(r['items']);
      }
      if (!mounted) return;
      setState(() {
        items = res;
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

  Future<void> _showPhoto(String templateId) async {
    try {
      final Map<String, dynamic> r = await Api.rpc('owner_task_photo', <String, dynamic>{
        'p_token': AppSession.token,
        'p_template_id': templateId,
        'p_date': isoDate(day),
      });
      if (!mounted) return;
      if (r['has'] != true) {
        showMsg(context, 'مفيش صورة على المهمة دي.');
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
              Row(children: <Widget>[
                const SizedBox(width: 12),
                const Expanded(child: Text('صورة الإثبات', style: TextStyle(fontWeight: FontWeight.w700))),
                IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close)),
              ]),
              Flexible(child: InteractiveViewer(child: Image.memory(bytes, fit: BoxFit.contain))),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      showMsg(context, errAr(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المهام اليومية')),
      floatingActionButton: mode == 1
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => TaskEditorScreen(branch: branch)))
                    .then((_) => _load());
              },
              backgroundColor: kNavy,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('مهمة جديدة'),
            )
          : null,
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: SegmentedButton<int>(
              segments: const <ButtonSegment<int>>[
                ButtonSegment<int>(value: 0, label: Text('اليوم')),
                ButtonSegment<int>(value: 1, label: Text('القوالب')),
                ButtonSegment<int>(value: 2, label: Text('الشهر')),
              ],
              selected: <int>{mode},
              onSelectionChanged: (Set<int> v) {
                setState(() {
                  mode = v.first;
                  loading = true;
                });
                _load();
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: SegmentedButton<String>(
                    segments: const <ButtonSegment<String>>[
                      ButtonSegment<String>(value: 'khosro', label: Text('خسرو')),
                      ButtonSegment<String>(value: 'haidar', label: Text('حيدر')),
                    ],
                    selected: <String>{branch},
                    onSelectionChanged: (Set<String> v) {
                      setState(() {
                        branch = v.first;
                        loading = true;
                      });
                      _load();
                    },
                  ),
                ),
              ],
            ),
          ),
          if (mode != 1)
            Row(
              children: <Widget>[
                IconButton(
                  onPressed: () {
                    setState(() {
                      if (mode == 0) {
                        day = day.subtract(const Duration(days: 1));
                      } else {
                        month = monthShift(month, -1);
                      }
                      loading = true;
                    });
                    _load();
                  },
                  icon: const Icon(Icons.chevron_right),
                ),
                Expanded(
                  child: Center(
                    child: Text(mode == 0 ? fmtDate(isoDate(day)) : monthLabel(month),
                        style: const TextStyle(fontWeight: FontWeight.w800, color: kNavy)),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    setState(() {
                      if (mode == 0) {
                        day = day.add(const Duration(days: 1));
                      } else {
                        month = monthShift(month, 1);
                      }
                      loading = true;
                    });
                    _load();
                  },
                  icon: const Icon(Icons.chevron_left),
                ),
              ],
            ),
          Expanded(
            child: loading
                ? const LoadingBox()
                : error != null
                    ? ErrorBox(message: error!, onRetry: _load)
                    : items.isEmpty
                        ? EmptyBox(
                            text: mode == 1 ? 'مفيش مهام متعرّفة للفرع ده.' : 'مفيش مهام في الفترة دي.',
                            icon: Icons.checklist_outlined)
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                              children: <Widget>[
                                if (mode == 0) ..._dayView(),
                                if (mode == 1) ..._templatesView(),
                                if (mode == 2) ..._monthView(),
                              ],
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  List<Widget> _dayView() {
    final List<Widget> out = <Widget>[];
    for (final String sh in <String>['morning', 'evening']) {
      final List<Map<String, dynamic>> group =
          items.where((Map<String, dynamic> m) => m['shift'] == sh).toList();
      if (group.isEmpty) continue;
      final int done = group.where((Map<String, dynamic> m) => m['done_at'] != null).length;
      out.add(SectionTitle('شيفت ${shiftAr(sh)}',
          trailing: Text('$done من ${group.length}', style: const TextStyle(fontSize: 12, color: kGrey))));
      for (final Map<String, dynamic> t in group) {
        final bool isDone = t['done_at'] != null;
        out.add(Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: CardBox(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: <Widget>[
                Icon(isDone ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: isDone ? kGreen : kGrey, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text((t['title'] ?? '').toString(),
                          style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: isDone ? kNavy : kGrey,
                              decoration: isDone ? TextDecoration.lineThrough : null)),
                      const SizedBox(height: 3),
                      Text(
                        isDone
                            ? 'عملها ${t['by_name'] ?? ''} · ${timeAr((t['done_at'] ?? '').toString())}'
                            : 'لسه · ${roleAr((t['role'] ?? 'all').toString())}',
                        style: const TextStyle(fontSize: 11.5, color: kGrey),
                      ),
                      if ((t['note'] ?? '').toString().isNotEmpty) ...<Widget>[
                        const SizedBox(height: 3),
                        Text('ملاحظة: ${t['note']}',
                            style: const TextStyle(fontSize: 11.5, color: kNavy)),
                      ],
                    ],
                  ),
                ),
                if (t['has_photo'] == true)
                  IconButton(
                    icon: const Icon(Icons.photo_camera, size: 20, color: kNavy),
                    onPressed: () => _showPhoto((t['template_id'] ?? '').toString()),
                  ),
              ],
            ),
          ),
        ));
      }
      out.add(const SizedBox(height: 8));
    }
    return out;
  }

  List<Widget> _templatesView() {
    return items.map((Map<String, dynamic> t) {
      final bool active = t['active'] == true;
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: InkWell(
          onTap: () {
            Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => TaskEditorScreen(branch: branch, template: t)))
                .then((_) => _load());
          },
          borderRadius: BorderRadius.circular(16),
          child: CardBox(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: <Widget>[
                Column(
                  children: <Widget>[
                    InkWell(
                      onTap: () async {
                        await Api.rpc('owner_task_move',
                            <String, dynamic>{'p_token': AppSession.token, 'p_id': t['id'], 'p_dir': -1});
                        _load();
                      },
                      child: const Icon(Icons.keyboard_arrow_up, size: 20, color: kGrey),
                    ),
                    InkWell(
                      onTap: () async {
                        await Api.rpc('owner_task_move',
                            <String, dynamic>{'p_token': AppSession.token, 'p_id': t['id'], 'p_dir': 1});
                        _load();
                      },
                      child: const Icon(Icons.keyboard_arrow_down, size: 20, color: kGrey),
                    ),
                  ],
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text((t['title'] ?? '').toString(),
                          style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: active ? kNavy : kGrey)),
                      const SizedBox(height: 3),
                      Text(
                        '${shiftAr((t['shift'] ?? '').toString())} · ${freqAr((t['frequency'] ?? '').toString())}'
                        '${(t['weekdays'] as List?)?.isNotEmpty == true ? ' (${daysAr(t['weekdays'])})' : ''}'
                        ' · ${(t['role'] ?? 'all') == 'all' ? 'كل الوظائف' : roleAr((t['role'] ?? '').toString())}',
                        style: const TextStyle(fontSize: 11, color: kGrey),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: active,
                  activeThumbColor: kGreen,
                  onChanged: (bool v) async {
                    await Api.rpc('owner_task_save', <String, dynamic>{
                      'p_token': AppSession.token,
                      'p_id': t['id'],
                      'p_branch': t['branch'],
                      'p_title': t['title'],
                      'p_notes': t['notes'],
                      'p_frequency': t['frequency'],
                      'p_weekdays': t['weekdays'],
                      'p_role': t['role'],
                      'p_shift': t['shift'],
                      'p_requires_photo': t['requires_photo'],
                      'p_active': v,
                      'p_position': t['position'],
                    });
                    _load();
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }).toList();
  }

  List<Widget> _monthView() {
    return items.map((Map<String, dynamic> m) {
      final int done = (m['done_count'] as num?)?.toInt() ?? 0;
      final int expected = (m['expected_count'] as num?)?.toInt() ?? 0;
      final int pct = expected == 0 ? 0 : ((100.0 * done / expected).round());
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text((m['full_name'] ?? '').toString(),
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: kNavy)),
                    const SizedBox(height: 3),
                    Text('${done} من $expected مهمة',
                        style: const TextStyle(fontSize: 11.5, color: kGrey)),
                  ],
                ),
              ),
              Pill(text: '$pct%', color: pct >= 80 ? kGreen : (pct >= 50 ? kGold : kRed)),
            ],
          ),
        ),
      );
    }).toList();
  }
}

class TaskEditorScreen extends StatefulWidget {
  const TaskEditorScreen({super.key, required this.branch, this.template});
  final String branch;
  final Map<String, dynamic>? template;
  @override
  State<TaskEditorScreen> createState() => _TaskEditorScreenState();
}

class _TaskEditorScreenState extends State<TaskEditorScreen> {
  late final TextEditingController title;
  late final TextEditingController notes;
  String frequency = 'daily';
  Set<int> weekdays = <int>{};
  String role = 'all';
  String shift = 'morning';
  bool requiresPhoto = false;
  bool busy = false;
  String? error;

  bool get isEdit => widget.template != null;

  @override
  void initState() {
    super.initState();
    final Map<String, dynamic> t = widget.template ?? <String, dynamic>{};
    title = TextEditingController(text: (t['title'] ?? '').toString());
    notes = TextEditingController(text: (t['notes'] ?? '').toString());
    frequency = (t['frequency'] ?? 'daily').toString();
    role = (t['role'] ?? 'all').toString();
    shift = (t['shift'] ?? 'morning').toString();
    requiresPhoto = t['requires_photo'] == true;
    final List<dynamic> wd = (t['weekdays'] as List?) ?? <dynamic>[];
    weekdays = wd.map((dynamic e) => (e as num).toInt()).toSet();
  }

  @override
  void dispose() {
    title.dispose();
    notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final Map<String, dynamic> r = await Api.rpc('owner_task_save', <String, dynamic>{
        'p_token': AppSession.token,
        'p_id': isEdit ? widget.template!['id'] : null,
        'p_branch': widget.branch,
        'p_title': title.text.trim(),
        'p_notes': notes.text.trim(),
        'p_frequency': frequency,
        'p_weekdays': weekdays.toList(),
        'p_role': role,
        'p_shift': shift,
        'p_requires_photo': requiresPhoto,
        'p_active': isEdit ? widget.template!['active'] : true,
        'p_position': isEdit ? widget.template!['position'] : null,
      });
      if (r['ok'] != true) {
        setState(() {
          busy = false;
          error = errAr(ApiException((r['error'] ?? 'error').toString()));
        });
        return;
      }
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
      appBar: AppBar(title: Text(isEdit ? 'تعديل مهمة' : 'مهمة جديدة')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
        children: <Widget>[
          TextField(controller: title, decoration: const InputDecoration(labelText: 'اسم المهمة')),
          const SizedBox(height: 10),
          TextField(controller: notes, maxLines: 2, decoration: const InputDecoration(labelText: 'تفاصيل (اختياري)')),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: frequency,
            decoration: const InputDecoration(labelText: 'التكرار'),
            items: const <DropdownMenuItem<String>>[
              DropdownMenuItem<String>(value: 'daily', child: Text('كل يوم')),
              DropdownMenuItem<String>(value: 'weekdays', child: Text('أيام محددة')),
              DropdownMenuItem<String>(value: 'weekly', child: Text('مرة في الأسبوع')),
            ],
            onChanged: (String? v) => setState(() => frequency = v ?? 'daily'),
          ),
          if (frequency != 'daily') ...<Widget>[
            const SizedBox(height: 10),
            const Text('اختار الأيام', style: TextStyle(fontSize: 12, color: kGrey)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: List<Widget>.generate(7, (int i) {
                final int d = (i + 6) % 7; // Saturday first
                final bool on = weekdays.contains(d);
                return FilterChip(
                  label: Text(dowAr(d), style: TextStyle(fontSize: 11.5, color: on ? Colors.white : kNavy)),
                  selected: on,
                  onSelected: (bool v) {
                    setState(() {
                      if (v) {
                        if (frequency == 'weekly') {
                          weekdays = <int>{d};
                        } else {
                          weekdays.add(d);
                        }
                      } else {
                        weekdays.remove(d);
                      }
                    });
                  },
                  selectedColor: kNavy,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: kLine),
                );
              }),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: shift,
                  decoration: const InputDecoration(labelText: 'الشيفت'),
                  items: const <DropdownMenuItem<String>>[
                    DropdownMenuItem<String>(value: 'morning', child: Text('صباحي')),
                    DropdownMenuItem<String>(value: 'evening', child: Text('مسائي')),
                  ],
                  onChanged: (String? v) => setState(() => shift = v ?? 'morning'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: role,
                  decoration: const InputDecoration(labelText: 'لمين'),
                  items: const <DropdownMenuItem<String>>[
                    DropdownMenuItem<String>(value: 'all', child: Text('الكل')),
                    DropdownMenuItem<String>(value: 'pharmacist', child: Text('صيدلي')),
                    DropdownMenuItem<String>(value: 'assistant', child: Text('مساعد')),
                    DropdownMenuItem<String>(value: 'cashier', child: Text('كاشير')),
                  ],
                  onChanged: (String? v) => setState(() => role = v ?? 'all'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SwitchListTile(
            value: requiresPhoto,
            onChanged: (bool v) => setState(() => requiresPhoto = v),
            title: const Text('محتاجة صورة إثبات', style: TextStyle(fontSize: 13)),
            subtitle: const Text('مثل حرارة التلاجة أو رف الصلاحية', style: TextStyle(fontSize: 11)),
            activeThumbColor: kGreen,
            contentPadding: EdgeInsets.zero,
          ),
          if (error != null) ...<Widget>[
            const SizedBox(height: 10),
            Text(error!, style: const TextStyle(color: kRed, fontSize: 13)),
          ],
          const SizedBox(height: 14),
          goldButton(isEdit ? 'حفظ التعديلات' : 'إضافة المهمة', _save, busy: busy),
        ],
      ),
    );
  }
}

class StaffTasksTab extends StatefulWidget {
  const StaffTasksTab({super.key});
  @override
  State<StaffTasksTab> createState() => _StaffTasksTabState();
}

class _StaffTasksTabState extends State<StaffTasksTab> {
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
      final Map<String, dynamic> r = await Api.rpc('staff_tasks_today', <String, dynamic>{'p_token': AppSession.token});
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

  Future<void> _tick(Map<String, dynamic> t) async {
    final TextEditingController note = TextEditingController();
    String? photoB64;
    final bool needPhoto = t['requires_photo'] == true;
    final bool? go = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext c, StateSetter setD) => AlertDialog(
          title: Text((t['title'] ?? '').toString()),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(controller: note, decoration: const InputDecoration(labelText: 'ملاحظة (اختياري)')),
              const SizedBox(height: 8),
              if (needPhoto)
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(photoB64 == null ? 'الصورة مطلوبة للمهمة دي' : 'تم إضافة صورة',
                          style: TextStyle(fontSize: 12, color: photoB64 == null ? kRed : kGreen)),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        final ImagePicker picker = ImagePicker();
                        try {
                          final XFile? f =
                              await picker.pickImage(source: ImageSource.camera, maxWidth: 1400, imageQuality: 60);
                          if (f == null) return;
                          final bytes = await f.readAsBytes();
                          setD(() => photoB64 = base64Encode(bytes));
                        } catch (_) {
                          setD(() {});
                        }
                      },
                      icon: const Icon(Icons.photo_camera, size: 18),
                      label: const Text('صورة'),
                    ),
                  ],
                ),
            ],
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تم')),
          ],
        ),
      ),
    );
    if (go != true) return;
    try {
      final Map<String, dynamic> r = await Api.rpc('staff_task_tick', <String, dynamic>{
        'p_token': AppSession.token,
        'p_template_id': t['template_id'],
        'p_note': note.text.trim(),
        'p_photo': photoB64,
        'p_mime': 'image/jpeg',
      });
      if (!mounted) return;
      if (r['ok'] != true) {
        showMsg(context, errAr(ApiException((r['error'] ?? 'error').toString())));
        return;
      }
      await _load();
      refreshAll();
    } catch (e) {
      if (!mounted) return;
      showMsg(context, errAr(e));
    }
  }

  Future<void> _untick(Map<String, dynamic> t) async {
    try {
      await Api.rpc('staff_task_untick', <String, dynamic>{
        'p_token': AppSession.token,
        'p_template_id': t['template_id'],
      });
      await _load();
      refreshAll();
    } catch (e) {
      if (!mounted) return;
      showMsg(context, errAr(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const LoadingBox();
    if (error != null) return ErrorBox(message: error!, onRetry: _load);
    if (items.isEmpty) {
      return const EmptyBox(text: 'مفيش مهام النهاردة.', icon: Icons.checklist_outlined);
    }
    final int done = items.where((Map<String, dynamic> m) => m['done_at'] != null).length;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
        children: <Widget>[
          CardBox(
            child: Row(
              children: <Widget>[
                const Icon(Icons.checklist, color: kNavy),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('خلصت $done من ${items.length} مهمة النهاردة',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kNavy)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (final String sh in <String>['morning', 'evening'])
            ...() {
              final List<Map<String, dynamic>> group =
                  items.where((Map<String, dynamic> m) => m['shift'] == sh).toList();
              if (group.isEmpty) return <Widget>[];
              return <Widget>[
                SectionTitle('شيفت ${shiftAr(sh)}'),
                ...group.map((Map<String, dynamic> t) {
                  final bool isDone = t['done_at'] != null;
                  final bool mine = t['mine'] == true;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: isDone ? (mine ? () => _untick(t) : null) : () => _tick(t),
                      borderRadius: BorderRadius.circular(16),
                      child: CardBox(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(
                          children: <Widget>[
                            Icon(isDone ? Icons.check_circle : Icons.radio_button_unchecked,
                                color: isDone ? kGreen : kGrey, size: 22),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text((t['title'] ?? '').toString(),
                                      style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: isDone ? kNavy : kNavy,
                                          decoration: isDone ? TextDecoration.lineThrough : null)),
                                  if ((t['notes'] ?? '').toString().isNotEmpty) ...<Widget>[
                                    const SizedBox(height: 2),
                                    Text((t['notes'] ?? '').toString(),
                                        style: const TextStyle(fontSize: 11.5, color: kGrey)),
                                  ],
                                  const SizedBox(height: 3),
                                  Text(
                                    isDone
                                        ? '${t['by_name'] ?? ''} · ${timeAr((t['done_at'] ?? '').toString())}${t['has_photo'] == true ? ' · فيها صورة' : ''}'
                                        : (t['requires_photo'] == true ? 'محتاجة صورة' : 'لسه'),
                                    style: const TextStyle(fontSize: 11, color: kGrey),
                                  ),
                                ],
                              ),
                            ),
                            if (!isDone) const Pill(text: 'تم', color: kGold),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 8),
              ];
            }(),
        ],
      ),
    );
  }
}

// ============================================================
// customer orders (bridge with the customer app)
// ============================================================
final ValueNotifier<int> kOrdersBadge = ValueNotifier<int>(0);

String orderStatusAr(String s) {
  switch (s) {
    case 'pending':
      return 'طلب جديد';
    case 'confirmed':
      return 'تم التأكيد';
    case 'preparing':
      return 'قيد التجهيز';
    case 'ready':
      return 'اتجهز';
    case 'out_for_delivery':
      return 'خرج مع المندوب';
    case 'completed':
      return 'تم التسليم';
    case 'cancelled':
      return 'ملغي';
    default:
      return s.isEmpty ? 'غير محدد' : s;
  }
}

Color orderStatusColor(String s) {
  switch (s) {
    case 'completed':
      return kGreen;
    case 'cancelled':
      return kRed;
    case 'pending':
      return const Color(0xFFC18A2D);
    default:
      return const Color(0xFF246B9E);
  }
}

String payAr(String s) => s == 'electronic' ? 'دفع إلكتروني' : 'كاش عند الاستلام';
String fulfilAr(String s) => s == 'pickup' ? 'استلام من الفرع' : 'توصيل للمنزل';
String moneyAr(dynamic v) {
  final double d = v is num ? v.toDouble() : double.tryParse(v.toString()) ?? 0;
  final bool whole = d == d.roundToDouble();
  return (whole ? d.toStringAsFixed(0) : d.toStringAsFixed(2)) + ' ج.م';
}

String orderTimeAr(dynamic iso) {
  if (iso == null) return '';
  final DateTime? d = DateTime.tryParse(iso.toString());
  if (d == null) return '';
  final DateTime l = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(l.day)}/${two(l.month)} - ${two(l.hour)}:${two(l.minute)}';
}

String? nextOrderStatus(String s) {
  switch (s) {
    case 'pending':
    case 'confirmed':
      return 'preparing';
    case 'preparing':
      return 'ready';
    case 'ready':
      return 'out_for_delivery';
    case 'out_for_delivery':
      return 'completed';
    default:
      return null;
  }
}

String nextOrderLabel(String? s) {
  switch (s) {
    case 'preparing':
      return 'قيد التجهيز';
    case 'ready':
      return 'اتجهز';
    case 'out_for_delivery':
      return 'خرج مع المندوب';
    case 'completed':
      return 'تم التسليم';
    default:
      return '';
  }
}

Future<void> callPhone(BuildContext context, String phone) async {
  try {
    final bool ok = await launchUrl(Uri(scheme: 'tel', path: phone));
    if (!ok && context.mounted) showMsg(context, 'مش قادر يفتح الاتصال.');
  } catch (_) {
    if (context.mounted) showMsg(context, 'مش قادر يفتح الاتصال.');
  }
}

Future<void> whatsappPhone(BuildContext context, String phone) async {
  String p = phone.replaceAll(RegExp(r'[^0-9]'), '');
  if (p.startsWith('0')) {
    p = '20' + p.substring(1);
  }
  try {
    final bool ok = await launchUrl(Uri.parse('https://wa.me/$p'), mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) showMsg(context, 'مش قادر يفتح واتساب.');
  } catch (_) {
    if (context.mounted) showMsg(context, 'مش قادر يفتح واتساب.');
  }
}

class OrderCardBox extends StatelessWidget {
  const OrderCardBox({super.key, required this.o, this.showBranch = false, this.footer});
  final Map<String, dynamic> o;
  final bool showBranch;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final String status = (o['status'] ?? '').toString();
    final List<dynamic> items = (o['items'] as List<dynamic>?) ?? const <dynamic>[];
    final String phone = (o['customer_phone'] ?? '').toString();
    final String name = (o['customer_name'] ?? '').toString();
    final String address = (o['delivery_address'] ?? '').toString();
    final String notes = (o['notes'] ?? '').toString();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CardBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: orderStatusColor(status).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(orderStatusAr(status),
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: orderStatusColor(status))),
                ),
                const SizedBox(width: 8),
                Text('طلب #${o['order_number']}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: kNavy)),
                const Spacer(),
                Text(orderTimeAr(o['created_at']), style: const TextStyle(fontSize: 11, color: kGrey)),
              ],
            ),
            if (showBranch) ...<Widget>[
              const SizedBox(height: 6),
              Text('فرع ${o['branch_name'] ?? ''}', style: const TextStyle(fontSize: 12, color: kGrey, fontWeight: FontWeight.w700)),
            ],
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                const Icon(Icons.person_outline, size: 16, color: kNavy),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(name.isEmpty ? 'عميل' : name,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kNavy)),
                ),
              ],
            ),
            if (phone.isNotEmpty) ...<Widget>[
              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  const Icon(Icons.phone_outlined, size: 16, color: kGrey),
                  const SizedBox(width: 6),
                  Expanded(child: Text(phone, style: const TextStyle(fontSize: 13, color: kNavy))),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => callPhone(context, phone),
                    icon: const Icon(Icons.call, size: 18, color: kGreen),
                    tooltip: 'اتصال',
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => whatsappPhone(context, phone),
                    icon: const Icon(Icons.chat, size: 18, color: Color(0xFF25D366)),
                    tooltip: 'واتساب',
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            ...items.map((dynamic it) {
              final Map<String, dynamic> m = (it as Map).cast<String, dynamic>();
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: <Widget>[
                    Text('×${(m['quantity'] is num && (m['quantity'] as num) % 1 == 0) ? (m['quantity'] as num).toInt() : m['quantity']}',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: kGold)),
                    const SizedBox(width: 8),
                    Expanded(child: Text((m['name'] ?? '').toString(), style: const TextStyle(fontSize: 13, color: kNavy))),
                    Text(moneyAr(m['line_total']), style: const TextStyle(fontSize: 12.5, color: kGrey)),
                  ],
                ),
              );
            }),
            const Divider(height: 18),
            Row(
              children: <Widget>[
                Text('الإجمالي', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: kNavy)),
                const Spacer(),
                Text(moneyAr(o['total']),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: kNavy)),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: <Widget>[
                _chip(Icons.local_shipping_outlined, fulfilAr((o['fulfillment'] ?? '').toString())),
                _chip(Icons.payments_outlined, payAr((o['payment_method'] ?? '').toString())),
              ],
            ),
            if (address.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Icon(Icons.location_on_outlined, size: 16, color: kGrey),
                  const SizedBox(width: 6),
                  Expanded(child: Text(address, style: const TextStyle(fontSize: 12.5, color: kNavy))),
                ],
              ),
            ],
            if (notes.isNotEmpty) ...<Widget>[
              const SizedBox(height: 6),
              Text('ملاحظة العميل: $notes', style: const TextStyle(fontSize: 12, color: kGrey)),
            ],
            if (footer != null) ...<Widget>[const SizedBox(height: 10), footer!],
          ],
        ),
      ),
    );
  }

  Widget _chip(IconData icon, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: kBeige, borderRadius: BorderRadius.circular(8)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 13, color: kNavy),
            const SizedBox(width: 4),
            Text(text, style: const TextStyle(fontSize: 11.5, color: kNavy, fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

class _OrdersEmpty extends StatelessWidget {
  const _OrdersEmpty(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: <Widget>[
            const Icon(Icons.receipt_long_outlined, size: 46, color: kLine),
            const SizedBox(height: 10),
            Text(text, textAlign: TextAlign.center, style: const TextStyle(color: kGrey, fontSize: 13)),
          ],
        ),
      );
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.value, required this.onChanged, required this.options});
  final String value;
  final ValueChanged<String> onChanged;
  final List<List<String>> options;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: options.map((List<String> o) {
            final bool sel = value == o[0];
            return Padding(
              padding: const EdgeInsets.only(left: 8),
              child: ChoiceChip(
                label: Text(o[1], style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: sel ? Colors.white : kNavy)),
                selected: sel,
                selectedColor: kNavy,
                backgroundColor: Colors.white,
                side: const BorderSide(color: kLine),
                onSelected: (_) => onChanged(o[0]),
              ),
            );
          }).toList(),
        ),
      );
}

// ---------------------------------------------------------------- staff tab
class StaffOrdersTab extends StatefulWidget {
  const StaffOrdersTab({super.key});
  @override
  State<StaffOrdersTab> createState() => _StaffOrdersTabState();
}

class _StaffOrdersTabState extends State<StaffOrdersTab> with WidgetsBindingObserver {
  bool loading = true;
  String? error;
  List<Map<String, dynamic>> orders = <Map<String, dynamic>>[];
  int newCount = 0;
  String filter = 'active';
  Timer? timer;
  final AudioPlayer player = AudioPlayer();
  int lastSeenNew = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    kOrdersPing.addListener(_onPing);
    timer = Timer.periodic(const Duration(seconds: 20), (_) => _poll());
  }

  void _onPing() {
    _load();
  }

  @override
  void dispose() {
    kOrdersPing.removeListener(_onPing);
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    player.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _poll();
      _load();
    }
  }

  Future<void> _load() async {
    try {
      final Map<String, dynamic> r = await Api.rpc('staff_orders_list', <String, dynamic>{
        'p_token': AppSession.token,
        'p_limit': 80,
      });
      if (!mounted) return;
      final List<dynamic> raw = (r['orders'] as List<dynamic>?) ?? const <dynamic>[];
      final int n = (r['new_count'] as num?)?.toInt() ?? 0;
      setState(() {
        orders = raw.map((dynamic e) => (e as Map).cast<String, dynamic>()).toList();
        newCount = n;
        lastSeenNew = n;
        loading = false;
        error = null;
      });
      kOrdersBadge.value = n;
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = errAr(e);
      });
    }
  }

  Future<void> _poll() async {
    if (AppSession.token == null) return;
    try {
      final Map<String, dynamic> r = await Api.rpc('staff_orders_new_count', <String, dynamic>{
        'p_token': AppSession.token,
      });
      final int n = (r['new_count'] as num?)?.toInt() ?? 0;
      kOrdersBadge.value = n;
      if (n > lastSeenNew) {
        _ping();
        if (mounted) showMsg(context, 'وصل طلب جديد 🛎️');
      }
      lastSeenNew = n;
      if (n != newCount) {
        if (mounted) setState(() => newCount = n);
        await _load();
      }
    } catch (_) {
      // silent: a poll failure must never disturb the screen
    }
  }

  Future<void> _ping() async {
    HapticFeedback.heavyImpact();
    try {
      await player.play(AssetSource('alert.wav'));
    } catch (_) {
      try {
        await SystemSound.play(SystemSoundType.alert);
      } catch (_) {}
    }
  }

  Future<void> _setStatus(Map<String, dynamic> o, String status) async {
    try {
      final Map<String, dynamic> r = await Api.rpc('staff_order_set_status', <String, dynamic>{
        'p_token': AppSession.token,
        'p_order_id': o['id'],
        'p_status': status,
      });
      if (r['ok'] != true) {
        if (mounted) showMsg(context, errAr(ApiException((r['error'] ?? 'error').toString())));
        return;
      }
      if (mounted) showMsg(context, 'تم تحديث الطلب: ${orderStatusAr(status)}');
      await _load();
    } catch (e) {
      if (mounted) showMsg(context, errAr(e));
    }
  }

  List<Map<String, dynamic>> get _shown {
    switch (filter) {
      case 'new':
        return orders.where((Map<String, dynamic> o) => o['status'] == 'pending').toList();
      case 'active':
        return orders
            .where((Map<String, dynamic> o) =>
                <String>['pending', 'confirmed', 'preparing', 'ready', 'out_for_delivery'].contains(o['status']))
            .toList();
      case 'done':
        return orders
            .where((Map<String, dynamic> o) => <String>['completed', 'cancelled'].contains(o['status']))
            .toList();
      default:
        return orders;
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(
                child: Text('طلبات الفرع',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: kNavy)),
              ),
              if (newCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: kRed, borderRadius: BorderRadius.circular(20)),
                  child: Text('$newCount جديد',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                ),
            ],
          ),
          const SizedBox(height: 10),
          _FilterChips(
            value: filter,
            onChanged: (String v) => setState(() => filter = v),
            options: const <List<String>>[
              <String>['active', 'الشغال'],
              <String>['new', 'الجديد'],
              <String>['done', 'المنتهي'],
              <String>['all', 'الكل'],
            ],
          ),
          const SizedBox(height: 12),
          if (loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 30),
              child: Column(
                children: <Widget>[
                  Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: kRed)),
                  const SizedBox(height: 10),
                  OutlinedButton(onPressed: _load, child: const Text('جرّب تاني')),
                ],
              ),
            )
          else if (_shown.isEmpty)
            const _OrdersEmpty('مفيش طلبات هنا دلوقتي.')
          else
            ..._shown.map((Map<String, dynamic> o) {
              final String? nx = nextOrderStatus((o['status'] ?? '').toString());
              return OrderCardBox(
                o: o,
                footer: nx == null
                    ? null
                    : Row(
                        children: <Widget>[
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(backgroundColor: kNavy),
                              onPressed: () => _setStatus(o, nx),
                              icon: const Icon(Icons.arrow_forward, size: 18),
                              label: Text('علّمه ${nextOrderLabel(nx)}'),
                            ),
                          ),
                        ],
                      ),
              );
            }),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- owner tab
class OwnerOrdersTab extends StatefulWidget {
  const OwnerOrdersTab({super.key});
  @override
  State<OwnerOrdersTab> createState() => _OwnerOrdersTabState();
}

class _OwnerOrdersTabState extends State<OwnerOrdersTab> {
  bool loading = true;
  String? error;
  List<Map<String, dynamic>> orders = <Map<String, dynamic>>[];
  String branch = '';
  String status = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final Map<String, dynamic> r = await Api.rpc('owner_orders_list', <String, dynamic>{
        'p_token': AppSession.token,
        'p_branch': branch.isEmpty ? null : branch,
        'p_status': status.isEmpty ? null : status,
        'p_limit': 120,
      });
      if (!mounted) return;
      final List<dynamic> raw = (r['orders'] as List<dynamic>?) ?? const <dynamic>[];
      setState(() {
        orders = raw.map((dynamic e) => (e as Map).cast<String, dynamic>()).toList();
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = errAr(e);
      });
    }
  }

  Future<void> _setStatus(Map<String, dynamic> o, String st) async {
    try {
      final Map<String, dynamic> r = await Api.rpc('owner_order_set_status', <String, dynamic>{
        'p_token': AppSession.token,
        'p_order_id': o['id'],
        'p_status': st,
      });
      if (r['ok'] != true) {
        if (mounted) showMsg(context, errAr(ApiException((r['error'] ?? 'error').toString())));
        return;
      }
      await _load();
    } catch (e) {
      if (mounted) showMsg(context, errAr(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: <Widget>[
          const Text('طلبات العملاء', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: kNavy)),
          const SizedBox(height: 10),
          _FilterChips(
            value: branch,
            onChanged: (String v) {
              branch = v;
              _load();
            },
            options: const <List<String>>[
              <String>['', 'الفرعين'],
              <String>['khosro', 'خسرو'],
              <String>['haidar', 'حيدر'],
            ],
          ),
          const SizedBox(height: 8),
          _FilterChips(
            value: status,
            onChanged: (String v) {
              status = v;
              _load();
            },
            options: const <List<String>>[
              <String>['', 'كل الحالات'],
              <String>['pending', 'جديد'],
              <String>['preparing', 'قيد التجهيز'],
              <String>['ready', 'اتجهز'],
              <String>['out_for_delivery', 'مع المندوب'],
              <String>['completed', 'تم التسليم'],
              <String>['cancelled', 'ملغي'],
            ],
          ),
          const SizedBox(height: 12),
          if (loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (error != null)
            Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: kRed))
          else if (orders.isEmpty)
            const _OrdersEmpty('مفيش طلبات بالفلتر ده.')
          else
            ...orders.map((Map<String, dynamic> o) => OrderCardBox(
                  o: o,
                  showBranch: true,
                  footer: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: PopupMenuButton<String>(
                      onSelected: (String v) => _setStatus(o, v),
                      itemBuilder: (BuildContext ctx) => const <PopupMenuEntry<String>>[
                        PopupMenuItem<String>(value: 'confirmed', child: Text('تم التأكيد')),
                        PopupMenuItem<String>(value: 'preparing', child: Text('قيد التجهيز')),
                        PopupMenuItem<String>(value: 'ready', child: Text('اتجهز')),
                        PopupMenuItem<String>(value: 'out_for_delivery', child: Text('خرج مع المندوب')),
                        PopupMenuItem<String>(value: 'completed', child: Text('تم التسليم')),
                        PopupMenuItem<String>(value: 'cancelled', child: Text('إلغاء الطلب')),
                      ],
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: kBeige,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: kLine),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(Icons.tune, size: 16, color: kNavy),
                            SizedBox(width: 6),
                            Text('تغيير الحالة', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: kNavy)),
                          ],
                        ),
                      ),
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}


class _MyProfileScreen extends StatelessWidget {
  const _MyProfileScreen();
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('ملفي')),
        body: const MyProfileTab(),
      );
}


// ============================================================
// push notifications (Firebase Cloud Messaging, shared project
// with the customer app: bmp-pharmacies)
// ============================================================
final ValueNotifier<int> kOrdersPing = ValueNotifier<int>(0);
final AudioPlayer _pushPlayer = AudioPlayer();

Future<void> bmpOrderPing() async {
  try {
    HapticFeedback.heavyImpact();
  } catch (_) {}
  try {
    await _pushPlayer.play(AssetSource('alert.wav'));
  } catch (_) {
    try {
      await SystemSound.play(SystemSoundType.alert);
    } catch (_) {}
  }
}

class StaffPush {
  static bool _started = false;

  static Future<void> start() async {
    if (_started) return;
    _started = true;
    try {
      await Firebase.initializeApp();
    } catch (_) {
      return; // no config / no play services: the app still works
    }
    try {
      await FirebaseMessaging.instance.requestPermission(alert: true, badge: true, sound: true);
    } catch (_) {}
    try {
      FirebaseMessaging.onMessage.listen((RemoteMessage m) {
        bmpOrderPing();
        kOrdersPing.value = kOrdersPing.value + 1;
      });
      FirebaseMessaging.instance.onTokenRefresh.listen((String _) => register());
    } catch (_) {}
    await register();
  }

  static Future<void> register() async {
    if (AppSession.token == null) return;
    try {
      final String? t = await FirebaseMessaging.instance.getToken();
      if (t == null || t.isEmpty) return;
      await Api.rpc('staff_register_device_token', <String, dynamic>{
        'p_token': AppSession.token,
        'p_fcm': t,
        'p_platform': 'android',
      });
    } catch (_) {}
  }
}

// ============================================================
// club card scanner (barcode payload = member number, BMP00000001)
// ============================================================
class CardScanScreen extends StatefulWidget {
  const CardScanScreen({super.key});
  @override
  State<CardScanScreen> createState() => _CardScanScreenState();
}

class _CardScanScreenState extends State<CardScanScreen> {
  final MobileScannerController controller = MobileScannerController();
  bool busy = false;
  String? note;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _onCode(String code) async {
    if (busy) return;
    final String v = code.trim();
    if (v.isEmpty) return;
    setState(() {
      busy = true;
      note = null;
    });
    try {
      await controller.stop();
    } catch (_) {}
    await _lookup(v);
  }

  Future<void> _lookup(String code) async {
    try {
      final Map<String, dynamic> r = await Api.rpc('staff_customer_lookup', <String, dynamic>{
        'p_token': AppSession.token,
        'p_code': code,
      });
      if (!mounted) return;
      if (r['ok'] != true) {
        setState(() {
          busy = false;
          note = r['error'] == 'empty' ? 'اكتب رقم الكارت.' : 'مفيش كارت بالرقم ده: $code';
        });
        try {
          await controller.start();
        } catch (_) {}
        return;
      }
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => CustomerFileScreen(data: r),
      ));
      if (!mounted) return;
      setState(() => busy = false);
      try {
        await controller.start();
      } catch (_) {}
    } catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        note = errAr(e);
      });
      try {
        await controller.start();
      } catch (_) {}
    }
  }

  Future<void> _manual() async {
    final TextEditingController c = TextEditingController();
    final String? v = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('رقم الكارت'),
        content: TextField(
          controller: c,
          autofocus: true,
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(hintText: 'BMP00000001'),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('بحث')),
        ],
      ),
    );
    if (v == null || v.isEmpty) return;
    setState(() => busy = true);
    try {
      await controller.stop();
    } catch (_) {}
    await _lookup(v);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNavy,
      appBar: AppBar(
        title: const Text('مسح كارت العميل'),
        actions: <Widget>[
          IconButton(onPressed: _manual, icon: const Icon(Icons.keyboard), tooltip: 'إدخال الرقم'),
        ],
      ),
      body: Stack(
        children: <Widget>[
          MobileScanner(
            controller: controller,
            onDetect: (BarcodeCapture capture) {
              for (final Barcode b in capture.barcodes) {
                final String? v = b.rawValue;
                if (v != null && v.trim().isNotEmpty) {
                  _onCode(v);
                  break;
                }
              }
            },
          ),
          IgnorePointer(
            child: Center(
              child: Container(
                width: 260,
                height: 170,
                decoration: BoxDecoration(
                  border: Border.all(color: kGold, width: 3),
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: Column(
              children: <Widget>[
                if (busy)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: CircularProgressIndicator(color: kGold),
                  ),
                if (note != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(note!, textAlign: TextAlign.center, style: const TextStyle(color: kRed)),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'وجّه الكاميرا على الباركود اللي على ضهر الكارت.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CustomerFileScreen extends StatelessWidget {
  const CustomerFileScreen({super.key, required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic> c = (data['customer'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
    final List<dynamic> orders = (data['orders'] as List<dynamic>?) ?? const <dynamic>[];
    final List<dynamic> scripts = (data['prescriptions'] as List<dynamic>?) ?? const <dynamic>[];
    final String phone = (c['phone'] ?? '').toString();
    final String tier = (c['tier'] ?? '').toString();
    final String card = (c['card_number'] ?? '').toString();
    final String meds = (c['monthly_medicines'] ?? '').toString();
    final String addr = (c['address'] ?? '').toString();
    final int stamps = (c['stamps'] as num?)?.toInt() ?? 0;
    final int ordersCount = (c['orders_count'] as num?)?.toInt() ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('ملف العميل')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
        children: <Widget>[
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text((c['name'] ?? 'عميل').toString(),
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: kNavy)),
                const SizedBox(height: 6),
                if (card.isNotEmpty)
                  Text('كارت: $card', style: const TextStyle(fontSize: 13, color: kGrey)),
                if (tier.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: kGold.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(20)),
                    child: Text('فئة $tier', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: kNavy)),
                  ),
                ],
                if (phone.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      const Icon(Icons.phone_outlined, size: 16, color: kGrey),
                      const SizedBox(width: 6),
                      Expanded(child: Text(phone, style: const TextStyle(fontSize: 14, color: kNavy))),
                      IconButton(
                        onPressed: () => callPhone(context, phone),
                        icon: const Icon(Icons.call, size: 18, color: kGreen),
                        tooltip: 'اتصال',
                      ),
                      IconButton(
                        onPressed: () => whatsappPhone(context, phone),
                        icon: const Icon(Icons.chat, size: 18, color: Color(0xFF25D366)),
                        tooltip: 'واتساب',
                      ),
                    ],
                  ),
                ],
                const Divider(height: 20),
                Row(
                  children: <Widget>[
                    _stat('الطلبات', '$ordersCount'),
                    _stat('الأختام', '$stamps'),
                    _stat('إجمالي الشراء', moneyAr(c['spent'])),
                  ],
                ),
                if (addr.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  Text('العنوان: $addr', style: const TextStyle(fontSize: 12.5, color: kNavy)),
                ],
                if (meds.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6),
                  Text('أدوية شهرية: $meds', style: const TextStyle(fontSize: 12.5, color: kNavy)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionTitle('آخر الطلبات'),
          if (orders.isEmpty)
            const CardBox(child: Text('مفيش طلبات لسه.', style: TextStyle(color: kGrey, fontSize: 13)))
          else
            ...orders.map((dynamic e) {
              final Map<String, dynamic> o = (e as Map).cast<String, dynamic>();
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: CardBox(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: <Widget>[
                      Text('#${o['order_number']}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: kNavy)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text('${o['branch'] ?? ''} · ${orderTimeAr(o['created_at'])}',
                            style: const TextStyle(fontSize: 12, color: kGrey)),
                      ),
                      Text(orderStatusAr((o['status'] ?? '').toString()),
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: orderStatusColor((o['status'] ?? '').toString()))),
                      const SizedBox(width: 8),
                      Text(moneyAr(o['total']), style: const TextStyle(fontSize: 12.5, color: kNavy)),
                    ],
                  ),
                ),
              );
            }),
          if (scripts.isNotEmpty) ...<Widget>[
            const SizedBox(height: 16),
            const SectionTitle('الروشتات'),
            ...scripts.map((dynamic e) {
              final Map<String, dynamic> p = (e as Map).cast<String, dynamic>();
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: CardBox(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: <Widget>[
                      Expanded(child: Text('روشتة ${orderTimeAr(p['created_at'])}', style: const TextStyle(fontSize: 12.5, color: kNavy))),
                      Text((p['status'] ?? '').toString(), style: const TextStyle(fontSize: 12, color: kGrey)),
                      if (p['quoted_total'] != null) ...<Widget>[
                        const SizedBox(width: 8),
                        Text(moneyAr(p['quoted_total']), style: const TextStyle(fontSize: 12.5, color: kNavy)),
                      ],
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _stat(String label, String value) => Expanded(
        child: Column(
          children: <Widget>[
            Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: kNavy)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11, color: kGrey)),
          ],
        ),
      );
}
