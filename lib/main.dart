import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:intl/intl.dart' as intl;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:workmanager/workmanager.dart';
import 'package:shared_preferences/shared_preferences.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

const String backgroundCheckTask = 'technoe_fix_status_check';

Future<void> initLocalNotifications() async {
  const AndroidInitializationSettings initAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');
  const InitializationSettings initSettings =
      InitializationSettings(android: initAndroid);
  await flutterLocalNotificationsPlugin.initialize(initSettings);

  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'technoe_fix_updates',
    'تحديثات صيانة Techno-E Fix',
    description: 'إشعارات انتقال مراحل الصيانة للزبائن',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  final androidPlugin = flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
  await androidPlugin?.createNotificationChannel(channel);
}

Future<void> requestNotificationPermissionFromUser() async {
  final androidPlugin = flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
  await androidPlugin?.requestNotificationsPermission();
}

Future<void> showSystemPushNotification({
  required int id,
  required String title,
  required String body,
}) async {
  const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
    'technoe_fix_updates',
    'تحديثات صيانة Techno-E Fix',
    channelDescription: 'إشعارات انتقال مراحل الصيانة للزبائن',
    importance: Importance.max,
    priority: Priority.high,
    playSound: true,
    enableVibration: true,
    icon: '@mipmap/ic_launcher',
  );
  const NotificationDetails platformDetails =
      NotificationDetails(android: androidDetails);
  await flutterLocalNotificationsPlugin.show(id, title, body, platformDetails);
}

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      WidgetsFlutterBinding.ensureInitialized();
      await Firebase.initializeApp();
      await initLocalNotifications();

      final prefs = await SharedPreferences.getInstance();
      final phone = prefs.getString('saved_customer_phone') ?? '';
      final isAr = prefs.getBool('saved_is_ar') ?? true;
      if (phone.isEmpty) return Future.value(true);

      final shownIds = (prefs.getStringList('shown_notif_ids') ?? []).toSet();

      final snap = await FirebaseFirestore.instance
          .collection('notifications')
          .where('customerPhone', isEqualTo: phone)
          .get();

      bool updated = false;
      for (var doc in snap.docs) {
        if (!shownIds.contains(doc.id)) {
          shownIds.add(doc.id);
          updated = true;
          final d = doc.data();
          final title = isAr
              ? (d['titleAr'] ?? 'تحديث حالة الصيانة')
              : (d['titleEn'] ?? 'Repair Update');
          final body = isAr ? (d['bodyAr'] ?? '') : (d['bodyEn'] ?? '');
          await showSystemPushNotification(
            id: doc.id.hashCode,
            title: title,
            body: body,
          );
        }
      }

      if (updated) {
        await prefs.setStringList('shown_notif_ids', shownIds.toList());
      }
    } catch (_) {}
    return Future.value(true);
  });
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await initLocalNotifications();
  await requestNotificationPermissionFromUser();
  await Workmanager().initialize(callbackDispatcher, isInDebugMode: false);
  runApp(const TechnoEFixApp());
}

class TechnoEFixApp extends StatefulWidget {
  const TechnoEFixApp({super.key});

  @override
  State<TechnoEFixApp> createState() => _TechnoEFixAppState();
}

class _TechnoEFixAppState extends State<TechnoEFixApp> {
  Locale _locale = const Locale('ar');

  void _toggleLanguage() async {
    setState(() {
      _locale =
          _locale.languageCode == 'ar' ? const Locale('en') : const Locale('ar');
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('saved_is_ar', _locale.languageCode == 'ar');
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Techno-E Fix',
      debugShowCheckedModeBanner: false,
      locale: _locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0D47A1)),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: AuthGate(
          onToggleLang: _toggleLanguage, isAr: _locale.languageCode == 'ar'),
    );
  }
}

class AppStrings {
  final bool isAr;
  AppStrings(this.isAr);

  String get appName => 'Techno-E Fix';
  String get login => isAr ? 'تسجيل الدخول' : 'Login';
  String get register => isAr ? 'حساب جديد' : 'Register';
  String get phone => isAr ? 'رقم الهاتف' : 'Phone Number';
  String get password => isAr ? 'كلمة المرور' : 'Password';
  String get fullName => isAr ? 'الاسم الكامل' : 'Full Name';
  String get adminDashboard => isAr ? 'لوحة تحكم المدير' : 'Admin Dashboard';
  String get activeTab => isAr ? 'النشطة' : 'Active';
  String get archiveTab => isAr ? 'الأرشيف' : 'Archive';
  String get contactsTab => isAr ? 'الجهات' : 'Contacts';
  String get trashTab => isAr ? 'المحذوفات' : 'Trash';
  String get myDevices => isAr ? 'أجهزتي قيد الصيانة' : 'Active Repairs';
  String get archive => isAr ? 'الأرشيف والضمان' : 'Archive & Warranty';
  String get addTicket => isAr ? 'استلام قطعة جديدة' : 'New Repair Ticket';
  String get scanQr => isAr ? 'مسح QR القطعة' : 'Scan Device QR';
  String get customerName => isAr ? 'اسم الزبون' : 'Customer Name';
  String get customerPhone => isAr ? 'هاتف الزبون' : 'Customer Phone';
  String get deviceType => isAr ? 'نوع الجهاز / الموديل' : 'Device Type / Model';
  String get serialNumber => isAr ? 'الرقم التسلسلي (Serial)' : 'Serial Number';
  String get problem => isAr ? 'وصف العطل' : 'Problem Description';
  String get techNotes => isAr ? 'تقرير الفحص الفني' : 'Technician Report';
  String get cost => isAr ? 'التكلفة' : 'Cost';
  String get warrantyDays => isAr ? 'مدة الضمان (بالأيام)' : 'Warranty (Days)';
  String get save => isAr ? 'حفظ' : 'Save';
  String get approve => isAr ? 'موافق على الصيانة' : 'Approve Repair';
  String get reject => isAr ? 'رفض الصيانة' : 'Reject Repair';
  String get addPhoto => isAr ? 'إضافة صورة للقطعة' : 'Add Device Photo';
  String get moveToTrash =>
      isAr ? 'حذف الطلب (مهلة 12 يوم)' : 'Delete (12-Day Grace)';
  String get restore => isAr ? 'استعادة' : 'Restore';
  String get deleteForever => isAr ? 'حذف نهائي' : 'Delete Forever';
  String get pickFromContacts =>
      isAr ? 'اختيار من الجهات المسجلة' : 'Pick from Saved Contacts';
  String get addContact => isAr ? 'إضافة جهة جديدة' : 'Add Contact';
  String get notificationsTitle => isAr ? 'الإشعارات' : 'Notifications';

