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

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const TechnoEFixApp());
}

class TechnoEFixApp extends StatefulWidget {
  const TechnoEFixApp({super.key});

  @override
  State<TechnoEFixApp> createState() => _TechnoEFixAppState();
}

class _TechnoEFixAppState extends State<TechnoEFixApp> {
  Locale _locale = const Locale('ar');

  void _toggleLanguage() {
    setState(() {
      _locale = _locale.languageCode == 'ar' ? const Locale('en') : const Locale('ar');
    });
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
      home: AuthGate(onToggleLang: _toggleLanguage, isAr: _locale.languageCode == 'ar'),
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
  String get moveToTrash => isAr ? 'حذف الطلب (مهلة 12 يوم)' : 'Delete (12-Day Grace)';
  String get restore => isAr ? 'استعادة' : 'Restore';
  String get deleteForever => isAr ? 'حذف نهائي' : 'Delete Forever';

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
        border: Border.all(color: const Color(0xFF0D47A1).withOpacity(0.2), width: 2),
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
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (!snapshot.hasData) {
          return AuthScreen(onToggleLang: onToggleLang, isAr: isAr);
        }
        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance.collection('users').doc(snapshot.data!.uid).get(),
          builder: (context, userSnap) {
            if (!userSnap.hasData) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }
            final data = userSnap.data!.data() as Map<String, dynamic>? ?? {};
            final role = data['role'] ?? 'customer';
            final phone = data['phone'] ?? '';
            if (role == 'admin') {
              return AdminHomeScreen(onToggleLang: onToggleLang, isAr: isAr);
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
        SnackBar(content: Text(widget.isAr ? 'أدخل رقم الهاتف وكلمة مرور (6 أحرف على الأقل)' : 'Enter phone and 6+ char password')),
      );
      return;
    }

    setState(() => _loading = true);
    final fakeEmail = '$phone@technoe.app';

    try {
      if (_isLogin) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(email: fakeEmail, password: pass);
      } else {
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: fakeEmail, password: pass);
        final isAdmin = phone == '0992668807';
        await FirebaseFirestore.instance.collection('users').doc(cred.user!.uid).set({
          'name': name.isEmpty ? phone : name,
          'phone': phone,
          'role': isAdmin ? 'admin' : 'customer',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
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
        title: Text(s.appName, style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          TextButton(
            onPressed: widget.onToggleLang,
            child: Text(widget.isAr ? 'EN' : 'عربي', style: const TextStyle(fontWeight: FontWeight.bold)),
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
                  Text(_isLogin ? s.login : s.register, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 20),
                  if (!_isLogin) ...[
                    TextField(controller: _nameCtrl, decoration: InputDecoration(labelText: s.fullName, border: const OutlineInputBorder())),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(labelText: s.phone, border: const OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passCtrl,
                    obscureText: true,
                    decoration: InputDecoration(labelText: s.password, border: const OutlineInputBorder()),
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
                        ? (widget.isAr ? 'ليس لديك حساب؟ أنشئ حساباً جديداً' : 'No account? Register now')
                        : (widget.isAr ? 'لديك حساب بالفعل؟ سجل الدخول' : 'Have an account? Login')),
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
  const AdminHomeScreen({super.key, required this.onToggleLang, required this.isAr});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _tabIndex = 0; // 0: النشطة، 1: الأرشيف، 2: سلة المحذوفات (12 يوم)

  Future<void> _moveToTrash(String docId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.isAr ? 'نقل إلى المحذوفات' : 'Move to Trash'),
        content: Text(widget.isAr
            ? 'سيتم نقل الطلب إلى قسم المحذوفات لمدة 12 يوماً قبل حذفه نهائياً. يمكنك استعادته خلال هذه المهلة.'
            : 'This ticket will stay in Trash for 12 days before permanent deletion.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(widget.isAr ? 'إلغاء' : 'Cancel')),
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
        SnackBar(content: Text(widget.isAr ? 'تمت استعادة الطلب بنجاح' : 'Ticket restored')),
      );
    }
  }

  Future<void> _deleteForever(String docId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.isAr ? 'حذف نهائي' : 'Delete Forever'),
        content: Text(widget.isAr ? 'هل أنت متأكد؟ لا يمكن التراجع عن الحذف النهائي.' : 'Are you sure? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(widget.isAr ? 'إلغاء' : 'Cancel')),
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
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => QrScannerScreen(isAr: widget.isAr))),
          ),
          TextButton(onPressed: widget.onToggleLang, child: Text(widget.isAr ? 'EN' : 'عربي')),
          IconButton(icon: const Icon(Icons.logout), onPressed: () => FirebaseAuth.instance.signOut()),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.build_circle_outlined), selectedIcon: const Icon(Icons.build_circle), label: s.activeTab),
          NavigationDestination(icon: const Icon(Icons.inventory_2_outlined), selectedIcon: const Icon(Icons.inventory_2), label: s.archiveTab),
          NavigationDestination(icon: const Icon(Icons.delete_outline), selectedIcon: const Icon(Icons.delete), label: s.trashTab),
        ],
      ),
      floatingActionButton: _tabIndex == 0
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddEditTicketScreen(isAr: widget.isAr))),
              icon: const Icon(Icons.add),
              label: Text(s.addTicket),
            )
          : null,
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('tickets').orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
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
                final elapsedDays = DateTime.now().difference(deletedAt).inDays;
                if (elapsedDays >= 12) {
                  // حذف نهائي تلقائي بعد انقضاء مهلة الـ 12 يوم
                  FirebaseFirestore.instance.collection('tickets').doc(doc.id).delete();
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
                    _statCard(widget.isAr ? 'قيد العمل' : 'Active', '$activeCount', Colors.blue),
                    const SizedBox(width: 8),
                    _statCard(widget.isAr ? 'الأرشيف' : 'Archived', '$archivedCount', Colors.purple),
                    const SizedBox(width: 8),
                    _statCard(widget.isAr ? 'الدخل المنجز' : 'Revenue', intl.NumberFormat.compact().format(totalRevenue), Colors.green),
                  ],
                ),
              ),
              if (_tabIndex == 2 && trashDocs.isNotEmpty)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
     