  String statusText(String status) {
    switch (status) {
      case 'received':
        return isAr ? 'تم الاستلام في الورشة' : 'Received';
      case 'inspecting':
        return isAr ? 'قيد الفحص وتحديد العطل' : 'Inspecting';
      case 'waiting_approval':
        return isAr ? 'بانتظار موافقتك على التكلفة' : 'Waiting Approval';
      case 'repairing':
        return isAr ? 'جاري الصيانة' : 'Repairing';
      case 'ready':
        return isAr ? 'جاهز للتسليم' : 'Ready for Pickup';
      case 'delivered':
        return isAr ? 'تم التسليم (مؤرشف)' : 'Delivered (Archived)';
      case 'rejected':
        return isAr ? 'مرفوض من الزبون' : 'Rejected by Customer';
      default:
        return status;
    }
  }
}

class TechnoELogoWidget extends StatelessWidget {
  final double size;
  const TechnoELogoWidget({super.key, this.size = 96});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: const Color(0xFF0D47A1).withOpacity(0.2), width: 2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0D47A1).withOpacity(0.12),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: CustomPaint(
        painter: _TechnoELogoPainter(),
      ),
    );
  }
}

class _TechnoELogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final primaryPaint = Paint()
      ..color = const Color(0xFF0D47A1)
      ..strokeWidth = w * 0.085
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final accentPaint = Paint()
      ..color = const Color(0xFF00ACC1)
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(w * 0.62, h * 0.25);
    path.lineTo(w * 0.30, h * 0.25);
    path.lineTo(w * 0.30, h * 0.75);
    path.lineTo(w * 0.62, h * 0.75);
    canvas.drawPath(path, primaryPaint);

    canvas.drawLine(
      Offset(w * 0.30, h * 0.50),
      Offset(w * 0.54, h * 0.50),
      primaryPaint,
    );

    canvas.drawCircle(Offset(w * 0.65, h * 0.25), w * 0.055, accentPaint);
    canvas.drawCircle(Offset(w * 0.57, h * 0.50), w * 0.055, accentPaint);
    canvas.drawCircle(Offset(w * 0.65, h * 0.75), w * 0.055, accentPaint);

    final boltPath = Path();
    boltPath.moveTo(w * 0.76, h * 0.34);
    boltPath.lineTo(w * 0.68, h * 0.50);
    boltPath.lineTo(w * 0.75, h * 0.50);
    boltPath.lineTo(w * 0.70, h * 0.66);
    boltPath.lineTo(w * 0.82, h * 0.47);
    boltPath.lineTo(w * 0.75, h * 0.47);
    boltPath.close();
    canvas.drawPath(boltPath, accentPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class AuthGate extends StatelessWidget {
  final VoidCallback onToggleLang;
  final bool isAr;
  const AuthGate({super.key, required this.onToggleLang, required this.isAr});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        if (!snapshot.hasData) {
          return AuthScreen(onToggleLang: onToggleLang, isAr: isAr);
        }
        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance
              .collection('users')
              .doc(snapshot.data!.uid)
              .get(),
          builder: (context, userSnap) {
            if (!userSnap.hasData) {
              return const Scaffold(
                  body: Center(child: CircularProgressIndicator()));
            }
            final data = userSnap.data!.data() as Map<String, dynamic>? ?? {};
            final role = data['role'] ?? 'customer';
            final phone = data['phone'] ?? '';
            if (role == 'admin') {
              return AdminHomeScreen(
                  onToggleLang: onToggleLang, isAr: isAr);
            } else {
              return CustomerHomeScreen(
                customerPhone: phone,
                onToggleLang: onToggleLang,
                isAr: isAr,
              );
            }
          },
        );
      },
    );
  }
}

class AuthScreen extends StatefulWidget {
  final VoidCallback onToggleLang;
  final bool isAr;
  const AuthScreen({super.key, required this.onToggleLang, required this.isAr});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  bool _isLogin = true;
  bool _loading = false;

  Future<void> _submit() async {
    final phone = _phoneCtrl.text.trim();
    final pass = _passCtrl.text.trim();
    final name = _nameCtrl.text.trim();
    if (phone.isEmpty || pass.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(widget.isAr
                ? 'أدخل رقم الهاتف وكلمة مرور (6 أحرف على الأقل)'
                : 'Enter phone and 6+ char password')),
      );
      return;
    }

    setState(() => _loading = true);
    final fakeEmail = '$phone@technoe.app';

    try {
      await requestNotificationPermissionFromUser();
      if (_isLogin) {
        await FirebaseAuth.instance
            .signInWithEmailAndPassword(email: fakeEmail, password: pass);
      } else {
        final cred = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(email: fakeEmail, password: pass);
        final isAdmin = phone == '0992668807';
        await FirebaseFirestore.instance
            .collection('users')
            .doc(cred.user!.uid)
            .set({
          'name': name.isEmpty ? phone : name,
          'phone': phone,
          'role': isAdmin ? 'admin' : 'customer',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(widget.isAr);
    return Scaffold(
      appBar: AppBar(
        title:
            Text(s.appName, style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          TextButton(
            onPressed: widget.onToggleLang,
            child: Text(widget.isAr ? 'EN' : 'عربي',
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Card(
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const TechnoELogoWidget(),
                  const SizedBox(height: 14),
                  const Text(
                    'Techno-E Fix',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: Color(0xFF0D47A1),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(_isLogin ? s.login : s.register,
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 20),
                  if (!_isLogin) ...[
                    TextField(
                        controller: _nameCtrl,
                        decoration: InputDecoration(
                            labelText: s.fullName,
                            border: const OutlineInputBorder())),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                        labelText: s.phone, border: const OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                        labelText: s.password,
                        border: const OutlineInputBorder()),
                  ),
                  const SizedBox(height: 20),
                  _loading
                      ? const CircularProgressIndicator()
                      : SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _submit,
                            child: Text(_isLogin ? s.login : s.register),
                          ),
                        ),
                  TextButton(
                    onPressed: () => setState(() => _isLogin = !_isLogin),
                    child: Text(_isLogin
                        ? (widget.isAr
                            ? 'ليس لديك حساب؟ أنشئ حساباً جديداً'
                            : 'No account? Register now')
                        : (widget.isAr
                            ? 'لديك حساب بالفعل؟ سجل الدخول'
                            : 'Have an account? Login')),
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AdminHomeScreen extends StatefulWidget {
  final VoidCallback onToggleLang;
  final bool isAr;
  const AdminHomeScreen(
      {super.key, required this.onToggleLang, required this.isAr});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _tabIndex = 0; // 0: النشطة، 1: الأرشيف، 2: الجهات، 3: المحذوفات
  String _contactSearch = '';

  Future<void> _moveToTrash(String docId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.isAr ? 'نقل إلى المحذوفات' : 'Move to Trash'),
        content: Text(widget.isAr
            ? 'سيتم نقل الطلب إلى قسم المحذوفات لمدة 12 يوماً قبل حذفه نهائياً. يمكنك استعادته خلال هذه المهلة.'
            : 'This ticket will stay in Trash for 12 days before permanent deletion.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(widget.isAr ? 'إلغاء' : 'Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(widget.isAr ? 'حذف' : 'Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirebaseFirestore.instance.collection('tickets').doc(docId).update({
        'isDeleted': true,
        'deletedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> _restoreTicket(String docId) async {
    await FirebaseFirestore.instance.collection('tickets').doc(docId).update({
      'isDeleted': false,
      'deletedAt': FieldValue.delete(),
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                widget.isAr ? 'تمت استعادة الطلب بنجاح' : 'Ticket restored')),
      );
    }
  }

  Future<void> _deleteForever(String docId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.isAr ? 'حذف نهائي' : 'Delete Forever'),
        content: Text(widget.isAr
            ? 'هل أنت متأكد؟ لا يمكن التراجع عن الحذف النهائي.'
            : 'Are you sure? This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(widget.isAr ? 'إلغاء' : 'Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade900),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(widget.isAr ? 'حذف نهائي' : 'Delete Permanently'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirebaseFirestore.instance.collection('tickets').doc(docId).delete();
    }
  }

  Future<void> _showAddEditContactDialog(
      {String? docId, Map<String, dynamic>? existing}) async {
    final nameCtrl = TextEditingController(text: existing?['name'] ?? '');
    final phoneCtrl = TextEditingController(text: existing?['phone'] ?? '');
    final deviceCtrl =
        TextEditingController(text: existing?['defaultDevice'] ?? '');
    final notesCtrl = TextEditingController(text: existing?['notes'] ?? '');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(docId == null
            ? (widget.isAr ? 'إضافة جهة جديدة' : 'Add New Contact')
            : (widget.isAr ? 'تعديل بيانات الجهة' : 'Edit Contact')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: widget.isAr ? 'اسم الزبون *' : 'Customer Name *',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: widget.isAr ? 'رقم الهاتف *' : 'Phone Number *',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: deviceCtrl,
                decoration: InputDecoration(
                  labelText: widget.isAr
                      ? 'الجهاز المعتاد (اختياري)'
                      : 'Usual Device (Optional)',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                decoration: InputDecoration(
                  labelText:
                      widget.isAr ? 'ملاحظات عن الزبون' : 'Customer Notes',
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(widget.isAr ? 'إلغاء' : 'Cancel')),
          FilledButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              final phone = phoneCtrl.text.trim();
              if (name.isEmpty || phone.isEmpty) return;
              final id = docId ?? phone;
              await FirebaseFirestore.instance
                  .collection('contacts')
                  .doc(id)
                  .set({
                'name': name,
                'phone': phone,
                'defaultDevice': deviceCtrl.text.trim(),
                'notes': notesCtrl.text.trim(),
                'updatedAt': FieldValue.serverTimestamp(),
              }, SetOptions(merge: true));
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(widget.isAr ? 'حفظ الجهة' : 'Save Contact'),
          ),
        ],
      ),
    );
  }

  Widget _buildContactsBody(AppStrings s) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            onChanged: (v) =>
                setState(() => _contactSearch = v.trim().toLowerCase()),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: widget.isAr
                  ? 'ابحث بالاسم أو رقم الهاتف...'
                  : 'Search by name or phone...',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('contacts')
                .orderBy('name')
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = snapshot.data!.docs.where((doc) {
                final d = doc.data() as Map<String, dynamic>;
                final name = (d['name'] ?? '').toString().toLowerCase();
                final phone = (d['phone'] ?? '').toString().toLowerCase();
                return _contactSearch.isEmpty ||
                    name.contains(_contactSearch) ||
                    phone.contains(_contactSearch);
              }).toList();

              if (docs.isEmpty) {
                return Center(
                  child: Text(
                    widget.isAr
                        ? 'لا توجد جهات مسجلة بعد. اضغط + لإضافة زبون.'
                        : 'No contacts saved yet.',
                    style: const TextStyle(color: Colors.grey),
                  ),
                );
              }

              return ListView.builder(
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final d = doc.data() as Map<String, dynamic>;
                  return Card(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            const Color(0xFF0D47A1).withOpacity(0.12),
                        child: Text(
                          (d['name'] ?? '?').toString().isNotEmpty
                              ? (d['name'] ?? '?').toString()[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0D47A1)),
                        ),
                      ),
                      title: Text(d['name'] ?? '',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                        '${d['phone'] ?? ''}${(d['defaultDevice'] ?? '').toString().isNotEmpty ? ' • ${d['defaultDevice']}' : ''}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.add_circle,
                                color: Colors.green),
                            tooltip: widget.isAr
                                ? 'استلام قطعة جديدة لهذا الزبون'
                                : 'New Ticket for Contact',
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AddEditTicketScreen(
                                  isAr: widget.isAr,
                                  prefillContact: d,
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _showAddEditContactDialog(
                                docId: doc.id, existing: d),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.red),
                            onPressed: () => FirebaseFirestore.instance
                                .collection('contacts')
                                .doc(doc.id)
                                .delete(),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(widget.isAr);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.adminDashboard),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: s.scanQr,
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => QrScannerScreen(isAr: widget.isAr))),
          ),
          TextButton(
              onPressed: widget.onToggleLang,
              child: Text(widget.isAr ? 'EN' : 'عربي')),
          IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () => FirebaseAuth.instance.signOut()),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.build_circle_outlined),
              selectedIcon: const Icon(Icons.build_circle),
              label: s.activeTab),
          NavigationDestination(
              icon: const Icon(Icons.inventory_2_outlined),
              selectedIcon: const Icon(Icons.inventory_2),
              label: s.archiveTab),
          NavigationDestination(
              icon: const Icon(Icons.contacts_outlined),
              selectedIcon: const Icon(Icons.contacts),
              label: s.contactsTab),
          NavigationDestination(
              icon: const Icon(Icons.delete_outline),
              selectedIcon: const Icon(Icons.delete),
              label: s.trashTab),
        ],
      ),
      floatingActionButton: _tabIndex == 0
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => AddEditTicketScreen(isAr: widget.isAr))),
              icon: const Icon(Icons.add),
              label: Text(s.addTicket),
            )
          : (_tabIndex == 2
              ? FloatingActionButton.extended(
                  onPressed: () => _showAddEditContactDialog(),
                  icon: const Icon(Icons.person_add),
                  label: Text(s.addContact),
                )
              : null),
      body: _tabIndex == 2
          ? _buildContactsBody(s)
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('tickets')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final allDocs = snapshot.data!.docs;

                int activeCount = 0;
                int archivedCount = 0;
                double totalRevenue = 0;

                final List<QueryDocumentSnapshot> activeDocs = [];
                final List<QueryDocumentSnapshot> archivedDocs = [];
                final List<QueryDocumentSnapshot> trashDocs = [];

                for (var doc in allDocs) {
                  final d = doc.data() as Map<String, dynamic>;
                  final isDeleted = d['isDeleted'] == true;
                  final status = d['status'] ?? '';

                  if (isDeleted) {
                    final deletedAt = (d['deletedAt'] as Timestamp?)?.toDate();
                    if (deletedAt != null) {
                      final elapsedDays =
                          DateTime.now().difference(deletedAt).inDays;
                      if (elapsedDays >= 12) {
                        FirebaseFirestore.instance
                            .collection('tickets')
                            .doc(doc.id)
                            .delete();
                        continue;
                      }
                    }
                    trashDocs.add(doc);
                  } else {
                    if (status == 'delivered' || status == 'rejected') {
                      archivedCount++;
                      archivedDocs.add(doc);
                      if (status == 'delivered') {
                        totalRevenue += (d['costAmount'] ?? 0).toDouble();
                      }
                    } else {
                      activeCount++;
                      activeDocs.add(doc);
                    }
                  }
                }

                final currentList = _tabIndex == 0
                    ? activeDocs
                    : (_tabIndex == 1 ? archivedDocs : trashDocs);

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          _statCard(widget.isAr ? 'قيد العمل' : 'Active',
                              '$activeCount', Colors.blue),
                          const SizedBox(width: 8),
                          _statCard(widget.isAr ? 'الأرشيف' : 'Archived',
                              '$archivedCount', Colors.purple),
                          const SizedBox(width: 8),
                          _statCard(
                              widget.isAr ? 'الدخل المنجز' : 'Revenue',
                              intl.NumberFormat.compact().format(totalRevenue),
                              Colors.green),
                        ],
                      ),
                    ),
                    if (_tabIndex == 3 && trashDocs.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.red.shade300),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.auto_delete,
                                color: Colors.red, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                widget.isAr
                                    ? 'تُحذف الطلبات هنا نهائياً وتلقائياً بعد مرور 12 يوماً من حذفها.'
                                    : 'Tickets here are permanently deleted after 12 days.',
                                style: TextStyle(
                                    fontSize: 12, color: Colors.red.shade900),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: currentList.isEmpty
                          ? Center(
                              child: Text(
                                _tabIndex == 0
                                    ? (widget.isAr
                                        ? 'لا توجد طلبات نشطة حالياً'
                                        : 'No active tickets')
                                    : (_tabIndex == 1
                                        ? (widget.isAr
                                            ? 'الأرشيف فارغ'
                                            : 'Archive is empty')
                                        : (widget.isAr
                                            ? 'سلة المحذوفات فارغة'
                                            : 'Trash is empty')),
                                style: const TextStyle(color: Colors.grey),
                              ),
                            )
                          : ListView.builder(
                              itemCount: currentList.length,
                              itemBuilder: (context, index) {
                                final doc = currentList[index];
                                final data =
                                    doc.data() as Map<String, dynamic>;

                                if (_tabIndex == 3) {
                                  final deletedAt =
                                      (data['deletedAt'] as Timestamp?)
                                              ?.toDate() ??
                                          DateTime.now();
                                  final daysLeft = (12 -
                                          DateTime.now()
                                              .difference(deletedAt)
                                              .inDays)
                                      .clamp(0, 12);
                                  return Card(
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    color:
                                        Colors.red.shade50.withOpacity(0.4),
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  '${data['deviceType']} - ${data['customerName']}',
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 15),
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: Colors.red.shade100,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Text(
                                                  widget.isAr
                                                      ? 'متبقي $daysLeft يوم'
                                                      : '$daysLeft days left',
                                                  style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color:
                                                          Colors.red.shade900),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                              'ID: ${data['ticketCode']} | ${data['customerPhone'] ?? ''}'),
                                          const SizedBox(height: 8),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.end,
                                            children: [
                                              OutlinedButton.icon(
                                                onPressed: () =>
                                                    _restoreTicket(doc.id),
                                                icon: const Icon(Icons.restore,
                                                    size: 18),
                                                label: Text(s.restore),
                                              ),
                                              const SizedBox(width: 8),
                                              TextButton.icon(
                                                style: TextButton.styleFrom(
                                                    foregroundColor:
                                                        Colors.red.shade800),
                                                onPressed: () =>
                                                    _deleteForever(doc.id),
                                                icon: const Icon(
                                                    Icons.delete_forever,
                                                    size: 18),
                                                label: Text(s.deleteForever),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }

                                return Card(
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                        child: Text(data['ticketCode']
                                                ?.toString()
                                                .split('-')
                                                .last ??
                                            '#')),
                                    title: Text(
                                        '${data['deviceType']} - ${data['customerName']}'),
                                    subtitle: Text(
                                        '${s.statusText(data['status'] ?? '')} | ${data['costAmount'] ?? 0} ${data['currency'] ?? 'SYP'}'),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline,
                                              color: Colors.red),
                                          tooltip: s.moveToTrash,
                                          onPressed: () =>
                                              _moveToTrash(doc.id),
                                        ),
                                        const Icon(Icons.edit),
                                      ],
                                    ),
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) => AddEditTicketScreen(
                                              isAr: widget.isAr,
                                              ticketId: doc.id,
                                              existingData: data)),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _statCard(String title, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color)),
        child: Column(
          children: [
            Text(value,
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            Text(title,
                style: const TextStyle(fontSize: 12),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class AddEditTicketScreen extends StatefulWidget {
  final bool isAr;
  final String? ticketId;
  final Map<String, dynamic>? existingData;
  final Map<String, dynamic>? prefillContact;
  const AddEditTicketScreen(
      {super.key,
      required this.isAr,
      this.ticketId,
      this.existingData,
      this.prefillContact});

  @override
  State<AddEditTicketScreen> createState() => _AddEditTicketScreenState();
}

class _AddEditTicketScreenState extends State<AddEditTicketScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _deviceCtrl = TextEditingController();
  final _serialCtrl = TextEditingController();
  final _problemCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _costCtrl = TextEditingController();
  final _warrantyCtrl = TextEditingController(text: '30');

  String _status = 'received';
  String _currency = 'SYP';
  List<String> _images = [];
  bool _saving = false;
  bool _saveToContacts = true;

  @override
  void initState() {
    super.initState();
    if (widget.existingData != null) {
      final d = widget.existingData!;
      _nameCtrl.text = d['customerName'] ?? '';
      _phoneCtrl.text = d['customerPhone'] ?? '';
      _deviceCtrl.text = d['deviceType'] ?? '';
      _serialCtrl.text = d['serialNumber'] ?? '';
      _problemCtrl.text = d['problemDescription'] ?? '';
      _notesCtrl.text = d['technicianNotes'] ?? '';
      _costCtrl.text = (d['costAmount'] ?? 0).toString();
      _warrantyCtrl.text = (d['warrantyDays'] ?? 30).toString();
      _status = d['status'] ?? 'received';
      _currency = d['currency'] ?? 'SYP';
      _images = List<String>.from(d['images'] ?? []);
    } else if (widget.prefillContact != null) {
      final c = widget.prefillContact!;
      _nameCtrl.text = c['name'] ?? '';
      _phoneCtrl.text = c['phone'] ?? '';
      _deviceCtrl.text = c['defaultDevice'] ?? '';
    }
  }

  Future<void> _openContactPicker() async {
    String query = '';
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.9,
          builder: (_, scrollCtrl) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  autofocus: true,
                  onChanged: (v) =>
                      setModalState(() => query = v.trim().toLowerCase()),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: widget.isAr
                        ? 'اكتب اسم الزبون أو رقمه...'
                        : 'Type customer name or phone...',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('contacts')
                      .orderBy('name')
                      .snapshots(),
                  builder: (context, snap) {
                    if (!snap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final list = snap.data!.docs.where((doc) {
                      final d = doc.data() as Map<String, dynamic>;
                      final n = (d['name'] ?? '').toString().toLowerCase();
                      final p = (d['phone'] ?? '').toString().toLowerCase();
                      return query.isEmpty ||
                          n.contains(query) ||
                          p.contains(query);
                    }).toList();

                    if (list.isEmpty) {
                      return Center(
                        child: Text(widget.isAr
                            ? 'لا توجد جهات مطابقة'
                            : 'No matching contacts'),
                      );
                    }

                    return ListView.builder(
                      controller: scrollCtrl,
                      itemCount: list.length,
                      itemBuilder: (_, i) {
                        final d = list[i].data() as Map<String, dynamic>;
                        return ListTile(
                          leading:
                              const CircleAvatar(child: Icon(Icons.person)),
                          title: Text(d['name'] ?? '',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(
                              '${d['phone'] ?? ''}${(d['defaultDevice'] ?? '').toString().isNotEmpty ? ' • ${d['defaultDevice']}' : ''}'),
                          onTap: () {
                            setState(() {
                              _nameCtrl.text = d['name'] ?? '';
                              _phoneCtrl.text = d['phone'] ?? '';
                              if (_deviceCtrl.text.trim().isEmpty &&
                                  (d['defaultDevice'] ?? '')
                                      .toString()
                                      .isNotEmpty) {
                                _deviceCtrl.text = d['defaultDevice'] ?? '';
                              }
                            });
                            Navigator.pop(ctx);
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickAndEncodeImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 700,
      maxHeight: 700,
      imageQuality: 45,
    );
    if (picked == null) return;

    setState(() => _saving = true);
    try {
      final bytes = await File(picked.path).readAsBytes();
      final base64Str = base64Encode(bytes);
      setState(() => _images.add(base64Str));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveTicket() async {
    final custName = _nameCtrl.text.trim();
    final custPhone = _phoneCtrl.text.trim();
    final devType = _deviceCtrl.text.trim();
    if (custName.isEmpty || custPhone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(widget.isAr
                ? 'أدخل اسم الزبون ورقم هاتفه'
                : 'Enter customer name and phone')),
      );
      return;
    }

    setState(() => _saving = true);
    final code = widget.ticketId ??
        'TKT-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    final oldStatus = widget.existingData?['status'];
    final isNewTicket = widget.ticketId == null;
    final statusChanged = !isNewTicket && oldStatus != _status;

    final data = {
      'ticketCode': code,
      'customerName': custName,
      'customerPhone': custPhone,
      'deviceType': devType,
      'serialNumber': _serialCtrl.text.trim(),
      'problemDescription': _problemCtrl.text.trim(),
      'technicianNotes': _notesCtrl.text.trim(),
      'costAmount': double.tryParse(_costCtrl.text.trim()) ?? 0,
      'currency': _currency,
      'status': _status,
      'warrantyDays': int.tryParse(_warrantyCtrl.text.trim()) ?? 0,
      'images': _images,
      'isDeleted': widget.existingData?['isDeleted'] ?? false,
      'updatedAt': FieldValue.serverTimestamp(),
      if (_status == 'delivered' && widget.existingData?['deliveredAt'] == null)
        'deliveredAt': FieldValue.serverTimestamp(),
      if (isNewTicket) 'createdAt': FieldValue.serverTimestamp(),
    };

    try {
      await FirebaseFirestore.instance
          .collection('tickets')
          .doc(code)
          .set(data, SetOptions(merge: true));

      if (_saveToContacts && custPhone.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('contacts')
            .doc(custPhone)
            .set({
          'name': custName,
          'phone': custPhone,
          if (devType.isNotEmpty) 'defaultDevice': devType,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      if (isNewTicket || statusChanged) {
        final sAr = AppStrings(true);
        final sEn = AppStrings(false);
        await FirebaseFirestore.instance.collection('notifications').add({
          'customerPhone': custPhone,
          'ticketCode': code,
          'deviceType': devType,
          'status': _status,
          'titleAr': isNewTicket
              ? 'Techno-E Fix: تم استلام جهازك'
              : 'Techno-E Fix: تحديث حالة الصيانة',
          'bodyAr':
              '${devType.isEmpty ? code : devType}: ${sAr.statusText(_status)}',
          'titleEn': isNewTicket
              ? 'Techno-E Fix: Device Received'
              : 'Techno-E Fix: Status Update',
          'bodyEn':
              '${devType.isEmpty ? code : devType}: ${sEn.statusText(_status)}',
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Save error: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteFromEditor() async {
    if (widget.ticketId == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.isAr ? 'نقل إلى المحذوفات' : 'Move to Trash'),
        content: Text(widget.isAr
            ? 'سيتم نقل الطلب إلى المحذوفات لمدة 12 يوماً قبل الحذف النهائي.'
            : 'Ticket will remain in Trash for 12 days before permanent deletion.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(widget.isAr ? 'إلغاء' : 'Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(widget.isAr ? 'حذف' : 'Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirebaseFirestore.instance
          .collection('tickets')
          .doc(widget.ticketId)
          .update({
        'isDeleted': true,
        'deletedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(widget.isAr);
    final statuses = [
      'received',
      'inspecting',
      'waiting_approval',
      'repairing',
      'ready',
      'delivered',
      'rejected'
    ];
    final quickDevices = widget.isAr
        ? [
            'إنفرتر طاقة',
            'بطارية ليثيوم',
            'دارة BMS',
            'جهاز إلكتروني',
            'بلاي ستيشن'
          ]
        : [
            'Solar Inverter',
            'Lithium Battery',
            'BMS Board',
            'Electronics',
            'PlayStation'
          ];

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.ticketId ?? s.addTicket),
        actions: [
          if (widget.ticketId != null)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              tooltip: s.moveToTrash,
              onPressed: _deleteFromEditor,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.ticketId == null) ...[
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: _openContactPicker,
                  icon: const Icon(Icons.contacts),
                  label: Text(s.pickFromContacts),
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                    labelText: s.customerName,
                    border: const OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                    labelText: s.customerPhone,
                    border: const OutlineInputBorder())),
            if (widget.ticketId == null)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _saveToContacts,
                onChanged: (v) => setState(() => _saveToContacts = v ?? true),
                title: Text(
                  widget.isAr
                      ? 'حفظ الزبون في الجهات للمرات القادمة'
                      : 'Save customer to Contacts for next visits',
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              children: quickDevices
                  .map((item) => ActionChip(
                        label: Text(item, style: const TextStyle(fontSize: 12)),
                        onPressed: () =>
                            setState(() => _deviceCtrl.text = item),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 6),
            TextField(
                controller: _deviceCtrl,
                decoration: InputDecoration(
                    labelText: s.deviceType,
                    border: const OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(
                controller: _serialCtrl,
                decoration: InputDecoration(
                    labelText: s.serialNumber,
                    border: const OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(
                controller: _problemCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                    labelText: s.problem, border: const OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                    labelText: s.techNotes,
                    border: const OutlineInputBorder())),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                      controller: _costCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                          labelText: s.cost,
                          border: const OutlineInputBorder())),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _currency,
                    items: const [
                      DropdownMenuItem(value: 'SYP', child: Text('SYP')),
                      DropdownMenuItem(value: 'USD', child: Text('USD'))
                    ],
                    onChanged: (v) => setState(() => _currency = v!),
                    decoration:
                        const InputDecoration(border: OutlineInputBorder()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _status,
              items: statuses
                  .map((st) => DropdownMenuItem(
                      value: st, child: Text(s.statusText(st))))
                  .toList(),
              onChanged: (v) => setState(() => _status = v!),
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            TextField(
                controller: _warrantyCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                    labelText: s.warrantyDays,
                    border: const OutlineInputBorder())),
            const SizedBox(height: 12),
            Center(
              child: OutlinedButton.icon(
                  onPressed: _pickAndEncodeImage,
                  icon: const Icon(Icons.camera_alt),
                  label: Text(s.addPhoto)),
            ),
            if (_images.isNotEmpty)
              SizedBox(
                height: 90,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: _images
                      .map((b64) => Padding(
                            padding: const EdgeInsets.all(4),
                            child: Image.memory(base64Decode(b64),
                                fit: BoxFit.cover),
                          ))
                      .toList(),
                ),
              ),
            const SizedBox(height: 20),
            _saving
                ? const Center(child: CircularProgressIndicator())
                : SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                        onPressed: _saveTicket, child: Text(s.save))),
            if (widget.ticketId != null) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                  onPressed: _deleteFromEditor,
                  icon: const Icon(Icons.delete_outline),
                  label: Text(s.moveToTrash),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class QrScannerScreen extends StatelessWidget {
  final bool isAr;
  const QrScannerScreen({super.key, required this.isAr});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(isAr ? 'امسح رمز القطعة' : 'Scan Ticket QR')),
      body: MobileScanner(
        onDetect: (capture) async {
          final code = capture.barcodes.first.rawValue;
          if (code != null) {
            final doc = await FirebaseFirestore.instance
                .collection('tickets')
                .doc(code)
                .get();
            if (doc.exists && context.mounted) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => AddEditTicketScreen(
                      isAr: isAr, ticketId: doc.id, existingData: doc.data()),
                ),
              );
            }
          }
        },
      ),
    );
  }
}

class CustomerHomeScreen extends StatefulWidget {
  final String customerPhone;
  final VoidCallback onToggleLang;
  final bool isAr;
  const CustomerHomeScreen(
      {super.key,
      required this.customerPhone,
      required this.onToggleLang,
      required this.isAr});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  int _tabIndex = 0;
  StreamSubscription<QuerySnapshot>? _notifSub;
  final Set<String> _shownNotifIds = {};
  bool _initialSnapshotHandled = false;

  @override
  void initState() {
    super.initState();
    _setupCustomerBackgroundAndNotifications();
  }

  Future<void> _setupCustomerBackgroundAndNotifications() async {
    await requestNotificationPermissionFromUser();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_customer_phone', widget.customerPhone);
    await prefs.setBool('saved_is_ar', widget.isAr);

    final savedIds = prefs.getStringList('shown_notif_ids') ?? [];
    _shownNotifIds.addAll(savedIds);

    await Workmanager().registerPeriodicTask(
      'technoe_periodic_notif_${widget.customerPhone}',
      backgroundCheckTask,
      frequency: const Duration(minutes: 15),
      existingWorkPolicy: ExistingWorkPolicy.replace,
      constraints: Constraints(networkType: NetworkType.connected),
    );

    _notifSub = FirebaseFirestore.instance
        .collection('notifications')
        .where('customerPhone', isEqualTo: widget.customerPhone)
        .snapshots()
        .listen((snapshot) async {
      if (!_initialSnapshotHandled) {
        bool changed = false;
        for (var doc in snapshot.docs) {
          if (!_shownNotifIds.contains(doc.id)) {
            _shownNotifIds.add(doc.id);
            changed = true;
            final d = doc.data();
            if (d['isRead'] != true) {
              final title = widget.isAr
                  ? (d['titleAr'] ?? 'تحديث جديد')
                  : (d['titleEn'] ?? 'Status Update');
              final body =
                  widget.isAr ? (d['bodyAr'] ?? '') : (d['bodyEn'] ?? '');
              await showSystemPushNotification(
                id: doc.id.hashCode,
                title: title,
                body: body,
              );
            }
          }
        }
        if (changed) {
          await prefs.setStringList('shown_notif_ids', _shownNotifIds.toList());
        }
        _initialSnapshotHandled = true;
        return;
      }

      for (var change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added &&
            !_shownNotifIds.contains(change.doc.id)) {
          _shownNotifIds.add(change.doc.id);
          await prefs.setStringList('shown_notif_ids', _shownNotifIds.toList());

          final d = change.doc.data() as Map<String, dynamic>? ?? {};
          final title = widget.isAr
              ? (d['titleAr'] ?? 'تحديث جديد')
              : (d['titleEn'] ?? 'Status Update');
          final body = widget.isAr ? (d['bodyAr'] ?? '') : (d['bodyEn'] ?? '');

          // 1. إشعار خارجي في شريط إشعارات الهاتف (System Push Notification)
          await showSystemPushNotification(
            id: change.doc.id.hashCode,
            title: title,
            body: body,
          );

          // 2. تنبيه فوري داخل التطبيق أيضاً
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                behavior: SnackBarBehavior.floating,
                backgroundColor: const Color(0xFF0D47A1),
                duration: const Duration(seconds: 5),
                content: Row(
                  children: [
                    const Icon(Icons.notifications_active, color: Colors.white),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white)),
                          Text(body,
                              style: const TextStyle(color: Colors.white)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    super.dispose();
  }

  void _openNotificationsSheet(List<QueryDocumentSnapshot> notifs) {
    for (var doc in notifs) {
      final d = doc.data() as Map<String, dynamic>;
      if (d['isRead'] != true) {
        FirebaseFirestore.instance
            .collection('notifications')
            .doc(doc.id)
            .update({'isRead': true});
      }
    }

    showModalBottomSheet(
      context: context,
      builder: (_) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              widget.isAr ? 'سجل إشعارات الصيانة' : 'Repair Notifications',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: notifs.isEmpty
                ? Center(
                    child: Text(widget.isAr
                        ? 'لا توجد إشعارات حالياً'
                        : 'No notifications yet'))
                : ListView.builder(
                    itemCount: notifs.length,
                    itemBuilder: (_, i) {
                      final d = notifs[i].data() as Map<String, dynamic>;
                      final title = widget.isAr
                          ? (d['titleAr'] ?? '')
                          : (d['titleEn'] ?? '');
                      final body = widget.isAr
                          ? (d['bodyAr'] ?? '')
                          : (d['bodyEn'] ?? '');
                      final ts = (d['createdAt'] as Timestamp?)?.toDate();
                      final timeStr = ts != null
                          ? intl.DateFormat('MM/dd HH:mm').format(ts)
                          : '';
                      return ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFF0D47A1),
                          child: Icon(Icons.notifications,
                              color: Colors.white, size: 20),
                        ),
                        title: Text(title,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(body),
                        trailing: Text(timeStr,
                            style: const TextStyle(
                                fontSize: 11, color: Colors.grey)),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(widget.isAr);
    return Scaffold(
      appBar: AppBar(
        title:
            Text(s.appName, style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('notifications')
                .where('customerPhone', isEqualTo: widget.customerPhone)
                .snapshots(),
            builder: (context, snap) {
              final docs = snap.data?.docs ?? [];
              docs.sort((a, b) {
                final tA = ((a.data() as Map<String, dynamic>)['createdAt']
                            as Timestamp?)
                        ?.millisecondsSinceEpoch ??
                    0;
                final tB = ((b.data() as Map<String, dynamic>)['createdAt']
                            as Timestamp?)
                        ?.millisecondsSinceEpoch ??
                    0;
                return tB.compareTo(tA);
              });
              final unreadCount = docs
                  .where((d) =>
                      (d.data() as Map<String, dynamic>)['isRead'] != true)
                  .length;
              return IconButton(
                tooltip: s.notificationsTitle,
                onPressed: () => _openNotificationsSheet(docs),
                icon: Badge(
                  isLabelVisible: unreadCount > 0,
                  label: Text('$unreadCount'),
                  child: const Icon(Icons.notifications_outlined),
                ),
              );
            },
          ),
          TextButton(
              onPressed: widget.onToggleLang,
              child: Text(widget.isAr ? 'EN' : 'عربي')),
          IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.remove('saved_customer_phone');
                await Workmanager().cancelAll();
                await FirebaseAuth.instance.signOut();
              }),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.build), label: s.myDevices),
          NavigationDestination(
              icon: const Icon(Icons.verified_user), label: s.archive),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('tickets')
            .where('customerPhone', isEqualTo: widget.customerPhone)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final allDocs = snapshot.data!.docs.where((doc) {
            final d = doc.data() as Map<String, dynamic>;
            return d['isDeleted'] != true;
          }).toList();

          final filtered = allDocs.where((doc) {
            final st = (doc.data() as Map<String, dynamic>)['status'] ?? '';
            return _tabIndex == 0
                ? (st != 'delivered' && st != 'rejected')
                : (st == 'delivered' || st == 'rejected');
          }).toList();

          if (filtered.isEmpty) {
            return Center(
                child: Text(widget.isAr
                    ? 'لا توجد أجهزة في هذا القسم'
                    : 'No devices found'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final doc = filtered[index];
              final d = doc.data() as Map<String, dynamic>;
              final code = d['ticketCode'] ?? doc.id;
              final status = d['status'] ?? '';
              final warrantyDays = d['warrantyDays'] ?? 0;
              final deliveredAt = (d['deliveredAt'] as Timestamp?)?.toDate();
              final images = List<String>.from(d['images'] ?? []);

              int remainingDays = 0;
              if (deliveredAt != null && warrantyDays > 0) {
                final end = deliveredAt.add(Duration(days: warrantyDays));
                remainingDays = end.difference(DateTime.now()).inDays;
              }

              return Card(
                elevation: 3,
                margin: const EdgeInsets.only(bottom: 14),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(d['deviceType'] ?? '',
                                    style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold)),
                                Text(
                                    'ID: $code | SN: ${d['serialNumber'] ?? '-'}',
                                    style:
                                        const TextStyle(color: Colors.grey)),
                              ],
                            ),
                          ),
                          QrImageView(
                              data: code, version: QrVersions.auto, size: 75),
                        ],
                      ),
                      const Divider(),
                      Text(
                          '${widget.isAr ? 'الحالة:' : 'Status:'} ${s.statusText(status)}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0D47A1))),
                      const SizedBox(height: 6),
                      Text(
                          '${widget.isAr ? 'العطل:' : 'Problem:'} ${d['problemDescription'] ?? ''}'),
                      if ((d['technicianNotes'] ?? '').toString().isNotEmpty)
                        Text(
                            '${widget.isAr ? 'ملاحظات الفني:' : 'Report:'} ${d['technicianNotes']}'),
                      const SizedBox(height: 6),
                      Text(
                          '${s.cost}: ${d['costAmount'] ?? 0} ${d['currency'] ?? 'SYP'}',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      if (images.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 85,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: images
                                .map((b64) => Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image.memory(base64Decode(b64),
                                            fit: BoxFit.cover),
                                      ),
                                    ))
                                .toList(),
                          ),
                        ),
                      ],
                      if (status == 'waiting_approval') ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                    backgroundColor: Colors.green),
                                onPressed: () => FirebaseFirestore.instance
                                    .collection('tickets')
                                    .doc(doc.id)
                                    .update({
                                  'status': 'repairing',
                                  'isApproved': true
                                }),
                                child: Text(s.approve),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.red),
                                onPressed: () => FirebaseFirestore.instance
                                    .collection('tickets')
                                    .doc(doc.id)
                                    .update({
                                  'status': 'rejected',
                                  'isApproved': false
                                }),
                                child: Text(s.reject),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (status == 'delivered' && warrantyDays > 0) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: remainingDays > 0
                                ? Colors.green.withOpacity(0.1)
                                : Colors.red.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: remainingDays > 0
                                    ? Colors.green
                                    : Colors.red),
                          ),
                          child: Text(
                            remainingDays > 0
                                ? (widget.isAr
                                    ? '🛡️ بطاقة ضمان سارية: متبقي $remainingDays يوم'
                                    : '🛡️ Active Warranty: $remainingDays days left')
                                : (widget.isAr
                                    ? '⚠️ انتهت فترة الضمان'
                                    : '⚠️ Warranty Expired'),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: remainingDays > 0
                                  ? Colors.green.shade800
                                  : Colors.red.shade800,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
