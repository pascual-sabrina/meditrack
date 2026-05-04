import 'dart:typed_data';
import 'dart:ui';
import 'dart:math';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:volume_controller/volume_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:local_auth/local_auth.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';

part 'guardian_screens.dart';
part 'alarm_service.dart';
part 'user_manual_screen.dart';
// -- Password hashing (SHA-256) ----------------------------
String hashPassword(String password) {
  final bytes = utf8.encode(password);
  return sha256.convert(bytes).toString();
}


// -- Extract patient email from a share link ---------------
String? extractPatientEmail(String input) {
  final trimmed = input.trim();
  try {
    final uri = Uri.parse(trimmed);
    final email = uri.queryParameters['patient'];
    if (email != null && email.contains('@')) return Uri.decodeComponent(email).toLowerCase();
  } catch (_) {}
  if (trimmed.contains('@') && trimmed.contains('.')) return trimmed.toLowerCase();
  return null;
}
// -- Capitalize first letter of every word -----------------
class CapitalizeWordsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;
    final result = text.splitMapJoin(
      RegExp(r'\S+'),
      onMatch: (m) {
        final word = m[0]!;
        return word[0].toUpperCase() + word.substring(1);
      },
      onNonMatch: (s) => s,
    );
    return newValue.copyWith(text: result, selection: newValue.selection);
  }
}

// -- Capitalize first letter of each sentence --------------
class CapitalizeSentencesFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;
    final upper = text[0].toUpperCase() + text.substring(1);
    return newValue.copyWith(text: upper, selection: newValue.selection);
  }
}

// -- Force all characters to uppercase ---------------------
class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}

//////////////////////////////////////////////////////////////
// ?? THEME PROVIDER
//////////////////////////////////////////////////////////////

class ThemeProvider extends ChangeNotifier {
  static final ThemeProvider _instance = ThemeProvider._internal();
  factory ThemeProvider() => _instance;
  ThemeProvider._internal();

  bool _isDark = false;
  bool get isDark => _isDark;

  // Font scale: 0=Small, 1=Default, 2=Large, 3=Extra Large
  int _fontSizeIndex = 1;
  int get fontSizeIndex => _fontSizeIndex;

  static const List<String> fontSizeLabels = [
    'Small',
    'Default',
    'Large',
    'Extra Large',
  ];
  static const List<double> fontScales = [0.85, 1.0, 1.18, 1.38];

  double get fontScale => fontScales[_fontSizeIndex];
  double fs(double base) => base * fontScale;

  void setFontSize(int index) {
    _fontSizeIndex = index;
    notifyListeners();
    _saveSettings();
  }

  /// Call this to notify all listeners (e.g. after mutating user data externally).
  void refresh() => notifyListeners();

  void toggle() {
    _isDark = !_isDark;
    notifyListeners();
    _saveSettings();
  }

  // -- Notification Settings -----------------------------
  bool medicineReminders = true;
  bool missedDoseAlerts = true;
  // alarmSound: 0 = Default, 1 = From Files
  int alarmSoundIndex = 0;
  static const List<String> alarmSoundLabels = ['Default', 'Gentle'];
  bool vibration = true;
  // snoozeDuration slider
  double snoozeDurationMin = 10;
  int snoozeCount = 3;

  // -- Reminder Settings ---------------------------------
  bool autoSnooze = false;
  bool repeatUntilTaken = true;
  static const int volumeSteps = 11;
  int notificationVolumeIndex = 8;
  static const List<String> volumeLabels = [
    '0%', '10%', '20%', '30%', '40%', '50%', '60%', '70%', '80%', '90%', '100%',
  ];

  // -- Notification Methods & Frequency ------------------
  bool pushEnabled = true;   // push notifications on/off
  bool smsEnabled  = false;  // SMS alerts on/off
  bool emailEnabled = false; // Email alerts on/off
  // 0=Instant, 1=Every 1 hour, 2=Daily digest
  int alertFrequency = 0;

  // -- Personalization -----------------------------------
  // language index
  int languageIndex = 0;
  static const List<Map<String, String>> languages = [
    {'name': 'English',    'flag': 'EN', 'code': 'en'},
    {'name': 'Filipino',   'flag': 'PH', 'code': 'fil'},
    {'name': 'Korean',     'flag': 'KR', 'code': 'ko'},
    {'name': 'Japanese',   'flag': 'JP', 'code': 'ja'},
    {'name': 'Spanish',    'flag': 'ES', 'code': 'es'},
    {'name': 'French',     'flag': 'FR', 'code': 'fr'},
    {'name': 'German',     'flag': 'DE', 'code': 'de'},
    {'name': 'Chinese',    'flag': 'CN', 'code': 'zh'},
    {'name': 'Arabic',     'flag': 'AR', 'code': 'ar'},
    {'name': 'Hindi',      'flag': 'IN', 'code': 'hi'},
    {'name': 'Portuguese', 'flag': 'PT', 'code': 'pt'},
    {'name': 'Indonesian', 'flag': 'ID', 'code': 'id'},
    {'name': 'Malay',      'flag': 'MY', 'code': 'ms'},
    {'name': 'Thai',       'flag': 'TH', 'code': 'th'},
    {'name': 'Vietnamese', 'flag': 'VN', 'code': 'vi'},
  ];

  Locale get locale {
    final code = languages[languageIndex]['code'] ?? 'en';
    return Locale(code);
  }

  // -- Privacy & Security --------------------------------
  // appLock: 0=Off, 1=PIN4, 2=PIN8, 3=Fingerprint
  int appLockMode = 0;
  String appLockPin = '';

  void update(VoidCallback fn) {
    fn();
    notifyListeners();
    _saveSettings();
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDark', _isDark);
    await prefs.setInt('fontSizeIndex', _fontSizeIndex);
    await prefs.setBool('medicineReminders', medicineReminders);
    await prefs.setBool('missedDoseAlerts', missedDoseAlerts);
    await prefs.setInt('alarmSoundIndex', alarmSoundIndex);
    await prefs.setBool('vibration', vibration);
    await prefs.setDouble('snoozeDurationMin', snoozeDurationMin);
    await prefs.setInt('snoozeCount', snoozeCount);
    await prefs.setBool('autoSnooze', autoSnooze);
    await prefs.setBool('repeatUntilTaken', repeatUntilTaken);
    await prefs.setInt('notificationVolumeIndex', notificationVolumeIndex);
    await prefs.setInt('languageIndex', languageIndex);
    await prefs.setBool('pushEnabled', pushEnabled);
    await prefs.setBool('smsEnabled', smsEnabled);
    await prefs.setBool('emailEnabled', emailEnabled);
    await prefs.setInt('alertFrequency', alertFrequency);
    final lockKeySave = UserDatabase.currentUser?.email.toLowerCase() ?? 'guest';
    await prefs.setInt('appLockMode_$lockKeySave', appLockMode);
    await prefs.setString('appLockPin_$lockKeySave', appLockPin);
  }

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _isDark = prefs.getBool('isDark') ?? false;
    _fontSizeIndex = prefs.getInt('fontSizeIndex') ?? 1;
    medicineReminders = prefs.getBool('medicineReminders') ?? true;
    missedDoseAlerts = prefs.getBool('missedDoseAlerts') ?? true;
    alarmSoundIndex = prefs.getInt('alarmSoundIndex') ?? 0;
    vibration = prefs.getBool('vibration') ?? true;
    snoozeDurationMin = prefs.getDouble('snoozeDurationMin') ?? 10;
    snoozeCount = prefs.getInt('snoozeCount') ?? 3;
    autoSnooze = prefs.getBool('autoSnooze') ?? false;
    repeatUntilTaken = prefs.getBool('repeatUntilTaken') ?? true;
    notificationVolumeIndex = prefs.getInt('notificationVolumeIndex') ?? 8;
    languageIndex = prefs.getInt('languageIndex') ?? 0;
    pushEnabled = prefs.getBool('pushEnabled') ?? true;
    smsEnabled  = prefs.getBool('smsEnabled')  ?? false;
    emailEnabled = prefs.getBool('emailEnabled') ?? false;
    alertFrequency = prefs.getInt('alertFrequency') ?? 0;
    final lockKeyLoad = UserDatabase.currentUser?.email.toLowerCase() ?? 'guest';
    appLockMode = prefs.getInt('appLockMode_$lockKeyLoad') ?? 0;
    appLockPin = prefs.getString('appLockPin_$lockKeyLoad') ?? '';
    notifyListeners();
  }

  Color get background1 =>
      _isDark ? const Color(0xFF0A1628) : const Color(0xFF90CAF9);
  Color get background2 =>
      _isDark ? const Color(0xFF000D1A) : const Color(0xFFE3F2FD);
  Color get glassColor => _isDark
      ? Colors.white.withValues(alpha: 0.08)
      : Colors.white.withValues(alpha: 0.6);
  Color get glassBorder => _isDark
      ? const Color(0xFF4A90D9).withValues(alpha: 0.45)
      : const Color(0xFF1565C0).withValues(alpha: 0.55);
  double get glassBorderWidth => _isDark ? 1.0 : 1.8;
  Color get textPrimary => _isDark ? Colors.white : const Color(0xFF0D1B2A);
  Color get textSecondary =>
      _isDark ? Colors.white.withValues(alpha: 0.65) : const Color(0xFF1A3A5C);
  Color get inputFill => _isDark
      ? Colors.white.withValues(alpha: 0.10)
      : Colors.white.withValues(alpha: 0.7);
  Color get iconColor => _isDark ? Colors.white : const Color(0xFF1565C0);
  Color get calendarToday =>
      _isDark ? Colors.blueAccent : const Color(0xFF1565C0);
  Color get calendarOther => _isDark
      ? Colors.white.withValues(alpha: 0.08)
      : Colors.blueGrey.withValues(alpha: 0.15);
  Color get bottomNavBg => _isDark ? const Color(0xFF000D1A) : Colors.white;
  Color get bottomNavSelected =>
      _isDark ? Colors.blueAccent : const Color(0xFF1565C0);
  Color get bottomNavUnselected => _isDark ? Colors.white54 : Colors.blueGrey;
  Color get buttonBg => _isDark ? Colors.white : const Color(0xFF1565C0);
  Color get buttonText => _isDark ? Colors.black : Colors.white;
  Color get sectionLabel =>
      _isDark ? Colors.lightBlueAccent : const Color(0xFF0D47A1);
  Color get accentText =>
      _isDark ? const Color(0xFF90CAF9) : const Color(0xFF0D47A1);
  Color get errorBg => Colors.redAccent.withValues(alpha: 0.25);
  Color get errorBorder => Colors.redAccent.withValues(alpha: 0.6);
  Color get dropdownBg =>
      _isDark ? const Color(0xFF0D2040) : const Color(0xFFB8D8F0);
}

final themeProvider = ThemeProvider();

//////////////////////////////////////////////////////////////
// ??? USER DATABASE SYSTEM
//////////////////////////////////////////////////////////////

class UserAccount {
  String firstName;
  String lastName;
  String email;
  String password;
  String dob;
  String gender;
  String role;
  String phone;

  // Health info (optional, filled later)
  String weight;
  String height;
  String bloodType;
  String allergies;

  // Emergency contact
  String emergencyName;
  String emergencyRelationship;
  String emergencyPhone;

  // Profile photo
  String photoUrl;

  UserAccount({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.password,
    required this.dob,
    required this.gender,
    required this.role,
    required this.phone,
    this.weight = '',
    this.height = '',
    this.bloodType = '',
    this.allergies = '',
    this.emergencyName = '',
    this.emergencyRelationship = '',
    this.emergencyPhone = '',
    this.photoUrl = '',
  });

  String get fullName => '$firstName $lastName';
}

class UserDatabase {
  static Map<String, UserAccount> accounts = {};
  static UserAccount? currentUser;

  /// Tracks accounts that have been logged in on this device (for Switch Account)
  static List<UserAccount> loggedInAccounts = [];

  static String key(String email, String role) =>
      '${email.toLowerCase()}|$role';

  static bool hasAccount(String email, String role) =>
      accounts.containsKey(key(email, role));

  static UserAccount? find(String email, String role) =>
      accounts[key(email, role)];

  static void add(UserAccount acc) {
    accounts[key(acc.email, acc.role)] = acc;
  }

  /// Call after a successful login to register this account on the device
  static void recordLogin(UserAccount acc) {
    final alreadyRecorded = loggedInAccounts.any(
      (a) => a.email == acc.email && a.role == acc.role,
    );
    if (!alreadyRecorded) {
      loggedInAccounts.add(acc);
    }
  }

  /// Remove an account from the device's logged-in list
  static void removeFromDevice(UserAccount acc) {
    loggedInAccounts.removeWhere(
      (a) => a.email == acc.email && a.role == acc.role,
    );
  }
}

//////////////////////////////////////////////////////////////
// ?? MEDICINE MODEL
//////////////////////////////////////////////////////////////

class Medicine {
  String id;
  String name;
  String dosage;
  String frequency;
  String time;
  String startDate;
  String endDate;
  String notes;
  String type;
  String category;
  bool isDone;
  String completedAt;
  String userEmail;
  bool isTakenFromDevice;
  Color color;
  IconData icon;
  String imageUrl;
  int pillCount;
  // Interval scheduling fields
  // intervalType: 'specific' | 'every_x_hours' | 'meal'
  String intervalType;
  int intervalHours;      // used when intervalType == 'every_x_hours'
  String mealTiming;      // 'before' | 'after' | 'with' � used when intervalType == 'meal'

  static const int lowStockThreshold = 5;

  Medicine({
    required this.id,
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.time,
    required this.startDate,
    this.endDate = '',
    this.notes = '',
    this.type = '',
    this.category = '',
    this.isDone = false,
    this.completedAt = '',
    this.userEmail = '',
    this.isTakenFromDevice = false,
    required this.color,
    required this.icon,
    this.imageUrl = '',
    this.pillCount = 0,
    this.intervalType = 'specific',
    this.intervalHours = 8,
    this.mealTiming = 'before',
  });

  bool get isLowStock => pillCount > 0 && pillCount <= lowStockThreshold;

  bool get isActive => !isDone;
  set isActive(bool v) => isDone = !v;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'dosage': dosage,
    'frequency': frequency,
    'time': time,
    'start_date': startDate,
    'end_date': endDate.isEmpty ? null : endDate,
    'notes': notes,
    'type': type,
    'category': category,
    'is_active': !isDone,
    'completed_at': completedAt.isEmpty ? null : completedAt,
    'user_email': userEmail.isEmpty ? null : userEmail,
    'is_taken_from_device': isTakenFromDevice,
    'image_url': imageUrl.isEmpty ? null : imageUrl,
    'pill_count': pillCount,
    'color': color.value.toInt(),
    'icon_codepoint': icon.codePoint,
    'interval_type': intervalType,
    'interval_hours': intervalHours,
    'meal_timing': mealTiming,
  };
}

class MedicineStore {
  static final List<Medicine> medicines = [];

  static final List<Color> palette = [
    const Color(0xFF4CAF50),
    const Color(0xFF2196F3),
    const Color(0xFFFF9800),
    const Color(0xFFE91E63),
    const Color(0xFF9C27B0),
    const Color(0xFF00BCD4),
    const Color(0xFFFF5722),
    const Color(0xFF607D8B),
    const Color(0xFF795548),
  ];

  static final List<IconData> icons = [
    Icons.medication_rounded,
    Icons.medication_liquid_rounded,
    Icons.favorite_rounded,
    Icons.healing_rounded,
    Icons.local_hospital_rounded,
    Icons.medical_services_rounded,
    Icons.vaccines_rounded,
    Icons.science_rounded,
  ];

  static String generateId() {
    final rng = Random();
    String hex(int len) => List.generate(
          len,
          (_) => rng.nextInt(16).toRadixString(16),
        ).join();
    return '${hex(8)}-${hex(4)}-4${hex(3)}-${(8 + rng.nextInt(4)).toRadixString(16)}${hex(3)}-${hex(12)}';
  }

  static void add(Medicine m) => medicines.add(m);

  static void update(Medicine m) {
    final i = medicines.indexWhere((x) => x.id == m.id);
    if (i != -1) {
      medicines[i] = m;
    }
  }

  static void delete(String id) => medicines.removeWhere((m) => m.id == id);
}

final supabase = Supabase.instance.client;

Future<void> addMedicineToSupabase(Medicine med) async {
  final map = med.toMap();
  // Ensure user_email is set from current session if not already on the model
  if ((map['user_email'] == null || (map['user_email'] as String).isEmpty) &&
      UserDatabase.currentUser != null) {
    map['user_email'] = UserDatabase.currentUser!.email.toLowerCase();
    med.userEmail = UserDatabase.currentUser!.email.toLowerCase();
  }
  await supabase.from('medicines').insert(map);
  // Sync in-memory store immediately so UI reflects the new medicine
  if (!MedicineStore.medicines.any((m) => m.id == med.id)) {
    MedicineStore.medicines.add(med);
  }
}

/// Update the is_taken_from_device flag ? called when hardware/prototype syncs
Future<void> updateMedicineTakenFromDevice(String medicineId, {required bool isTaken}) async {
  await supabase
      .from('medicines')
      .update({'is_taken_from_device': isTaken})
      .eq('id', medicineId);
  // Reflect in local store
  final idx = MedicineStore.medicines.indexWhere((m) => m.id == medicineId);
  if (idx != -1) {
    MedicineStore.medicines[idx].isTakenFromDevice = isTaken;
  }
}
Future<void> addUser() async {
  await supabase.from('users').insert({
    'name': 'Sabrina',
    'email': 'sabrina@email.com',
  });
}

Future<List<dynamic>> getUsers() async {
  return await supabase.from('users').select();
}

Future<List<Medicine>> fetchMedicines([String? userEmail]) async {
  var query = supabase.from('medicines').select();
  if (userEmail != null) {
    query = query.eq('user_email', userEmail) as dynamic;
  }
  final data = await query;
  return (data as List).map<Medicine>((m) {
    final isActive = m['is_active'] ?? true;
    // Restore color from database, fallback to blue
    final colorValue = m['color'] as int?;
    final color = colorValue != null ? Color(colorValue) : Colors.blue;
    // Restore icon from database, fallback to medical_services
    final iconCodePoint = m['icon_codepoint'] as int?;
    final icon = iconCodePoint != null ? IconData(iconCodePoint, fontFamily: 'MaterialIcons') : Icons.medical_services;
    return Medicine(
      id: m['id'],
      name: m['name'],
      dosage: m['dosage'],
      frequency: m['frequency'],
      time: m['time'],
      startDate: m['start_date'],
      endDate: m['end_date'] ?? '',
      notes: m['notes'] ?? '',
      type: m['type'] ?? '',
      category: m['category'] ?? '',
      isDone: !isActive,
      completedAt: m['completed_at'] ?? '',
      userEmail: m['user_email'] ?? '',
      isTakenFromDevice: m['is_taken_from_device'] ?? false,
      imageUrl: m['image_url'] ?? '',
      pillCount: m['pill_count'] ?? 0,
      color: color,
      icon: icon,
      intervalType: m['interval_type'] ?? 'specific',
      intervalHours: m['interval_hours'] ?? 8,
      mealTiming: m['meal_timing'] ?? 'before',
    );
  }).toList();
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await initAlarmService();

  await Supabase.initialize(
    url: 'https://amswhpfzazponzsqzywe.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFtc3docGZ6YXpwb256c3F6eXdlIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzczMDA0NTAsImV4cCI6MjA5Mjg3NjQ1MH0.HzC9ZA7HxSwAnGQJoh7hZ0wjyBXyvMEY40ijRmT2yHI',
  );

  // Load persisted settings (theme, language, notifications, etc.)
  await themeProvider.loadSettings();

  // Restore saved session
  final prefs = await SharedPreferences.getInstance();
  final savedEmail = prefs.getString('session_email');
  final savedRole  = prefs.getString('session_role');

  if (savedEmail != null && savedRole != null) {
    try {
      final rows = await supabase
          .from('users')
          .select()
          .eq('email', savedEmail)
          .eq('role', savedRole)
          .limit(1);
      if (rows.isNotEmpty) {
        final r = rows[0];
        final acc = UserAccount(
          firstName: r['first_name'] ?? '',
          lastName:  r['last_name']  ?? '',
          email:     r['email'],
          password:  r['password']   ?? '',
          dob:       r['dob']        ?? '',
          gender:    r['gender']     ?? '',
          role:      r['role'],
          phone:     r['phone']      ?? '',
          weight:    r['weight']     ?? '',
          height:    r['height']     ?? '',
          bloodType: r['blood_type'] ?? '',
          allergies: r['allergies']  ?? '',
          emergencyName:         r['emergency_name']         ?? '',
          emergencyRelationship: r['emergency_relationship'] ?? '',
          emergencyPhone:        r['emergency_phone']        ?? '',
          photoUrl:              r['photo_url']              ?? '',
        );
        UserDatabase.add(acc);
        UserDatabase.currentUser = acc;
        UserDatabase.recordLogin(acc);
        await themeProvider.loadSettings(); // reload lock for this account
        // Load this user's medicines from Supabase
        try {
          final meds = await fetchMedicines(acc.email.toLowerCase());
          MedicineStore.medicines.clear();
          MedicineStore.medicines.addAll(meds);
        } catch (_) {}
      }
    } catch (_) {}
  }

  runApp(MyApp(hasSession: UserDatabase.currentUser != null));
}

class MyApp extends StatefulWidget {
  final bool hasSession;
  const MyApp({super.key, this.hasSession = false});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final VoidCallback _themeListener;

  @override
  void initState() {
    super.initState();
    _themeListener = () {
      if (mounted) setState(() {});
    };
    themeProvider.addListener(_themeListener);
  }

  @override
  void dispose() {
    themeProvider.removeListener(_themeListener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: themeProvider.locale,
      supportedLocales: ThemeProvider.languages
          .map((l) => Locale(l['code']!))
          .toList(),
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        brightness: themeProvider.isDark ? Brightness.dark : Brightness.light,
        colorSchemeSeed: Colors.blue,
        scaffoldBackgroundColor: Colors.transparent,
      ),
      home: widget.hasSession
          ? AppLockWrapper(child: const DashboardScreen())
          : const OnboardingScreen(),
    );
  }
}

//////////////////////////////////////////////////////////////
// ?? ONBOARDING SCREEN
//////////////////////////////////////////////////////////////


// =============================================================================
// APP LOCK � standalone functions + wrapper widget
// =============================================================================

/// Shows the App Lock setup sheet from any context (e.g. PrivacySecurityScreen).
void _showAppLockSheetStandalone(BuildContext context) {
  final tp = themeProvider;

  void showSheet(Widget Function(BuildContext sheetCtx, StateSetter) builder) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheet) => Container(
          decoration: BoxDecoration(
            color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.fromLTRB(
            24, 16, 24,
            24 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: builder(ctx, setSheet),
        ),
      ),
    );
  }

  Widget sheetHandle() => Center(
    child: Container(
      width: 40, height: 4,
      decoration: BoxDecoration(
        color: tp.textSecondary.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );

  void showPinSetup(int mode, StateSetter parentSetSheet) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _PinSetupSheet(
        tp: tp,
        mode: mode,
        parentSetSheet: parentSetSheet,
        onSaved: () {},
        screenContext: context,
      ),
    );
  }

  void showFingerprintSetup(StateSetter parentSetSheet) {
    showSheet((sheetCtx, setSheet) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        sheetHandle(),
        const SizedBox(height: 24),
        Container(
          width: 80, height: 80,
          decoration: BoxDecoration(color: Colors.teal.withValues(alpha: 0.12), shape: BoxShape.circle),
          child: const Icon(Icons.fingerprint_rounded, color: Colors.teal, size: 44),
        ),
        const SizedBox(height: 16),
        Text('Set Up Fingerprint',
            style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary)),
        const SizedBox(height: 8),
        Text(
          'Use your device\'s biometric sensor to unlock the app quickly and securely.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5),
        ),
        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(Icons.fingerprint_rounded, size: 20),
            label: Text('Enable Fingerprint',
                style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.bold)),
            onPressed: () async {
              final localAuth = LocalAuthentication();

              // 1. Check device supports biometrics at all
              bool canCheck = false;
              try { canCheck = await localAuth.canCheckBiometrics || await localAuth.isDeviceSupported(); }
              catch (_) { canCheck = false; }

              if (!canCheck) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: const Text('This device does not support biometric authentication.'),
                  backgroundColor: Colors.redAccent,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ));
                return;
              }

              // 2. Check if any fingerprints are actually enrolled
              List<BiometricType> enrolled = [];
              try { enrolled = await localAuth.getAvailableBiometrics(); }
              catch (_) {}

              if (enrolled.isEmpty) {
                // No fingerprint enrolled � guide user to device Settings
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
                    title: Row(children: [
                      const Icon(Icons.fingerprint_rounded, color: Colors.orange, size: 24),
                      const SizedBox(width: 10),
                      Text('No Fingerprint Enrolled',
                        style: TextStyle(fontSize: tp.fs(16), fontWeight: FontWeight.bold, color: tp.textPrimary)),
                    ]),
                    content: Text(
                      'You haven\'t set up a fingerprint on this device yet.\n\nGo to your device Settings ? Security ? Fingerprint and add at least one fingerprint, then come back to enable this feature.',
                      style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text('Cancel', style: TextStyle(color: tp.textSecondary)),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal, foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () async {
                          Navigator.pop(context);
                          // Open device security settings
                          await launchUrl(Uri.parse('android.settings.SECURITY_SETTINGS'))
                              .catchError((_) async =>
                                  launchUrl(Uri.parse('android.settings.SETTINGS')));
                        },
                        child: const Text('Open Settings'),
                      ),
                    ],
                  ),
                );
                return;
              }

              // 3. Do a test scan to confirm the fingerprint works before enabling
              bool verified = false;
              try {
                verified = await localAuth.authenticate(
                  localizedReason: 'Scan your fingerprint to enable app lock',
                  options: const AuthenticationOptions(biometricOnly: false),
                );
              } catch (e) {
                final msg = e.toString();
                String friendly = 'Could not verify fingerprint. Try again.';
                if (msg.contains('NotEnrolled') || msg.contains('notEnrolled')) {
                  friendly = 'No fingerprint enrolled. Please add one in device Settings first.';
                } else if (msg.contains('LockedOut') || msg.contains('lockedOut')) {
                  friendly = 'Too many failed attempts. Please try again later.';
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(friendly),
                  backgroundColor: Colors.redAccent, behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ));
                }
                return;
              }

              if (!verified) return; // user cancelled � do nothing

              // 4. Scan passed � enable fingerprint lock
              tp.update(() {
                tp.appLockMode = 3;
                tp.appLockPin = '';
              });
              Navigator.of(sheetCtx).pop();
              WidgetsBinding.instance.addPostFrameCallback((_) {
                try { parentSetSheet(() {}); } catch (_) {}
              });
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(children: [
                    const Icon(Icons.fingerprint_rounded, color: Colors.white, size: 18),
                    const SizedBox(width: 10),
                    const Text('Fingerprint lock enabled.',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                  ]),
                  backgroundColor: Colors.teal,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  duration: const Duration(seconds: 3),
                ),
              );
              }
            },
          ),
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () => Navigator.of(sheetCtx).pop(),
          child: Text('Cancel', style: TextStyle(fontSize: tp.fs(14), color: tp.textSecondary)),
        ),
      ],
    ));
  }

  showSheet((sheetCtx, setSheet) {
    void pickMode(int mode) {
      Navigator.of(sheetCtx).pop();
      Future.delayed(const Duration(milliseconds: 250), () {
        if (mode == 3) {
          showFingerprintSetup(setSheet);
        } else {
          showPinSetup(mode, setSheet);
        }
      });
    }

    Widget lockOption({
      required IconData icon,
      required String label,
      required String subtitle,
      required Color color,
      required int mode,
    }) {
      final sel = tp.appLockMode == mode;
      return GestureDetector(
        onTap: () => pickMode(mode),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: sel
                ? color.withValues(alpha: 0.10)
                : tp.isDark
                ? Colors.white.withValues(alpha: 0.05)
                : const Color(0xFFE3EAF2),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: sel ? color.withValues(alpha: 0.4) : Colors.transparent),
          ),
          child: Row(
            children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: sel ? 0.18 : 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: TextStyle(
                          fontSize: tp.fs(15),
                          fontWeight: sel ? FontWeight.w600 : FontWeight.w500,
                          color: sel ? color : tp.textPrimary,
                        )),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary)),
                  ],
                ),
              ),
              if (sel) Icon(Icons.check_circle_rounded, color: color, size: 22),
            ],
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sheetHandle(),
        const SizedBox(height: 18),
        Row(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: Colors.deepPurple.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.fingerprint_rounded, color: Colors.deepPurple, size: 20),
          ),
          const SizedBox(width: 12),
          Text('App Lock',
              style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary)),
        ]),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(left: 48),
          child: Text('Choose how you want to secure the app.',
              style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary)),
        ),
        const SizedBox(height: 20),
        if (tp.appLockMode != 0)
          GestureDetector(
            onTap: () {
              showDialog(
                context: sheetCtx,
                builder: (dialogCtx) => AlertDialog(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 8),
                      Container(
                        width: 64, height: 64,
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.lock_open_rounded, color: Colors.redAccent, size: 32),
                      ),
                      const SizedBox(height: 16),
                      Text('Disable App Lock?',
                          style: TextStyle(fontSize: tp.fs(17), fontWeight: FontWeight.bold, color: tp.textPrimary)),
                      const SizedBox(height: 8),
                      Text('Your PIN will be removed and the app will no longer be locked on startup.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5)),
                      const SizedBox(height: 24),
                      Row(children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(dialogCtx).pop(),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: tp.textSecondary,
                              side: BorderSide(color: tp.textSecondary.withValues(alpha: 0.3)),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: Text('Cancel', style: TextStyle(fontSize: tp.fs(14))),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.of(dialogCtx).pop();
                              tp.update(() { tp.appLockMode = 0; tp.appLockPin = ''; });
                              setSheet(() {});
                              Navigator.of(sheetCtx).pop();
                              // Success dialog on the screen behind
                              showDialog(
                                context: context,
                                builder: (d) => AlertDialog(
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                  backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
                                  content: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const SizedBox(height: 8),
                                      Container(
                                        width: 64, height: 64,
                                        decoration: BoxDecoration(
                                          color: Colors.green.withValues(alpha: 0.12),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.lock_open_rounded, color: Colors.green, size: 32),
                                      ),
                                      const SizedBox(height: 16),
                                      Text('App Lock Disabled',
                                          style: TextStyle(fontSize: tp.fs(17), fontWeight: FontWeight.bold, color: tp.textPrimary)),
                                      const SizedBox(height: 8),
                                      Text('Your PIN has been removed.\nApp lock is now off.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5)),
                                      const SizedBox(height: 24),
                                      SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.green,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(vertical: 13),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          ),
                                          onPressed: () => Navigator.of(d).pop(),
                                          child: Text('Got it', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.bold)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.redAccent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: Text('Disable', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ]),
                    ],
                  ),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.redAccent.withValues(alpha: 0.25)),
              ),
              child: Row(children: [
                const Icon(Icons.lock_open_rounded, color: Colors.redAccent, size: 20),
                const SizedBox(width: 12),
                Text('Disable App Lock',
                    style: TextStyle(fontSize: tp.fs(14), color: Colors.redAccent, fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
        lockOption(icon: Icons.pin_outlined, label: '4-Digit PIN',
            subtitle: 'Use a 4-digit PIN to unlock the app', color: Colors.deepPurple, mode: 1),
        lockOption(icon: Icons.password_rounded, label: '8-Digit PIN',
            subtitle: 'Use an 8-digit PIN for extra security', color: Colors.indigo, mode: 2),
        lockOption(icon: Icons.fingerprint_rounded, label: 'Fingerprint',
            subtitle: 'Use your fingerprint to unlock the app', color: Colors.teal, mode: 3),
      ],
    );
  });
}

// =============================================================================
// APP LOCK WRAPPER � lifecycle observer that shows lock screen on resume
// =============================================================================
// PIN SETUP SHEET � proper StatefulWidget so TextField keeps focus across steps
// =============================================================================

class _PinSetupSheet extends StatefulWidget {
  final ThemeProvider tp;
  final int mode;
  final StateSetter parentSetSheet;
  final VoidCallback onSaved;
  final BuildContext screenContext; // screen-level context for post-pop dialogs
  const _PinSetupSheet({
    required this.tp,
    required this.mode,
    required this.parentSetSheet,
    required this.onSaved,
    required this.screenContext,
  });
  @override
  State<_PinSetupSheet> createState() => _PinSetupSheetState();
}

class _PinSetupSheetState extends State<_PinSetupSheet> {
  late final int _pinLength;
  late final TextEditingController _pinCtrl;
  late final TextEditingController _confirmCtrl;
  late final FocusNode _focusNode;
  bool _showConfirm = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _pinLength = widget.mode == 1 ? 4 : 8;
    _pinCtrl = TextEditingController();
    _confirmCtrl = TextEditingController();
    _focusNode = FocusNode();
  }

  @override
  void dispose() {
    _pinCtrl.dispose();
    _confirmCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _trySubmit() {
    if (!_showConfirm) {
      if (_pinCtrl.text.length == _pinLength) {
        setState(() { _showConfirm = true; _errorMsg = null; });
        // Clear confirm field and re-focus for the confirm step
        _confirmCtrl.clear();
        WidgetsBinding.instance.addPostFrameCallback((_) => _focusNode.requestFocus());
      } else {
        setState(() => _errorMsg = 'Enter a $_pinLength-digit PIN.');
      }
    } else {
      if (_confirmCtrl.text == _pinCtrl.text) {
        final tp = widget.tp;
        tp.update(() {
          tp.appLockMode = widget.mode;
          tp.appLockPin = _pinCtrl.text;
        });
        // Close the sheet first, then show the success dialog on the screen behind
        Navigator.of(context).pop();
        Future.delayed(const Duration(milliseconds: 300), () {
          showDialog(
            context: widget.screenContext,
            barrierDismissible: false,
            builder: (dialogCtx) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 8),
                  Container(
                    width: 64, height: 64,
                    decoration: BoxDecoration(
                      color: Colors.deepPurple.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.lock_rounded, color: Colors.deepPurple, size: 32),
                  ),
                  const SizedBox(height: 16),
                  Text('App Lock Enabled',
                      style: TextStyle(fontSize: tp.fs(17), fontWeight: FontWeight.bold, color: tp.textPrimary)),
                  const SizedBox(height: 8),
                  Text(
                    'Your $_pinLength-digit PIN has been saved.\nApp lock is now active.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => Navigator.of(dialogCtx).pop(),
                      child: Text('Got it', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          );
        });
      } else {
        setState(() {
          _errorMsg = 'PINs do not match. Try again.';
          _confirmCtrl.clear();
        });
        WidgetsBinding.instance.addPostFrameCallback((_) => _focusNode.requestFocus());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tp = widget.tp;
    final activeCtrl = _showConfirm ? _confirmCtrl : _pinCtrl;

    return Container(
      decoration: BoxDecoration(
        color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Handle
          Container(
            width: 40, height: 4,
            decoration: BoxDecoration(
              color: tp.textSecondary.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),
          Container(
            width: 64, height: 64,
            decoration: BoxDecoration(
              color: Colors.deepPurple.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.lock_outline_rounded, color: Colors.deepPurple, size: 30),
          ),
          const SizedBox(height: 16),
          Text(
            _showConfirm ? 'Confirm PIN' : 'Set $_pinLength-Digit PIN',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            _showConfirm
                ? 'Re-enter your PIN to confirm.'
                : 'Enter a $_pinLength-digit PIN to lock the app.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary),
          ),
          const SizedBox(height: 28),
          // PIN dot indicators
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: AnimatedBuilder(
              animation: activeCtrl,
              builder: (_, _) => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_pinLength, (i) {
                  final filled = activeCtrl.text.length > i;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    width: 16, height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled ? Colors.deepPurple : Colors.transparent,
                      border: Border.all(
                        color: Colors.deepPurple.withValues(alpha: 0.5), width: 2),
                    ),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_errorMsg != null) ...[
            Text(_errorMsg!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: tp.fs(12), color: Colors.redAccent)),
            const SizedBox(height: 10),
          ],
          // Single TextField � controller swaps but focus node stays constant
          TextField(
            controller: activeCtrl,
            focusNode: _focusNode,
            keyboardType: TextInputType.number,
            maxLength: _pinLength,
            obscureText: true,
            autofocus: true,
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              counterText: '',
              filled: true,
              fillColor: tp.inputFill,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none),
              hintText: List.generate(_pinLength, (_) => '�').join('  '),
              hintStyle: TextStyle(color: tp.textSecondary, fontSize: tp.fs(18)),
            ),
            style: TextStyle(
                color: tp.textPrimary, letterSpacing: 8, fontSize: tp.fs(20)),
            onChanged: (_) => setState(() => _errorMsg = null),
            onSubmitted: (_) => _trySubmit(),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _trySubmit,
              child: Text(
                _showConfirm ? 'Confirm PIN' : 'Next',
                style: TextStyle(
                    fontSize: tp.fs(15), fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// APP LOCK WRAPPER � lifecycle observer that shows lock screen on resume
// =============================================================================

class AppLockWrapper extends StatefulWidget {
  final Widget child;
  const AppLockWrapper({super.key, required this.child});
  @override
  State<AppLockWrapper> createState() => _AppLockWrapperState();
}

class _AppLockWrapperState extends State<AppLockWrapper> with WidgetsBindingObserver {
  bool _locked = false;
  bool _initialized = false;
  bool _wentToBackground = false;
  // Prevent re-locking while the biometric prompt is active
  bool _biometricPromptActive = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (themeProvider.appLockMode != 0) {
        setState(() => _locked = true);
      }
      _initialized = true;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_initialized) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      // Don't mark as background if the biometric prompt caused the pause
      if (!_biometricPromptActive) _wentToBackground = true;
    }
    if (state == AppLifecycleState.resumed &&
        _wentToBackground &&
        themeProvider.appLockMode != 0) {
      _wentToBackground = false;
      setState(() => _locked = true);
    }
  }

  void _unlock() {
    _biometricPromptActive = false;
    if (mounted) setState(() => _locked = false);
  }

  void _setBiometricPromptActive(bool active) {
    _biometricPromptActive = active;
  }

  @override
  Widget build(BuildContext context) {
    if (_locked) {
      return AppLockScreen(
        onUnlocked: _unlock,
        onBiometricPromptStateChanged: _setBiometricPromptActive,
      );
    }
    return widget.child;
  }
}

// =============================================================================
// APP LOCK SCREEN � PIN or biometric unlock UI
// =============================================================================

class AppLockScreen extends StatefulWidget {
  final VoidCallback onUnlocked;
  final void Function(bool active)? onBiometricPromptStateChanged;
  const AppLockScreen({
    super.key,
    required this.onUnlocked,
    this.onBiometricPromptStateChanged,
  });
  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> with SingleTickerProviderStateMixin {
  final LocalAuthentication _localAuth = LocalAuthentication();
  late final AnimationController _shakeCtrl;
  late final Animation<double> _shakeAnim;

  final List<int> _entered = [];
  String? _errorMsg;
  bool _biometricInProgress = false;

  // Lockout state
  int _failedAttempts = 0;
  bool _isLockedOut = false;
  int _lockoutSecondsLeft = 0;
  Timer? _lockoutTimer;

  int get _pinLength => themeProvider.appLockMode == 1 ? 4 : 8;
  bool get _isBiometric => themeProvider.appLockMode == 3;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _shakeAnim = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _shakeCtrl, curve: Curves.elasticIn));
    if (_isBiometric) {
      // Delay slightly so the screen is fully rendered before the prompt appears
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) _tryBiometric();
      });
    }
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    _lockoutTimer?.cancel();
    super.dispose();
  }

  Future<void> _tryBiometric() async {
    if (_biometricInProgress || !mounted) return;
    setState(() {
      _biometricInProgress = true;
      _errorMsg = null;
    });
    widget.onBiometricPromptStateChanged?.call(true);
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      if (!canCheck && !isSupported) {
        if (mounted) setState(() => _errorMsg = 'Biometrics not available on this device.');
        widget.onBiometricPromptStateChanged?.call(false);
        setState(() => _biometricInProgress = false);
        return;
      }
      final ok = await _localAuth.authenticate(
        localizedReason: 'Authenticate to unlock MediTrack',
        options: const AuthenticationOptions(
          biometricOnly: false, // false = allows device PIN/pattern as fallback
          stickyAuth: false,
        ),
      );
      widget.onBiometricPromptStateChanged?.call(false);
      if (ok && mounted) {
        widget.onUnlocked();
      } else if (mounted) {
        setState(() {
          _biometricInProgress = false;
          _errorMsg = 'Authentication failed. Tap the fingerprint icon to try again.';
        });
      }
    } on Exception catch (e) {
      widget.onBiometricPromptStateChanged?.call(false);
      if (!mounted) return;
      final msg = e.toString();
      String friendly;
      if (msg.contains('NotEnrolled') || msg.contains('notEnrolled')) {
        friendly = 'No fingerprint enrolled. Please set one up in device Settings.';
      } else if (msg.contains('LockedOut') || msg.contains('lockedOut')) {
        friendly = 'Too many attempts. Try again later or use PIN.';
      } else if (msg.contains('NotAvailable') || msg.contains('notAvailable')) {
        friendly = 'Biometrics not available on this device.';
      } else if (msg.contains('canceled') || msg.contains('cancelled')) {
        friendly = 'Authentication cancelled. Tap the fingerprint icon to try again.';
      } else {
        friendly = 'Authentication error. Tap the fingerprint icon to retry.';
      }
      setState(() {
        _biometricInProgress = false;
        _errorMsg = friendly;
      });
    }
  }

  void _startLockout() {
    _isLockedOut = true;
    _lockoutSecondsLeft = 15;
    _lockoutTimer?.cancel();
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        _lockoutSecondsLeft--;
        if (_lockoutSecondsLeft <= 0) {
          _isLockedOut = false;
          _failedAttempts = 0;
          _errorMsg = null;
          t.cancel();
        }
      });
    });
  }

  void _onDigit(int d) {
    if (_isLockedOut || _entered.length >= _pinLength) return;
    setState(() {
      _entered.add(d);
      _errorMsg = null;
    });
    if (_entered.length == _pinLength) {
      Future.delayed(const Duration(milliseconds: 120), _checkPin);
    }
  }

  void _onDelete() {
    if (_isLockedOut || _entered.isEmpty) return;
    setState(() => _entered.removeLast());
  }

  void _checkPin() {
    final entered = _entered.map((d) => d.toString()).join();
    if (entered == themeProvider.appLockPin) {
      widget.onUnlocked();
    } else {
      _shakeCtrl.forward(from: 0);
      _failedAttempts++;
      setState(() {
        _entered.clear();
        if (_failedAttempts >= 3) {
          _errorMsg = null;
          _startLockout();
        } else {
          final remaining = 3 - _failedAttempts;
          _errorMsg = 'Incorrect PIN. $remaining attempt${remaining == 1 ? '' : 's'} remaining.';
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: tp.isDark
                ? [const Color(0xFF0A1628), const Color(0xFF000D1A)]
                : [const Color(0xFF90CAF9), const Color(0xFFE3F2FD)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Icon
                  Container(
                    width: 80, height: 80,
                    decoration: BoxDecoration(
                      color: Colors.deepPurple.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isBiometric ? Icons.fingerprint_rounded : Icons.lock_rounded,
                      color: Colors.deepPurple, size: 44,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text('App Locked',
                      style: TextStyle(fontSize: tp.fs(24), fontWeight: FontWeight.bold, color: tp.textPrimary)),
                  const SizedBox(height: 6),
                  Text(
                    _isBiometric
                        ? 'Use your fingerprint or device PIN to unlock'
                        : 'Enter your $_pinLength-digit PIN to continue',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary),
                  ),
                  const SizedBox(height: 32),

                  if (_isBiometric) ...[
                    GestureDetector(
                      onTap: _biometricInProgress ? null : _tryBiometric,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 90, height: 90,
                        decoration: BoxDecoration(
                          color: _biometricInProgress
                              ? Colors.teal.withValues(alpha: 0.2)
                              : Colors.teal.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.teal.withValues(alpha: _biometricInProgress ? 0.7 : 0.4),
                            width: 2,
                          ),
                        ),
                        child: _biometricInProgress
                            ? const Center(child: SizedBox(
                                width: 32, height: 32,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5, color: Colors.teal)))
                            : const Icon(Icons.fingerprint_rounded, color: Colors.teal, size: 48),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _biometricInProgress ? 'Authenticating�' : 'Tap to authenticate',
                      style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary),
                    ),
                    if (_errorMsg != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          _errorMsg!,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: tp.fs(12), color: Colors.redAccent, height: 1.4),
                        ),
                      ),
                    ],
                  ] else ...[

                    // Lockout banner
                    if (_isLockedOut) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
                        ),
                        child: Column(children: [
                          const Icon(Icons.lock_clock_rounded, color: Colors.redAccent, size: 28),
                          const SizedBox(height: 8),
                          Text('Too many incorrect attempts',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.bold, color: Colors.redAccent)),
                          const SizedBox(height: 4),
                          Text('Try again in $_lockoutSecondsLeft second${_lockoutSecondsLeft == 1 ? '' : 's'}',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary)),
                        ]),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // PIN dots
                    AnimatedBuilder(
                      animation: _shakeAnim,
                      builder: (_, child) => Transform.translate(
                        offset: Offset(_shakeCtrl.isAnimating
                            ? 10 * (0.5 - (_shakeAnim.value - 0.5).abs()) * 10 * (1 - _shakeAnim.value)
                            : 0, 0),
                        child: child,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_pinLength, (i) {
                          final filled = i < _entered.length;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                            width: 18, height: 18,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: filled
                                  ? Colors.deepPurple
                                  : Colors.deepPurple.withValues(alpha: 0.15),
                              border: Border.all(
                                color: filled
                                    ? Colors.deepPurple
                                    : Colors.deepPurple.withValues(alpha: 0.4),
                                width: 2,
                              ),
                            ),
                          );
                        }),
                      ),
                    ),

                    // Error message
                    AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      child: _errorMsg != null
                          ? Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(_errorMsg!,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: tp.fs(12), color: Colors.redAccent)),
                            )
                          : const SizedBox.shrink(),
                    ),

                    const SizedBox(height: 28),

                    // Number pad
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 280),
                      child: Column(
                        children: [
                          for (final row in [
                            [1, 2, 3],
                            [4, 5, 6],
                            [7, 8, 9],
                          ])
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: row.map((d) => _DialButton(
                                  label: '$d',
                                  onTap: _isLockedOut ? null : () => _onDigit(d),
                                  tp: tp,
                                )).toList(),
                              ),
                            ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const SizedBox(width: 72),
                              _DialButton(label: '0', onTap: _isLockedOut ? null : () => _onDigit(0), tp: tp),
                              SizedBox(
                                width: 72, height: 72,
                                child: GestureDetector(
                                  onTap: _onDelete,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.transparent,
                                      borderRadius: BorderRadius.circular(36),
                                    ),
                                    child: Icon(Icons.backspace_outlined,
                                        color: _isLockedOut
                                            ? tp.textSecondary.withValues(alpha: 0.3)
                                            : tp.textSecondary,
                                        size: 24),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Biometric fallback � always show when in fingerprint mode
                  // so the user is never fully locked out
                  if (_isBiometric) ...[
                    const SizedBox(height: 24),
                    if (themeProvider.appLockPin.isNotEmpty)
                      TextButton.icon(
                        onPressed: () => showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (_) => _PinFallbackSheet(
                            pinLength: themeProvider.appLockPin.length,
                            onUnlocked: widget.onUnlocked,
                          ),
                        ),
                        icon: Icon(Icons.pin_outlined, color: tp.textSecondary, size: 18),
                        label: Text('Use PIN instead',
                            style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary)),
                      ),
                    // Emergency: disable lock if biometrics completely fail
                    TextButton.icon(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (_) => AlertDialog(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
                            title: Text('Disable App Lock?',
                              style: TextStyle(fontSize: tp.fs(16), fontWeight: FontWeight.bold, color: tp.textPrimary)),
                            content: Text(
                              'If your fingerprint is not working, you can disable the app lock to regain access. You can re-enable it in Settings.',
                              style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: Text('Cancel', style: TextStyle(color: tp.textSecondary)),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.redAccent, foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: () {
                                  Navigator.pop(context);
                                  themeProvider.update(() {
                                    themeProvider.appLockMode = 0;
                                    themeProvider.appLockPin = '';
                                  });
                                  widget.onUnlocked();
                                },
                                child: const Text('Disable & Enter'),
                              ),
                            ],
                          ),
                        );
                      },
                      icon: Icon(Icons.lock_open_rounded, color: tp.textSecondary.withValues(alpha: 0.6), size: 16),
                      label: Text('Can\'t use fingerprint?',
                          style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary.withValues(alpha: 0.6))),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Dial button widget for the PIN pad
class _DialButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final ThemeProvider tp;
  const _DialButton({required this.label, required this.onTap, required this.tp});

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 72, height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: disabled
              ? tp.isDark
                  ? Colors.white.withValues(alpha: 0.03)
                  : Colors.black.withValues(alpha: 0.03)
              : tp.isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.white.withValues(alpha: 0.7),
          boxShadow: disabled ? null : [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: tp.fs(22),
              fontWeight: FontWeight.w600,
              color: disabled
                  ? tp.textSecondary.withValues(alpha: 0.3)
                  : tp.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _PinFallbackSheet extends StatefulWidget {
  final int pinLength;
  final VoidCallback onUnlocked;
  const _PinFallbackSheet({required this.pinLength, required this.onUnlocked});
  @override
  State<_PinFallbackSheet> createState() => _PinFallbackSheetState();
}

class _PinFallbackSheetState extends State<_PinFallbackSheet> {
  final TextEditingController _ctrl = TextEditingController();
  String? _error;

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  void _tryPin() {
    if (_ctrl.text == themeProvider.appLockPin) {
      Navigator.pop(context);
      widget.onUnlocked();
    } else {
      _ctrl.clear();
      setState(() => _error = 'Incorrect PIN. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4,
                decoration: BoxDecoration(color: tp.textSecondary.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            Text('Enter PIN',
                style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary)),
            const SizedBox(height: 6),
            Text('Enter your ${widget.pinLength}-digit PIN to unlock.',
                style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary)),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(widget.pinLength, (i) {
                final filled = _ctrl.text.length > i;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  width: 14, height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled ? Colors.deepPurple : Colors.transparent,
                    border: Border.all(color: Colors.deepPurple.withValues(alpha: 0.5), width: 2),
                  ),
                );
              }),
            ),
            const SizedBox(height: 16),
            if (_error != null)
              Text(_error!, style: TextStyle(fontSize: tp.fs(12), color: Colors.redAccent)),
            const SizedBox(height: 8),
            TextField(
              controller: _ctrl,
              keyboardType: TextInputType.number,
              maxLength: widget.pinLength,
              obscureText: true,
              autofocus: true,
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                counterText: '',
                filled: true,
                fillColor: tp.inputFill,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                hintText: List.generate(widget.pinLength, (_) => '�').join('  '),
                hintStyle: TextStyle(color: tp.textSecondary, fontSize: tp.fs(18)),
              ),
              style: TextStyle(color: tp.textPrimary, letterSpacing: 8, fontSize: tp.fs(20)),
              onChanged: (_) => setState(() => _error = null),
              onSubmitted: (_) => _tryPin(),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _tryPin,
                child: Text('Unlock',
                    style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  double _pageOffset = 0.0;
  late final AnimationController _floatController;
  late final Animation<double> _floatAnim;

  static const _bgColor = Color(0xFF5BB8F5);

  final List<Map<String, String>> _pages = [
    {
      'title': 'Welcome to MediTrack!',
      'subtitle':
          'Your smart assistant for managing medications safely and on time.',
    },
    {
      'title': 'Never Miss a Dose',
      'subtitle':
          'Receive timely reminders so you always take your medicine when needed.',
    },
    {
      'title': 'Track Your Health',
      'subtitle':
          'Monitor your medication history and stay in control of your wellness.',
    },
  ];

  final List<Map<String, dynamic>> _pageConfig = [
    {
      'icon': Icons.health_and_safety_rounded,
      'badges': [
        {'icon': Icons.medication_rounded, 'color': Color(0xFFFFC107)},
        {'icon': Icons.access_time_rounded, 'color': Color(0xFF80DEEA)},
        {'icon': Icons.calendar_today_rounded, 'color': Color(0xFFA5D6A7)},
      ],
    },
    {
      'icon': Icons.alarm_rounded,
      'badges': [
        {
          'icon': Icons.notifications_active_rounded,
          'color': Color(0xFFFFC107),
        },
        {
          'icon': Icons.check_circle_outline_rounded,
          'color': Color(0xFF80DEEA),
        },
        {'icon': Icons.timelapse_rounded, 'color': Color(0xFFA5D6A7)},
      ],
    },
    {
      'icon': Icons.favorite_rounded,
      'badges': [
        {'icon': Icons.tips_and_updates_rounded, 'color': Color(0xFFFFC107)},
        {'icon': Icons.spa_rounded, 'color': Color(0xFF80DEEA)},
        {'icon': Icons.emoji_emotions_rounded, 'color': Color(0xFFA5D6A7)},
      ],
    },
  ];

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _floatAnim = Tween<double>(begin: -10, end: 10).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );
    _pageController.addListener(() {
      if (mounted) {
        setState(
          () => _pageOffset = _pageController.page ?? _currentPage.toDouble(),
        );
      }
    });
  }

  @override
  void dispose() {
    _floatController.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const NotificationPermissionScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              flex: 55,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: size.width * 0.72,
                    height: size.width * 0.72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.10),
                    ),
                  ),
                  Container(
                    width: size.width * 0.52,
                    height: size.width * 0.52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.13),
                    ),
                  ),
                  AnimatedBuilder(
                    animation: _floatAnim,
                    builder: (_, child) => Transform.translate(
                      offset: Offset(0, _floatAnim.value),
                      child: child,
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 400),
                      child: Icon(
                        (_pageConfig[_currentPage]['icon'] as IconData),
                        key: ValueKey(_currentPage),
                        size: size.width * 0.38,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: PageView.builder(
                      controller: _pageController,
                      onPageChanged: (i) => setState(() => _currentPage = i),
                      itemCount: _pages.length,
                      itemBuilder: (context, i) {
                        final badges =
                            _pageConfig[i]['badges']
                                as List<Map<String, dynamic>>;
                        return Stack(
                          children: [
                            Positioned(
                              top: size.height * 0.04,
                              left: size.width * 0.06,
                              child: _badge(badges[0]),
                            ),
                            Positioned(
                              top: size.height * 0.06,
                              right: size.width * 0.06,
                              child: _badge(badges[1]),
                            ),
                            Positioned(
                              bottom: size.height * 0.04,
                              right: size.width * 0.10,
                              child: _badge(badges[2]),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 45,
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(36),
                    topRight: Radius.circular(36),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(32, 32, 32, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        _pages.length,
                        (d) => AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: d == _currentPage ? 28 : 10,
                          height: 6,
                          decoration: BoxDecoration(
                            color: d == _currentPage
                                ? _bgColor
                                : const Color(0xFFCFD8DC),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final w = constraints.maxWidth;
                          return ClipRect(
                            child: Stack(
                              children: List.generate(_pages.length, (i) {
                                final dx = (i - _pageOffset) * w;
                                return Transform.translate(
                                  offset: Offset(dx, 0),
                                  child: SizedBox(
                                    width: w,
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.start,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Text(
                                          _pages[i]['title']!,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 36,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF0D2B6B),
                                            height: 1.3,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          _pages[i]['subtitle']!,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 20,
                                            color: Colors.blueGrey.shade400,
                                            height: 1.6,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(
                      width: 200,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: _bgColor,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(40),
                            side: BorderSide(
                              color: _bgColor.withValues(alpha: 0.35),
                            ),
                          ),
                          elevation: 6,
                          shadowColor: _bgColor.withValues(alpha: 0.3),
                        ),
                        onPressed: _next,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: Text(
                            _currentPage < _pages.length - 1
                                ? 'Next'
                                : 'Get Started',
                            key: ValueKey(_currentPage < _pages.length - 1),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    GestureDetector(
                      onTap: () => Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const AuthScreen()),
                      ),
                      child: Text.rich(
                        TextSpan(
                          text: 'Already have an account? ',
                          style: TextStyle(
                            color: Colors.blueGrey.shade400,
                            fontSize: 15,
                          ),
                          children: [
                            TextSpan(
                              text: 'Sign In',
                              style: TextStyle(
                                color: _bgColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _badge(Map<String, dynamic> b) {
    final color = b['color'] as Color;
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Icon(b['icon'] as IconData, color: color, size: 26),
    );
  }
}

//////////////////////////////////////////////////////////////
// ?? THEME PROVIDER
//////////////////////////////////////////////////////////////

//////////////////////////////////////////////////////////////
// ?? NOTIFICATION PERMISSION SCREEN
//////////////////////////////////////////////////////////////

class NotificationPermissionScreen extends StatefulWidget {
  const NotificationPermissionScreen({super.key});
  @override
  State<NotificationPermissionScreen> createState() => _NotificationPermissionScreenState();
}

class _NotificationPermissionScreenState extends State<NotificationPermissionScreen> {
  final List<bool> _checked = [true, true, true];

  static const _features = [
    (Icons.alarm_rounded,        'Timely reminders for every dose',          Color(0xFF29B6F6)),

    (Icons.bar_chart_rounded,    'Weekly Health Reports on your progress',   Color(0xFF66BB6A)),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              const SizedBox(height: 20),
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const OnboardingScreen()),
                    ),
                    child: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF78909C), size: 20),
                  ),
                  const Spacer(),
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle, color: Colors.white,
                      boxShadow: [BoxShadow(color: const Color(0xFF29B6F6).withValues(alpha: 0.25), blurRadius: 10)],
                    ),
                    child: const Icon(Icons.medical_services_rounded, color: Color(0xFF29B6F6), size: 24),
                  ),
                  const Spacer(),
                  const SizedBox(width: 20),
                ],
              ),
              const SizedBox(height: 32),
              const Text(
                'Turn on Notifications',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF0D1B2A)),
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose what you want to be notified about',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: Color(0xFF78909C)),
              ),
              const SizedBox(height: 32),
              // Preview card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF4FF),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFB3DFF7)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36, height: 36,
                      decoration: const BoxDecoration(color: Color(0xFFEAF4FF), shape: BoxShape.circle),
                      child: const Icon(Icons.notifications_active_rounded, color: Color(0xFF29B6F6), size: 20),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('MediTrack', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0D1B2A), fontSize: 15)),
                          Text('Time to take your medicine!', style: TextStyle(color: Color(0xFF78909C), fontSize: 13)),
                        ],
                      ),
                    ),
                    Container(width: 10, height: 10, decoration: const BoxDecoration(color: Color(0xFF29B6F6), shape: BoxShape.circle)),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              // Selectable feature list
              ...List.generate(_features.length, (i) {
                final (icon, label, color) = _features[i];
                return GestureDetector(
                  onTap: () => setState(() => _checked[i] = !_checked[i]),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(
                      color: _checked[i] ? color.withValues(alpha: 0.08) : Colors.grey.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _checked[i] ? color.withValues(alpha: 0.4) : Colors.grey.withValues(alpha: 0.2),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40, height: 40,
                          decoration: BoxDecoration(
                            color: _checked[i] ? color.withValues(alpha: 0.15) : Colors.grey.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(icon, color: _checked[i] ? color : Colors.grey, size: 20),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            label,
                            style: TextStyle(
                              fontSize: 14,
                              color: _checked[i] ? const Color(0xFF0D1B2A) : Colors.grey,
                              fontWeight: _checked[i] ? FontWeight.w600 : FontWeight.normal,
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 26, height: 26,
                          decoration: BoxDecoration(
                            color: _checked[i] ? color : Colors.transparent,
                            shape: BoxShape.circle,
                            border: Border.all(color: _checked[i] ? color : Colors.grey.withValues(alpha: 0.4), width: 2),
                          ),
                          child: _checked[i]
                              ? const Icon(Icons.check_rounded, color: Colors.white, size: 15)
                              : null,
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF29B6F6),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    elevation: 4,
                    shadowColor: const Color(0xFF29B6F6).withValues(alpha: 0.4),
                  ),
                  onPressed: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const AuthScreen()),
                  ),
                  child: const Text('TURN ON', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19, letterSpacing: 1.2)),
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AuthScreen())),
                child: const Text('Skip this', style: TextStyle(color: Color(0xFF78909C), fontSize: 18)),
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}

//////////////////////////////////////////////////////////////
// ?? AUTH SCREEN
//////////////////////////////////////////////////////////////

class AuthScreen extends StatefulWidget {
  final bool isAddAccountMode;
  const AuthScreen({super.key, this.isAddAccountMode = false});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  bool _obscurePass = true;
  String _loginError = "";
  String? _selectedRole;
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  late final VoidCallback _themeListener;
  late final AnimationController _animCtrl;
  late final Animation<double> _sweepAnim;

  @override
  void initState() {
    super.initState();
    _themeListener = () {
      if (mounted) setState(() {});
    };
    themeProvider.addListener(_themeListener);

    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _sweepAnim = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.linear));
  }

  @override
  void dispose() {
    themeProvider.removeListener(_themeListener);
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  void _login() async {
    final email = _emailCtrl.text.trim();
    final pass  = _passCtrl.text;
    setState(() => _loginError = '');

    if (_selectedRole == null) {
      setState(() => _loginError = 'Please select your role.');
      return;
    }
    if (email.isEmpty || pass.isEmpty) {
      setState(() => _loginError = 'Email and password are required.');
      return;
    }

    try {
      final rows = await supabase
          .from('users')
          .select()
          .eq('email', email.toLowerCase())
          .eq('role', _selectedRole!)
          .limit(1);

      if (rows.isEmpty) {
        setState(() => _loginError = 'No account found with this email and role.');
        return;
      }

      final r = rows[0];
      if (r['password'] != hashPassword(pass)) {
        setState(() => _loginError = 'Incorrect password.');
        return;
      }

      final acc = UserAccount(
        firstName: r['first_name'] ?? '',
        lastName:  r['last_name']  ?? '',
        email:     r['email'],
        password:  r['password']   ?? '',
        dob:       r['dob']        ?? '',
        gender:    r['gender']     ?? '',
        role:      r['role'],
        phone:     r['phone']      ?? '',
        weight:    r['weight']     ?? '',
        height:    r['height']     ?? '',
        bloodType: r['blood_type'] ?? '',
        allergies: r['allergies']  ?? '',
        emergencyName:         r['emergency_name']         ?? '',
        emergencyRelationship: r['emergency_relationship'] ?? '',
        emergencyPhone:        r['emergency_phone']        ?? '',
        photoUrl:              r['photo_url']              ?? '',
      );
      UserDatabase.add(acc);
      UserDatabase.currentUser = acc;
      UserDatabase.recordLogin(acc);
      await themeProvider.loadSettings(); // reload lock for this account

      // Load medicines from Supabase
      try {
        final meds = await fetchMedicines(acc.email.toLowerCase());
        MedicineStore.medicines.clear();
        MedicineStore.medicines.addAll(meds);
      } catch (_) {}

      // Persist session
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('session_email', acc.email.toLowerCase());
      await prefs.setString('session_role',  acc.role);

      _passCtrl.clear();
      if (mounted) {
        if (widget.isAddAccountMode) {
          // Switch account mode ? go to Dashboard clearing the whole stack
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const DashboardScreen()),
            (route) => false,
          );
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const DashboardScreen()),
          );
        }
      }
    } catch (e) {
      setState(() => _loginError = 'Login failed: ${e.toString()}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final size = MediaQuery.of(context).size;

    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: widget.isAddAccountMode
            ? IconButton(
                icon: Icon(Icons.arrow_back_ios_new_rounded,
                    color: themeProvider.textPrimary, size: 20),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _buildThemeToggle(),
          ),
        ],
      ),
      body: Stack(
        children: [
          _buildBackground(),
          SafeArea(
            child: SizedBox(
              height:
                  size.height -
                  MediaQuery.of(context).padding.top -
                  MediaQuery.of(context).padding.bottom,
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(
                    left: 24,
                    right: 24,
                    top: 8,
                    bottom: 24,
                  ),
                  child: AnimatedBuilder(
                    animation: _sweepAnim,
                    builder: (_, child) => CustomPaint(
                      painter: _SweepBorderPainter(
                        progress: _sweepAnim.value,
                        radius: 28,
                        borderRadius: 28,
                      ),
                      child: child,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                        child: Container(
                          width: size.width * 0.92,
                          decoration: BoxDecoration(
                            color: tp.glassColor,
                            borderRadius: BorderRadius.circular(28),
                          ),
                          padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // -- Logo + title ----------------
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFF0288D1),
                                          Color(0xFF00BCD4),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.medication_rounded,
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'MediTrack',
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: tp.textPrimary,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Your personal medicine companion',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: tp.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 28),

                              // -- Fields ----------------------
                              _buildTextField(
                                controller: _emailCtrl,
                                hint: "Email Address",
                                icon: Icons.email_outlined,
                                textCapitalization: TextCapitalization.none,
                              ),
                              const SizedBox(height: 12),
                              _buildTextField(
                                controller: _passCtrl,
                                hint: "Password",
                                icon: Icons.lock_outline,
                                isPassword: true,
                                obscure: _obscurePass,
                                onToggle: () => setState(
                                  () => _obscurePass = !_obscurePass,
                                ),
                                textCapitalization: TextCapitalization.none,
                              ),
                              const SizedBox(height: 12),
                              _buildInlineDropdown<String>(
                                hint: "Role",
                                icon: Icons.badge_outlined,
                                value: _selectedRole,
                                items: const ["Patient", "Guardian", "Family"],
                                itemIcons: const [
                                  Icons.personal_injury_outlined,
                                  Icons.security_outlined,
                                  Icons.people_outline,
                                ],
                                onChanged: (val) =>
                                    setState(() => _selectedRole = val),
                              ),
                              if (_loginError.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                _buildErrorBox(_loginError),
                              ],
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                  ),
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const ForgotPasswordScreen(),
                                    ),
                                  ),
                                  child: Text(
                                    "Forgot Password?",
                                    style: TextStyle(
                                      color: tp.accentText,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xFF0288D1,
                                        ),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            30,
                                          ),
                                        ),
                                        elevation: 2,
                                      ),
                                      onPressed: _login,
                                      child: const Text(
                                        "Login",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: const Color(
                                          0xFF0288D1,
                                        ),
                                        side: const BorderSide(
                                          color: Color(0xFF0288D1),
                                          width: 1.6,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            30,
                                          ),
                                        ),
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _passCtrl.clear();
                                          _selectedRole = null;
                                          _loginError = "";
                                        });
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const CreateAccountScreen(),
                                          ),
                                        );
                                      },
                                      child: const Text(
                                        "Sign Up",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -- Sweeping light border painter -------------------------
class _SweepBorderPainter extends CustomPainter {
  final double progress;
  final double radius;
  final double borderRadius;

  const _SweepBorderPainter({
    required this.progress,
    required this.radius,
    required this.borderRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(borderRadius),
    );

    // Base border ? very faint, always visible
    final basePaint = Paint()
      ..color = const Color(0xFF0288D1).withValues(alpha: 0.20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawRRect(rect, basePaint);

    // Sweeping light segment
    final path = _buildRRectPath(size, borderRadius);
    final pathMetrics = path.computeMetrics().first;
    final total = pathMetrics.length;

    // The glowing segment spans ~25% of the perimeter
    final segmentLength = total * 0.25;
    final startDist = progress * total;
    final endDist = startDist + segmentLength;

    // Extract the segment (handle wrap-around)
    Path segment;
    if (endDist <= total) {
      segment = pathMetrics.extractPath(startDist, endDist);
    } else {
      segment = pathMetrics.extractPath(startDist, total);
      segment.addPath(pathMetrics.extractPath(0, endDist - total), Offset.zero);
    }

    // Draw glow layers ? outermost widest and faintest, innermost sharp
    for (int i = 3; i >= 0; i--) {
      final t = i / 3.0;
      final strokeW = 1.0 + t * 5.0;
      final alpha = (0.60 - t * 0.42).clamp(0.0, 1.0);
      final glowPaint = Paint()
        ..color = const Color(0xFF0288D1).withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round
        ..maskFilter = i > 0 ? MaskFilter.blur(BlurStyle.normal, t * 3) : null;
      canvas.drawPath(segment, glowPaint);
    }
  }

  // Build a complete path tracing the rounded rectangle perimeter
  Path _buildRRectPath(Size size, double r) {
    final path = Path();
    final w = size.width;
    final h = size.height;
    path.moveTo(r, 0);
    path.lineTo(w - r, 0);
    path.arcToPoint(Offset(w, r), radius: Radius.circular(r), clockwise: true);
    path.lineTo(w, h - r);
    path.arcToPoint(
      Offset(w - r, h),
      radius: Radius.circular(r),
      clockwise: true,
    );
    path.lineTo(r, h);
    path.arcToPoint(
      Offset(0, h - r),
      radius: Radius.circular(r),
      clockwise: true,
    );
    path.lineTo(0, r);
    path.arcToPoint(Offset(r, 0), radius: Radius.circular(r), clockwise: true);
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(_SweepBorderPainter old) => old.progress != progress;
}

//////////////////////////////////////////////////////////////
// ?? CREATE ACCOUNT SCREEN
//////////////////////////////////////////////////////////////

class CreateAccountScreen extends StatefulWidget {
  final bool isAddAccountMode;
  const CreateAccountScreen({super.key, this.isAddAccountMode = false});
  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final TextEditingController firstNameController = TextEditingController();
  final TextEditingController lastNameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();
  final TextEditingController dobController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  String? selectedGender;
  String? selectedRole;
  String _countryCode = "+63";
  bool obscurePass = true;
  bool obscureConfirm = true;
  String registerError = "";
  late final VoidCallback _themeListener;

  @override
  void initState() {
    super.initState();
    _themeListener = () {
      if (mounted) setState(() {});
    };
    themeProvider.addListener(_themeListener);
  }

  @override
  void dispose() {
    themeProvider.removeListener(_themeListener);
    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    dobController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  void _showScrollDatePicker(BuildContext context) {
    final tp = themeProvider;
    int selMonth = 1, selDay = 1, selYear = 2000;
    final now = DateTime.now();
    final months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setLocal) {
          int daysInMonth = DateTime(selYear, selMonth + 1, 0).day;
          if (selDay > daysInMonth) selDay = daysInMonth;
          return Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Date of Birth",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: tp.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 160,
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: _scrollPicker(
                            itemCount: 12,
                            initialIndex: selMonth - 1,
                            label: (i) => months[i],
                            onSelected: (i) => setLocal(() => selMonth = i + 1),
                            tp: tp,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          flex: 2,
                          child: _scrollPicker(
                            itemCount: daysInMonth,
                            initialIndex: selDay - 1,
                            label: (i) => (i + 1).toString().padLeft(2, '0'),
                            onSelected: (i) => setLocal(() => selDay = i + 1),
                            tp: tp,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          flex: 3,
                          child: _scrollPicker(
                            itemCount: now.year - 1920 + 1,
                            initialIndex: selYear - 1920,
                            label: (i) => (1920 + i).toString(),
                            onSelected: (i) =>
                                setLocal(() => selYear = 1920 + i),
                            tp: tp,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: tp.textSecondary,
                            side: BorderSide(
                              color: tp.textSecondary.withValues(alpha: 0.4),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text("Cancel"),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0096C7),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () {
                            setState(() {
                              dobController.text =
                                  '${months[selMonth - 1]} $selDay, $selYear';
                            });
                            Navigator.pop(ctx);
                          },
                          child: const Text(
                            "Confirm",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _scrollPicker({
    required int itemCount,
    required int initialIndex,
    required String Function(int) label,
    required ValueChanged<int> onSelected,
    required ThemeProvider tp,
  }) {
    final ctrl = FixedExtentScrollController(initialItem: initialIndex);
    return Container(
      decoration: BoxDecoration(
        color: tp.inputFill,
        borderRadius: BorderRadius.circular(14),
      ),
      child: ListWheelScrollView.useDelegate(
        controller: ctrl,
        itemExtent: 40,
        perspective: 0.003,
        diameterRatio: 1.6,
        physics: const FixedExtentScrollPhysics(),
        onSelectedItemChanged: onSelected,
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: itemCount,
          builder: (context, i) => Center(
            child: Text(
              label(i),
              style: TextStyle(
                fontSize: 15,
                fontWeight: i == initialIndex
                    ? FontWeight.bold
                    : FontWeight.normal,
                color: tp.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _handleRegistration() async {
    final email = emailController.text.trim();
    final phone = phoneController.text.trim();

    if (firstNameController.text.isEmpty ||
        lastNameController.text.isEmpty ||
        email.isEmpty ||
        passwordController.text.isEmpty ||
        dobController.text.isEmpty ||
        phone.isEmpty ||
        selectedGender == null ||
        selectedRole == null) {
      setState(() => registerError = 'All fields are required.');
      return;
    }
    if (!_isValidPhWithCode(phone, _countryCode)) {
      setState(() => registerError = _countryCode == '+63'
          ? 'Enter a valid PH number (e.g. 9171234567).'
          : 'Enter a valid phone number for the selected country.');
      return;
    }
    if (!_isStrongPassword(passwordController.text)) {
      setState(() => registerError =
          'Password must be 8+ chars with uppercase, lowercase, and a number.');
      return;
    }
    if (passwordController.text != confirmPasswordController.text) {
      setState(() => registerError = "Passwords don't match.");
      return;
    }

    setState(() => registerError = '');

    try {
      // Check duplicate in Supabase
      final existing = await supabase
          .from('users')
          .select('id')
          .eq('email', email.toLowerCase())
          .eq('role', selectedRole!)
          .limit(1);

      if (existing.isNotEmpty) {
        setState(() => registerError =
            'An account with this email and role already exists.');
        return;
      }

      final newAcc = UserAccount(
        firstName: firstNameController.text.trim(),
        lastName:  lastNameController.text.trim(),
        email:     email,
        password:  hashPassword(passwordController.text),
        dob:       dobController.text,
        gender:    selectedGender!,
        role:      selectedRole!,
        phone:     '$_countryCode $phone',
      );

      // Save to Supabase
      await supabase.from('users').insert({
        'first_name': newAcc.firstName,
        'last_name':  newAcc.lastName,
        'email':      newAcc.email.toLowerCase(),
        'password':   newAcc.password,
        'dob':        newAcc.dob,
        'gender':     newAcc.gender,
        'role':       newAcc.role,
        'phone':      newAcc.phone,
      });

      UserDatabase.add(newAcc);
      final createdRole = selectedRole!;

      if (widget.isAddAccountMode) {
        UserDatabase.currentUser = newAcc;
        UserDatabase.recordLogin(newAcc);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('session_email', newAcc.email.toLowerCase());
        await prefs.setString('session_role',  newAcc.role);
        if (mounted) {
          _showCenterDialog(
            context,
            icon: Icons.check_circle_rounded,
            iconColor: Colors.green,
            title: 'Account Added!',
            message: 'Switched to your new $createdRole account.',
            onDismiss: () => Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const DashboardScreen()),
              (route) => false,
            ),
          );
        }
      } else {
        if (mounted) {
          _showCenterDialog(
            context,
            icon: Icons.check_circle_rounded,
            iconColor: Colors.green,
            title: 'Account Created!',
            message:
                'Your $createdRole account has been created. You can now log in.',
            onDismiss: () => Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const AuthScreen()),
              (route) => false,
            ),
          );
        }
      }
    } catch (e) {
      setState(() => registerError = 'Registration failed: ${e.toString()}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: tp.textPrimary),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _buildThemeToggle(),
          ),
        ],
      ),
      body: Stack(
        children: [
          _buildBackground(),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 25,
                  vertical: 20,
                ),
                child: _buildGlassContainer(
                  width: MediaQuery.of(context).size.width * 0.9,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Text(
                          "Join MediTrack",
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: tp.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 25),
                      Text(
                        "Personal Information",
                        style: TextStyle(
                          color: tp.sectionLabel,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Divider(color: Colors.white24),
                      _buildTextField(
                        controller: firstNameController,
                        hint: "First Name",
                        icon: Icons.person,
                      ),
                      const SizedBox(height: 15),
                      _buildTextField(
                        controller: lastNameController,
                        hint: "Last Name",
                        icon: Icons.person_outline,
                      ),
                      const SizedBox(height: 15),
                      GestureDetector(
                        onTap: () => _showScrollDatePicker(context),
                        child: AbsorbPointer(
                          child: TextField(
                            controller: dobController,
                            readOnly: true,
                            style: TextStyle(color: tp.textPrimary),
                            decoration: _inputDecoration(
                              "Date of Birth",
                              Icons.cake,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),
                      _PhoneFieldWidget(
                        controller: phoneController,
                        countryCode: _countryCode,
                        onCountryChanged: (c) =>
                            setState(() => _countryCode = c),
                      ),
                      const SizedBox(height: 15),
                      _buildInlineDropdown<String>(
                        hint: "Gender",
                        icon: Icons.wc,
                        value: selectedGender,
                        items: const ["Male", "Female"],
                        itemIcons: const [Icons.male, Icons.female],
                        onChanged: (val) =>
                            setState(() => selectedGender = val),
                      ),
                      const SizedBox(height: 30),
                      Text(
                        "Account Details",
                        style: TextStyle(
                          color: tp.sectionLabel,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Divider(color: Colors.white24),
                      _buildTextField(
                        controller: emailController,
                        hint: "Email",
                        icon: Icons.email,
                        textCapitalization: TextCapitalization.none,
                      ),
                      const SizedBox(height: 15),
                      _buildTextField(
                        controller: passwordController,
                        hint: "Password",
                        icon: Icons.lock_outline,
                        isPassword: true,
                        obscure: obscurePass,
                        onToggle: () =>
                            setState(() => obscurePass = !obscurePass),
                        onChanged: (_) => setState(() {}),
                        textCapitalization: TextCapitalization.none,
                      ),
                      if (passwordController.text.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _buildPasswordStrength(passwordController.text),
                      ],
                      const SizedBox(height: 15),
                      _buildTextField(
                        controller: confirmPasswordController,
                        hint: "Confirm Password",
                        icon: Icons.lock_clock,
                        isPassword: true,
                        obscure: obscureConfirm,
                        onToggle: () =>
                            setState(() => obscureConfirm = !obscureConfirm),
                        textCapitalization: TextCapitalization.none,
                      ),
                      const SizedBox(height: 15),
                      _buildInlineDropdown<String>(
                        hint: "Role",
                        icon: Icons.badge_outlined,
                        value: selectedRole,
                        items: const ["Patient", "Guardian", "Family"],
                        itemIcons: const [
                          Icons.personal_injury_outlined,
                          Icons.security_outlined,
                          Icons.people_outline,
                        ],
                        onChanged: (val) => setState(() => selectedRole = val),
                      ),
                      if (registerError.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        _buildErrorBox(registerError),
                      ],
                      const SizedBox(height: 30),
                      _buildPrimaryButton("Register", _handleRegistration),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

//////////////////////////////////////////////////////////////
// ?? FORGOT PASSWORD SCREEN
//////////////////////////////////////////////////////////////

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController codeController = TextEditingController();
  final TextEditingController newPassController = TextEditingController();
  final TextEditingController confirmPassController = TextEditingController();

  int step = 1;
  String generatedCode = "";
  String resetError = "";
  bool obscureNewPass = true;
  bool obscureConfirmPass = true;
  late final VoidCallback _themeListener;

  @override
  void initState() {
    super.initState();
    _themeListener = () {
      if (mounted) setState(() {});
    };
    themeProvider.addListener(_themeListener);
  }

  @override
  void dispose() {
    themeProvider.removeListener(_themeListener);
    emailController.dispose();
    codeController.dispose();
    newPassController.dispose();
    confirmPassController.dispose();
    super.dispose();
  }

  void sendCode() async {
    final email = emailController.text.trim();
    setState(() => resetError = '');
    try {
      final rows = await supabase
          .from('users')
          .select('email')
          .eq('email', email.toLowerCase())
          .limit(1);
      if (rows.isNotEmpty) {
        final code = (Random().nextInt(9000) + 1000).toString();
        setState(() {
          generatedCode = code;
          resetError = '';
          step = 2;
        });
        if (mounted) {
          _showCenterDialog(
            context,
            icon: Icons.mark_email_read_rounded,
            iconColor: Colors.blueAccent,
            title: 'Code Sent',
            message: 'Your verification code is: $generatedCode',
            onDismiss: () {},
          );
        }
      } else {
        setState(() => resetError = 'Email not found. Sign up on MediTrack!');
      }
    } catch (e) {
      setState(() => resetError = 'Error: ${e.toString()}');
    }
  }

  void verifyCode() {
    setState(() {
      if (codeController.text == generatedCode && generatedCode.isNotEmpty) {
        resetError = "";
        step = 3;
      } else {
        resetError = "Incorrect verification code. Please try again.";
      }
    });
  }

  void finalizeReset() async {
    final email = emailController.text.trim();
    if (newPassController.text.isEmpty || confirmPassController.text.isEmpty) {
      setState(() => resetError = "Password shouldn't be empty!");
      return;
    }
    if (!_isStrongPassword(newPassController.text)) {
      setState(() => resetError =
          'Password must be 8+ chars with uppercase, lowercase, and a number.');
      return;
    }
    if (newPassController.text != confirmPassController.text) {
      setState(() => resetError = "Passwords don't match!");
      return;
    }
    try {
      await supabase
          .from('users')
          .update({'password': hashPassword(newPassController.text)})
          .eq('email', email.toLowerCase());

      // Also update in-memory if loaded
      UserDatabase.accounts.forEach((k, v) {
        if (v.email.toLowerCase() == email.toLowerCase()) {
          v.password = hashPassword(newPassController.text);
        }
      });
      setState(() => resetError = '');
      if (mounted) {
        _showCenterDialog(
          context,
          icon: Icons.lock_open_rounded,
          iconColor: Colors.green,
          title: 'Password Updated!',
          message: 'Your password has been changed successfully.',
          onDismiss: () => Navigator.pop(context),
        );
      }
    } catch (e) {
      setState(() => resetError = 'Failed: ${e.toString()}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: tp.textPrimary),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _buildThemeToggle(),
          ),
        ],
      ),
      body: Stack(
        children: [
          _buildBackground(),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 25),
                child: _buildGlassContainer(
                  width: MediaQuery.of(context).size.width * 0.9,
                  child: Column(
                    children: [
                      Icon(Icons.lock_reset, size: 50, color: tp.iconColor),
                      const SizedBox(height: 20),
                      Text(
                        "Reset Password",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: tp.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 25),
                      _buildTextField(
                        controller: emailController,
                        hint: "Enter Email",
                        icon: Icons.email,
                        enabled: step == 1,
                        textCapitalization: TextCapitalization.none,
                      ),
                      if (step >= 2) ...[
                        const SizedBox(height: 15),
                        _buildTextField(
                          controller: codeController,
                          hint: "Enter 4-Digit Code",
                          icon: Icons.numbers,
                          enabled: step == 2,
                          textCapitalization: TextCapitalization.none,
                        ),
                      ],
                      if (step == 3) ...[
                        const SizedBox(height: 15),
                        _buildTextField(
                          controller: newPassController,
                          hint: "New Password",
                          icon: Icons.lock_outline,
                          isPassword: true,
                          obscure: obscureNewPass,
                          onToggle: () =>
                              setState(() => obscureNewPass = !obscureNewPass),
                          onChanged: (_) => setState(() {}),
                          textCapitalization: TextCapitalization.none,
                        ),
                        if (newPassController.text.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          _buildPasswordStrength(newPassController.text),
                        ],
                        const SizedBox(height: 15),
                        _buildTextField(
                          controller: confirmPassController,
                          hint: "Confirm Password",
                          icon: Icons.lock_clock,
                          isPassword: true,
                          obscure: obscureConfirmPass,
                          onToggle: () => setState(
                            () => obscureConfirmPass = !obscureConfirmPass,
                          ),
                          textCapitalization: TextCapitalization.none,
                        ),
                      ],
                      if (resetError.isNotEmpty) ...[
                        const SizedBox(height: 15),
                        _buildErrorBox(resetError),
                      ],
                      const SizedBox(height: 30),
                      if (step == 1) _buildPrimaryButton("Send Code", sendCode),
                      if (step == 2)
                        _buildPrimaryButton("Verify Code", verifyCode),
                      if (step == 3)
                        _buildPrimaryButton("Update Password", finalizeReset),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

//////////////////////////////////////////////////////////////
// ?? DASHBOARD SCREEN
//////////////////////////////////////////////////////////////

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int selectedIndex = 0;
  Timer? _alarmTimer;
  late final VoidCallback _themeListener;
  Uint8List? _profileImageBytes;

  @override
  void initState() {
    super.initState();
    _themeListener = () {
      if (mounted) setState(() {});
    };
    themeProvider.addListener(_themeListener);
    _loadProfilePhoto();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final role = UserDatabase.currentUser?.role ?? 'Patient';
      _alarmTimer = startAlarmChecker(context, role);
      scheduleAllAlarms(MedicineStore.medicines, role);
    });
  }

  Future<void> _loadProfilePhoto() async {
    final user = UserDatabase.currentUser;
    if (user == null || user.photoUrl.isEmpty) {
      if (mounted && _profileImageBytes != null) {
        setState(() => _profileImageBytes = null);
      }
      return;
    }
    try {
      final uid = supabase.auth.currentUser?.id;
      final folder = (uid != null && uid.isNotEmpty)
          ? uid
          : user.email.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
      final bytes = await supabase.storage.from('avatars').download('$folder/avatar.jpg');
      if (mounted) setState(() => _profileImageBytes = bytes);
    } catch (_) {}
  }

  @override
  void dispose() {
    themeProvider.removeListener(_themeListener);
    _alarmTimer?.cancel();
    super.dispose();
  }

  void _onItemTapped(int index) => setState(() => selectedIndex = index);

  // -- Time-based greeting -----------------------------------
  String _timeGreeting() {
    final h = DateTime.now().hour;
    if (h >= 5 && h < 12) return 'Good Morning';
    if (h >= 12 && h < 18) return 'Good Afternoon';
    if (h >= 18 && h < 21) return 'Good Evening';
    return 'Good Night';
  }

  IconData _greetingIcon() {
    final h = DateTime.now().hour;
    if (h >= 5 && h < 12) return Icons.wb_sunny_rounded;
    if (h >= 12 && h < 18) return Icons.wb_sunny_outlined;
    if (h >= 18 && h < 21) return Icons.nights_stay_rounded;
    return Icons.bedtime_rounded;
  }

  Color _greetingIconColor() {
    final h = DateTime.now().hour;
    if (h >= 5 && h < 12) return Colors.amber;
    if (h >= 12 && h < 18) return Colors.orange;
    if (h >= 18 && h < 21) return Colors.deepPurple;
    return Colors.indigo;
  }

  static const List<String> _messages = [
    '?? Hope you have a wonderful day ahead!',
    '?? Stay healthy and keep smiling today.',
    '?? Remember to take your medicines on time!',
    '?? You\'re doing amazing � keep it up!',
    '?? Wishing you a day full of good health.',
    '?? Small steps every day lead to big changes.',
    '?? Stay hydrated and take care of yourself!',
    '?? A healthy you is a happy you.',
    '? Today is a great day to feel your best!',
    '?? Sending you positive vibes today!',
    '?? Take care of your body � it is your home.',
    '?? One day at a time � you\'ve got this!',
    '?? Your health journey matters. Keep going!',
    '?? Every dose on time is a win.',
    '?? Breathe deep, stay calm, have a great day.',
    '? Make today count � you deserve the best!',
    '?? Good health is the greatest wealth.',
    '?? Believe in yourself � today is your day!',
    '?? Life\'s better when you\'re feeling well!',
    '?? Stay consistent � your future self will thank you.',
    '?? You\'re stronger than you think. Keep shining!',
    '?? Enjoy today to the fullest � you deserve it.',
    '?? Your wellness is our priority. Have a great day!',
    '?? Don\'t forget: rest is part of healing too.',
    '?? Great days start with healthy habits!',
    '?? We\'re rooting for you every step of the way.',
    '?? Cherish your health � it is your greatest asset.',
    '?? A little progress each day adds up to big results.',
    '?? Keep going � every step forward counts!',
    '?? Here\'s to a happy, healthy day ahead!',
  ];

  String _dailyMessage(String name) {
    // Seed with today's date so the message stays the same all day
    final today = DateTime.now();
    final seed = today.year * 10000 + today.month * 100 + today.day;
    return _messages[seed % _messages.length];
  }

  // -- Facebook-style account menu -------------------------
  void _showAccountMenu(BuildContext context) {
    final tp = themeProvider;
    final user = UserDatabase.currentUser;
    if (user == null) return;
    final fullName = user.fullName;
    final role = user.role;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _AccountMenuSheet(
        tp: tp,
        user: user,
        fullName: fullName,
        role: role,
        profileImageBytes: _profileImageBytes,
        onProfileTap: () {
          Navigator.pop(context);
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()))
              .then((_) { _loadProfilePhoto(); setState(() {}); });
        },
        onSwitchAccount: () {
          Navigator.pop(context);
          Navigator.push(context, MaterialPageRoute(builder: (_) => const SwitchAccountScreen()))
              .then((_) => setState(() {}));
        },
        onCreateAccount: () {
          Navigator.pop(context);
          Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateAccountScreen()));
        },
        onDeleteAccount: () {
          Navigator.pop(context);
          showDialog(            context: context,
            builder: (_) => Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 64, height: 64, decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.10), shape: BoxShape.circle), child: const Icon(Icons.delete_forever_rounded, color: Colors.redAccent, size: 30)),
                  const SizedBox(height: 16),
                  Text('Delete Account?', style: TextStyle(fontSize: tp.fs(20), fontWeight: FontWeight.bold, color: tp.textPrimary)),
                  const SizedBox(height: 10),
                  Text('This will permanently delete your account, all medicines, and history. This cannot be undone.', textAlign: TextAlign.center, style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5)),
                  const SizedBox(height: 26),
                  Row(children: [
                    Expanded(child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(foregroundColor: tp.textSecondary, side: BorderSide(color: tp.textSecondary.withValues(alpha: 0.3)), padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      child: Text('Cancel', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w600)),
                    )),
                    const SizedBox(width: 12),
                    Expanded(child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(context);
                        final u = UserDatabase.currentUser;
                        if (u == null) return;
                        final email = u.email.toLowerCase();
                        final role = u.role;
                        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Deleting account...'), duration: Duration(seconds: 10)));
                        try {
                          await supabase.from('medicine_logs').delete().eq('user_email', email);
                          await supabase.from('medicines').delete().eq('user_email', email);
                          try {
                            final uid = supabase.auth.currentUser?.id;
                            final folder = (uid != null && uid.isNotEmpty) ? uid : email.replaceAll(RegExp(r'[^a-z0-9]'), '_');
                            await supabase.storage.from('avatars').remove(['$folder/avatar.jpg']);
                          } catch (_) {}
                          await supabase.from('users').delete().eq('email', email).eq('role', role);
                          final prefs = await SharedPreferences.getInstance();
                          await prefs.remove('session_email');
                          await prefs.remove('session_role');
                          UserDatabase.removeFromDevice(u);
                          UserDatabase.accounts.remove(UserDatabase.key(email, role));
                          UserDatabase.currentUser = null;
        themeProvider.appLockMode = 0; themeProvider.appLockPin = ''; // clear lock state on logout
                          MedicineStore.medicines.clear();
                          if (mounted) {
                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                            Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const AuthScreen()), (r) => false);
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Delete failed: $e'), backgroundColor: Colors.redAccent));
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
                      child: Text('Delete', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700)),
                    )),
                  ]),
                ]),
              ),
            ),
          );
        },
        onSettings: () {
          Navigator.pop(context);
          Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
        },
        onLogout: () async {
          Navigator.pop(context);
          // Show confirmation dialog
          showDialog(
            context: context,
            builder: (_) => Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 64, height: 64,
                    decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.10), shape: BoxShape.circle),
                    child: const Icon(Icons.logout_rounded, color: Colors.orange, size: 30),
                  ),
                  const SizedBox(height: 16),
                  Text('Log Out?', style: TextStyle(fontSize: tp.fs(20), fontWeight: FontWeight.bold, color: tp.textPrimary)),
                  const SizedBox(height: 10),
                  Text('You will need to log in again to access your account.', textAlign: TextAlign.center, style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5)),
                  const SizedBox(height: 26),
                  Row(children: [
                    Expanded(child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(foregroundColor: tp.textSecondary, side: BorderSide(color: tp.textSecondary.withValues(alpha: 0.3)), padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      child: Text('Cancel', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w600)),
                    )),
                    const SizedBox(width: 12),
                    Expanded(child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(context);
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.remove('session_email');
                        await prefs.remove('session_role');
                        UserDatabase.currentUser = null;
        themeProvider.appLockMode = 0; themeProvider.appLockPin = ''; // clear lock state on logout
                        MedicineStore.medicines.clear();
                        if (context.mounted) {
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(builder: (_) => const AuthScreen()),
                            (route) => false,
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
                      child: Text('Log Out', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700)),
                    )),
                  ]),
                ]),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProfileAvatar(ThemeProvider tp, double size) {
    final user = UserDatabase.currentUser;
    final initial = user?.firstName.isNotEmpty == true
        ? user!.firstName[0].toUpperCase()
        : 'U';
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: _profileImageBytes == null
            ? const LinearGradient(
                colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1565C0).withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipOval(
        child: _profileImageBytes != null
            ? Image.memory(_profileImageBytes!, fit: BoxFit.cover)
            : Center(
                child: Text(
                  initial,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: size * 0.4,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final user = UserDatabase.currentUser;
    final String firstName = user?.fullName.split(' ').first ?? "User";
    final String role = user?.role ?? 'Patient';

    // RBAC: Guardian/Family see a monitoring-focused dashboard
    final bool isGuardianOrFamily = role == 'Guardian' || role == 'Family';

    final List<Widget> pages = isGuardianOrFamily
        ? [
            GuardianDashboardScreen(role: role),
            GuardianMedicationsScreen(),
            GuardianLogsScreen(),
            GuardianAlertsScreen(),
          ]
        : [
            _buildMainDashboard(firstName),
            MedsScreen(onMedicinesChanged: () => setState(() {})),
            HistoryScreen(),
            _buildGuardianPage(),
          ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      body: Stack(children: [Positioned.fill(child: _buildBackground()), pages[selectedIndex]]),
      bottomNavigationBar: _buildPillNavBar(tp, isGuardianOrFamily),
    );
  }

  // -- PILL-STYLE NAVIGATION BAR ----------------------------

  Widget _buildPillNavBar(ThemeProvider tp, [bool isGuardianOrFamily = false]) {
    final items = isGuardianOrFamily
        ? [
            {'icon': Icons.monitor_heart_rounded,  'label': 'Dashboard'},
            {'icon': Icons.medication_rounded,      'label': 'Meds'},
            {'icon': Icons.history_rounded,         'label': 'Logs'},
            {'icon': Icons.notifications_rounded,   'label': 'Alerts'},
          ]
        : [
            {'icon': Icons.calendar_month_rounded, 'label': 'Schedule'},
            {'icon': Icons.medication_rounded, 'label': 'Meds'},
            {'icon': Icons.history_rounded, 'label': 'History'},
            {'icon': Icons.family_restroom_rounded, 'label': 'Guardian'},
          ];

    return Container(
      color: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 20),
      child: Container(
        height: 62,
        decoration: BoxDecoration(
          color: tp.isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFDDE8F5),
          borderRadius: BorderRadius.circular(36),
          border: Border.all(
            color: tp.isDark
                ? Colors.white.withValues(alpha: 0.12)
                : const Color(0xFF0288D1).withValues(alpha: 0.25),
            width: 1.2,
          ),
        ),
        child: Row(
          children: List.generate(items.length, (i) {
            final isSelected = i == selectedIndex;
            return Expanded(
              child: GestureDetector(
                onTap: () => _onItemTapped(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  margin: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? const LinearGradient(
                            colors: [Color(0xFF0288D1), Color(0xFF00BCD4)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: const Color(
                                0xFF0288D1,
                              ).withValues(alpha: 0.4),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: Icon(
                      items[i]['icon'] as IconData,
                      size: 26,
                      color: isSelected ? Colors.white : tp.bottomNavUnselected,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  // -- MAIN DASHBOARD --------------------------------------

  Widget _buildMainDashboard(String firstName) {
    final tp = themeProvider;
    final allMeds = MedicineStore.medicines.where((m) => m.isActive).toList()
      ..sort((a, b) => a.time.compareTo(b.time));

    return FutureBuilder<Map<String, dynamic>>(
      future: _loadTodayData(),
      builder: (context, snapshot) {
        final data = snapshot.data ?? {'logs': <Map<String, dynamic>>[], 'snoozed': <String>{}};
        final logs = data['logs'] as List<Map<String, dynamic>>;
        final snoozedNames = data['snoozed'] as Set<String>;
        final now = DateTime.now();
        final nowMins = now.hour * 60 + now.minute;
        final activeMeds = allMeds.where((med) {
          final medMins = _toMins(med.time);
          // Exclude if taken today
          if (logs.any((l) => l['medicine_name'] == med.name && l['status'] == 'taken')) return false;
          // Exclude if past and not snoozed (missed)
          if (medMins < nowMins && (nowMins - medMins) > 60 && !snoozedNames.contains(med.name)) return false;
          return true;
        }).toList();

        return SafeArea(
      child: CustomScrollView(
        slivers: [
          // -- Header --------------------------------------
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "MediTrack",
                        style: TextStyle(
                          fontSize: tp.fs(24),
                          fontWeight: FontWeight.bold,
                          color: tp.textPrimary,
                        ),
                      ),
                      Text(
                        "Stay Healthy, $firstName",
                        style: TextStyle(
                          color: tp.textSecondary,
                          fontSize: tp.fs(13),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      _buildThemeToggle(),
                      const SizedBox(width: 4),
                      IconButton(
                        icon: const Icon(Icons.bug_report_rounded),
                        tooltip: 'Alarm Debug',
                        onPressed: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const AlarmDebugPanel())),
                        color: tp.textSecondary,
                        iconSize: 22,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: () => _showAccountMenu(context),
                        child: _buildProfileAvatar(tp, 44),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // -- Greeting card ------------------------------
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: themeProvider.glassBorder,
                    width: themeProvider.glassBorderWidth,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _greetingIcon(),
                      size: 36,
                      color: _greetingIconColor(),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "${_timeGreeting()}, $firstName!",
                            style: TextStyle(
                              fontSize: tp.fs(18),
                              fontWeight: FontWeight.bold,
                              color: tp.textPrimary,
                            ),
                          ),
                          Text(
                            _dailyMessage(firstName),
                            style: TextStyle(
                              color: tp.textSecondary,
                              fontSize: tp.fs(13),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        "${activeMeds.length} med${activeMeds.length == 1 ? '' : 's'} today",
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: tp.fs(12),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // -- "Today's Medicines" label ------------------
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Text(
                "Today's Medicines",
                style: TextStyle(
                  fontSize: tp.fs(15),
                  fontWeight: FontWeight.bold,
                  color: tp.textPrimary,
                ),
              ),
            ),
          ),

          // -- Priority medicine box (next to take) ----------
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: activeMeds.isEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: tp.glassColor,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: tp.glassBorder,
                              width: tp.glassBorderWidth,
                            ),
                          ),
                          child: allMeds.isEmpty
                              ? Row(
                                  children: [
                                    Icon(
                                      Icons.medication_outlined,
                                      color: tp.textSecondary.withValues(alpha: 0.5),
                                      size: 32,
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'No medicines yet',
                                            style: TextStyle(
                                              fontSize: tp.fs(16),
                                              fontWeight: FontWeight.bold,
                                              color: tp.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            'Add your medicines in the My Medicines tab to get started.',
                                            style: TextStyle(
                                              fontSize: tp.fs(13),
                                              color: tp.textSecondary,
                                              height: 1.4,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                )
                              // Only show "All done" if at least one medicine
                              // was actually logged as taken today
                              : logs.any((l) => l['status'] == 'taken')
                              ? Row(
                                  children: [
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      color: Colors.green,
                                      size: 32,
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'All done for today!',
                                            style: TextStyle(
                                              fontSize: tp.fs(16),
                                              fontWeight: FontWeight.bold,
                                              color: tp.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            'You\'ve taken all your medicines. Great job!',
                                            style: TextStyle(
                                              fontSize: tp.fs(13),
                                              color: tp.textSecondary,
                                              height: 1.4,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                )
                              // Medicines exist but none taken yet � new account
                              // or data was reset
                              : Row(
                                  children: [
                                    Icon(
                                      Icons.medication_outlined,
                                      color: tp.textSecondary.withValues(alpha: 0.5),
                                      size: 32,
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'No medicines taken yet',
                                            style: TextStyle(
                                              fontSize: tp.fs(16),
                                              fontWeight: FontWeight.bold,
                                              color: tp.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            'Your medicines are scheduled. You\'ll be reminded when it\'s time.',
                                            style: TextStyle(
                                              fontSize: tp.fs(13),
                                              color: tp.textSecondary,
                                              height: 1.4,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    )
                  : _buildPriorityMedBox(activeMeds.first, tp),
            ),
          ),

          // -- Full medicine list with status ----------------
          if (allMeds.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: _buildTodaysMedicineList(tp, allMeds, logs, nowMins, snoozedNames: snoozedNames),
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
      },
    );
  }

  // -- HELPER: load today logs + snoozed actions ----------
  Future<Map<String, dynamic>> _loadTodayData() async {
    final me = UserDatabase.currentUser;
    if (me == null) return {'logs': <Map<String, dynamic>>[], 'snoozed': <String>{}};
    try {
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      // Fetch today's medicine logs (with status)
      final logRows = await supabase
          .from('medicine_logs')
          .select('medicine_name, taken_at, status')
          .eq('user_email', me.email.toLowerCase())
          .gte('taken_at', startOfDay.toIso8601String())
          .lt('taken_at', endOfDay.toIso8601String());
      final logs = List<Map<String, dynamic>>.from(logRows as List);

      // Fetch today's snoozed medicine names from patient_alarm_actions
      final snoozedRows = await supabase
          .from('patient_alarm_actions')
          .select('medicine_name, action')
          .eq('patient_email', me.email.toLowerCase())
          .gte('acted_at', startOfDay.toIso8601String())
          .lt('acted_at', endOfDay.toIso8601String());
      final snoozedNames = <String>{};
      for (final row in (snoozedRows as List)) {
        final action = row['action'] as String? ?? '';
        if (action.startsWith('snoozed_')) {
          snoozedNames.add(row['medicine_name'] as String? ?? '');
        }
      }

      return {'logs': logs, 'snoozed': snoozedNames};
    } catch (_) {
      return {'logs': <Map<String, dynamic>>[], 'snoozed': <String>{}};
    }
  }

  int _toMins(String time) {
    try {
      final parts = time.trim().split(' ');
      final hm = parts[0].split(':');
      int h = int.tryParse(hm[0]) ?? 0;
      final m = int.tryParse(hm.length > 1 ? hm[1] : '0') ?? 0;
      if (parts.length > 1) {
        final isPm = parts[1].toUpperCase() == 'PM';
        if (isPm && h != 12) h += 12;
        if (!isPm && h == 12) h = 0;
      }
      return h * 60 + m;
    } catch (_) { return 0; }
  }

  // -- HELPER: full medicine list with Taken/Missed/Upcoming/Snoozed -
  Widget _buildTodaysMedicineList(
    ThemeProvider tp,
    List<Medicine> medicines,
    List<Map<String, dynamic>> logs,
    int nowMins, {
    Set<String> snoozedNames = const {},
  }) {
    return Column(
      children: medicines.map((med) {
        final medMins = _toMins(med.time);
        // Taken: a log entry with status='taken' exists today
        final takenToday = logs.any((l) => l['medicine_name'] == med.name && l['status'] == 'taken');
        // Snoozed: in patient_alarm_actions today with snoozed_ action (but not yet taken)
        final isSnoozed = !takenToday && snoozedNames.contains(med.name);
        Color statusColor;
        String statusLabel;
        IconData statusIcon;
        if (!med.isActive || takenToday) {
          statusColor = const Color(0xFF1B5E20);
          statusLabel = 'Taken';
          statusIcon = Icons.check_circle_rounded;
        } else if (isSnoozed) {
          statusColor = const Color(0xFFF57F17);
          statusLabel = 'Snoozed';
          statusIcon = Icons.snooze_rounded;
        } else if (medMins < nowMins && (nowMins - medMins) > 60) {
          statusColor = const Color(0xFFB71C1C);
          statusLabel = 'Missed';
          statusIcon = Icons.cancel_rounded;
        } else {
          statusColor = const Color(0xFFF57F17);
          statusLabel = 'Upcoming';
          statusIcon = Icons.schedule_rounded;
        }
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: statusColor.withValues(alpha: 0.25)),
          ),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: med.imageUrl.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(med.imageUrl, fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Icon(med.icon, color: statusColor, size: 22)),
                      )
                    : Icon(med.icon, color: statusColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(child: Text(med.name, style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.bold, color: tp.textPrimary))),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(10)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(statusIcon, size: 11, color: statusColor),
                          const SizedBox(width: 3),
                          Text(statusLabel, style: TextStyle(fontSize: tp.fs(10), fontWeight: FontWeight.bold, color: statusColor)),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 3),
                    Text('${med.dosage}  |  ${med.type}  |  ${med.time}', style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
                    if (med.notes.isNotEmpty) Text(med.notes, style: TextStyle(fontSize: tp.fs(10), color: tp.textSecondary, fontStyle: FontStyle.italic)),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPriorityMedBox(Medicine med, ThemeProvider tp) {
    final color = med.color;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: tp.glassColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withValues(alpha: 0.4), width: 1.5),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // "Up next" badge
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.arrow_circle_right_rounded,
                          size: 11,
                          color: color,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Up Next',
                          style: TextStyle(
                            fontSize: tp.fs(10),
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  // Time badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.access_time_rounded, size: 12, color: color),
                        const SizedBox(width: 4),
                        Text(
                          med.time,
                          style: TextStyle(
                            fontSize: tp.fs(12),
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Medicine info row
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: med.imageUrl.isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.network(
                              med.imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  Icon(med.icon, color: color, size: 28),
                            ),
                          )
                        : Icon(med.icon, color: color, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          med.name,
                          style: TextStyle(
                            fontSize: tp.fs(17),
                            fontWeight: FontWeight.bold,
                            color: tp.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${med.dosage}  |  ${med.type}',
                          style: TextStyle(
                            fontSize: tp.fs(12),
                            color: tp.textSecondary,
                          ),
                        ),
                        if (med.notes.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            med.notes,
                            style: TextStyle(
                              fontSize: tp.fs(11),
                              color: tp.textSecondary,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // -- GUARDIAN / FAMILY MONITORING DASHBOARD --------------

  // ignore: unused_element
  Widget _buildGuardianMonitoringDashboard(String firstName, String role) {
    final tp = themeProvider;
    // Load patients this guardian is connected to
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _loadConnectedPatients(),
      builder: (context, snap) {
        final patients = snap.data ?? [];
        return SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('MediTrack', style: TextStyle(fontSize: tp.fs(24), fontWeight: FontWeight.bold, color: tp.textPrimary)),
                          Text('$role Dashboard - $firstName', style: TextStyle(color: tp.textSecondary, fontSize: tp.fs(13))),
                        ],
                      ),
                      Row(children: [
                        _buildThemeToggle(),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () => _showAccountMenu(context),
                          child: _buildProfileAvatar(tp, 44),
                        ),
                      ]),
                    ],
                  ),
                ),
              ),

              // Role badge
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: role == 'Guardian'
                            ? [Colors.teal.withValues(alpha: 0.2), Colors.cyan.withValues(alpha: 0.1)]
                            : [Colors.indigo.withValues(alpha: 0.2), Colors.blue.withValues(alpha: 0.1)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: (role == 'Guardian' ? Colors.teal : Colors.indigo).withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(role == 'Guardian' ? Icons.shield_rounded : Icons.people_rounded,
                            color: role == 'Guardian' ? Colors.teal : Colors.indigo, size: 20),
                        const SizedBox(width: 10),
                        Expanded(child: Text(
                          role == 'Guardian'
                              ? 'You are monitoring ${patients.length} patient${patients.length == 1 ? '' : 's'}'
                              : 'Family member view ? ${patients.length} connected patient${patients.length == 1 ? '' : 's'}',
                          style: TextStyle(fontSize: tp.fs(13), color: tp.textPrimary, fontWeight: FontWeight.w500),
                        )),
                      ],
                    ),
                  ),
                ),
              ),

              // Connected patients header + Connect via Link action
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                  child: Row(
                    children: [
                      Expanded(child: Text('Connected Patients', style: TextStyle(fontSize: tp.fs(16), fontWeight: FontWeight.bold, color: tp.textPrimary))),
                      GestureDetector(
                        onTap: () => _showConnectViaLinkSheet(context),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.deepPurple.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.deepPurple.withValues(alpha: 0.3)),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.link_rounded, color: Colors.deepPurple, size: 14),
                            const SizedBox(width: 5),
                            Text('Connect via Link', style: TextStyle(fontSize: tp.fs(11), color: Colors.deepPurple, fontWeight: FontWeight.w600)),
                          ]),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (patients.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(color: tp.glassColor, borderRadius: BorderRadius.circular(18), border: Border.all(color: tp.glassBorder)),
                          child: Column(children: [
                            Icon(Icons.person_search_rounded, size: 48, color: tp.textSecondary.withValues(alpha: 0.4)),
                            const SizedBox(height: 12),
                            Text('No patients connected yet', style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.w600, color: tp.textPrimary)),
                            const SizedBox(height: 6),
                            Text('Ask a patient to share their link, or paste it below.', textAlign: TextAlign.center, style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary)),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                icon: const Icon(Icons.link_rounded, size: 16),
                                label: Text('Connect via Link', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.bold)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.deepPurple,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  elevation: 0,
                                ),
                                onPressed: () => _showConnectViaLinkSheet(context),
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) {
                      final p = patients[i];
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: _buildPatientCard(tp, p),
                      );
                    },
                    childCount: patients.length,
                  ),
                ),

              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        );
      },
    );
  }

  Future<List<Map<String, dynamic>>> _loadConnectedPatients() async {
    final me = UserDatabase.currentUser;
    if (me == null) return [];
    try {
      final rows = await supabase
          .from('guardian_connections')
          .select('patient_email, patient_name, status')
          .eq('guardian_email', me.email.toLowerCase())
          .eq('status', 'accepted');
      return List<Map<String, dynamic>>.from(rows as List);
    } catch (_) {
      return [];
    }
  }

  // -- Parse patient email from a share link ----------------
  // Accepts: meditrack://connect?patient=EMAIL
  //          https://meditrack.app/connect?patient=EMAIL
  //          or just a raw email address
  static String? _extractPatientEmail(String input) {
    final trimmed = input.trim();
    // Try parsing as URI
    try {
      final uri = Uri.parse(trimmed);
      final email = uri.queryParameters['patient'];
      if (email != null && email.contains('@')) return Uri.decodeComponent(email).toLowerCase();
    } catch (_) {}
    // Fallback: treat as raw email
    if (trimmed.contains('@') && trimmed.contains('.')) return trimmed.toLowerCase();
    return null;
  }

  void _showConnectViaLinkSheet(BuildContext context, {VoidCallback? onConnected}) {
    final tp = themeProvider;
    final linkCtrl = TextEditingController();
    String? error;
    bool loading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            decoration: BoxDecoration(
              color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: tp.textSecondary.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 20),
              Row(children: [
                Container(width: 36, height: 36, decoration: BoxDecoration(color: Colors.deepPurple.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.link_rounded, color: Colors.deepPurple, size: 18)),
                const SizedBox(width: 12),
                Text('Connect via Link', style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary)),
              ]),
              const SizedBox(height: 8),
              Text('Scan the patient\'s QR code, or paste their link / email.', style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary)),
              const SizedBox(height: 16),

              // -- Scan QR button --------------------------
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
                  label: Text('Scan QR Code', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w600)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.deepPurple,
                    side: BorderSide(color: Colors.deepPurple.withValues(alpha: 0.5), width: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () async {
                    Navigator.pop(ctx); // close sheet first
                    final scanned = await Navigator.push<String>(
                      context,
                      MaterialPageRoute(builder: (_) => const _QrScannerScreen()),
                    );
                    if (scanned != null && scanned.isNotEmpty) {
                      // Re-open sheet with scanned value pre-filled
                      _showConnectViaLinkSheet(context, onConnected: onConnected);
                      // Small delay so sheet is open before we fill it
                      // Instead, directly process the scanned link
                      _processConnectLink(context, scanned, onConnected: onConnected);
                    }
                  },
                ),
              ),
              const SizedBox(height: 12),

              // -- Divider ---------------------------------
              Row(children: [
                Expanded(child: Divider(color: tp.textSecondary.withValues(alpha: 0.2))),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text('or paste manually', style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
                ),
                Expanded(child: Divider(color: tp.textSecondary.withValues(alpha: 0.2))),
              ]),
              const SizedBox(height: 12),

              TextField(
                controller: linkCtrl,
                keyboardType: TextInputType.url,
                textCapitalization: TextCapitalization.none,
                style: TextStyle(color: tp.textPrimary, fontSize: tp.fs(13)),
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: 'meditrack://connect?patient=... or patient@email.com',
                  hintStyle: TextStyle(color: tp.textSecondary, fontSize: tp.fs(12)),
                  prefixIcon: Icon(Icons.link_rounded, color: tp.iconColor),
                  filled: true,
                  fillColor: tp.inputFill,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  suffixIcon: IconButton(
                    icon: Icon(Icons.paste_rounded, color: tp.iconColor, size: 18),
                    tooltip: 'Paste from clipboard',
                    onPressed: () async {
                      final data = await Clipboard.getData(Clipboard.kTextPlain);
                      if (data?.text != null) {
                        linkCtrl.text = data!.text!;
                        setSheet(() {});
                      }
                    },
                  ),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(error!, style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  onPressed: loading ? null : () async {
                    final input = linkCtrl.text.trim();
                    if (input.isEmpty) { setSheet(() => error = 'Paste a link or email first.'); return; }
                    final patientEmail = _extractPatientEmail(input);
                    if (patientEmail == null) { setSheet(() => error = 'Could not find a valid patient email in that link.'); return; }
                    setSheet(() { loading = true; error = null; });
                    try {
                      final rows = await supabase.from('users').select('email, first_name, last_name, role').eq('email', patientEmail).inFilter('role', ['Patient']).limit(1);
                      if ((rows as List).isEmpty) {
                        setSheet(() { loading = false; error = 'No Patient account found with that email.'; });
                        return;
                      }
                      final p = rows[0];
                      final me = UserDatabase.currentUser!;
                      final patientName = '${p['first_name']} ${p['last_name']}';
                      await supabase.from('guardian_connections').upsert({
                        'patient_email': patientEmail,
                        'patient_name': patientName,
                        'guardian_email': me.email.toLowerCase(),
                        'guardian_name': me.fullName,
                        'status': 'accepted',
                      }, onConflict: 'patient_email,guardian_email');
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        _showCenterDialog(
                          context,
                          icon: Icons.check_circle_rounded,
                          iconColor: Colors.deepPurple,
                          title: 'Connected!',
                          message: 'You are now monitoring $patientName.',
                          onDismiss: () { onConnected?.call(); setState(() {}); },
                        );
                      }
                    } catch (e) {
                      setSheet(() { loading = false; error = 'Failed: $e'; });
                    }
                  },
                  child: loading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text('Connect', style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.bold)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  // Process a scanned/pasted link and connect directly (no sheet needed)
  Future<void> _processConnectLink(BuildContext context, String input, {VoidCallback? onConnected}) async {
    final patientEmail = _extractPatientEmail(input);
    if (patientEmail == null) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not find a valid patient email in that QR code.'), backgroundColor: Colors.redAccent));
      return;
    }
    try {
      final rows = await supabase.from('users').select('email, first_name, last_name, role').eq('email', patientEmail).inFilter('role', ['Patient']).limit(1);
      if ((rows as List).isEmpty) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No Patient account found with that email.'), backgroundColor: Colors.redAccent));
        return;
      }
      final p = rows[0];
      final me = UserDatabase.currentUser!;
      final patientName = '${p['first_name']} ${p['last_name']}';
      await supabase.from('guardian_connections').upsert({
        'patient_email': patientEmail,
        'patient_name': patientName,
        'guardian_email': me.email.toLowerCase(),
        'guardian_name': me.fullName,
        'status': 'accepted',
      }, onConflict: 'patient_email,guardian_email');
      if (context.mounted) {
        _showCenterDialog(
          context,
          icon: Icons.check_circle_rounded,
          iconColor: Colors.deepPurple,
          title: 'Connected!',
          message: 'You are now monitoring $patientName.',
          onDismiss: () { onConnected?.call(); setState(() {}); },
        );
      }
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.redAccent));
    }
  }

  Widget _buildPatientCard(ThemeProvider tp, Map<String, dynamic> p) {
    final name = p['patient_name'] ?? p['patient_email'] ?? 'Patient';
    final email = p['patient_email'] ?? '';
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(
        builder: (_) => _PatientDetailScreen(patientEmail: email, patientName: name),
      )),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: tp.glassColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: tp.glassBorder, width: tp.glassBorderWidth),
            ),
            child: Row(
              children: [
                Container(
                  width: 46, height: 46,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF0288D1), Color(0xFF00BCD4)]),
                    shape: BoxShape.circle,
                  ),
                  child: Center(child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : 'P',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                  )),
                ),
                const SizedBox(width: 14),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.w600, color: tp.textPrimary)),
                    Text(email, style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary)),
                  ],
                )),
                Icon(Icons.chevron_right_rounded, color: tp.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // -- GUARDIAN / FAMILY TRACKING PAGE ---------------------

  Widget _buildGuardianPage() {
    final tp = themeProvider;
    final user = UserDatabase.currentUser;

    Widget featureCard({
      required IconData icon,
      required Color color,
      required String title,
      required String subtitle,
      required VoidCallback onTap,
      String? badge,
    }) {
      return GestureDetector(
        onTap: onTap,
        child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            decoration: BoxDecoration(
              color: tp.glassColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: tp.glassBorder,
                width: tp.glassBorderWidth,
              ),
            ),
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: color, size: 26),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: tp.fs(15),
                              fontWeight: FontWeight.w700,
                              color: tp.textPrimary,
                            ),
                          ),
                          if (badge != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                badge,
                                style: TextStyle(
                                  fontSize: tp.fs(10),
                                  color: Colors.orange.shade700,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: tp.fs(12),
                          color: tp.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: tp.textSecondary.withValues(alpha: 0.6),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
      );
    }

    Widget sectionTitle(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(2, 20, 2, 10),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: tp.fs(11),
          fontWeight: FontWeight.w700,
          color: tp.sectionLabel,
          letterSpacing: 1.1,
        ),
      ),
    );

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // -- Header ----------------------------------------
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Guardian Access',
                        style: TextStyle(
                          fontSize: tp.fs(26),
                          fontWeight: FontWeight.bold,
                          color: tp.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Family & caregiver monitoring',
                        style: TextStyle(
                          fontSize: tp.fs(13),
                          color: tp.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.teal.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.family_restroom_rounded,
                    color: Colors.teal,
                    size: 24,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status banner
                  FutureBuilder<int>(
                    future: _getGuardianCount(),
                    builder: (ctx, snap) {
                      final count = snap.data ?? 0;
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: tp.isDark
                                    ? [Colors.teal.withValues(alpha: 0.25), Colors.cyan.withValues(alpha: 0.15)]
                                    : [Colors.teal.withValues(alpha: 0.18), Colors.cyan.withValues(alpha: 0.10)],
                                begin: Alignment.topLeft, end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.teal.withValues(alpha: 0.3)),
                            ),
                            padding: const EdgeInsets.all(18),
                            child: Row(children: [
                              Container(width: 44, height: 44, decoration: BoxDecoration(color: Colors.teal.withValues(alpha: 0.2), shape: BoxShape.circle), child: const Icon(Icons.shield_rounded, color: Colors.teal, size: 22)),
                              const SizedBox(width: 14),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('Monitoring Active', style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.w700, color: tp.textPrimary)),
                                const SizedBox(height: 3),
                                Text('$count guardian${count == 1 ? '' : 's'} connected', style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary)),
                              ])),
                              Container(width: 10, height: 10, decoration: const BoxDecoration(color: Colors.teal, shape: BoxShape.circle)),
                            ]),
                          ),
                        ),
                      );
                    },
                  ),

                  sectionTitle('Guardians & Family'),
                  Column(children: [
                    featureCard(
                      icon: Icons.person_add_rounded, color: Colors.teal,
                      title: 'Add Guardian',
                      subtitle: 'Invite a family member or caregiver to monitor your medication.',
                      onTap: () => _showAddGuardianSheet(context),
                    ),
                    const SizedBox(height: 10),
                    featureCard(
                      icon: Icons.people_rounded, color: Colors.indigo,
                      title: 'Manage Guardians',
                      subtitle: 'View and manage who has access to your health activity.',
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const _ManageGuardiansScreen())),
                    ),
                    const SizedBox(height: 10),
                    featureCard(
                      icon: Icons.link_rounded, color: Colors.deepPurple,
                      title: 'Share Access Link',
                      subtitle: 'Share your link or QR code so guardians can connect to you.',
                      onTap: () => _showShareAccessLink(context),
                    ),
                  ]),

                  sectionTitle('Tracking & Alerts'),
                  Column(children: [
                  
                    const SizedBox(height: 10),
                    featureCard(
                      icon: Icons.bar_chart_rounded, color: Colors.blue,
                      title: 'Activity Reports',
                      subtitle: 'View your medication adherence reports.',
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const _ActivityReportScreen())),
                    ),
                  ]),

                  sectionTitle('Emergency'),
                  featureCard(
                    icon: Icons.sos_rounded, color: Colors.redAccent,
                    title: 'Emergency SOS',
                    subtitle: 'Alert all your guardians instantly in case of an emergency.',
                    onTap: () => _showEmergencySOS(context),
                  ),
                  const SizedBox(height: 10),
                  featureCard(
                    icon: Icons.medical_services_rounded, color: Colors.green,
                    title: 'Health Summary',
                    subtitle: 'View and share a snapshot of your health info.',
                    onTap: () {
                      if (user != null) {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => _HealthSummaryScreen(user: user)));
                      }
                    },
                  ),

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<int> _getGuardianCount() async {
    final me = UserDatabase.currentUser;
    if (me == null) return 0;
    try {
      final rows = await supabase.from('guardian_connections').select('id').eq('patient_email', me.email.toLowerCase()).eq('status', 'accepted');
      return (rows as List).length;
    } catch (_) { return 0; }
  }

  void _showAddGuardianSheet(BuildContext context) {
    final tp = themeProvider;
    final emailCtrl = TextEditingController();
    String? error;
    bool loading = false;
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            decoration: BoxDecoration(color: tp.isDark ? const Color(0xFF0A1628) : Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(28))),
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: tp.textSecondary.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 20),
              Row(children: [
                Container(width: 36, height: 36, decoration: BoxDecoration(color: Colors.teal.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.person_add_rounded, color: Colors.teal, size: 18)),
                const SizedBox(width: 12),
                Text('Add Guardian', style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary)),
              ]),
              const SizedBox(height: 8),
              Text('Enter the email of the Guardian or Family member.', style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary)),
              const SizedBox(height: 16),
              TextField(
                controller: emailCtrl, keyboardType: TextInputType.emailAddress, textCapitalization: TextCapitalization.none,
                style: TextStyle(color: tp.textPrimary),
                decoration: InputDecoration(hintText: 'guardian@email.com', hintStyle: TextStyle(color: tp.textSecondary), prefixIcon: Icon(Icons.email_outlined, color: tp.iconColor), filled: true, fillColor: tp.inputFill, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
              ),
              if (error != null) ...[const SizedBox(height: 8), Text(error!, style: const TextStyle(color: Colors.redAccent, fontSize: 13))],
              const SizedBox(height: 16),
              SizedBox(width: double.infinity, child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                onPressed: loading ? null : () async {
                  final email = emailCtrl.text.trim().toLowerCase();
                  if (email.isEmpty) { setSheet(() => error = 'Enter an email address.'); return; }
                  setSheet(() { loading = true; error = null; });
                  try {
                    final rows = await supabase.from('users').select('email, first_name, last_name, role').eq('email', email).inFilter('role', ['Guardian', 'Family']).limit(1);
                    if ((rows as List).isEmpty) { setSheet(() { loading = false; error = 'No Guardian/Family account found with that email.'; }); return; }
                    final g = rows[0];
                    final me = UserDatabase.currentUser!;
                    await supabase.from('guardian_connections').upsert({'patient_email': me.email.toLowerCase(), 'patient_name': me.fullName, 'guardian_email': email, 'guardian_name': '${g['first_name']} ${g['last_name']}', 'status': 'accepted'}, onConflict: 'patient_email,guardian_email');
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      _showCenterDialog(context, icon: Icons.check_circle_rounded, iconColor: Colors.teal, title: 'Guardian Added!', message: '${g['first_name']} ${g['last_name']} is now your ${g['role']}.', onDismiss: () => setState(() {}));
                    }
                  } catch (e) { setSheet(() { loading = false; error = 'Failed: $e'; }); }
                },
                child: loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text('Add Guardian', style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.bold)),
              )),
            ]),
          ),
        ),
      ),
    );
  }

  void _showShareAccessLink(BuildContext context) {
    final tp = themeProvider;
    final me = UserDatabase.currentUser;
    if (me == null) return;

    final shareLink = 'meditrack://connect?patient=${Uri.encodeComponent(me.email)}';
    final shareText = 'Connect with me on MediTrack to monitor my medications.\n\nPaste this link in the MediTrack app (Guardian tab ? Connect via Link):\n$shareLink\n\nOr enter my email manually: ${me.email}';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => SingleChildScrollView(
        child: Container(
          decoration: BoxDecoration(
            color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // Handle
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: tp.textSecondary.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 20),
            // Title
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(width: 36, height: 36, decoration: BoxDecoration(color: Colors.deepPurple.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.share_rounded, color: Colors.deepPurple, size: 18)),
              const SizedBox(width: 10),
              Text('Share Access', style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary)),
            ]),
            const SizedBox(height: 6),
            Text('Share your link, email, or QR code so guardians can connect.', textAlign: TextAlign.center, style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary)),
            const SizedBox(height: 20),

            // -- Share Link button -------------------------
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.ios_share_rounded, size: 18),
                label: Text('Share Link', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                onPressed: () => Share.share(shareText),
              ),
            ),
            const SizedBox(height: 12),

            // -- Link row (copy) ---------------------------
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.deepPurple.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.deepPurple.withValues(alpha: 0.2)),
              ),
              child: Row(children: [
                const Icon(Icons.link_rounded, color: Colors.deepPurple, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    shareLink,
                    style: TextStyle(fontSize: tp.fs(11), color: Colors.deepPurple.withValues(alpha: 0.8)),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: shareLink));
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link copied!'), backgroundColor: Colors.deepPurple));
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: Colors.deepPurple.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                    child: Text('Copy', style: TextStyle(fontSize: tp.fs(11), color: Colors.deepPurple, fontWeight: FontWeight.w600)),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 16),

            // -- QR Code -----------------------------------
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.deepPurple.withValues(alpha: 0.2)),
                boxShadow: [BoxShadow(color: Colors.deepPurple.withValues(alpha: 0.07), blurRadius: 12, offset: const Offset(0, 4))],
              ),
              child: Column(children: [
                QrImageView(
                  data: shareLink,
                  version: QrVersions.auto,
                  size: 180,
                  backgroundColor: Colors.white,
                  eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Color(0xFF4527A0)),
                  dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: Color(0xFF4527A0)),
                ),
                const SizedBox(height: 6),
                Text('Scan to connect', style: TextStyle(fontSize: tp.fs(12), color: Colors.deepPurple.withValues(alpha: 0.7), fontWeight: FontWeight.w500)),
              ]),
            ),
            const SizedBox(height: 16),
          ]),
        ),
      ),
    );
  }

  void _showEmergencySOS(BuildContext context) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const _EmergencySOSScreen()));
  }

  // -- SETTINGS PAGE ----------------------------------------

  // ignore: unused_element
  Widget _buildSettingsPage() {
    final tp = themeProvider;

    Widget sRow({
      required IconData icon,
      required String label,
      String? subtitle,
      Color? iconBg,
      Color? iconColor,
      required VoidCallback onTap,
      bool showDivider = true,
    }) {
      final ic = iconColor ?? tp.iconColor;
      final bg = iconBg ?? Colors.blueAccent.withValues(alpha: 0.10);
      return Column(
        children: [
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 13),
              child: Row(
                children: [
                  Container(
                    width: 34, height: 34,
                    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
                    child: Icon(icon, color: ic, size: tp.fs(17)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w500, color: tp.textPrimary)),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(subtitle, style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
                        ],
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 18),
                ],
              ),
            ),
          ),
          if (showDivider)
            Divider(height: 1, thickness: 0.5, indent: 52, color: tp.textSecondary.withValues(alpha: 0.13)),
        ],
      );
    }

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
            child: Text('Settings', style: TextStyle(fontSize: tp.fs(26), fontWeight: FontWeight.bold, color: tp.textPrimary)),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  sRow(
                    icon: Icons.notifications_active_rounded,
                    label: 'Notification Settings',
                    subtitle: 'Reminders, missed dose alerts, sound, volume',
                    iconBg: Colors.blueAccent.withValues(alpha: 0.10),
                    iconColor: Colors.blueAccent,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationSettingsScreen())).then((_) => setState(() {})),
                  ),
                  sRow(
                    icon: Icons.snooze_rounded,
                    label: 'Reminder Intervals',
                    subtitle: 'Schedule, interval type, meal timing',
                    iconBg: Colors.orange.withValues(alpha: 0.10),
                    iconColor: Colors.orange,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReminderIntervalsScreen())).then((_) => setState(() {})),
                  ),
                  sRow(
                    icon: Icons.palette_rounded,
                    label: 'Personalization',
                    subtitle: 'Theme, font size',
                    iconBg: Colors.purple.withValues(alpha: 0.10),
                    iconColor: Colors.purple,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PersonalizationScreen())).then((_) => setState(() {})),
                  ),
                  sRow(
                    icon: Icons.security_rounded,
                    label: 'Privacy and Security',
                    subtitle: 'Password, app lock, privacy policy',
                    iconBg: Colors.redAccent.withValues(alpha: 0.10),
                    iconColor: Colors.redAccent,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacySecurityScreen())).then((_) => setState(() {})),
                  ),
                  sRow(
                    icon: Icons.help_outline_rounded,
                    label: 'Help and Support',
                    subtitle: 'Help center, contact, FAQ',
                    iconBg: Colors.teal.withValues(alpha: 0.10),
                    iconColor: Colors.teal,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpSupportScreen())),
                  ),
                  sRow(
                    icon: Icons.menu_book_rounded,
                    label: 'User Manual',
                    subtitle: 'Full guide, features & changelog',
                    iconBg: Colors.deepPurple.withValues(alpha: 0.10),
                    iconColor: Colors.deepPurple,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UserManualScreen())),
                  ),
                  sRow(
                    icon: Icons.info_outline_rounded,
                    label: 'About App',
                    subtitle: 'Version, developers, terms',
                    iconBg: Colors.blueGrey.withValues(alpha: 0.10),
                    iconColor: Colors.blueGrey,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutAppScreen())),
                    showDivider: false,
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -- BASE BOTTOM SHEET -------------------------------------

  void _showSheet(BuildContext context, Widget Function(StateSetter) builder) {
    final tp = themeProvider;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheet) => Container(
          decoration: BoxDecoration(
            color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.fromLTRB(
            24,
            16,
            24,
            24 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: builder(setSheet),
        ),
      ),
    );
  }

  Widget _sheetHandle(ThemeProvider tp) => Center(
    child: Container(
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: tp.textSecondary.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );

  // -- GENERIC PICKER SHEET ----------------------------------

  // ignore: unused_element
  void _showSnoozeDurationSheet(BuildContext context) {
    final tp = themeProvider;
    const snoozeValues = [0, 1, 3, 5, 10];
    double tempMins = tp.snoozeDurationMin;
    int tempCount = snoozeValues.contains(tp.snoozeCount) ? tp.snoozeCount : 3;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheet) => Container(
          decoration: BoxDecoration(
            color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: tp.textSecondary.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              // Title
              Text(
                'Snooze Duration',
                style: TextStyle(
                  fontSize: tp.fs(18),
                  fontWeight: FontWeight.bold,
                  color: tp.textPrimary,
                ),
              ),
              const SizedBox(height: 24),

              // -- Snooze duration (min) ----------------------
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Snooze duration (min)',
                  style: TextStyle(
                    fontSize: tp.fs(13),
                    color: tp.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              SliderTheme(
                data: SliderTheme.of(ctx).copyWith(
                  activeTrackColor: const Color(0xFF0288D1),
                  inactiveTrackColor: tp.isDark
                      ? Colors.white.withValues(alpha: 0.15)
                      : Colors.grey.withValues(alpha: 0.25),
                  thumbColor: Colors.white,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 12,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 22,
                  ),
                  trackHeight: 4,
                ),
                child: Slider(
                  value: tempMins,
                  min: 5,
                  max: 30,
                  divisions: 5,
                  onChanged: (v) => setSheet(() => tempMins = v),
                ),
              ),
              // Min/Max labels
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [5, 10, 15, 20, 25, 30]
                      .map(
                        (n) => Text(
                          '$n',
                          style: TextStyle(
                            fontSize: tp.fs(11),
                            color: tp.textSecondary,
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 24),

              // -- Number of snoozes -------------------------
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Number of snoozes',
                  style: TextStyle(
                    fontSize: tp.fs(13),
                    color: tp.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              SliderTheme(
                data: SliderTheme.of(ctx).copyWith(
                  activeTrackColor: const Color(0xFF0288D1),
                  inactiveTrackColor: tp.isDark
                      ? Colors.white.withValues(alpha: 0.15)
                      : Colors.grey.withValues(alpha: 0.25),
                  thumbColor: Colors.white,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 12,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 22,
                  ),
                  trackHeight: 4,
                ),
                child: Builder(
                  builder: (ctx2) {
                    const snoozeValues = [0, 1, 3, 5, 10];
                    final currentIdx = snoozeValues
                        .indexOf(tempCount)
                        .clamp(0, 4);
                    return Slider(
                      value: currentIdx.toDouble(),
                      min: 0,
                      max: 4,
                      divisions: 4,
                      onChanged: (v) =>
                          setSheet(() => tempCount = snoozeValues[v.round()]),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [0, 1, 3, 5, 10]
                      .map(
                        (n) => Text(
                          '$n',
                          style: TextStyle(
                            fontSize: tp.fs(11),
                            color: tp.textSecondary,
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 28),

              // -- Buttons ------------------------------------
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tp.accentText,
                        side: BorderSide(
                          color: tp.accentText.withValues(alpha: 0.4),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          fontSize: tp.fs(14),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        tp.update(() {
                          tp.snoozeDurationMin = tempMins;
                          tp.snoozeCount = tempCount;
                        });
                        Navigator.pop(ctx);
                        setState(() {});
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0288D1),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'OK',
                        style: TextStyle(
                          fontSize: tp.fs(14),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ignore: unused_element
  void _showVolumeSheet(BuildContext context) {
    final tp = themeProvider;
    // Suppress the Android system volume overlay when we control it programmatically
    VolumeController().showSystemUI = false;
    // Read current device volume and sync to slider, then open sheet
    VolumeController().getVolume().then((currentVol) {
      final syncedIndex = (currentVol * (ThemeProvider.volumeSteps - 1)).round()
          .clamp(0, ThemeProvider.volumeSteps - 1);
      tp.update(() => tp.notificationVolumeIndex = syncedIndex);

      if (!context.mounted) return;
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (_) => StatefulBuilder(
          builder: (ctx, setSheet) => Container(
            decoration: BoxDecoration(
              color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 36),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: tp.textSecondary.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 20),
                Row(children: [
                  Container(width: 36, height: 36, decoration: BoxDecoration(color: Colors.deepOrange.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.graphic_eq_rounded, color: Colors.deepOrange, size: 18)),
                  const SizedBox(width: 12),
                  Text('Notification Volume', style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary)),
                ]),
                const SizedBox(height: 28),
                Row(children: [
                  const Icon(Icons.volume_mute_rounded, color: Colors.deepOrange, size: 22),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(ctx).copyWith(
                        activeTrackColor: Colors.deepOrange,
                        inactiveTrackColor: tp.isDark ? Colors.white.withValues(alpha: 0.15) : Colors.grey.withValues(alpha: 0.25),
                        thumbColor: Colors.white,
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 13),
                        overlayShape: const RoundSliderOverlayShape(overlayRadius: 22),
                        trackHeight: 5,
                      ),
                      child: Slider(
                        value: tp.notificationVolumeIndex.toDouble(),
                        min: 0,
                        max: (ThemeProvider.volumeSteps - 1).toDouble(),
                        divisions: ThemeProvider.volumeSteps - 1,
                        onChanged: (v) {
                          final idx = v.round();
                          tp.update(() => tp.notificationVolumeIndex = idx);
                          VolumeController().setVolume(
                            idx / (ThemeProvider.volumeSteps - 1),
                          );
                          setSheet(() {});
                        },
                      ),
                    ),
                  ),
                  const Icon(Icons.volume_up_rounded, color: Colors.deepOrange, size: 22),
                ]),
                const SizedBox(height: 8),
                Text(
                  '${(tp.notificationVolumeIndex / (ThemeProvider.volumeSteps - 1) * 100).round()}%',
                  style: TextStyle(fontSize: tp.fs(22), fontWeight: FontWeight.bold, color: Colors.deepOrange),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      VolumeController().showSystemUI = true;
                      Navigator.pop(ctx);
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0288D1), foregroundColor: Colors.white, elevation: 0, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    child: Text('Done', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ).whenComplete(() => VolumeController().showSystemUI = true);
    });
  }

  // -- ALARM SOUND SHEET -------------------------------------

  // ignore: unused_element
  void _showAlarmSoundSheet(BuildContext context) {
    final tp = themeProvider;
    final opts = [
      {
        'label': 'Default',
        'subtitle': 'System default notification sound',
        'icon': Icons.notifications_rounded,
      },
      {
        'label': 'From Files',
        'subtitle': 'Choose a song or audio from your device',
        'icon': Icons.folder_open_rounded,
      },
    ];
    _showSheet(
      context,
      (setSheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sheetHandle(tp),
          const SizedBox(height: 18),
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.purple.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.volume_up_rounded,
                  color: Colors.purple,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Alarm Sound',
                style: TextStyle(
                  fontSize: tp.fs(18),
                  fontWeight: FontWeight.bold,
                  color: tp.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 48),
            child: Text(
              'Choose the sound for medicine reminders.',
              style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary),
            ),
          ),
          const SizedBox(height: 20),
          ...List.generate(opts.length, (i) {
            final sel = i == tp.alarmSoundIndex;
            return GestureDetector(
              onTap: () {
                tp.update(() => tp.alarmSoundIndex = i);
                setSheet(() {});
                setState(() {});
                Navigator.pop(context);
                if (i == 1) {
                  _showCenterDialog(
                    context,
                    icon: Icons.folder_open_rounded,
                    iconColor: Colors.purple,
                    title: 'From Files',
                    message:
                        'Add file_picker to pubspec.yaml to enable audio file selection from device storage.',
                    onDismiss: () {},
                  );
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: sel
                      ? Colors.purple.withValues(alpha: 0.09)
                      : tp.isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : const Color(0xFFE3EAF2),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: sel
                        ? Colors.purple.withValues(alpha: 0.4)
                        : Colors.transparent,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.purple.withValues(
                          alpha: sel ? 0.18 : 0.08,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        opts[i]['icon'] as IconData,
                        color: Colors.purple,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            opts[i]['label'] as String,
                            style: TextStyle(
                              fontSize: tp.fs(15),
                              fontWeight: sel
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: sel ? Colors.purple : tp.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            opts[i]['subtitle'] as String,
                            style: TextStyle(
                              fontSize: tp.fs(12),
                              color: tp.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (sel)
                      const Icon(
                        Icons.check_circle_rounded,
                        color: Colors.purple,
                        size: 22,
                      ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // -- APP LOCK SHEET ----------------------------------------

  // ignore: unused_element
  void _showAppLockSheet(BuildContext context) {
    final tp = themeProvider;
    _showSheet(context, (setSheet) {
      void pickMode(int mode) {
        Navigator.pop(context);
        Future.delayed(const Duration(milliseconds: 250), () {
          if (mode == 3) {
            _showFingerprintSetup(context, setSheet);
          } else {
            _showPinSetup(context, mode, setSheet);
          }
        });
      }

      Widget lockOption({
        required IconData icon,
        required String label,
        required String subtitle,
        required Color color,
        required int mode,
      }) {
        final sel = tp.appLockMode == mode;
        return GestureDetector(
          onTap: () => pickMode(mode),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: sel
                  ? color.withValues(alpha: 0.10)
                  : tp.isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : const Color(0xFFE3EAF2),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: sel ? color.withValues(alpha: 0.4) : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: sel ? 0.18 : 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: tp.fs(15),
                          fontWeight: sel ? FontWeight.w600 : FontWeight.w500,
                          color: sel ? color : tp.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: tp.fs(12),
                          color: tp.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (sel)
                  Icon(Icons.check_circle_rounded, color: color, size: 22),
              ],
            ),
          ),
        );
      }

      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sheetHandle(tp),
          const SizedBox(height: 18),
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.deepPurple.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.fingerprint_rounded,
                  color: Colors.deepPurple,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'App Lock',
                style: TextStyle(
                  fontSize: tp.fs(18),
                  fontWeight: FontWeight.bold,
                  color: tp.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 48),
            child: Text(
              'Choose how you want to secure the app.',
              style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary),
            ),
          ),
          const SizedBox(height: 20),
          if (tp.appLockMode != 0)
            GestureDetector(
              onTap: () {
                showDialog(
                  context: context,
                  builder: (dialogCtx) => AlertDialog(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: 8),
                        Container(
                          width: 64, height: 64,
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.lock_open_rounded, color: Colors.redAccent, size: 32),
                        ),
                        const SizedBox(height: 16),
                        Text('Disable App Lock?',
                            style: TextStyle(fontSize: tp.fs(17), fontWeight: FontWeight.bold, color: tp.textPrimary)),
                        const SizedBox(height: 8),
                        Text('Your PIN will be removed and the app will no longer be locked on startup.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5)),
                        const SizedBox(height: 24),
                        Row(children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.of(dialogCtx).pop(),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: tp.textSecondary,
                                side: BorderSide(color: tp.textSecondary.withValues(alpha: 0.3)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              child: Text('Cancel', style: TextStyle(fontSize: tp.fs(14))),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.of(dialogCtx).pop();
                                tp.update(() { tp.appLockMode = 0; tp.appLockPin = ''; });
                                setSheet(() {});
                                setState(() {});
                                Navigator.pop(context);
                                showDialog(
                                  context: context,
                                  builder: (d) => AlertDialog(
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                    backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
                                    content: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const SizedBox(height: 8),
                                        Container(
                                          width: 64, height: 64,
                                          decoration: BoxDecoration(
                                            color: Colors.green.withValues(alpha: 0.12),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.lock_open_rounded, color: Colors.green, size: 32),
                                        ),
                                        const SizedBox(height: 16),
                                        Text('App Lock Disabled',
                                            style: TextStyle(fontSize: tp.fs(17), fontWeight: FontWeight.bold, color: tp.textPrimary)),
                                        const SizedBox(height: 8),
                                        Text('Your PIN has been removed.\nApp lock is now off.',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5)),
                                        const SizedBox(height: 24),
                                        SizedBox(
                                          width: double.infinity,
                                          child: ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.green,
                                              foregroundColor: Colors.white,
                                              padding: const EdgeInsets.symmetric(vertical: 13),
                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                            ),
                                            onPressed: () => Navigator.of(d).pop(),
                                            child: Text('Got it', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.bold)),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.redAccent,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              child: Text('Disable', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ]),
                      ],
                    ),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.redAccent.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.lock_open_rounded,
                      color: Colors.redAccent,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Disable App Lock',
                      style: TextStyle(
                        fontSize: tp.fs(14),
                        color: Colors.redAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          lockOption(
            icon: Icons.pin_outlined,
            label: '4-Digit PIN',
            subtitle: 'Use a 4-digit PIN to unlock the app',
            color: Colors.deepPurple,
            mode: 1,
          ),
          lockOption(
            icon: Icons.password_rounded,
            label: '8-Digit PIN',
            subtitle: 'Use an 8-digit PIN for extra security',
            color: Colors.indigo,
            mode: 2,
          ),
          lockOption(
            icon: Icons.fingerprint_rounded,
            label: 'Fingerprint',
            subtitle: 'Use your fingerprint to unlock the app',
            color: Colors.teal,
            mode: 3,
          ),
        ],
      );
    });
  }

  // -- PIN SETUP ---------------------------------------------

  void _showPinSetup(
    BuildContext context,
    int mode,
    StateSetter parentSetSheet,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _PinSetupSheet(
        tp: themeProvider,
        mode: mode,
        parentSetSheet: parentSetSheet,
        onSaved: () {},
        screenContext: context,
      ),
    );
  }

  // -- FINGERPRINT SETUP -------------------------------------

  void _showFingerprintSetup(BuildContext context, StateSetter parentSetSheet) {
    final tp = themeProvider;
    _showSheet(
      context,
      (setSheet) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _sheetHandle(tp),
          const SizedBox(height: 24),
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.teal.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.fingerprint_rounded,
              color: Colors.teal,
              size: 44,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Set Up Fingerprint',
            style: TextStyle(
              fontSize: tp.fs(18),
              fontWeight: FontWeight.bold,
              color: tp.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Use your device\'s biometric sensor to unlock the app quickly and securely.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: tp.fs(13),
              color: tp.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.fingerprint_rounded, size: 20),
              label: Text(
                'Enable Fingerprint',
                style: TextStyle(
                  fontSize: tp.fs(15),
                  fontWeight: FontWeight.bold,
                ),
              ),
              onPressed: () async {
                final localAuth = LocalAuthentication();

                // 1. Check device supports biometrics
                bool canCheck = false;
                try {
                  canCheck = await localAuth.canCheckBiometrics ||
                      await localAuth.isDeviceSupported();
                } catch (_) {}
                if (!canCheck) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('This device does not support biometric authentication.'),
                    backgroundColor: Colors.redAccent, behavior: SnackBarBehavior.floating,
                  ));
                  }
                  return;
                }

                // 2. Check if fingerprints are enrolled
                List<BiometricType> enrolled = [];
                try { enrolled = await localAuth.getAvailableBiometrics(); }
                catch (_) {}

                if (enrolled.isEmpty) {
                  if (context.mounted) {
                    showDialog(
                    context: context,
                    builder: (_) => AlertDialog(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
                      title: Row(children: [
                        const Icon(Icons.fingerprint_rounded, color: Colors.orange, size: 24),
                        const SizedBox(width: 10),
                        Text('No Fingerprint Enrolled',
                          style: TextStyle(fontSize: tp.fs(16), fontWeight: FontWeight.bold, color: tp.textPrimary)),
                      ]),
                      content: Text(
                        'You haven\'t set up a fingerprint on this device yet.\n\nGo to device Settings ? Security ? Fingerprint and add at least one fingerprint, then come back to enable this feature.',
                        style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text('Cancel', style: TextStyle(color: tp.textSecondary)),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.teal, foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () async {
                            Navigator.pop(context);
                            await launchUrl(Uri.parse('android.settings.SECURITY_SETTINGS'))
                                .catchError((_) async =>
                                    launchUrl(Uri.parse('android.settings.SETTINGS')));
                          },
                          child: const Text('Open Settings'),
                        ),
                      ],
                    ),
                  );
                  }
                  return;
                }

                // 3. Test scan to confirm fingerprint works
                bool verified = false;
                try {
                  verified = await localAuth.authenticate(
                    localizedReason: 'Scan your fingerprint to enable app lock',
                    options: const AuthenticationOptions(biometricOnly: false),
                  );
                } catch (e) {
                  final msg = e.toString();
                  String friendly = 'Could not verify fingerprint. Try again.';
                  if (msg.contains('NotEnrolled') || msg.contains('notEnrolled')) {
                    friendly = 'No fingerprint enrolled. Please add one in device Settings first.';
                  } else if (msg.contains('LockedOut') || msg.contains('lockedOut')) {
                    friendly = 'Too many failed attempts. Please try again later.';
                  }
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(friendly),
                    backgroundColor: Colors.redAccent, behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ));
                  }
                  return;
                }

                if (!verified) return; // user cancelled

                // 4. Enable fingerprint lock
                tp.update(() {
                  tp.appLockMode = 3;
                  tp.appLockPin = '';
                });
                Navigator.pop(context);
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  try { parentSetSheet(() {}); } catch (_) {}
                  try { setState(() {}); } catch (_) {}
                });
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(children: [
                      const Icon(Icons.fingerprint_rounded, color: Colors.white, size: 18),
                      const SizedBox(width: 10),
                      const Text('Fingerprint lock enabled.',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                    ]),
                    backgroundColor: Colors.teal,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    duration: const Duration(seconds: 3),
                  ),
                );
                }
              },
            ),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(fontSize: tp.fs(14), color: tp.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  // -- FONT SIZE BOTTOM SHEET -------------------------------

  // ignore: unused_element
  void _showFontSizeSheet(BuildContext context) {
    final tp = themeProvider;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheet) => Container(
          decoration: BoxDecoration(
            color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: tp.textSecondary.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                "Font Size",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: tp.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                "Choose a text size that's comfortable for you.",
                style: TextStyle(fontSize: 13, color: tp.textSecondary),
              ),
              const SizedBox(height: 24),

              // Size options
              ...List.generate(ThemeProvider.fontSizeLabels.length, (i) {
                final isSelected = i == tp.fontSizeIndex;
                return GestureDetector(
                  onTap: () {
                    tp.setFontSize(i);
                    setSheet(() {});
                    setState(() {});
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.blueAccent.withValues(alpha: 0.12)
                          : tp.isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : const Color(0xFFE3EAF2),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? Colors.blueAccent.withValues(alpha: 0.5)
                            : Colors.transparent,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ThemeProvider.fontSizeLabels[i],
                                style: TextStyle(
                                  fontSize: ThemeProvider.fontScales[i] * 15,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? Colors.blueAccent
                                      : tp.textPrimary,
                                ),
                              ),
                              Text(
                                "Sample: Amoxicillin 500mg",
                                style: TextStyle(
                                  fontSize: ThemeProvider.fontScales[i] * 12,
                                  color: tp.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isSelected)
                          Icon(
                            Icons.check_circle_rounded,
                            color: tp.accentText,
                            size: 20,
                          ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

//////////////////////////////////////////////////////////////
// ?? PROFILE SCREEN
//////////////////////////////////////////////////////////////

//////////////////////////////////////////////////////////////
// ?? EDIT BASIC INFO SHEET
//////////////////////////////////////////////////////////////

class _EditBasicInfoSheet extends StatefulWidget {
  final UserAccount user;
  final VoidCallback onSaved;
  const _EditBasicInfoSheet({required this.user, required this.onSaved});
  @override
  State<_EditBasicInfoSheet> createState() => _EditBasicInfoSheetState();
}

class _EditBasicInfoSheetState extends State<_EditBasicInfoSheet> {
  late final VoidCallback _themeListener;
  late final TextEditingController _firstNameCtrl;
  late final TextEditingController _lastNameCtrl;
  // Each entry: {code: '+63', number: '9171234567'}
  late List<Map<String, String>> _phones;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _firstNameCtrl = TextEditingController(text: widget.user.firstName);
    _lastNameCtrl  = TextEditingController(text: widget.user.lastName);
    // Parse existing phone(s) ? stored as comma-separated "+63 9171234567,+1 5551234"
    _phones = _parsePhones(widget.user.phone);
    if (_phones.isEmpty) _phones = [{'code': '+63', 'number': ''}];
    _themeListener = () { if (mounted) setState(() {}); };
    themeProvider.addListener(_themeListener);
  }

  static List<Map<String, String>> _parsePhones(String raw) {
    if (raw.trim().isEmpty) return [];
    return raw.split(',').map((p) {
      final s = p.trim();
      final spaceIdx = s.indexOf(' ');
      if (spaceIdx > 0 && s.startsWith('+')) {
        return {'code': s.substring(0, spaceIdx), 'number': s.substring(spaceIdx + 1)};
      }
      return {'code': '+63', 'number': s};
    }).toList();
  }

  static String _serializePhones(List<Map<String, String>> phones) {
    return phones
        .where((p) => (p['number'] ?? '').isNotEmpty)
        .map((p) => '${p['code']} ${p['number']}')
        .join(',');
  }

  @override
  void dispose() {
    themeProvider.removeListener(_themeListener);
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final firstName = _firstNameCtrl.text.trim();
    final lastName  = _lastNameCtrl.text.trim();
    if (firstName.isEmpty || lastName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name fields cannot be empty.')));
      return;
    }
    setState(() => _loading = true);
    try {
      widget.user.firstName = firstName;
      widget.user.lastName  = lastName;
      widget.user.phone     = _serializePhones(_phones);

      await supabase.from('users').update({
        'first_name': widget.user.firstName,
        'last_name':  widget.user.lastName,
        'phone':      widget.user.phone,
      }).eq('email', widget.user.email.toLowerCase()).eq('role', widget.user.role);

      // Ensure global currentUser reference is in sync
      if (UserDatabase.currentUser?.email.toLowerCase() == widget.user.email.toLowerCase() &&
          UserDatabase.currentUser?.role == widget.user.role) {
        UserDatabase.currentUser!.firstName = widget.user.firstName;
        UserDatabase.currentUser!.lastName  = widget.user.lastName;
        UserDatabase.currentUser!.phone     = widget.user.phone;
      }

      if (mounted) {
        Navigator.pop(context);
        widget.onSaved();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
              const SizedBox(width: 10),
              const Text('Name and phone saved.',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            ]),
            backgroundColor: const Color(0xFF0288D1),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Save failed: $e'), backgroundColor: Colors.redAccent));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          _SheetHeader(tp: tp, title: 'Edit Profile', icon: Icons.person_rounded, iconColor: Colors.blueAccent),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
              child: Column(children: [
                _ProfileField(tp: tp, label: 'First Name', ctrl: _firstNameCtrl, hint: 'First name', icon: Icons.person_outline_rounded, keyboard: TextInputType.name),
                _ProfileField(tp: tp, label: 'Last Name',  ctrl: _lastNameCtrl,  hint: 'Last name',  icon: Icons.person_outline_rounded, keyboard: TextInputType.name),
                // -- Phone numbers --------------------------
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(children: [
                    Icon(Icons.phone_outlined, size: 13, color: tp.textSecondary.withValues(alpha: 0.7)),
                    const SizedBox(width: 5),
                    Text('PHONE NUMBERS', style: TextStyle(fontSize: tp.fs(9), fontWeight: FontWeight.w700, color: tp.textSecondary.withValues(alpha: 0.7), letterSpacing: 0.8)),
                  ]),
                ),
                ...List.generate(_phones.length, (i) => _PhoneEntry(
                  key: ValueKey(i),
                  code: _phones[i]['code']!,
                  number: _phones[i]['number']!,
                  canDelete: _phones.length > 1,
                  onChanged: (code, number) => setState(() { _phones[i] = {'code': code, 'number': number}; }),
                  onDelete: () => setState(() => _phones.removeAt(i)),
                )),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: () => setState(() => _phones.add({'code': '+63', 'number': ''})),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.blueAccent.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.25), style: BorderStyle.solid),
                    ),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.add_rounded, color: Colors.blueAccent, size: 16),
                      const SizedBox(width: 6),
                      Text('Add Phone Number', style: TextStyle(fontSize: tp.fs(13), color: Colors.blueAccent, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ),
                const SizedBox(height: 8),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _save,
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0288D1), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 0),
                child: _loading
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text('Save Changes', style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.bold)),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

// -- Single phone entry row with country picker + delete -----------------------
class _PhoneEntry extends StatefulWidget {
  final String code;
  final String number;
  final bool canDelete;
  final void Function(String code, String number) onChanged;
  final VoidCallback onDelete;
  const _PhoneEntry({super.key, required this.code, required this.number, required this.canDelete, required this.onChanged, required this.onDelete});
  @override
  State<_PhoneEntry> createState() => _PhoneEntryState();
}

class _PhoneEntryState extends State<_PhoneEntry> {
  late String _code;
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _code = widget.code;
    _ctrl = TextEditingController(text: widget.number);
    _ctrl.addListener(() => widget.onChanged(_code, _ctrl.text));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  void _pickCountry() {
    final tp = themeProvider;
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
        child: SizedBox(
          height: 400,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text('Select Country', style: TextStyle(fontSize: tp.fs(16), fontWeight: FontWeight.bold, color: tp.textPrimary)),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: kCountries.length,
                itemBuilder: (_, i) {
                  final c = kCountries[i];
                  return ListTile(
                    dense: true,
                    leading: Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3), decoration: BoxDecoration(color: const Color(0xFF0288D1).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6)), child: Text(c['flag'] as String, style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.bold, color: const Color(0xFF0288D1), letterSpacing: 0.5))),
                    title: Text(c['name'] as String, style: TextStyle(color: tp.textPrimary, fontSize: tp.fs(13))),
                    trailing: Text(c['code'] as String, style: TextStyle(color: tp.textSecondary, fontSize: tp.fs(12))),
                    selected: c['code'] == _code,
                    selectedColor: const Color(0xFF0096C7),
                    onTap: () {
                      setState(() => _code = c['code'] as String);
                      widget.onChanged(_code, _ctrl.text);
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final country = kCountries.firstWhere((c) => c['code'] == _code, orElse: () => kCountries[0]);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        Expanded(
          child: Container(
            height: 52,
            decoration: BoxDecoration(color: tp.inputFill, borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              GestureDetector(
                onTap: _pickCountry,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(country['flag'] as String, style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.bold, color: const Color(0xFF0288D1))),
                    const SizedBox(width: 4),
                    Text(_code, style: TextStyle(color: tp.textPrimary, fontSize: tp.fs(13), fontWeight: FontWeight.w600)),
                    Icon(Icons.arrow_drop_down, color: tp.iconColor, size: 16),
                  ]),
                ),
              ),
              Container(width: 1, height: 24, color: tp.textSecondary.withValues(alpha: 0.25)),
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: TextStyle(color: tp.textPrimary, fontSize: tp.fs(13)),
                  decoration: InputDecoration(
                    hintText: 'Phone number',
                    hintStyle: TextStyle(color: tp.textSecondary),
                    border: InputBorder.none,
                    counterText: '',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                ),
              ),
            ]),
          ),
        ),
        if (widget.canDelete) ...[
          const SizedBox(width: 8),
          GestureDetector(
            onTap: widget.onDelete,
            child: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 18),
            ),
          ),
        ],
      ]),
    );
  }
}


//////////////////////////////////////////////////////////////
// ?? HEALTH INFO SHEET
//////////////////////////////////////////////////////////////

class _HealthInfoSheet extends StatefulWidget {
  final UserAccount user;
  final VoidCallback onSaved;
  const _HealthInfoSheet({required this.user, required this.onSaved});
  @override
  State<_HealthInfoSheet> createState() => _HealthInfoSheetState();
}

class _HealthInfoSheetState extends State<_HealthInfoSheet> {
  late final VoidCallback _themeListener;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _heightCtrl;
  late final TextEditingController _bloodCtrl;
  late final TextEditingController _allergiesCtrl;

  String _stripUnit(String val, String unit) => val.replaceAll(unit, '').trim();

  void _save() async {
    final w = _weightCtrl.text.trim();
    final h = _heightCtrl.text.trim();
    widget.user.weight = w.isNotEmpty ? '$w kg' : '';
    widget.user.height = h.isNotEmpty ? '$h cm' : '';
    widget.user.bloodType = _bloodCtrl.text.trim().toUpperCase();
    widget.user.allergies = _allergiesCtrl.text.trim();
    try {
      await supabase.from('users').update({
        'weight':     widget.user.weight,
        'height':     widget.user.height,
        'blood_type': widget.user.bloodType,
        'allergies':  widget.user.allergies,
      }).eq('email', widget.user.email.toLowerCase()).eq('role', widget.user.role);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save failed: $e'), backgroundColor: Colors.redAccent),
        );
        return;
      }
    }
    // Ensure global currentUser reference is in sync
    if (UserDatabase.currentUser?.email.toLowerCase() == widget.user.email.toLowerCase() &&
        UserDatabase.currentUser?.role == widget.user.role) {
      UserDatabase.currentUser!.weight    = widget.user.weight;
      UserDatabase.currentUser!.height    = widget.user.height;
      UserDatabase.currentUser!.bloodType = widget.user.bloodType;
      UserDatabase.currentUser!.allergies = widget.user.allergies;
    }

    if (mounted) {
      Navigator.pop(context);
      widget.onSaved();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            const Text('Health info saved.',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          ]),
          backgroundColor: const Color(0xFF0288D1),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _weightCtrl = TextEditingController(
      text: _stripUnit(widget.user.weight, 'kg'),
    );
    _heightCtrl = TextEditingController(
      text: _stripUnit(widget.user.height, 'cm'),
    );
    _bloodCtrl = TextEditingController(text: widget.user.bloodType);
    _allergiesCtrl = TextEditingController(text: widget.user.allergies);
    _themeListener = () {
      if (mounted) setState(() {});
    };
    themeProvider.addListener(_themeListener);
  }

  @override
  void dispose() {
    themeProvider.removeListener(_themeListener);
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    _bloodCtrl.dispose();
    _allergiesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SheetHeader(
              tp: tp,
              title: 'Health Information',
              icon: Icons.favorite_rounded,
              iconColor: Colors.redAccent,
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                child: Column(
                  children: [
                    _ProfileField(
                      tp: tp,
                      label: 'Weight',
                      ctrl: _weightCtrl,
                      hint: '65',
                      icon: Icons.monitor_weight_outlined,
                      suffix: 'kg',
                      keyboard: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                    _ProfileField(
                      tp: tp,
                      label: 'Height',
                      ctrl: _heightCtrl,
                      hint: '170',
                      icon: Icons.height_rounded,
                      suffix: 'cm',
                      keyboard: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                    _ProfileField(
                      tp: tp,
                      label: 'Blood Type',
                      ctrl: _bloodCtrl,
                      hint: 'e.g. O+',
                      icon: Icons.bloodtype_outlined,
                      keyboard: TextInputType.text,
                      upperCase: true,
                    ),
                    _ProfileField(
                      tp: tp,
                      label: 'Allergies',
                      ctrl: _allergiesCtrl,
                      hint: 'e.g. Penicillin, Peanuts',
                      icon: Icons.warning_amber_rounded,
                      keyboard: TextInputType.text,
                      sentences: true,
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0288D1),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'Save',
                    style: TextStyle(
                      fontSize: tp.fs(15),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

//////////////////////////////////////////////////////////////
// ?? EMERGENCY CONTACT SHEET
//////////////////////////////////////////////////////////////

class _EmergencyContactSheet extends StatefulWidget {
  final UserAccount user;
  final VoidCallback onSaved;
  const _EmergencyContactSheet({required this.user, required this.onSaved});
  @override
  State<_EmergencyContactSheet> createState() => _EmergencyContactSheetState();
}

class _EmergencyContactSheetState extends State<_EmergencyContactSheet> {
  late final VoidCallback _themeListener;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _relCtrl;
  late final TextEditingController _phoneCtrl;
  String _countryCode = '+63';
  List<Map<String, dynamic>> _guardians = [];

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.user.emergencyName);
    _relCtrl = TextEditingController(text: widget.user.emergencyRelationship);
    final saved = widget.user.emergencyPhone;
    final spaceIdx = saved.indexOf(' ');
    if (spaceIdx > 0 && saved.startsWith('+')) {
      _countryCode = saved.substring(0, spaceIdx);
      _phoneCtrl = TextEditingController(text: saved.substring(spaceIdx + 1));
    } else {
      _phoneCtrl = TextEditingController(text: saved);
    }
    _themeListener = () { if (mounted) setState(() {}); };
    themeProvider.addListener(_themeListener);
    _loadGuardians();
  }

  Future<void> _loadGuardians() async {
    final me = UserDatabase.currentUser;
    if (me == null) return;
    try {
      final rows = await supabase
          .from('guardian_connections')
          .select('guardian_name, guardian_email')
          .eq('patient_email', me.email.toLowerCase())
          .eq('status', 'accepted');
      // Fetch phone numbers for each guardian from users table
      final List<Map<String, dynamic>> enriched = [];
      for (final r in rows as List) {
        final email = r['guardian_email'] as String? ?? '';
        String phone = '';
        try {
          final u = await supabase.from('users').select('phone').eq('email', email).limit(1);
          if ((u as List).isNotEmpty) phone = u[0]['phone'] ?? '';
        } catch (_) {}
        enriched.add({...r, 'phone': phone});
      }
      if (mounted) setState(() => _guardians = enriched);
    } catch (_) {}
  }

  void _autofillFromGuardian(Map<String, dynamic> g) {
    final name = g['guardian_name'] as String? ?? '';
    final phone = g['phone'] as String? ?? '';
    _nameCtrl.text = name;
    // Parse phone into code + number
    final spaceIdx = phone.indexOf(' ');
    if (spaceIdx > 0 && phone.startsWith('+')) {
      setState(() => _countryCode = phone.substring(0, spaceIdx));
      _phoneCtrl.text = phone.substring(spaceIdx + 1);
    } else {
      _phoneCtrl.text = phone;
    }
    // Relationship left for user to fill
  }

  @override
  void dispose() {
    themeProvider.removeListener(_themeListener);
    _nameCtrl.dispose();
    _relCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  // -- validation state ------------------------------------------------------
  String? _nameError;
  String? _relError;
  String? _phoneError;
  bool _saving = false;

  bool _validate() {
    final name  = _nameCtrl.text.trim();
    final rel   = _relCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    String? ne, re, pe;

    if (name.isEmpty) {
      ne = 'Contact name is required.';
    } else if (name.length < 2) {
      ne = 'Name must be at least 2 characters.';
    }

    if (rel.isEmpty) {
      re = 'Relationship is required (e.g. Mother, Spouse).';
    }

    if (phone.isEmpty) {
      pe = 'Phone number is required.';
    } else if (!RegExp(r'^\d{7,15}$').hasMatch(phone)) {
      pe = 'Enter a valid phone number (digits only, 7-15 digits).';
    }

    setState(() { _nameError = ne; _relError = re; _phoneError = pe; });
    return ne == null && re == null && pe == null;
  }

  void _save() async {
    if (!_validate()) return;
    setState(() => _saving = true);

    final name  = _nameCtrl.text.trim();
    final rel   = _relCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    final fullPhone = '$_countryCode $phone';

    try {
      await supabase.from('users').update({
        'emergency_name':         name,
        'emergency_relationship': rel,
        'emergency_phone':        fullPhone,
      }).eq('email', widget.user.email.toLowerCase()).eq('role', widget.user.role);

      // Update in-memory user immediately so UI reflects change
      widget.user.emergencyName         = name;
      widget.user.emergencyRelationship = rel;
      widget.user.emergencyPhone        = fullPhone;

      if (mounted) {
        Navigator.pop(context);
        widget.onSaved();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
              const SizedBox(width: 10),
              const Text('Emergency contact saved.',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            ]),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(children: [
              const Icon(Icons.error_outline_rounded, color: Colors.white, size: 18),
              const SizedBox(width: 10),
              Expanded(child: Text('Save failed: $e',
                  style: const TextStyle(color: Colors.white))),
            ]),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }
  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SheetHeader(
              tp: tp,
              title: 'Emergency Contact',
              icon: Icons.emergency_rounded,
              iconColor: Colors.orange,
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                child: Column(
                  children: [
                    // -- Guardian autofill picker ----------
                    if (_guardians.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.orange.withValues(alpha: tp.isDark ? 0.12 : 0.06),
                                    Colors.deepOrange.withValues(alpha: tp.isDark ? 0.12 : 0.06),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.orange.withValues(alpha: 0.3),
                                  width: 1.5,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [Colors.orange, Colors.deepOrange],
                                          ),
                                          borderRadius: BorderRadius.circular(10),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.orange.withValues(alpha: 0.3),
                                              blurRadius: 6,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: const Icon(
                                          Icons.auto_awesome_rounded,
                                          color: Colors.white,
                                          size: 18,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Quick Fill',
                                              style: TextStyle(
                                                fontSize: tp.fs(14),
                                                fontWeight: FontWeight.bold,
                                                color: tp.textPrimary,
                                              ),
                                            ),
                                            Text(
                                              'Select from your guardians',
                                              style: TextStyle(
                                                fontSize: tp.fs(10),
                                                color: tp.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: _guardians.map((g) {
                                      final name = g['guardian_name'] as String? ?? 'Guardian';
                                      final initials = name.split(' ').map((w) => w.isNotEmpty ? w[0].toUpperCase() : '').take(2).join();
                                      return GestureDetector(
                                        onTap: () {
                                          _autofillFromGuardian(g);
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Row(
                                                children: [
                                                  const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                                                  const SizedBox(width: 10),
                                                  Text('Auto-filled from $name'),
                                                ],
                                              ),
                                              backgroundColor: Colors.orange,
                                              duration: const Duration(seconds: 2),
                                              behavior: SnackBarBehavior.floating,
                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                            ),
                                          );
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                          decoration: BoxDecoration(
                                            color: tp.glassColor,
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(
                                              color: Colors.orange.withValues(alpha: 0.4),
                                              width: 1.5,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 28,
                                                height: 28,
                                                decoration: BoxDecoration(
                                                  gradient: const LinearGradient(
                                                    colors: [Color(0xFF0288D1), Color(0xFF00BCD4)],
                                                  ),
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Center(
                                                  child: Text(
                                                    initials,
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                name,
                                                style: TextStyle(
                                                  fontSize: tp.fs(13),
                                                  color: tp.textPrimary,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Icon(
                                                Icons.arrow_forward_rounded,
                                                size: 14,
                                                color: Colors.orange.withValues(alpha: 0.7),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    _ProfileField(
                      tp: tp,
                      label: 'Contact Person',
                      ctrl: _nameCtrl,
                      hint: 'e.g. Gwen Teves',
                      icon: Icons.person_pin_rounded,
                      keyboard: TextInputType.name,
                      onChanged: (_) { if (_nameError != null) setState(() => _nameError = null); },
                    ),
                    if (_nameError != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6, left: 4),
                        child: Text(_nameError!, style: TextStyle(fontSize: tp.fs(11), color: Colors.redAccent)),
                      ),
                    _ProfileField(
                      tp: tp,
                      label: 'Relationship',
                      ctrl: _relCtrl,
                      hint: 'e.g. Mother, Spouse',
                      icon: Icons.people_alt_outlined,
                      keyboard: TextInputType.text,
                      onChanged: (_) { if (_relError != null) setState(() => _relError = null); },
                    ),
                    if (_relError != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6, left: 4),
                        child: Text(_relError!, style: TextStyle(fontSize: tp.fs(11), color: Colors.redAccent)),
                      ),
                    // Phone with country picker
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.phone_outlined,
                                size: 13,
                                color: tp.textSecondary.withValues(alpha: 0.7),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'PHONE NUMBER',
                                style: TextStyle(
                                  fontSize: tp.fs(9),
                                  fontWeight: FontWeight.w700,
                                  color: tp.textSecondary.withValues(
                                    alpha: 0.7,
                                  ),
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          _PhoneFieldWidget(
                            controller: _phoneCtrl,
                            countryCode: _countryCode,
                            onCountryChanged: (c) =>
                                setState(() => _countryCode = c),
                            onChanged: (_) { if (_phoneError != null) setState(() => _phoneError = null); },
                          ),
                          if (_phoneError != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4, left: 4),
                              child: Text(_phoneError!, style: TextStyle(fontSize: tp.fs(11), color: Colors.redAccent)),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.orange.withValues(alpha: 0.6),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: _saving
                      ? const SizedBox(width: 20, height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(
                    'Save',
                    style: TextStyle(
                      fontSize: tp.fs(15),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

//////////////////////////////////////////////////////////////
// ?? SHARED PROFILE FIELD WIDGETS
//////////////////////////////////////////////////////////////

class _SheetHeader extends StatelessWidget {
  final ThemeProvider tp;
  final String title;
  final IconData icon;
  final Color iconColor;
  const _SheetHeader({
    required this.tp,
    required this.title,
    required this.icon,
    required this.iconColor,
  });
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 14),
      child: Column(
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: tp.textSecondary.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, color: iconColor, size: 17),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: TextStyle(
                  fontSize: tp.fs(17),
                  fontWeight: FontWeight.bold,
                  color: tp.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfileField extends StatelessWidget {
  final ThemeProvider tp;
  final String label;
  final TextEditingController ctrl;
  final String hint;
  final IconData icon;
  final String suffix;
  final TextInputType keyboard;
  final bool upperCase;
  final bool sentences;
  final int maxLines;
  final void Function(String)? onChanged;

  const _ProfileField({
    required this.tp,
    required this.label,
    required this.ctrl,
    required this.hint,
    required this.icon,
    required this.keyboard,
    this.suffix = '',
    this.upperCase = false,
    this.sentences = false,
    this.maxLines = 1,
    this.onChanged,
  });

  List<TextInputFormatter> get _formatters {
    if (upperCase) return [UpperCaseTextFormatter()];
    if (sentences) return [CapitalizeSentencesFormatter()];
    return [CapitalizeWordsFormatter()];
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label row
          Row(
            children: [
              Icon(icon, size: 11, color: tp.textSecondary),
              const SizedBox(width: 5),
              Text(
                label.toUpperCase(),
                style: TextStyle(
                  fontSize: tp.fs(9),
                  fontWeight: FontWeight.w700,
                  color: tp.textSecondary,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Input box
          Container(
            decoration: BoxDecoration(
              color: tp.inputFill,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: tp.glassBorder,
                width: tp.glassBorderWidth,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: ctrl,
                    keyboardType: keyboard,
                    maxLines: maxLines,
                    textCapitalization: sentences
                        ? TextCapitalization.sentences
                        : upperCase
                        ? TextCapitalization.none
                        : TextCapitalization.words,
                    inputFormatters: _formatters,
                    style: TextStyle(
                      fontSize: tp.fs(14),
                      color: tp.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                    onChanged: onChanged,
                    decoration: InputDecoration(
                      hintText: hint,
                      hintStyle: TextStyle(
                        color: tp.textSecondary.withValues(alpha: 0.45),
                        fontSize: tp.fs(13),
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
                if (suffix.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(right: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: tp.accentText.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      suffix,
                      style: TextStyle(
                        fontSize: tp.fs(11),
                        fontWeight: FontWeight.bold,
                        color: tp.accentText,
                      ),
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

// -------------------------------------------------------------
// SETTINGS SUB-SCREENS
// -------------------------------------------------------------

class _SettingsSubScreen extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _SettingsSubScreen({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      extendBody: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: tp.textPrimary),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: tp.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(title, style: TextStyle(color: tp.textPrimary, fontWeight: FontWeight.bold, fontSize: tp.fs(18))),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          Positioned.fill(child: _buildBackground()),
          Positioned.fill(
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _sSubRow(
  ThemeProvider tp, {
  required IconData icon,
  required String label,
  String? subtitle,
  Color? iconBg,
  Color? iconColor,
  Widget? trailing,
  VoidCallback? onTap,
  bool showDivider = true,
}) {
  final ic = iconColor ?? tp.iconColor;
  final bg = iconBg ?? Colors.blueAccent.withValues(alpha: 0.10);
  return Column(
    children: [
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 34, height: 34,
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: ic, size: 17),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w500, color: tp.textPrimary)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle, style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
                    ],
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
      if (showDivider)
        Divider(height: 1, thickness: 0.5, indent: 52, color: tp.textSecondary.withValues(alpha: 0.13)),
    ],
  );
}

Widget _sSubCard(ThemeProvider tp, List<Widget> rows) => ClipRRect(
  borderRadius: BorderRadius.circular(18),
  child: BackdropFilter(
    filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
    child: Container(
      decoration: BoxDecoration(
        color: tp.glassColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tp.glassBorder, width: tp.glassBorderWidth),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(children: rows),
    ),
  ),
);

Widget _sSubToggle(bool val, void Function(bool) onChange) => Transform.scale(
  scale: 0.85,
  child: Switch(
    value: val,
    activeThumbColor: Colors.blueAccent,
    onChanged: onChange,
    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
  ),
);


// -- 1. NOTIFICATION SETTINGS ---------------------------------
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final VoidCallback _themeListener;

  @override
  void initState() {
    super.initState();
    _themeListener = () { if (mounted) setState(() {}); };
    themeProvider.addListener(_themeListener);
  }

  @override
  void dispose() {
    themeProvider.removeListener(_themeListener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;

    Widget sRow({
      required IconData icon,
      required String label,
      String? subtitle,
      Color? iconBg,
      Color? iconColor,
      required VoidCallback onTap,
      bool showDivider = true,
    }) {
      final ic = iconColor ?? tp.iconColor;
      final bg = iconBg ?? Colors.blueAccent.withValues(alpha: 0.10);
      return Column(children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 13),
            child: Row(children: [
              Container(width: 34, height: 34, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: ic, size: tp.fs(17))),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w500, color: tp.textPrimary)),
                if (subtitle != null) ...[const SizedBox(height: 2), Text(subtitle, style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary))],
              ])),
              Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 18),
            ]),
          ),
        ),
        if (showDivider) Divider(height: 1, thickness: 0.5, indent: 52, color: tp.textSecondary.withValues(alpha: 0.13)),
      ]);
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      extendBody: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: tp.textPrimary),
        title: Text('Settings', style: TextStyle(color: tp.textPrimary, fontWeight: FontWeight.bold, fontSize: tp.fs(18))),
      ),
      body: Stack(children: [
        Positioned.fill(child: _buildBackground()),
        Positioned.fill(
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              child: Column(children: [
                sRow(icon: Icons.manage_accounts_rounded, label: 'Account Management', subtitle: 'Profile, accounts, password, sign out', iconBg: Colors.indigo.withValues(alpha: 0.10), iconColor: Colors.indigo, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AccountManagementScreen())).then((_) => setState(() {}))),
                sRow(icon: Icons.notifications_active_rounded, label: 'Notification Settings', subtitle: 'Reminders, missed dose alerts, sound, volume', iconBg: Colors.blueAccent.withValues(alpha: 0.10), iconColor: Colors.blueAccent, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationSettingsScreen())).then((_) => setState(() {}))),
                sRow(icon: Icons.snooze_rounded, label: 'Reminder Intervals', subtitle: 'Schedule, interval type, meal timing', iconBg: Colors.orange.withValues(alpha: 0.10), iconColor: Colors.orange, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReminderIntervalsScreen())).then((_) => setState(() {}))),
                sRow(icon: Icons.palette_rounded, label: 'Personalization', subtitle: 'Theme, font size', iconBg: Colors.purple.withValues(alpha: 0.10), iconColor: Colors.purple, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PersonalizationScreen())).then((_) => setState(() {}))),
                sRow(icon: Icons.security_rounded, label: 'Privacy and Security', subtitle: 'Password, app lock, privacy policy', iconBg: Colors.redAccent.withValues(alpha: 0.10), iconColor: Colors.redAccent, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacySecurityScreen())).then((_) => setState(() {}))),
                sRow(icon: Icons.help_outline_rounded, label: 'Help and Support', subtitle: 'Help center, contact, FAQ', iconBg: Colors.teal.withValues(alpha: 0.10), iconColor: Colors.teal, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpSupportScreen()))),
                sRow(icon: Icons.menu_book_rounded, label: 'User Manual', subtitle: 'Full guide, features & changelog', iconBg: Colors.deepPurple.withValues(alpha: 0.10), iconColor: Colors.deepPurple, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UserManualScreen()))),
                sRow(icon: Icons.settings_applications_rounded, label: 'System', subtitle: 'Reset, erase all data', iconBg: Colors.grey.withValues(alpha: 0.15), iconColor: Colors.grey, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SystemSettingsScreen()))),
                sRow(icon: Icons.info_outline_rounded, label: 'About App', subtitle: 'Version, developers, terms', iconBg: Colors.blueGrey.withValues(alpha: 0.10), iconColor: Colors.blueGrey, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutAppScreen())), showDivider: false),
                const SizedBox(height: 20),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

// -- 0. ACCOUNT MANAGEMENT ------------------------------------
class AccountManagementScreen extends StatefulWidget {
  const AccountManagementScreen({super.key});
  @override
  State<AccountManagementScreen> createState() => _AccountManagementScreenState();
}

class _AccountManagementScreenState extends State<AccountManagementScreen> {
  late final VoidCallback _themeListener;
  Uint8List? _profileImageBytes;

  @override
  void initState() {
    super.initState();
    _themeListener = () { if (mounted) setState(() {}); };
    themeProvider.addListener(_themeListener);
    _loadPhoto();
  }

  @override
  void dispose() {
    themeProvider.removeListener(_themeListener);
    super.dispose();
  }

  Future<void> _loadPhoto() async {
    final user = UserDatabase.currentUser;
    if (user == null || user.photoUrl.isEmpty) return;
    try {
      final uid = supabase.auth.currentUser?.id;
      final folder = (uid != null && uid.isNotEmpty)
          ? uid
          : user.email.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
      final bytes = await supabase.storage.from('avatars').download('$folder/avatar.jpg');
      if (mounted) setState(() => _profileImageBytes = bytes);
    } catch (_) {}
  }

  void _confirmLogout(BuildContext context) {
    final tp = themeProvider;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 8),
          Container(width: 64, height: 64,
            decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: const Icon(Icons.logout_rounded, color: Colors.orange, size: 32)),
          const SizedBox(height: 16),
          Text('Log Out?', style: TextStyle(fontSize: tp.fs(17), fontWeight: FontWeight.bold, color: tp.textPrimary)),
          const SizedBox(height: 8),
          Text('You will need to log in again to access your account.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5)),
          const SizedBox(height: 24),
          Row(children: [
            Expanded(child: OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: tp.textSecondary,
                side: BorderSide(color: tp.textSecondary.withValues(alpha: 0.3)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('Cancel', style: TextStyle(fontSize: tp.fs(14))),
            )),
            const SizedBox(width: 12),
            Expanded(child: ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                final prefs = await SharedPreferences.getInstance();
                await prefs.remove('session_email');
                await prefs.remove('session_role');
                UserDatabase.currentUser = null;
                themeProvider.appLockMode = 0;
                themeProvider.appLockPin = '';
                MedicineStore.medicines.clear();
                if (context.mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const AuthScreen()),
                    (route) => false,
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('Log Out', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700)),
            )),
          ]),
        ]),
      ),
    );
  }

  void _confirmDeleteAccount(BuildContext context) {
    final tp = themeProvider;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 8),
          Container(width: 64, height: 64,
            decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: const Icon(Icons.delete_forever_rounded, color: Colors.redAccent, size: 32)),
          const SizedBox(height: 16),
          Text('Delete Account?', style: TextStyle(fontSize: tp.fs(17), fontWeight: FontWeight.bold, color: tp.textPrimary)),
          const SizedBox(height: 8),
          Text('This will permanently delete your account, all medicines, and history. This cannot be undone.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5)),
          const SizedBox(height: 24),
          Row(children: [
            Expanded(child: OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: tp.textSecondary,
                side: BorderSide(color: tp.textSecondary.withValues(alpha: 0.3)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('Cancel', style: TextStyle(fontSize: tp.fs(14))),
            )),
            const SizedBox(width: 12),
            Expanded(child: ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                final u = UserDatabase.currentUser;
                if (u == null) return;
                final email = u.email.toLowerCase();
                final role = u.role;
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Deleting account...'), duration: Duration(seconds: 10)));
                }
                try {
                  await supabase.from('medicine_logs').delete().eq('user_email', email);
                  await supabase.from('medicines').delete().eq('user_email', email);
                  try {
                    final uid = supabase.auth.currentUser?.id;
                    final folder = (uid != null && uid.isNotEmpty)
                        ? uid : email.replaceAll(RegExp(r'[^a-z0-9]'), '_');
                    await supabase.storage.from('avatars').remove(['$folder/avatar.jpg']);
                  } catch (_) {}
                  await supabase.from('users').delete().eq('email', email).eq('role', role);
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.remove('session_email');
                  await prefs.remove('session_role');
                  UserDatabase.removeFromDevice(u);
                  UserDatabase.accounts.remove(UserDatabase.key(email, role));
                  UserDatabase.currentUser = null;
                  themeProvider.appLockMode = 0;
                  themeProvider.appLockPin = '';
                  MedicineStore.medicines.clear();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const AuthScreen()),
                      (r) => false,
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Delete failed: $e'), backgroundColor: Colors.redAccent));
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('Delete', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700)),
            )),
          ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final user = UserDatabase.currentUser;
    final fullName = user?.fullName ?? 'User';
    final email = user?.email ?? '';
    final role = user?.role ?? '';
    final initials = fullName.trim().split(' ')
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '').take(2).join();

    return _SettingsSubScreen(
      title: 'Account Management',
      children: [
        // -- CURRENT ACCOUNT CARD ----------------------------
        GestureDetector(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()))
              .then((_) { _loadPhoto(); setState(() {}); }),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: tp.isDark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFF0F6FF),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: tp.isDark ? Colors.white.withValues(alpha: 0.10) : const Color(0xFFBDD8F5),
              ),
            ),
            child: Row(children: [
              Container(
                width: 56, height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: _profileImageBytes == null
                      ? const LinearGradient(
                          colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
                          begin: Alignment.topLeft, end: Alignment.bottomRight)
                      : null,
                  boxShadow: [BoxShadow(color: const Color(0xFF1565C0).withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 3))],
                ),
                child: ClipOval(
                  child: _profileImageBytes != null
                      ? Image.memory(_profileImageBytes!, fit: BoxFit.cover)
                      : Center(child: Text(initials.isNotEmpty ? initials : 'U',
                          style: TextStyle(color: Colors.white, fontSize: tp.fs(20), fontWeight: FontWeight.bold))),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(fullName, style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.bold, color: tp.textPrimary)),
                const SizedBox(height: 2),
                Text(email, style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary), overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: Colors.blueAccent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                  child: Text(role, style: TextStyle(fontSize: tp.fs(10), color: tp.accentText, fontWeight: FontWeight.w700)),
                ),
              ])),
              Icon(Icons.edit_rounded, color: tp.textSecondary, size: 18),
            ]),
          ),
        ),

        // -- ACCOUNT ACTIONS ---------------------------------
        const SizedBox(height: 20),
        Text('ACCOUNT', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: tp.sectionLabel, letterSpacing: 1.1)),
        const SizedBox(height: 10),
        _sSubCard(tp, [
          _sSubRow(tp,
            icon: Icons.person_rounded,
            label: 'Edit Profile',
            subtitle: 'Name, photo, health info, emergency contact',
            iconBg: Colors.indigo.withValues(alpha: 0.10),
            iconColor: Colors.indigo,
            trailing: Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 18),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()))
                .then((_) { _loadPhoto(); setState(() {}); }),
          ),
          _sSubRow(tp,
            icon: Icons.lock_reset_rounded,
            label: 'Change Password',
            subtitle: 'Update your account password',
            iconBg: Colors.deepPurple.withValues(alpha: 0.10),
            iconColor: Colors.deepPurple,
            trailing: Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 18),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ForgotPasswordScreen())),
          ),
          _sSubRow(tp,
            icon: Icons.swap_horiz_rounded,
            label: 'Switch Account',
            subtitle: 'Switch between accounts on this device',
            iconBg: Colors.teal.withValues(alpha: 0.10),
            iconColor: Colors.teal,
            trailing: Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 18),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SwitchAccountScreen()))
                .then((_) => setState(() {})),
          ),
          _sSubRow(tp,
            icon: Icons.person_add_rounded,
            label: 'Add Account',
            subtitle: 'Create a new account on this device',
            iconBg: Colors.green.withValues(alpha: 0.10),
            iconColor: Colors.green,
            trailing: Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 18),
            onTap: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => const CreateAccountScreen(isAddAccountMode: true)))
                .then((_) => setState(() {})),
            showDivider: false,
          ),
        ]),

        // -- SESSION -----------------------------------------
        const SizedBox(height: 20),
        Text('SESSION', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: tp.sectionLabel, letterSpacing: 1.1)),
        const SizedBox(height: 10),
        _sSubCard(tp, [
          _sSubRow(tp,
            icon: Icons.logout_rounded,
            label: 'Log Out',
            subtitle: 'Sign out of your current account',
            iconBg: Colors.orange.withValues(alpha: 0.10),
            iconColor: Colors.orange,
            trailing: Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 18),
            onTap: () => _confirmLogout(context),
            showDivider: false,
          ),
        ]),

        // -- DANGER ZONE -------------------------------------
        const SizedBox(height: 20),
        Container(
          decoration: BoxDecoration(
            color: Colors.red.withValues(alpha: tp.isDark ? 0.10 : 0.05),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.red.withValues(alpha: 0.4), width: 1.5),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.warning_rounded, color: Colors.redAccent, size: 18),
              const SizedBox(width: 8),
              Text('DANGER ZONE', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w800, color: Colors.redAccent, letterSpacing: 1.1)),
            ]),
            const SizedBox(height: 4),
            Text('These actions are permanent and cannot be undone.',
                style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.delete_forever_rounded, size: 18),
                label: Text('Delete Account', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w600)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.redAccent,
                  side: BorderSide(color: Colors.redAccent.withValues(alpha: 0.5)),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => _confirmDeleteAccount(context),
              ),
            ),
          ]),
        ),
      ],
    );
  }
}

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});
  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  late final VoidCallback _listener;
  StreamSubscription<double>? _volSub;

  static const _freqLabels = ['Instant', 'Every 1 hour', 'Daily digest'];
  static const _freqSubtitles = [
    'Notify as soon as the medicine time is reached',
    'Bundle alerts and remind once per hour window',
    'Send a single digest at 8:00 AM with all medicines for the day',
  ];

  @override
  void initState() {
    super.initState();
    _listener = () { if (mounted) setState(() {}); };
    themeProvider.addListener(_listener);
    VolumeController().showSystemUI = false;
    VolumeController().getVolume().then((v) {
      if (mounted) {
        themeProvider.update(() =>
          themeProvider.notificationVolumeIndex =
            (v * (ThemeProvider.volumeSteps - 1)).round().clamp(0, ThemeProvider.volumeSteps - 1));
        setState(() {});
      }
    });
    _volSub = VolumeController().listener((v) {
      if (mounted) {
        setState(() {
          themeProvider.update(() =>
            themeProvider.notificationVolumeIndex =
              (v * (ThemeProvider.volumeSteps - 1)).round().clamp(0, ThemeProvider.volumeSteps - 1));
        });
      }
    });
  }

  @override
  void dispose() {
    themeProvider.removeListener(_listener);
    _volSub?.cancel();
    VolumeController().showSystemUI = true;
    super.dispose();
  }

  // Send a real SMS via the native SMS app
  Future<void> _sendTestSms(BuildContext context) async {
    final user = UserDatabase.currentUser;
    final phone = user?.phone ?? '';
    final name = user?.firstName ?? 'User';
    final msg = 'MediTrack: Hi $name, this is a test medication reminder from MediTrack.';
    if (phone.isNotEmpty) {
      final uri = Uri(scheme: 'sms', path: phone, queryParameters: {'body': msg});
      try {
        await launchUrl(uri);
      } catch (_) {
        await Share.share(msg, subject: 'MediTrack Reminder');
      }
    } else {
      await Share.share(msg, subject: 'MediTrack Reminder');
    }
  }

  // Send a real email via the native email app
  Future<void> _sendTestEmail(BuildContext context) async {
    final user = UserDatabase.currentUser;
    final email = user?.email ?? '';
    final name = user?.firstName ?? 'User';
    final subject = Uri.encodeComponent('MediTrack Medication Reminder');
    final body = Uri.encodeComponent('Hi $name,\n\nThis is a test medication reminder from MediTrack.\n\nPlease remember to take your medicines on time.\n\n� MediTrack');
    if (email.isNotEmpty) {
      final uri = Uri.parse('mailto:$email?subject=$subject&body=$body');
      try {
        await launchUrl(uri);
      } catch (_) {
        await Share.share('MediTrack Reminder: Hi $name, please take your medicines on time.', subject: 'MediTrack Reminder');
      }
    } else {
      await Share.share('MediTrack Reminder: Hi $name, please take your medicines on time.', subject: 'MediTrack Reminder');
    }
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final volPct = (tp.notificationVolumeIndex / (ThemeProvider.volumeSteps - 1) * 100).round();

    return _SettingsSubScreen(
      title: 'Notification Settings',
      children: [

        // -- MEDICATION REMINDER ALERTS ----------------------
        Text('MEDICATION REMINDER ALERTS', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: tp.sectionLabel, letterSpacing: 1.1)),
        const SizedBox(height: 10),
        _sSubCard(tp, [
          _sSubRow(tp,
            icon: Icons.notifications_active_rounded,
            label: 'Medication Reminder Alerts',
            subtitle: 'Notify when it\'s time to take medicine',
            iconBg: Colors.blueAccent.withValues(alpha: 0.10),
            iconColor: Colors.blueAccent,
            trailing: _sSubToggle(tp.medicineReminders, (v) { tp.update(() => tp.medicineReminders = v); setState(() {}); }),
          ),
          _sSubRow(tp,
            icon: Icons.warning_amber_rounded,
            label: 'Missed Dose Alerts',
            subtitle: 'Notify when a patient skips their medication',
            iconBg: Colors.orange.withValues(alpha: 0.10),
            iconColor: Colors.orange,
            trailing: _sSubToggle(tp.missedDoseAlerts, (v) { tp.update(() => tp.missedDoseAlerts = v); setState(() {}); }),
          ),
          _sSubRow(tp,
            icon: Icons.vibration_rounded,
            label: 'Vibration',
            subtitle: 'Vibrates when alarm is active',
            iconBg: Colors.teal.withValues(alpha: 0.10),
            iconColor: Colors.teal,
            trailing: _sSubToggle(tp.vibration, (v) { tp.update(() => tp.vibration = v); setState(() {}); }),
            showDivider: false,
          ),
        ]),

        // -- NOTIFICATION VOLUME -----------------------------
        const SizedBox(height: 24),
        Text('NOTIFICATION VOLUME', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: tp.sectionLabel, letterSpacing: 1.1)),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
            child: Container(
              decoration: BoxDecoration(
                color: tp.glassColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: tp.glassBorder, width: tp.glassBorderWidth),
              ),
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        volPct == 0 ? Icons.volume_off_rounded
                            : volPct < 40 ? Icons.volume_down_rounded
                            : Icons.volume_up_rounded,
                        color: Colors.deepOrange, size: 28,
                      ),
                      const SizedBox(width: 12),
                      Text('$volPct%', style: TextStyle(fontSize: tp.fs(30), fontWeight: FontWeight.bold, color: Colors.deepOrange)),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Icon(Icons.volume_mute_rounded, color: Colors.deepOrange, size: 20),
                      Expanded(
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: Colors.deepOrange,
                            inactiveTrackColor: tp.isDark ? Colors.white.withValues(alpha: 0.15) : Colors.grey.withValues(alpha: 0.25),
                            thumbColor: Colors.white,
                            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 14),
                            overlayShape: const RoundSliderOverlayShape(overlayRadius: 24),
                            trackHeight: 6,
                            overlayColor: Colors.deepOrange.withValues(alpha: 0.15),
                          ),
                          child: Slider(
                            value: tp.notificationVolumeIndex.toDouble(),
                            min: 0,
                            max: (ThemeProvider.volumeSteps - 1).toDouble(),
                            divisions: ThemeProvider.volumeSteps - 1,
                            onChanged: (v) {
                              final idx = v.round();
                              tp.update(() => tp.notificationVolumeIndex = idx);
                              VolumeController().setVolume(idx / (ThemeProvider.volumeSteps - 1));
                              setState(() {});
                            },
                          ),
                        ),
                      ),
                      const Icon(Icons.volume_up_rounded, color: Colors.deepOrange, size: 20),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('Use volume buttons to adjust', style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
                ],
              ),
            ),
          ),
        ),

        // -- ALERT SOUND SELECTION ---------------------------
        const SizedBox(height: 24),
        Text('ALERT SOUND SELECTION', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: tp.sectionLabel, letterSpacing: 1.1)),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text('Default uses the system alarm tone. Gentle plays a soft 3-beep tone.', style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary)),
        ),
        _sSubCard(tp, [
          _sSubRow(tp,
            icon: tp.alarmSoundIndex == 0 ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
            label: 'Default',
            subtitle: 'System alarm sound',
            iconBg: tp.alarmSoundIndex == 0 ? Colors.purple.withValues(alpha: 0.15) : Colors.purple.withValues(alpha: 0.08),
            iconColor: tp.alarmSoundIndex == 0 ? Colors.purple : tp.textSecondary,
            trailing: tp.alarmSoundIndex == 0 ? const Icon(Icons.check_rounded, color: Colors.purple, size: 18) : null,
            onTap: () { tp.update(() => tp.alarmSoundIndex = 0); setState(() {}); },
          ),
          _sSubRow(tp,
            icon: tp.alarmSoundIndex == 1 ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
            label: 'Gentle',
            subtitle: 'Soft ascending 3-beep tone',
            iconBg: tp.alarmSoundIndex == 1 ? Colors.purple.withValues(alpha: 0.15) : Colors.purple.withValues(alpha: 0.08),
            iconColor: tp.alarmSoundIndex == 1 ? Colors.purple : tp.textSecondary,
            trailing: tp.alarmSoundIndex == 1 ? const Icon(Icons.check_rounded, color: Colors.purple, size: 18) : null,
            onTap: () { tp.update(() => tp.alarmSoundIndex = 1); setState(() {}); },
            showDivider: false,
          ),
        ]),

        // -- NOTIFICATION METHODS ----------------------------
        const SizedBox(height: 24),
        Text('NOTIFICATION METHODS', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: tp.sectionLabel, letterSpacing: 1.1)),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text('Choose how you receive medication alerts.', style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary)),
        ),
        _sSubCard(tp, [
          _sSubRow(tp,
            icon: Icons.notifications_rounded,
            label: 'Push Notification',
            subtitle: tp.pushEnabled ? 'Active � device alerts enabled' : 'Disabled � tap to enable',
            iconBg: Colors.blueAccent.withValues(alpha: 0.10),
            iconColor: Colors.blueAccent,
            trailing: _sSubToggle(tp.pushEnabled, (v) { tp.update(() => tp.pushEnabled = v); setState(() {}); }),
          ),
          _sSubRow(tp,
            icon: Icons.sms_rounded,
            label: 'SMS',
            subtitle: tp.smsEnabled ? 'Tap Send to open your SMS app' : 'Off � enable to send SMS alerts',
            iconBg: Colors.green.withValues(alpha: 0.10),
            iconColor: Colors.green,
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              if (tp.smsEnabled)
                GestureDetector(
                  onTap: () => _sendTestSms(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('Send', style: TextStyle(fontSize: tp.fs(11), color: Colors.green, fontWeight: FontWeight.w600)),
                  ),
                ),
              _sSubToggle(tp.smsEnabled, (v) { tp.update(() => tp.smsEnabled = v); setState(() {}); }),
            ]),
          ),
          _sSubRow(tp,
            icon: Icons.email_rounded,
            label: 'Email',
            subtitle: tp.emailEnabled ? 'Tap Send to open your email app' : 'Off � enable to send email alerts',
            iconBg: Colors.teal.withValues(alpha: 0.10),
            iconColor: Colors.teal,
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              if (tp.emailEnabled)
                GestureDetector(
                  onTap: () => _sendTestEmail(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: Colors.teal.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('Send', style: TextStyle(fontSize: tp.fs(11), color: Colors.teal, fontWeight: FontWeight.w600)),
                  ),
                ),
              _sSubToggle(tp.emailEnabled, (v) { tp.update(() => tp.emailEnabled = v); setState(() {}); }),
            ]),
            showDivider: false,
          ),
        ]),

        // -- ALERT FREQUENCY ---------------------------------
        const SizedBox(height: 24),
        Text('ALERT FREQUENCY', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: tp.sectionLabel, letterSpacing: 1.1)),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text('Controls when the alarm checker fires reminders.', style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary)),
        ),
        _sSubCard(tp, [
          ..._freqLabels.asMap().entries.map((e) {
            final selected = tp.alertFrequency == e.key;
            return _sSubRow(tp,
              icon: selected ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
              label: _freqLabels[e.key],
              subtitle: _freqSubtitles[e.key],
              iconBg: selected ? Colors.indigo.withValues(alpha: 0.15) : Colors.indigo.withValues(alpha: 0.08),
              iconColor: selected ? Colors.indigo : tp.textSecondary,
              trailing: selected ? const Icon(Icons.check_rounded, color: Colors.indigo, size: 18) : null,
              onTap: () { tp.update(() => tp.alertFrequency = e.key); setState(() {}); },
              showDivider: e.key < _freqLabels.length - 1,
            );
          }),
        ]),
      ],
    );
  }
}

// -- 2. REMINDER INTERVALS ------------------------------------
class ReminderIntervalsScreen extends StatefulWidget {
  const ReminderIntervalsScreen({super.key});
  @override
  State<ReminderIntervalsScreen> createState() => _ReminderIntervalsScreenState();
}

class _ReminderIntervalsScreenState extends State<ReminderIntervalsScreen> {
  late final VoidCallback _listener;

  @override
  void initState() {
    super.initState();
    _listener = () { if (mounted) setState(() {}); };
    themeProvider.addListener(_listener);
  }

  @override
  void dispose() {
    themeProvider.removeListener(_listener);
    super.dispose();
  }

  Future<void> _saveInterval(Medicine med) async {
    try {
      await supabase.from('medicines').update({
        'interval_type':  med.intervalType,
        'interval_hours': med.intervalHours,
        'meal_timing':    med.mealTiming,
        'time':           med.time,
      }).eq('id', med.id);
      MedicineStore.update(med);
    } catch (e) {
      debugPrint('Failed to save interval: $e');
    }
  }

  void _openIntervalEditor(BuildContext context, Medicine med) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _IntervalEditorSheet(
        med: med,
        onSaved: (updated) async {
          setState(() {});
          await _saveInterval(updated);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Row(children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
                const SizedBox(width: 10),
                Text('${updated.name} interval saved'),
              ]),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              duration: const Duration(seconds: 2),
            ));
          }
        },
      ),
    );
  }

  String _intervalSummary(Medicine med) {
    switch (med.intervalType) {
      case 'every_x_hours':
        return 'Every ${med.intervalHours}h — next at ${med.time}';
      case 'meal':
        final timing = med.mealTiming == 'before' ? 'Before meal'
            : med.mealTiming == 'after' ? 'After meal' : 'With meal';
        return '$timing — ${med.time}';
      default:
        return 'Specific time — ${med.time}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final activeMeds = MedicineStore.medicines.where((m) => m.isActive).toList()
      ..sort((a, b) => a.time.compareTo(b.time));
    const snoozeValues = [0, 1, 3, 5, 10];

    return _SettingsSubScreen(
      title: 'Reminder Intervals',
      children: [
        Text('GENERAL BEHAVIOUR', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: tp.sectionLabel, letterSpacing: 1.1)),
        const SizedBox(height: 10),
        _sSubCard(tp, [
          _sSubRow(tp,
            icon: Icons.replay_rounded,
            label: 'Auto Snooze',
            subtitle: 'Automatically snooze missed reminders',
            iconBg: Colors.indigo.withValues(alpha: 0.10),
            iconColor: Colors.indigo,
            trailing: _sSubToggle(tp.autoSnooze, (v) { tp.update(() => tp.autoSnooze = v); setState(() {}); }),
          ),
          _sSubRow(tp,
            icon: Icons.repeat_on_rounded,
            label: 'Repeat Until Taken',
            subtitle: 'Keep reminding until medicine is marked done',
            iconBg: Colors.cyan.withValues(alpha: 0.10),
            iconColor: Colors.cyan,
            trailing: _sSubToggle(tp.repeatUntilTaken, (v) { tp.update(() => tp.repeatUntilTaken = v); setState(() {}); }),
            showDivider: false,
          ),
        ]),
        const SizedBox(height: 24),
        Text('SNOOZE DURATION', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: tp.sectionLabel, letterSpacing: 1.1)),
        const SizedBox(height: 10),
        _sSubCard(tp, [
          ...snoozeValues.asMap().entries.map((e) {
            final v = e.value;
            final selected = tp.snoozeDurationMin.round() == v;
            final label = v == 0 ? 'Off' : '$v min';
            return _sSubRow(tp,
              icon: selected ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
              label: label,
              iconBg: selected ? Colors.orange.withValues(alpha: 0.15) : Colors.orange.withValues(alpha: 0.08),
              iconColor: selected ? Colors.orange : tp.textSecondary,
              trailing: selected ? Icon(Icons.check_rounded, color: Colors.orange, size: 18) : null,
              onTap: () { tp.update(() => tp.snoozeDurationMin = v.toDouble()); setState(() {}); },
              showDivider: e.key < snoozeValues.length - 1,
            );
          }),
        ]),
        const SizedBox(height: 24),
        Text('SNOOZE COUNT', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: tp.sectionLabel, letterSpacing: 1.1)),
        const SizedBox(height: 10),
        _sSubCard(tp, [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
            child: Column(children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Max snoozes', style: TextStyle(fontSize: tp.fs(14), color: tp.textPrimary, fontWeight: FontWeight.w500)),
                  Text('${tp.snoozeCount}x', style: TextStyle(fontSize: tp.fs(16), color: Colors.orange, fontWeight: FontWeight.bold)),
                ],
              ),
              Slider(
                value: tp.snoozeCount.toDouble(),
                min: 0, max: 10, divisions: 10,
                activeColor: Colors.orange,
                inactiveColor: tp.isDark ? Colors.white.withValues(alpha: 0.15) : Colors.grey.withValues(alpha: 0.25),
                onChanged: (v) { tp.update(() => tp.snoozeCount = v.round()); setState(() {}); },
              ),
            ]),
          ),
        ]),
        const SizedBox(height: 24),
        Text('MEDICATION SCHEDULE VIEW', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: tp.sectionLabel, letterSpacing: 1.1)),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text('All active medicines with their assigned time slots. Tap to edit interval type.', style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary)),
        ),
        activeMeds.isEmpty
            ? _sSubCard(tp, [
                _sSubRow(tp,
                  icon: Icons.medication_outlined,
                  label: 'No active medicines',
                  subtitle: 'Add medicines in the My Medicines tab',
                  showDivider: false,
                ),
              ])
            : _sSubCard(tp, activeMeds.asMap().entries.map((e) {
                final med = e.value;
                final typeIcon = med.intervalType == 'every_x_hours'
                    ? Icons.repeat_rounded
                    : med.intervalType == 'meal'
                        ? Icons.restaurant_rounded
                        : Icons.schedule_rounded;
                final typeColor = med.intervalType == 'every_x_hours'
                    ? Colors.cyan
                    : med.intervalType == 'meal'
                        ? Colors.orange
                        : Colors.deepPurple;
                return _sSubRow(tp,
                  icon: typeIcon,
                  label: med.name,
                  subtitle: _intervalSummary(med),
                  iconBg: typeColor.withValues(alpha: 0.12),
                  iconColor: typeColor,
                  trailing: Icon(Icons.edit_rounded, color: tp.textSecondary, size: 16),
                  onTap: () => _openIntervalEditor(context, med),
                  showDivider: e.key < activeMeds.length - 1,
                );
              }).toList()),
        const SizedBox(height: 24),
        Text('SET INTERVAL TYPE', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: tp.sectionLabel, letterSpacing: 1.1)),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text('Tap a medicine above to configure its interval. Options available:', style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary)),
        ),
        _sSubCard(tp, [
          _sSubRow(tp,
            icon: Icons.schedule_rounded,
            label: 'Specific Times',
            subtitle: 'Set exact times e.g. 8:00 AM, 3:00 PM, 6:00 PM',
            iconBg: Colors.deepPurple.withValues(alpha: 0.10),
            iconColor: Colors.deepPurple,
          ),
          _sSubRow(tp,
            icon: Icons.repeat_rounded,
            label: 'Every X Hours',
            subtitle: 'Repeat every 4, 6, 8, 12, or 24 hours',
            iconBg: Colors.cyan.withValues(alpha: 0.10),
            iconColor: Colors.cyan,
          ),
          _sSubRow(tp,
            icon: Icons.restaurant_rounded,
            label: 'Before / After / With Meals',
            subtitle: 'Link dose timing to breakfast, lunch, or dinner',
            iconBg: Colors.orange.withValues(alpha: 0.10),
            iconColor: Colors.orange,
            showDivider: false,
          ),
        ]),
      ],
    );
  }
}

class _IntervalEditorSheet extends StatefulWidget {
  final Medicine med;
  final void Function(Medicine) onSaved;
  const _IntervalEditorSheet({required this.med, required this.onSaved});
  @override
  State<_IntervalEditorSheet> createState() => _IntervalEditorSheetState();
}

class _IntervalEditorSheetState extends State<_IntervalEditorSheet> {
  late String _intervalType;
  late int _intervalHours;
  late String _mealTiming;
  late TimeOfDay _time;

  static const _hourOptions = [4, 6, 8, 12, 24];

  @override
  void initState() {
    super.initState();
    _intervalType  = widget.med.intervalType;
    _intervalHours = widget.med.intervalHours;
    _mealTiming    = widget.med.mealTiming;
    final parts = widget.med.time.trim().split(' ');
    final hm = parts[0].split(':');
    int h = int.tryParse(hm[0]) ?? 8;
    final m = int.tryParse(hm.length > 1 ? hm[1] : '0') ?? 0;
    if (parts.length > 1) {
      if (parts[1].toUpperCase() == 'PM' && h != 12) h += 12;
      if (parts[1].toUpperCase() == 'AM' && h == 12) h = 0;
    }
    _time = TimeOfDay(hour: h, minute: m);
  }

  String _formatTime(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final period = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $period';
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  void _save() {
    widget.med
      ..intervalType  = _intervalType
      ..intervalHours = _intervalHours
      ..mealTiming    = _mealTiming
      ..time          = _formatTime(_time);
    Navigator.of(context).pop();
    widget.onSaved(widget.med);
  }

  Widget _typeOption(ThemeProvider tp, String value, IconData icon, Color color, String label, String subtitle) {
    final sel = _intervalType == value;
    return GestureDetector(
      onTap: () => setState(() => _intervalType = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: sel ? color.withValues(alpha: 0.10) : tp.isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFE3EAF2),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: sel ? color.withValues(alpha: 0.4) : Colors.transparent),
        ),
        child: Row(children: [
          Container(width: 36, height: 36,
            decoration: BoxDecoration(color: color.withValues(alpha: sel ? 0.18 : 0.08), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 18)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(fontSize: tp.fs(14), fontWeight: sel ? FontWeight.w600 : FontWeight.w500, color: sel ? color : tp.textPrimary)),
            Text(subtitle, style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
          ])),
          if (sel) Icon(Icons.check_circle_rounded, color: color, size: 20),
        ]),
      ),
    );
  }

  Widget _timePicker(ThemeProvider tp, Color color) => GestureDetector(
    onTap: _pickTime,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: tp.isDark ? Colors.white.withValues(alpha: 0.06) : color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(children: [
        Icon(Icons.access_time_rounded, color: color, size: 20),
        const SizedBox(width: 12),
        Text(_formatTime(_time), style: TextStyle(fontSize: tp.fs(16), fontWeight: FontWeight.bold, color: color)),
        const Spacer(),
        Icon(Icons.edit_rounded, color: tp.textSecondary, size: 16),
      ]),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return Container(
      decoration: BoxDecoration(
        color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 40, height: 4,
              decoration: BoxDecoration(color: tp.textSecondary.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 18),
            Row(children: [
              Container(width: 36, height: 36,
                decoration: BoxDecoration(color: widget.med.color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
                child: Icon(widget.med.icon, color: widget.med.color, size: 18)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(widget.med.name, style: TextStyle(fontSize: tp.fs(16), fontWeight: FontWeight.bold, color: tp.textPrimary)),
                Text(widget.med.dosage, style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary)),
              ])),
            ]),
            const SizedBox(height: 24),
            Text('INTERVAL TYPE', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: tp.sectionLabel, letterSpacing: 1.1)),
            const SizedBox(height: 10),
            _typeOption(tp, 'specific',      Icons.schedule_rounded,   Colors.deepPurple, 'Specific Time',  'Set an exact time for this dose'),
            const SizedBox(height: 8),
            _typeOption(tp, 'every_x_hours', Icons.repeat_rounded,     Colors.cyan,       'Every X Hours',  'Repeat at a fixed interval'),
            const SizedBox(height: 8),
            _typeOption(tp, 'meal',          Icons.restaurant_rounded, Colors.orange,     'Meal-Based',     'Relative to breakfast, lunch, or dinner'),
            const SizedBox(height: 20),

            if (_intervalType == 'specific') ...[
              Text('TIME', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: tp.sectionLabel, letterSpacing: 1.1)),
              const SizedBox(height: 10),
              _timePicker(tp, Colors.deepPurple),
            ],

            if (_intervalType == 'every_x_hours') ...[
              Text('REPEAT EVERY', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: tp.sectionLabel, letterSpacing: 1.1)),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: _hourOptions.map((h) {
                  final sel = _intervalHours == h;
                  return GestureDetector(
                    onTap: () => setState(() => _intervalHours = h),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 52, height: 52,
                      decoration: BoxDecoration(
                        color: sel ? Colors.cyan : tp.isDark ? Colors.white.withValues(alpha: 0.06) : Colors.cyan.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: sel ? Colors.cyan : Colors.cyan.withValues(alpha: 0.25)),
                      ),
                      child: Center(child: Text('${h}h', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.bold, color: sel ? Colors.white : Colors.cyan))),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Text('STARTING AT', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: tp.sectionLabel, letterSpacing: 1.1)),
              const SizedBox(height: 10),
              _timePicker(tp, Colors.cyan),
            ],

            if (_intervalType == 'meal') ...[
              Text('MEAL TIMING', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: tp.sectionLabel, letterSpacing: 1.1)),
              const SizedBox(height: 10),
              Row(children: [
                _mealChip(tp, 'before', 'Before', Icons.arrow_back_rounded),
                const SizedBox(width: 8),
                _mealChip(tp, 'with',   'With',   Icons.restaurant_rounded),
                const SizedBox(width: 8),
                _mealChip(tp, 'after',  'After',  Icons.arrow_forward_rounded),
              ]),
              const SizedBox(height: 14),
              Text('DOSE TIME', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: tp.sectionLabel, letterSpacing: 1.1)),
              const SizedBox(height: 10),
              _timePicker(tp, Colors.orange),
            ],

            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0288D1),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _save,
                child: Text('Save Interval', style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mealChip(ThemeProvider tp, String value, String label, IconData icon) {
    final sel = _mealTiming == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _mealTiming = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: sel ? Colors.orange : tp.isDark ? Colors.white.withValues(alpha: 0.06) : Colors.orange.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: sel ? Colors.orange : Colors.orange.withValues(alpha: 0.25)),
          ),
          child: Column(children: [
            Icon(icon, color: sel ? Colors.white : Colors.orange, size: 20),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: tp.fs(10), fontWeight: FontWeight.w600, color: sel ? Colors.white : Colors.orange)),
          ]),
        ),
      ),
    );
  }
}

// -- 3. PERSONALIZATION ---------------------------------------
class PersonalizationScreen extends StatefulWidget {
  const PersonalizationScreen({super.key});
  @override
  State<PersonalizationScreen> createState() => _PersonalizationScreenState();
}

class _PersonalizationScreenState extends State<PersonalizationScreen> {
  late final VoidCallback _listener;
  @override
  void initState() {
    super.initState();
    _listener = () { if (mounted) setState(() {}); };
    themeProvider.addListener(_listener);
  }
  @override
  void dispose() { themeProvider.removeListener(_listener); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return _SettingsSubScreen(
      title: 'Personalization',
      children: [
        _sSubCard(tp, [
          _sSubRow(tp,
            icon: tp.isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
            label: tp.isDark ? 'Dark Mode' : 'Light Mode',
            subtitle: tp.isDark ? 'Switch to light theme' : 'Switch to dark theme',
            iconBg: tp.isDark ? Colors.blueGrey.withValues(alpha: 0.18) : Colors.amber.withValues(alpha: 0.13),
            iconColor: tp.isDark ? Colors.blueGrey : Colors.amber.shade700,
            trailing: _sSubToggle(tp.isDark, (_) { tp.toggle(); setState(() {}); }),
            onTap: () { tp.toggle(); setState(() {}); },
            showDivider: false,
          ),
        ]),
        const SizedBox(height: 24),
        Text('FONT SIZE', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: tp.sectionLabel, letterSpacing: 1.1)),
        const SizedBox(height: 10),
        _sSubCard(tp, [
          ...ThemeProvider.fontSizeLabels.asMap().entries.map((e) {
            final selected = tp.fontSizeIndex == e.key;
            return _sSubRow(tp,
              icon: selected ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
              label: e.value,
              iconBg: selected ? Colors.blueAccent.withValues(alpha: 0.15) : Colors.blueAccent.withValues(alpha: 0.08),
              iconColor: selected ? Colors.blueAccent : tp.textSecondary,
              trailing: selected ? Icon(Icons.check_rounded, color: Colors.blueAccent, size: 18) : null,
              onTap: () { tp.setFontSize(e.key); setState(() {}); },
              showDivider: e.key < ThemeProvider.fontSizeLabels.length - 1,
            );
          }),
        ]),
      ],
    );
  }
}

// -- 4. PRIVACY & SECURITY ------------------------------------
class PrivacySecurityScreen extends StatefulWidget {
  const PrivacySecurityScreen({super.key});
  @override
  State<PrivacySecurityScreen> createState() => _PrivacySecurityScreenState();
}

class _PrivacySecurityScreenState extends State<PrivacySecurityScreen> {
  late final VoidCallback _listener;

  @override
  void initState() {
    super.initState();
    _listener = () { if (mounted) setState(() {}); };
    themeProvider.addListener(_listener);
  }
  @override
  void dispose() { themeProvider.removeListener(_listener); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return _SettingsSubScreen(
      title: 'Privacy and Security',
      children: [
        _sSubCard(tp, [
          _sSubRow(tp,
            icon: Icons.lock_reset_rounded,
            label: 'Change Password',
            subtitle: 'Update your account password',
            iconBg: Colors.redAccent.withValues(alpha: 0.10),
            iconColor: Colors.redAccent,
            trailing: Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 18),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ForgotPasswordScreen())),
          ),
          _sSubRow(tp,
            icon: Icons.fingerprint_rounded,
            label: 'App Lock',
            subtitle: tp.appLockMode == 0 ? 'Off' : tp.appLockMode == 3 ? 'Fingerprint' : 'PIN (${tp.appLockMode == 1 ? 4 : 8} digits)',
            iconBg: Colors.deepPurple.withValues(alpha: 0.10),
            iconColor: Colors.deepPurple,
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              if (tp.appLockMode != 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: Colors.deepPurple.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                  child: Text('ON', style: TextStyle(fontSize: tp.fs(11), color: Colors.deepPurple, fontWeight: FontWeight.w700)),
                ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 18),
            ]),
            onTap: () => _showAppLockSheetStandalone(context),
          ),
          _sSubRow(tp,
            icon: Icons.policy_outlined,
            label: 'Data Privacy Policy',
            subtitle: 'How we handle your data',
            iconBg: Colors.teal.withValues(alpha: 0.10),
            iconColor: Colors.teal,
            trailing: Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 18),
            onTap: () => _showCenterDialog(context,
              icon: Icons.policy_outlined, iconColor: Colors.teal,
              title: 'Data Privacy Policy',
              message: 'MediTrack collects only the data you provide (name, email, medicines) to deliver the app\'s features. Your data is stored securely in Supabase and is never sold or shared with third parties.',
              onDismiss: () {}),
            showDivider: false,
          ),
        ]),
      ],
    );
  }
}
// -- 5. HELP & SUPPORT ----------------------------------------
// -- 5. SYSTEM SETTINGS ---------------------------------------
class SystemSettingsScreen extends StatefulWidget {
  const SystemSettingsScreen({super.key});
  @override
  State<SystemSettingsScreen> createState() => _SystemSettingsScreenState();
}

class _SystemSettingsScreenState extends State<SystemSettingsScreen> {
  late final VoidCallback _listener;

  @override
  void initState() {
    super.initState();
    _listener = () { if (mounted) setState(() {}); };
    themeProvider.addListener(_listener);
  }

  @override
  void dispose() {
    themeProvider.removeListener(_listener);
    super.dispose();
  }

  void _showResetScreen() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const ResetScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return _SettingsSubScreen(
      title: 'System',
      children: [
        _sSubCard(tp, [
          _sSubRow(tp,
            icon: Icons.restart_alt_rounded,
            label: 'Reset',
            subtitle: 'Erase all data and reset app',
            iconBg: Colors.redAccent.withValues(alpha: 0.10),
            iconColor: Colors.redAccent,
            trailing: Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 18),
            onTap: _showResetScreen,
            showDivider: false,
          ),
        ]),
      ],
    );
  }
}

// -- RESET SCREEN ---------------------------------------------
class ResetScreen extends StatefulWidget {
  const ResetScreen({super.key});
  @override
  State<ResetScreen> createState() => _ResetScreenState();
}

class _ResetScreenState extends State<ResetScreen> {
  late final VoidCallback _listener;

  @override
  void initState() {
    super.initState();
    _listener = () { if (mounted) setState(() {}); };
    themeProvider.addListener(_listener);
  }

  @override
  void dispose() {
    themeProvider.removeListener(_listener);
    super.dispose();
  }

  void _showEraseAllDataScreen() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const EraseAllDataScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return _SettingsSubScreen(
      title: 'Reset',
      children: [
        _sSubCard(tp, [
          _sSubRow(tp,
            icon: Icons.delete_forever_rounded,
            label: 'Erase All Data',
            subtitle: 'Permanently delete all app data',
            iconBg: Colors.redAccent.withValues(alpha: 0.10),
            iconColor: Colors.redAccent,
            trailing: Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 18),
            onTap: _showEraseAllDataScreen,
            showDivider: false,
          ),
        ]),
      ],
    );
  }
}

// -- ERASE ALL DATA SCREEN ------------------------------------
class EraseAllDataScreen extends StatefulWidget {
  const EraseAllDataScreen({super.key});
  @override
  State<EraseAllDataScreen> createState() => _EraseAllDataScreenState();
}

class _EraseAllDataScreenState extends State<EraseAllDataScreen> {
  late final VoidCallback _listener;
  bool _isErasing = false;

  @override
  void initState() {
    super.initState();
    _listener = () { if (mounted) setState(() {}); };
    themeProvider.addListener(_listener);
  }

  @override
  void dispose() {
    themeProvider.removeListener(_listener);
    super.dispose();
  }

  String get _role => UserDatabase.currentUser?.role ?? 'Patient';

  List<String> get _eraseItems {
    switch (_role) {
      case 'Patient':
        return [
          '� All medicines and schedules',
          '� All medicine logs and history',
          '� Guardian connections',
          '� SOS alerts',
          '� Profile photo',
          '� Health information (weight, height, blood type, allergies)',
          '� Emergency contact details',
        ];
      case 'Guardian':
      case 'Family':
        return [
          '� All patient connections',
          '� Profile photo',
          '� Health information',
          '� Emergency contact details',
        ];
      default: return [];
    }
  }

  void _showConfirmationDialog() {
    final tp = themeProvider;
    final role = _role;
    final confirmCtrl = TextEditingController();
    bool confirmed = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDialog) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72, height: 72,
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.delete_forever_rounded, color: Colors.red, size: 36),
                ),
                const SizedBox(height: 16),
                Text(
                  'Erase All Data?',
                  style: TextStyle(fontSize: tp.fs(20), fontWeight: FontWeight.bold, color: tp.textPrimary),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.error_outline_rounded, color: Colors.red, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'This action CANNOT be undone. All your $role data will be permanently deleted from the app and database.',
                          style: TextStyle(fontSize: tp.fs(12), color: Colors.red, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tp.isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: tp.isDark ? Colors.white.withValues(alpha: 0.10) : Colors.black.withValues(alpha: 0.08)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Will be deleted:', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: tp.textPrimary)),
                      const SizedBox(height: 6),
                      ..._eraseItems.map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(item, style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary, height: 1.4)),
                      )),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Type  RESET  to confirm:',
                  style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: confirmCtrl,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: tp.fs(16), fontWeight: FontWeight.bold, color: Colors.red, letterSpacing: 4),
                  decoration: InputDecoration(
                    hintText: 'RESET',
                    hintStyle: TextStyle(color: tp.textSecondary.withValues(alpha: 0.4), letterSpacing: 4),
                    filled: true,
                    fillColor: Colors.red.withValues(alpha: 0.06),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.red.withValues(alpha: 0.3))),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.red.withValues(alpha: 0.3))),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.red, width: 1.5)),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  ),
                  onChanged: (v) => setDialog(() => confirmed = v.trim().toUpperCase() == 'RESET'),
                ),
                const SizedBox(height: 20),
                Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tp.textSecondary,
                        side: BorderSide(color: tp.textSecondary.withValues(alpha: 0.3)),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text('Cancel', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: confirmed
                          ? () { Navigator.pop(ctx); _eraseAllData(); }
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: Colors.red.withValues(alpha: 0.3),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text('Erase Now', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.bold)),
                    ),
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _eraseAllData() async {
    final user = UserDatabase.currentUser;
    if (user == null) return;
    if (mounted) setState(() => _isErasing = true);

    // Show progress dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: themeProvider.isDark ? const Color(0xFF0A1628) : Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const CircularProgressIndicator(color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'Erasing all data...',
              style: TextStyle(fontSize: themeProvider.fs(14), color: themeProvider.textPrimary, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              'Please wait, do not close the app.',
              style: TextStyle(fontSize: themeProvider.fs(11), color: themeProvider.textSecondary),
            ),
          ]),
        ),
      ),
    );

    try {
      final email = user.email.toLowerCase();
      final role = user.role;

      // Delete role-specific data
      if (role == 'Patient') {
        await supabase.from('medicine_logs').delete().eq('user_email', email);
        await supabase.from('medicines').delete().eq('user_email', email);
        await supabase.from('guardian_connections').delete().eq('patient_email', email);
        await supabase.from('sos_alerts').delete().eq('patient_email', email);
        MedicineStore.medicines.clear();
      } else {
        // Guardian / Family
        await supabase.from('guardian_connections').delete().eq('guardian_email', email);
      }

      // Delete profile photo from storage
      try {
        final uid = supabase.auth.currentUser?.id;
        final folder = (uid != null && uid.isNotEmpty)
            ? uid
            : email.replaceAll(RegExp(r'[^a-z0-9]'), '_');
        await supabase.storage.from('avatars').remove(['$folder/avatar.jpg']);
      } catch (_) {}

      // Clear all user profile data (keep login credentials)
      await supabase.from('users').update({
        'photo_url': null,
        'weight': null,
        'height': null,
        'blood_type': null,
        'allergies': null,
        'medical_conditions': null,
        'emergency_name': null,
        'emergency_relationship': null,
        'emergency_phone': null,
      }).eq('email', email).eq('role', role);

      // Clear in-memory user profile fields
      user.photoUrl = '';
      user.weight = '';
      user.height = '';
      user.bloodType = '';
      user.allergies = '';
      user.emergencyName = '';
      user.emergencyRelationship = '';
      user.emergencyPhone = '';

      // Clear all local SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      // Reset app lock state
      themeProvider.appLockMode = 0;
      themeProvider.appLockPin = '';

      if (mounted) {
        Navigator.pop(context); // close progress dialog
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
          (route) => false,
        );
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Row(children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            const Text('All data has been erased successfully'),
          ]),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // close progress dialog
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to erase data: $e'),
          backgroundColor: Colors.redAccent,
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
    } finally {
      if (mounted) setState(() => _isErasing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final role = _role;
    return _SettingsSubScreen(
      title: 'Erase All Data',
      children: [
        // Warning banner
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.red.withValues(alpha: tp.isDark ? 0.10 : 0.05),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.red.withValues(alpha: 0.4), width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 22),
                ),
                const SizedBox(width: 12),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Danger Zone', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.bold, color: Colors.red)),
                  Text('Irreversible action', style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
                ]),
              ]),
              const SizedBox(height: 14),
              Divider(height: 1, color: Colors.red.withValues(alpha: 0.25)),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                ),
                child: Text('$role Account � Erase All Data', style: TextStyle(fontSize: tp.fs(11), color: Colors.red, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 10),
              Text(
                'Permanently deletes all your $role data from the app and database. Your login credentials will remain active.',
                style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 14),
              // What will be deleted list
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tp.isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: tp.isDark ? Colors.white.withValues(alpha: 0.10) : Colors.black.withValues(alpha: 0.08)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Will be deleted:', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: tp.textPrimary)),
                    const SizedBox(height: 6),
                    ..._eraseItems.map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(item, style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary, height: 1.4)),
                    )),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        // Erase button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _isErasing ? null : _showConfirmationDialog,
            icon: _isErasing
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.delete_sweep_rounded, size: 20),
            label: Text(
              _isErasing ? 'Erasing...' : 'Erase All Data',
              style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.red.withValues(alpha: 0.4),
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
      ],
    );
  }
}

// -- 6. HELP & SUPPORT ----------------------------------------

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return _SettingsSubScreen(
      title: 'Help and Support',
      children: [
        _sSubCard(tp, [
          _sSubRow(tp, icon: Icons.help_outline_rounded, label: 'Help Center', subtitle: 'Guides and documentation', iconBg: Colors.blue.withValues(alpha: 0.10), iconColor: Colors.blue, trailing: Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 18), onTap: () => _showCenterDialog(context, icon: Icons.help_outline_rounded, iconColor: Colors.blue, title: 'Help Center', message: 'For help using MediTrack, visit our documentation or contact support. Common topics: adding medicines, setting reminders, managing your profile.', onDismiss: () {})),
          _sSubRow(tp, icon: Icons.support_agent_rounded, label: 'Contact Support', subtitle: 'Get help from our team', iconBg: Colors.green.withValues(alpha: 0.10), iconColor: Colors.green, trailing: Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 18), onTap: () => _showCenterDialog(context, icon: Icons.support_agent_rounded, iconColor: Colors.green, title: 'Contact Support', message: 'Need help? Email us at support@meditrack.app and we\'ll get back to you within 24 hours.', onDismiss: () {})),
          _sSubRow(tp, icon: Icons.flag_outlined, label: 'Report a Problem', subtitle: 'Report bugs or issues', iconBg: Colors.orange.withValues(alpha: 0.10), iconColor: Colors.orange, trailing: Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 18), onTap: () => _showCenterDialog(context, icon: Icons.flag_outlined, iconColor: Colors.orange, title: 'Report a Problem', message: 'Found a bug or issue? Please email bugs@meditrack.app with a description of the problem and your device model.', onDismiss: () {})),
          _sSubRow(tp, icon: Icons.quiz_outlined, label: 'FAQ', subtitle: 'Frequently asked questions', iconBg: Colors.purple.withValues(alpha: 0.10), iconColor: Colors.purple, trailing: Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 18), onTap: () => _showCenterDialog(context, icon: Icons.quiz_outlined, iconColor: Colors.purple, title: 'FAQ', message: 'Q: Can I add multiple medicines?\nA: Yes, tap the + button on the Meds tab.\n\nQ: Will reminders work offline?\nA: Reminders are local ? they work without internet.\n\nQ: How do I change my password?\nA: Go to Settings ? Change Password.', onDismiss: () {}), showDivider: false),
        ]),
      ],
    );
  }
}
// -- 5. SYSTEM SETTINGS ---------------------------------------
class AboutAppScreen extends StatelessWidget {
  const AboutAppScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return _SettingsSubScreen(
      title: 'About App',
      children: [
        _sSubCard(tp, [
          _sSubRow(tp, icon: Icons.info_outline_rounded, label: 'App Version', iconBg: Colors.blueGrey.withValues(alpha: 0.10), iconColor: Colors.blueGrey, trailing: Text('v1.0.0', style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary))),
          _sSubRow(
            tp, 
            icon: Icons.code_rounded, 
            label: 'Developer', 
            subtitle: 'Sabrina Pascual', 
            iconBg: Colors.indigo.withValues(alpha: 0.10), 
            iconColor: Colors.indigo, 
            trailing: Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 18), 
            onTap: () => _showCenterDialog(
              context, 
              icon: Icons.person_rounded, 
              iconColor: Colors.indigo, 
              title: 'Developer', 
              message: 'Sabrina Pascual\nBS Computer Engineering\n3rd Year Student\n\n? 2026 MediTrack\n\nBuilt with Flutter & Supabase\n\nDeveloped as a comprehensive health management application to help users track medications, manage adherence, and maintain better health outcomes.', 
              onDismiss: () {}
            )
          ),
          _sSubRow(tp, icon: Icons.description_outlined, label: 'Terms and Conditions', subtitle: 'Usage terms and agreements', iconBg: Colors.cyan.withValues(alpha: 0.10), iconColor: Colors.cyan, trailing: Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 18), onTap: () => _showCenterDialog(context, icon: Icons.description_outlined, iconColor: Colors.cyan, title: 'Terms and Conditions', message: 'By using MediTrack, you agree to use the app responsibly. MediTrack is not a substitute for professional medical advice. Always consult your doctor for medical decisions.', onDismiss: () {}), showDivider: false),
        ]),
      ],
    );
  }
}

// -------------------------------------------------------------

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final VoidCallback _themeListener;
  Uint8List? _profileImageBytes;

  @override
  void initState() {
    super.initState();
    _themeListener = () {
      if (mounted) setState(() {});
    };
    themeProvider.addListener(_themeListener);
    _loadProfilePhoto();
  }

  Future<void> _loadProfilePhoto() async {
    final user = UserDatabase.currentUser;
    if (user == null || user.photoUrl.isEmpty) {
      // Photo was deleted — clear local bytes so UI shows initials
      if (mounted && _profileImageBytes != null) {
        setState(() => _profileImageBytes = null);
      }
      return;
    }
    try {
      final uid = supabase.auth.currentUser?.id;
      final String folder;
      if (uid != null && uid.isNotEmpty) {
        folder = uid;
      } else {
        folder = user.email.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
      }
      final fileName = '$folder/avatar.jpg';
      final response = await supabase.storage.from('avatars').download(fileName);
      if (mounted) setState(() => _profileImageBytes = response);
    } catch (_) {
      // Download failed — clear stale bytes
      if (mounted && _profileImageBytes != null) {
        setState(() => _profileImageBytes = null);
      }
    }
  }

  @override
  void dispose() {
    themeProvider.removeListener(_themeListener);
    super.dispose();
  }

  Future<bool> _requestPermission(ImageSource source) async {
    if (source == ImageSource.camera) {
      final status = await Permission.camera.request();
      if (status.isGranted) return true;
      if (status.isPermanentlyDenied && mounted) {
        _showPermissionDialog('Camera access is required to take a photo.');
      }
      return false;
    } else {
      // Android 13+ uses READ_MEDIA_IMAGES (photos), older uses storage
      var status = await Permission.photos.request();
      if (status.isGranted || status.isLimited) return true;
      status = await Permission.storage.request();
      if (status.isGranted || status.isLimited) return true;
      if (status.isPermanentlyDenied && mounted) {
        _showPermissionDialog('Gallery access is required to choose a photo.');
      }
      return false;
    }
  }

  void _showPermissionDialog(String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Permission Required'),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(onPressed: () { openAppSettings(); Navigator.pop(context); }, child: const Text('Open Settings')),
        ],
      ),
    );
  }

  Future<void> _pickImage() async {
    final tp = themeProvider;
    // -1 = remove, null = cancelled, ImageSource = pick
    final result = await showModalBottomSheet<Object>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: tp.textSecondary.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            Text('Profile Photo', style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary)),
            const SizedBox(height: 20),
            if (_profileImageBytes != null)
              ListTile(
                leading: Container(width: 40, height: 40, decoration: BoxDecoration(color: Colors.blueAccent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.visibility_rounded, color: Colors.blueAccent)),
                title: Text('View Photo', style: TextStyle(color: tp.textPrimary, fontWeight: FontWeight.w500)),
                onTap: () => Navigator.pop(context, 'view'),
              ),
            ListTile(
              leading: Container(width: 40, height: 40, decoration: BoxDecoration(color: Colors.blueAccent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.photo_library_rounded, color: Colors.blueAccent)),
              title: Text('Choose from Gallery', style: TextStyle(color: tp.textPrimary, fontWeight: FontWeight.w500)),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: Container(width: 40, height: 40, decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.camera_alt_rounded, color: Colors.green)),
              title: Text('Take a Photo', style: TextStyle(color: tp.textPrimary, fontWeight: FontWeight.w500)),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            if (_profileImageBytes != null)
              ListTile(
                leading: Container(width: 40, height: 40, decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent)),
                title: Text('Remove Photo', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w500)),
                onTap: () => Navigator.pop(context, -1),
              ),
          ],
        ),
      ),
    );

    if (result == null) return; // dismissed

    if (result == 'view') {
      _openImageViewer(context, bytes: _profileImageBytes);
      return;
    }

    if (result == -1) {
      // Confirm before removing
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (_) {
          final tp = themeProvider;
          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 60, height: 60,
                    decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.10), shape: BoxShape.circle),
                    child: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 28),
                  ),
                  const SizedBox(height: 16),
                  Text('Remove Profile Photo?', style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary)),
                  const SizedBox(height: 10),
                  Text('Are you sure you want to remove this profile photo?', textAlign: TextAlign.center, style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5)),
                  const SizedBox(height: 24),
                  Row(children: [
                    Expanded(child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(foregroundColor: tp.textSecondary, side: BorderSide(color: tp.textSecondary.withValues(alpha: 0.3)), padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      child: Text('Cancel', style: TextStyle(fontSize: tp.fs(14))),
                    )),
                    const SizedBox(width: 12),
                    Expanded(child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
                      child: Text('Remove', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700)),
                    )),
                  ]),
                ],
              ),
            ),
          );
        },
      );
      if (confirmed != true) return;

      setState(() => _profileImageBytes = null);
      final user = UserDatabase.currentUser;
      if (user != null) {
        user.photoUrl = '';
        themeProvider.refresh(); // triggers dashboard rebuild to clear avatar
        try {
          await supabase.from('users')
              .update({'photo_url': null})
              .eq('email', user.email.toLowerCase())
              .eq('role', user.role);
          // Also delete from storage (best-effort)
          try {
            final uid = supabase.auth.currentUser?.id;
            final folder = (uid != null && uid.isNotEmpty)
                ? uid
                : user.email.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
            await supabase.storage.from('avatars').remove(['$folder/avatar.jpg']);
          } catch (_) {}
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(children: [
                  const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
                  const SizedBox(width: 10),
                  const Text('Profile photo removed.',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ]),
                backgroundColor: Colors.redAccent,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                duration: const Duration(seconds: 3),
              ),
            );
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Failed to remove photo: $e'),
                backgroundColor: Colors.redAccent,
              ),
            );
          }
        }
      }
      return;
    }

    final source = result as ImageSource;
    final granted = await _requestPermission(source);
    if (!granted) return;

    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 85, maxWidth: 600);
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() => _profileImageBytes = bytes);

    // Upload to Supabase Storage ? path: avatars/{uid}/avatar.jpg
    // RLS policy: authenticated users can upload to their own uid folder
    final user = UserDatabase.currentUser;
    if (user == null) return;
    try {
      // Use Supabase auth UID as folder ? satisfies RLS: (storage.foldername(name))[1] = auth.uid()
      final uid = supabase.auth.currentUser?.id;
      final String folder;
      if (uid != null && uid.isNotEmpty) {
        folder = uid;
      } else {
        // Fallback: sanitized email folder
        folder = user.email.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
      }
      final fileName = '$folder/avatar.jpg';
      await supabase.storage.from('avatars').uploadBinary(
        fileName, bytes,
        fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'),
      );
      final url = supabase.storage.from('avatars').getPublicUrl(fileName);
      user.photoUrl = url;
      await supabase.from('users').update({'photo_url': url})
          .eq('email', user.email.toLowerCase())
          .eq('role', user.role);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Image uploaded successfully'), backgroundColor: Colors.green, duration: Duration(seconds: 2)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  // ignore: unused_element
  void _editHealthInfo() {
    final user = UserDatabase.currentUser;
    if (user == null) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) =>
          _HealthInfoSheet(user: user, onSaved: () => setState(() {})),
    );
  }

  // Format comma-separated phones for display
  static String _formatPhones(String raw) {
    if (raw.trim().isEmpty) return '-';
    return raw.split(',').map((p) => p.trim()).where((p) => p.isNotEmpty).join('\n');
  }

  void _editEmergencyContact() {    final user = UserDatabase.currentUser;
    if (user == null) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) =>
          _EmergencyContactSheet(user: user, onSaved: () => setState(() {})),
    );
  }

  // ignore: unused_element
  void _showAddAccountChoice(BuildContext context) {
    final tp = themeProvider;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: tp.textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text('Add Account',
                style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary)),
            const SizedBox(height: 6),
            Text('How would you like to add an account?',
                style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary),
                textAlign: TextAlign.center),
            const SizedBox(height: 24),
            _choiceTile(
              tp: tp,
              icon: Icons.login_rounded,
              iconColor: const Color(0xFF0288D1),
              title: 'Log in with existing account',
              subtitle: 'Use an account you already created',
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const AuthScreen(isAddAccountMode: true)));
              },
            ),
            const SizedBox(height: 10),
            _choiceTile(
              tp: tp,
              icon: Icons.person_add_rounded,
              iconColor: Colors.green,
              title: 'Create a new account',
              subtitle: 'Register with a new email and role',
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const CreateAccountScreen(isAddAccountMode: true)));
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _choiceTile({
    required ThemeProvider tp,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: iconColor.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w600, color: tp.textPrimary)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 18),
          ],
        ),
      ),
    );
  }

  // ignore: unused_element
  void _confirmDeleteAccount(BuildContext context, ThemeProvider tp) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.delete_forever_rounded, color: Colors.redAccent, size: 30),
              ),
              const SizedBox(height: 16),
              Text('Delete Account?', style: TextStyle(fontSize: tp.fs(20), fontWeight: FontWeight.bold, color: tp.textPrimary)),
              const SizedBox(height: 10),
              Text(
                'This will permanently delete your account, all medicines, and history. This cannot be undone.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 26),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tp.textSecondary,
                        side: BorderSide(color: tp.textSecondary.withValues(alpha: 0.3)),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text('Cancel', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(context);
                        await _deleteAccount(context, tp);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: Text('Delete', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteAccount(BuildContext context, ThemeProvider tp) async {
    final user = UserDatabase.currentUser;
    if (user == null) return;
    final email = user.email.toLowerCase();
    final role  = user.role;

    // Show loading
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Deleting account...'), duration: Duration(seconds: 10)),
      );
    }

    try {
      // 1. Delete medicine logs
      await supabase.from('medicine_logs').delete().eq('user_email', email);
      // 2. Delete medicines
      await supabase.from('medicines').delete().eq('user_email', email);
      // 3. Delete avatar from storage (best-effort)
      try {
        final uid = supabase.auth.currentUser?.id;
        final folder = (uid != null && uid.isNotEmpty) ? uid : email.replaceAll(RegExp(r'[^a-z0-9]'), '_');
        await supabase.storage.from('avatars').remove(['$folder/avatar.jpg']);
      } catch (_) {}
      // 4. Delete user row
      await supabase.from('users').delete().eq('email', email).eq('role', role);

      // 5. Clear local session
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('session_email');
      await prefs.remove('session_role');
      UserDatabase.removeFromDevice(user);
      UserDatabase.accounts.remove(UserDatabase.key(email, role));
      UserDatabase.currentUser = null;
        themeProvider.appLockMode = 0; themeProvider.appLockPin = ''; // clear lock state on logout
      MedicineStore.medicines.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const AuthScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete failed: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Widget _infoRow(
    ThemeProvider tp,
    IconData icon,
    String label,
    String value, {
    bool isLast = false,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.blueAccent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: tp.accentText, size: 18),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: tp.fs(11),
                        color: tp.textSecondary,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value.isNotEmpty ? value : '-',
                      style: TextStyle(
                        fontSize: tp.fs(15),
                        color: tp.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!isLast)
          Divider(
            height: 1,
            thickness: 0.5,
            color: tp.textSecondary.withValues(alpha: 0.15),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final user = UserDatabase.currentUser;
    final initials =
        '${user?.firstName.isNotEmpty == true ? user!.firstName[0] : ''}${user?.lastName.isNotEmpty == true ? user!.lastName[0] : ''}'
            .toUpperCase()
            .trim()
            .isNotEmpty
        ? '${user?.firstName.isNotEmpty == true ? user!.firstName[0] : ''}${user?.lastName.isNotEmpty == true ? user!.lastName[0] : ''}'
              .toUpperCase()
        : 'U';

    final fullName = '${user?.firstName ?? ''} ${user?.lastName ?? ''}'.trim();

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      extendBody: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: tp.textPrimary),
        title: Text(
          'My Profile',
          style: TextStyle(
            color: tp.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: tp.fs(18),
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          Positioned.fill(child: _buildBackground()),
          Positioned.fill(
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                child: Column(
                  children: [
                    // -- Avatar with camera button -----------
                    GestureDetector(
                      onTap: _pickImage,
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: _profileImageBytes == null
                                ? const LinearGradient(
                                    colors: [
                                      Color(0xFF1565C0),
                                      Color(0xFF42A5F5),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  )
                                : null,
                            boxShadow: [
                              BoxShadow(
                                color: const Color(
                                  0xFF1565C0,
                                ).withValues(alpha: 0.35),
                                blurRadius: 20,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: _profileImageBytes != null
                                ? Image.memory(
                                    _profileImageBytes!,
                                    fit: BoxFit.cover,
                                  )
                                : Center(
                                    child: Text(
                                      initials,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: tp.fs(34),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                        // Camera badge
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: Colors.blueAccent,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: tp.isDark
                                  ? const Color(0xFF001529)
                                  : Colors.white,
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.blueAccent.withValues(alpha: 0.4),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            color: Colors.white,
                            size: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // -- Full name ---------------------------
                  Text(
                    fullName.isNotEmpty ? fullName : 'User',
                    style: TextStyle(
                      fontSize: tp.fs(22),
                      fontWeight: FontWeight.bold,
                      color: tp.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),

                  // -- Email below name --------------------
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.email_outlined,
                        size: 14,
                        color: tp.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        user?.email ?? '',
                        style: TextStyle(
                          fontSize: tp.fs(13),
                          color: tp.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // -- Role badge --------------------------
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blueAccent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      user?.role ?? '',
                      style: TextStyle(
                        color: tp.accentText,
                        fontSize: tp.fs(12),
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // -- Profile info card -------------------
                  ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: tp.glassColor,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: tp.glassBorder,
                            width: tp.glassBorderWidth,
                          ),
                        ),
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                        child: Column(
                          children: [
                            _infoRow(
                              tp,
                              Icons.person_rounded,
                              'FULL NAME',
                              fullName.isNotEmpty ? fullName : '-',
                            ),
                            _infoRow(
                              tp,
                              Icons.cake_outlined,
                              'DATE OF BIRTH',
                              user?.dob ?? '',
                            ),
                            _infoRow(
                              tp,
                              Icons.wc_outlined,
                              'GENDER',
                              user?.gender ?? '',
                            ),
                            _infoRow(
                              tp,
                              Icons.phone_outlined,
                              'PHONE',
                              _formatPhones(user?.phone ?? ''),
                              isLast: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Role-conditional cards
                  if ((user?.role ?? '') == 'Patient') ...[
                    _ProfileHealthInfoCard(tp: tp, user: user!),
                    const SizedBox(height: 16),
                    _ProfileEmergencyContactCard(tp: tp, user: user, onEdit: _editEmergencyContact),
                    const SizedBox(height: 28),
                  ] else ...[
                    _GuardianPatientsCard(tp: tp),
                    const SizedBox(height: 28),
                  ],

                  // -- Edit Profile button -----------------
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        final u = UserDatabase.currentUser;
                        if (u == null) return;
                        showModalBottomSheet(
                          context: context,
                          backgroundColor: Colors.transparent,
                          isScrollControlled: true,
                          builder: (_) => _EditBasicInfoSheet(user: u, onSaved: () => setState(() {})),
                        );
                      },
                      icon: const Icon(Icons.edit_rounded, size: 20),
                      label: Text('Edit Profile', style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.blueAccent,
                        side: BorderSide(color: Colors.blueAccent.withValues(alpha: 0.5), width: 1.5),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),


                ],
              ),
            ),
          ),
          ),
        ],
      ),
    );
  }
}

//////////////////////////////////////////////////////////////
// ?? SWITCH ACCOUNT SCREEN
//////////////////////////////////////////////////////////////

class SwitchAccountScreen extends StatefulWidget {
  const SwitchAccountScreen({super.key});
  @override
  State<SwitchAccountScreen> createState() => _SwitchAccountScreenState();
}

class _SwitchAccountScreenState extends State<SwitchAccountScreen> {
  late final VoidCallback _themeListener;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _themeListener = () {
      if (mounted) setState(() {});
    };
    themeProvider.addListener(_themeListener);
  }

  @override
  void dispose() {
    themeProvider.removeListener(_themeListener);
    super.dispose();
  }

  Future<String?> _loadAccountPhoto(String email) async {
    try {
      final rows = await supabase.from('users').select('photo_url').eq('email', email.toLowerCase()).limit(1);
      if (rows.isNotEmpty) {
        return rows[0]['photo_url'] as String?;
      }
    } catch (_) {}
    return null;
  }

  // -- Show bottom sheet with two options -------------------
  void _showAccountOptions(UserAccount acc) {
    final tp = themeProvider;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: tp.textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            // Account header
            Row(
              children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '${acc.firstName.isNotEmpty ? acc.firstName[0] : ''}${acc.lastName.isNotEmpty ? acc.lastName[0] : ''}'.toUpperCase(),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(acc.fullName, style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.w700, color: tp.textPrimary)),
                      Text('${acc.email} - ${acc.role}', style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Divider(height: 1, color: tp.textSecondary.withValues(alpha: 0.12)),
            const SizedBox(height: 8),
            // Option 1 ? Remove from device
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.phone_android_rounded, color: Colors.orange, size: 20),
              ),
              title: Text('Remove from Device', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w600, color: tp.textPrimary)),
              subtitle: Text('Removes from this device only. You can log in again later.', style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
              trailing: Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 18),
              onTap: () {
                Navigator.pop(context);
                _confirmRemove(acc);
              },
            ),
            const SizedBox(height: 4),
            // Option 2 ? Delete permanently
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.delete_forever_rounded, color: Colors.redAccent, size: 20),
              ),
              title: Text('Delete Account', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w600, color: Colors.redAccent)),
              subtitle: Text('Permanently deletes all data. Cannot be undone.', style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
              trailing: Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 18),
              onTap: () {
                Navigator.pop(context);
                _confirmDelete(acc);
              },
            ),
          ],
        ),
      ),
    );
  }

  // -- REMOVE: local only -----------------------------------
  void _confirmRemove(UserAccount acc) {
    final tp = themeProvider;
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60, height: 60,
                decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.10), shape: BoxShape.circle),
                child: const Icon(Icons.phone_android_rounded, color: Colors.orange, size: 28),
              ),
              const SizedBox(height: 16),
              Text('Remove from Device?', style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary)),
              const SizedBox(height: 10),
              Text(
                'Remove ${acc.fullName} (${acc.role}) from this device?\n\nYour account and data stay safe ? you can log back in anytime.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tp.textSecondary,
                        side: BorderSide(color: tp.textSecondary.withValues(alpha: 0.3)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text('Cancel', style: TextStyle(fontSize: tp.fs(14))),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        setState(() {
                          UserDatabase.removeFromDevice(acc);
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Row(children: [
                              const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
                              const SizedBox(width: 10),
                              Text('${acc.firstName} removed from this device.',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                            ]),
                            backgroundColor: Colors.orange,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            duration: const Duration(seconds: 3),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: Text('Remove', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // -- DELETE: permanent, cascade ---------------------------
  void _confirmDelete(UserAccount acc) {
    final tp = themeProvider;
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60, height: 60,
                decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.10), shape: BoxShape.circle),
                child: const Icon(Icons.delete_forever_rounded, color: Colors.redAccent, size: 28),
              ),
              const SizedBox(height: 16),
              Text('Delete Account?', style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary)),
              const SizedBox(height: 10),
              // Stronger warning
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.redAccent.withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'This will permanently delete ${acc.fullName}\'s account and ALL data including medicines and history. This cannot be recovered.',
                        style: TextStyle(fontSize: tp.fs(12), color: Colors.redAccent, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tp.textSecondary,
                        side: BorderSide(color: tp.textSecondary.withValues(alpha: 0.3)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text('Cancel', style: TextStyle(fontSize: tp.fs(14))),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(context);
                        await _executeDelete(acc);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: Text('Delete Forever', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _executeDelete(UserAccount acc) async {
    if (_deleting) return;
    setState(() => _deleting = true);

    final email = acc.email.toLowerCase();
    final role  = acc.role;

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(children: [
            const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
            const SizedBox(width: 12),
            Text('Deleting ${acc.firstName}\'s account...'),
          ]),
          duration: const Duration(seconds: 30),
          backgroundColor: Colors.redAccent,
        ),
      );
    }

    try {
      // 1. Delete medicine logs
      await supabase.from('medicine_logs').delete().eq('user_email', email);
      // 2. Delete medicines
      await supabase.from('medicines').delete().eq('user_email', email);
      // 3. Delete avatar (best-effort)
      try {
        final uid = supabase.auth.currentUser?.id;
        final folder = (uid != null && uid.isNotEmpty && acc.email == UserDatabase.currentUser?.email)
            ? uid
            : email.replaceAll(RegExp(r'[^a-z0-9]'), '_');
        await supabase.storage.from('avatars').remove(['$folder/avatar.jpg']);
      } catch (_) {}
      // 4. Delete user row
      await supabase.from('users').delete().eq('email', email).eq('role', role);

      // 5. Clean up local state
      UserDatabase.removeFromDevice(acc);
      UserDatabase.accounts.remove(UserDatabase.key(email, role));

      // If deleted account was the active session, clear it
      final isCurrent = UserDatabase.currentUser?.email.toLowerCase() == email &&
          UserDatabase.currentUser?.role == role;
      if (isCurrent) {
        UserDatabase.currentUser = null;
        themeProvider.appLockMode = 0; themeProvider.appLockPin = ''; // clear lock state on logout
        MedicineStore.medicines.clear();
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('session_email');
        await prefs.remove('session_role');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();

        if (isCurrent) {
          // Deleted the active account — go to login
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const AuthScreen()),
            (route) => false,
          );
        } else {
          // Rebuild list immediately — account is already removed from loggedInAccounts
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
                const SizedBox(width: 10),
                Text('${acc.firstName}\'s account has been deleted.',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              ]),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(children: [
              const Icon(Icons.error_outline_rounded, color: Colors.white, size: 18),
              const SizedBox(width: 10),
              Expanded(child: Text('Delete failed: $e',
                  style: const TextStyle(color: Colors.white))),
            ]),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  // -- Add account choice sheet -----------------------------
  void _showAddAccountChoice(BuildContext context) {
    final tp = themeProvider;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: tp.textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'Add Account',
              style: TextStyle(
                fontSize: tp.fs(18),
                fontWeight: FontWeight.bold,
                color: tp.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'How would you like to add an account?',
              style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            // Option 1 ? Log in with existing
            _choiceTile(
              tp: tp,
              icon: Icons.login_rounded,
              iconColor: const Color(0xFF0288D1),
              title: 'Log in with existing account',
              subtitle: 'Use an account you already created',
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const AuthScreen(isAddAccountMode: true),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            // Option 2 ? Sign up
            _choiceTile(
              tp: tp,
              icon: Icons.person_add_rounded,
              iconColor: Colors.green,
              title: 'Create a new account',
              subtitle: 'Register with a new email and role',
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const CreateAccountScreen(isAddAccountMode: true),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _choiceTile({
    required ThemeProvider tp,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: iconColor.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: tp.fs(14),
                          fontWeight: FontWeight.w600,
                          color: tp.textPrimary)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: TextStyle(
                          fontSize: tp.fs(11),
                          color: tp.textSecondary)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: tp.textSecondary, size: 18),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final accounts = UserDatabase.loggedInAccounts;
    final current = UserDatabase.currentUser;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      extendBody: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: tp.textPrimary),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: tp.textPrimary,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Switch Account',
          style: TextStyle(
            color: tp.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: tp.fs(18),
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          Positioned.fill(child: _buildBackground()),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Text(
                    'Accounts on this device',
                    style: TextStyle(
                      fontSize: tp.fs(13),
                      color: tp.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Expanded(
                  child: accounts.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.people_outline_rounded,
                                size: 64,
                                color: tp.textSecondary.withValues(alpha: 0.4),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No saved accounts',
                                style: TextStyle(
                                  fontSize: tp.fs(16),
                                  color: tp.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Log in to save accounts here.',
                                style: TextStyle(
                                  fontSize: tp.fs(13),
                                  color: tp.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          itemCount: accounts.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (ctx, i) {
                            final acc = accounts[i];
                            final isCurrent =
                                acc.email == current?.email &&
                                acc.role == current?.role;
                            final initials =
                                '${acc.firstName.isNotEmpty ? acc.firstName[0] : ''}${acc.lastName.isNotEmpty ? acc.lastName[0] : ''}'
                                    .toUpperCase();

                            return ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: BackdropFilter(
                                filter: ImageFilter.blur(
                                  sigmaX: 12,
                                  sigmaY: 12,
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isCurrent
                                        ? Colors.blueAccent.withValues(
                                            alpha: tp.isDark ? 0.18 : 0.08,
                                          )
                                        : tp.glassColor,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: isCurrent
                                          ? Colors.blueAccent.withValues(
                                              alpha: 0.4,
                                            )
                                          : tp.glassBorder,
                                    ),
                                  ),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    leading: FutureBuilder<String?>(
                                      future: _loadAccountPhoto(acc.email),
                                      builder: (context, snapshot) {
                                        final photoUrl = snapshot.data;
                                        return GestureDetector(
                                          onTap: () {
                                            if (photoUrl != null && photoUrl.isNotEmpty) {
                                              _openImageViewer(context, url: photoUrl);
                                            }
                                          },
                                          child: Container(
                                            width: 46,
                                            height: 46,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              gradient: photoUrl == null || photoUrl.isEmpty
                                                  ? LinearGradient(
                                                      colors: isCurrent
                                                          ? [
                                                              const Color(0xFF0288D1),
                                                              const Color(0xFF00BCD4),
                                                            ]
                                                          : [
                                                              const Color(0xFF1565C0),
                                                              const Color(0xFF42A5F5),
                                                            ],
                                                      begin: Alignment.topLeft,
                                                      end: Alignment.bottomRight,
                                                    )
                                                  : null,
                                            ),
                                            child: ClipOval(
                                              child: photoUrl != null && photoUrl.isNotEmpty
                                                  ? Image.network(
                                                      photoUrl,
                                                      fit: BoxFit.cover,
                                                      errorBuilder: (_, _, _) => Container(
                                                        decoration: BoxDecoration(
                                                          gradient: LinearGradient(
                                                            colors: isCurrent
                                                                ? [
                                                                    const Color(0xFF0288D1),
                                                                    const Color(0xFF00BCD4),
                                                                  ]
                                                                : [
                                                                    const Color(0xFF1565C0),
                                                                    const Color(0xFF42A5F5),
                                                                  ],
                                                            begin: Alignment.topLeft,
                                                            end: Alignment.bottomRight,
                                                          ),
                                                        ),
                                                        child: Center(
                                                          child: Text(
                                                            initials,
                                                            style: TextStyle(
                                                              color: Colors.white,
                                                              fontWeight: FontWeight.bold,
                                                              fontSize: tp.fs(16),
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    )
                                                  : Center(
                                                      child: Text(
                                                        initials,
                                                        style: TextStyle(
                                                          color: Colors.white,
                                                          fontWeight: FontWeight.bold,
                                                          fontSize: tp.fs(16),
                                                        ),
                                                      ),
                                                    ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    title: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            acc.fullName,
                                            style: TextStyle(
                                              fontSize: tp.fs(15),
                                              fontWeight: FontWeight.w600,
                                              color: tp.textPrimary,
                                            ),
                                          ),
                                        ),
                                        if (isCurrent)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.blueAccent
                                                  .withValues(alpha: 0.12),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              'Active',
                                              style: TextStyle(
                                                fontSize: tp.fs(11),
                                                color: tp.accentText,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 2),
                                        Text(
                                          acc.email,
                                          style: TextStyle(
                                            fontSize: tp.fs(12),
                                            color: tp.textSecondary,
                                          ),
                                        ),
                                        Text(
                                          acc.role,
                                          style: TextStyle(
                                            fontSize: tp.fs(12),
                                            color: tp.accentText,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                    trailing: isCurrent
                                        ? null
                                        : IconButton(
                                            icon: Icon(
                                              Icons.more_vert_rounded,
                                              color: tp.textSecondary,
                                              size: 20,
                                            ),
                                            onPressed: () => _showAccountOptions(acc),
                                          ),
                                    onTap: isCurrent
                                        ? null
                                        : () {
                                            // Show confirmation dialog before switching
                                            showDialog(
                                              context: context,
                                              builder: (_) => Dialog(
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                                                backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
                                                child: Padding(
                                                  padding: const EdgeInsets.all(28),
                                                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                                                    Container(
                                                      width: 64, height: 64,
                                                      decoration: BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        gradient: const LinearGradient(
                                                          colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
                                                          begin: Alignment.topLeft,
                                                          end: Alignment.bottomRight,
                                                        ),
                                                      ),
                                                      child: Center(
                                                        child: Text(
                                                          initials,
                                                          style: const TextStyle(
                                                            color: Colors.white,
                                                            fontWeight: FontWeight.bold,
                                                            fontSize: 24,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(height: 16),
                                                    Text('Switch to this account?', style: TextStyle(fontSize: tp.fs(20), fontWeight: FontWeight.bold, color: tp.textPrimary)),
                                                    const SizedBox(height: 10),
                                                    Text(
                                                      '${acc.fullName}\n${acc.email}\n${acc.role}',
                                                      textAlign: TextAlign.center,
                                                      style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5),
                                                    ),
                                                    const SizedBox(height: 26),
                                                    Row(children: [
                                                      Expanded(child: OutlinedButton(
                                                        onPressed: () => Navigator.pop(context),
                                                        style: OutlinedButton.styleFrom(
                                                          foregroundColor: tp.textSecondary,
                                                          side: BorderSide(color: tp.textSecondary.withValues(alpha: 0.3)),
                                                          padding: const EdgeInsets.symmetric(vertical: 13),
                                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                                        ),
                                                        child: Text('Cancel', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w600)),
                                                      )),
                                                      const SizedBox(width: 12),
                                                      Expanded(child: ElevatedButton(
                                                        onPressed: () async {
                                                          Navigator.pop(context);
                                                          // Update current user
                                                          UserDatabase.currentUser = acc;
                                                          await themeProvider.loadSettings(); // reload lock for this account
                                                          // Persist the new session
                                                          final prefs = await SharedPreferences.getInstance();
                                                          await prefs.setString('session_email', acc.email.toLowerCase());
                                                          await prefs.setString('session_role', acc.role);
                                                          // Load this account's medicines
                                                          try {
                                                            final meds = await fetchMedicines(acc.email.toLowerCase());
                                                            MedicineStore.medicines.clear();
                                                            MedicineStore.medicines.addAll(meds);
                                                          } catch (_) {
                                                            MedicineStore.medicines.clear();
                                                          }
                                                          if (context.mounted) {
                                                            Navigator.of(context).pushAndRemoveUntil(
                                                              MaterialPageRoute(builder: (_) => const DashboardScreen()),
                                                              (route) => false,
                                                            );
                                                          }
                                                        },
                                                        style: ElevatedButton.styleFrom(
                                                          backgroundColor: Colors.teal,
                                                          foregroundColor: Colors.white,
                                                          padding: const EdgeInsets.symmetric(vertical: 13),
                                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                                          elevation: 0,
                                                        ),
                                                        child: Text('Switch', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700)),
                                                      )),
                                                    ]),
                                                  ]),
                                                ),
                                              ),
                                            );
                                          },
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
                // Add Account button at the bottom
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _showAddAccountChoice(context),
                      icon: const Icon(Icons.person_add_rounded, size: 18),
                      label: Text(
                        'Add Another Account',
                        style: TextStyle(
                          fontSize: tp.fs(14),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tp.accentText,
                        side: BorderSide(
                          color: Colors.blueAccent.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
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

//////////////////////////////////////////////////////////////
// ?? ALL MEDICINES SCREEN
//////////////////////////////////////////////////////////////

//////////////////////////////////////////////////////////////
// ?? HISTORY SCREEN
//////////////////////////////////////////////////////////////

// -- Real history data from Supabase ----------------------

class MedLogEntry {
  final String medName;
  final String dosage;
  final String time;
  final bool taken;
  final Color color;
  final IconData icon;
  final DateTime? takenAt; // Actual timestamp when medicine was taken
  const MedLogEntry({
    required this.medName,
    required this.dosage,
    required this.time,
    required this.taken,
    required this.color,
    required this.icon,
    this.takenAt,
  });
}

// Unified timeline entry used by _buildTimeline
class _TimelineEntry {
  final String name;
  final String dosage;
  final String time;
  final String status; // 'taken' | 'missed' | 'pending' | 'scheduled'
  final Color color;
  final IconData icon;
  final DateTime? takenAt; // Actual timestamp when medicine was taken
  const _TimelineEntry({
    required this.name,
    required this.dosage,
    required this.time,
    required this.status,
    required this.color,
    required this.icon,
    this.takenAt,
  });
}

class HistoryData {
  // Cache of logs keyed by date string 'yyyy-MM-dd'
  static final Map<String, List<MedLogEntry>> _cache = {};

  static String _key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';

  static Future<void> loadForMonth(int year, int month) async {
    final userEmail = UserDatabase.currentUser?.email.toLowerCase() ?? '';
    if (userEmail.isEmpty) return;
    final start = '$year-${month.toString().padLeft(2,'0')}-01';
    final end   = '$year-${month.toString().padLeft(2,'0')}-31';
    try {
      final rows = await supabase
          .from('medicine_logs')
          .select()
          .eq('user_email', userEmail)
          .gte('date', start)
          .lte('date', end);
      // Group by date
      final Map<String, List<MedLogEntry>> grouped = {};
      for (final r in rows as List) {
        final date = r['date'] as String;
        DateTime? takenAtTimestamp;
        try {
          if (r['taken_at'] != null) {
            takenAtTimestamp = DateTime.parse(r['taken_at']).toLocal();
          }
        } catch (_) {}
        
        grouped.putIfAbsent(date, () => []);
        grouped[date]!.add(MedLogEntry(
          medName: r['medicine_name'] ?? '',
          dosage:  r['dosage'] ?? '',
          time:    takenAtTimestamp != null
              ? DateFormat('h:mm a').format(takenAtTimestamp)
              : '',
          taken:   (r['status'] ?? 'taken') == 'taken',
          color:   Colors.blue,
          icon:    Icons.medication_rounded,
          takenAt: takenAtTimestamp,
        ));
      }
      _cache.addAll(grouped);
    } catch (_) {}
  }

  static List<MedLogEntry> logsFor(DateTime date) {
    return _cache[_key(date)] ?? _logsFromStore(date);
  }

  // Fallback: derive from MedicineStore if no real logs yet
  // Only count medicines that are currently done (isDone=true) and have a completedAt
  static List<MedLogEntry> _logsFromStore(DateTime date) {
    final meds = MedicineStore.medicines;
    if (meds.isEmpty) return [];
    final dateKey = _key(date);
    return meds.where((m) {
      // Only include if the medicine was marked done on this specific date
      if (m.completedAt.isEmpty) return false;
      try {
        final doneDate = _key(DateTime.parse(m.completedAt).toLocal());
        return doneDate == dateKey;
      } catch (_) {
        return false;
      }
    }).map((m) {
      DateTime? takenAtTimestamp;
      try {
        if (m.completedAt.isNotEmpty) {
          takenAtTimestamp = DateTime.parse(m.completedAt).toLocal();
        }
      } catch (_) {}
      
      return MedLogEntry(
        medName: m.name,
        dosage:  m.dosage,
        time:    m.time,
        taken:   true, // only done medicines reach here
        color:   m.color,
        icon:    m.icon,
        takenAt: takenAtTimestamp,
      );
    }).toList();
  }

  static int takenCount(DateTime d) => logsFor(d).where((e) => e.taken).length;
  static int missedCount(DateTime d) => logsFor(d).where((e) => !e.taken).length;
  static double adherence(DateTime d) {
    final logs = logsFor(d);
    if (logs.isEmpty) return 0;
    return logsFor(d).where((e) => e.taken).length / logs.length;
  }

  static List<double> weeklyAdherence(DateTime anchor) {
    final mon = anchor.subtract(Duration(days: anchor.weekday - 1));
    return List.generate(7, (i) => adherence(mon.add(Duration(days: i))));
  }

  static List<double> monthlyAdherence(int year, int month) {
    final days = DateTime(year, month + 1, 0).day;
    return List.generate(days, (i) => adherence(DateTime(year, month, i + 1)));
  }
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late final VoidCallback _themeListener;

  int _calMonth = DateTime.now().month;
  int _calYear = DateTime.now().year;
  DateTime _selected = DateTime.now();
  int _reportTab = 0;

  bool _summaryOpen = false;
  bool _timelineOpen = false;
  bool _reportOpen = false;

  static const _monthNames = [
    '',
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const _dayLabels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  @override
  void initState() {
    super.initState();
    _themeListener = () {
      if (mounted) setState(() {});
    };
    themeProvider.addListener(_themeListener);
    // Load history logs for the current month on open
    HistoryData.loadForMonth(_calYear, _calMonth).then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    themeProvider.removeListener(_themeListener);
    super.dispose();
  }

  // ---------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // -- Header ----------------------------------
            Padding(
              padding: const EdgeInsets.only(bottom: 16, left: 4, right: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'History',
                          style: TextStyle(
                            fontSize: tp.fs(26),
                            fontWeight: FontWeight.bold,
                            color: tp.textPrimary,
                          ),
                        ),
                        Text(
                          'Track your medication adherence',
                          style: TextStyle(
                            fontSize: tp.fs(13),
                            color: tp.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: Colors.deepPurple.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.history_rounded,
                      color: Colors.deepPurple,
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),

            // -- Calendar --------------------------------
            _buildCalendar(tp),
            const SizedBox(height: 12),

            // -- Daily Summary accordion ------------------
            _accordion(
              tp: tp,
              icon: Icons.bar_chart_rounded,
              iconColor: Colors.indigo,
              title: 'Daily Summary',
              subtitle: _summarySubtitle(),
              isOpen: _summaryOpen,
              onToggle: () => setState(() => _summaryOpen = !_summaryOpen),
              child: _buildDailySummary(tp),
            ),
            const SizedBox(height: 10),

            // -- Medicine Timeline accordion ---------------
            _accordion(
              tp: tp,
              icon: Icons.timeline_rounded,
              iconColor: Colors.teal,
              title: 'Medicine Timeline',
              subtitle: '${HistoryData.logsFor(_selected).length} entries',
              isOpen: _timelineOpen,
              onToggle: () => setState(() => _timelineOpen = !_timelineOpen),
              child: _buildTimeline(tp),
            ),
            const SizedBox(height: 10),

            // -- Adherence Report accordion ----------------
            _accordion(
              tp: tp,
              icon: Icons.insert_chart_outlined_rounded,
              iconColor: Colors.deepPurple,
              title: 'Adherence Report',
              subtitle: 'Weekly & Monthly overview',
              isOpen: _reportOpen,
              onToggle: () => setState(() => _reportOpen = !_reportOpen),
              child: _buildChartSectionContent(tp),
            ),
          ],
        ),
      ),
    );
  }

  // -- Subtitle for summary accordion -----------------------
  String _summarySubtitle() {
    final isFuture = _selected.isAfter(DateTime.now());
    if (isFuture) {
      final scheduled = MedicineStore.medicines.where((m) => m.isActive).length;
      return '$scheduled medicine${scheduled == 1 ? '' : 's'} scheduled';
    }
    final taken = HistoryData.takenCount(_selected);
    final missed = HistoryData.missedCount(_selected);
    final pct = (HistoryData.adherence(_selected) * 100).round();
    return '$taken taken  |  $missed missed  |  $pct%';
  }

  // -- Calendar ---------------------------------------------
  Widget _buildCalendar(ThemeProvider tp) {
    final now = DateTime.now();
    final daysInMonth = DateTime(_calYear, _calMonth + 1, 0).day;
    final firstWeekday = DateTime(_calYear, _calMonth, 1).weekday % 7;
    final monthName = _monthNames[_calMonth];

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          decoration: BoxDecoration(
            color: tp.glassColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: tp.glassBorder,
              width: tp.glassBorderWidth,
            ),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Nav row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _calBtn(
                    tp,
                    Icons.chevron_left_rounded,
                    () {
                      setState(() {
                        if (_calMonth == 1) {
                          _calMonth = 12;
                          _calYear--;
                        } else {
                          _calMonth--;
                        }
                      });
                      HistoryData.loadForMonth(_calYear, _calMonth).then((_) {
                        if (mounted) setState(() {});
                      });
                    },
                  ),
                  GestureDetector(
                    onTap: () => setState(() {
                      _calMonth = now.month;
                      _calYear = now.year;
                      _selected = now;
                    }),
                    child: Column(
                      children: [
                        Text(
                          '$monthName $_calYear',
                          style: TextStyle(
                            fontSize: tp.fs(13),
                            fontWeight: FontWeight.w800,
                            color: tp.textPrimary,
                            letterSpacing: 1.2,
                          ),
                        ),
                        if (_calMonth != now.month || _calYear != now.year)
                          Text(
                            'tap to go back',
                            style: TextStyle(
                              fontSize: tp.fs(9),
                              color: tp.accentText.withValues(alpha: 0.7),
                            ),
                          ),
                      ],
                    ),
                  ),
                  _calBtn(
                    tp,
                    Icons.chevron_right_rounded,
                    () {
                      setState(() {
                        if (_calMonth == 12) {
                          _calMonth = 1;
                          _calYear++;
                        } else {
                          _calMonth++;
                        }
                      });
                      HistoryData.loadForMonth(_calYear, _calMonth).then((_) {
                        if (mounted) setState(() {});
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Day headers
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: _dayLabels
                    .map(
                      (d) => SizedBox(
                        width: 30,
                        child: Center(
                          child: Text(
                            d,
                            style: TextStyle(
                              fontSize: tp.fs(11),
                              fontWeight: FontWeight.w700,
                              color: tp.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 6),

              // Date grid
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                  childAspectRatio: 1,
                ),
                itemCount: daysInMonth + firstWeekday,
                itemBuilder: (_, index) {
                  if (index < firstWeekday) return const SizedBox.shrink();
                  final day = index - firstWeekday + 1;
                  final date = DateTime(_calYear, _calMonth, day);
                  final isToday =
                      day == now.day &&
                      _calMonth == now.month &&
                      _calYear == now.year;
                  final isSelected =
                      day == _selected.day &&
                      _calMonth == _selected.month &&
                      _calYear == _selected.year;
                  final isFuture = date.isAfter(now);
                  final adh = isFuture ? -1.0 : HistoryData.adherence(date);

                  Color bg;
                  Color fg;
                  if (isSelected) {
                    bg = const Color(0xFF0277BD); // deep blue selection
                    fg = Colors.white;
                  } else if (isToday) {
                    bg = const Color(0xFF0277BD).withValues(alpha: 0.25);
                    fg = const Color(0xFF4FC3F7);
                  } else if (!isFuture && adh >= 0) {
                    if (adh >= 0.75) {
                      bg = const Color(0xFF1B5E20); // dark green � Taken
                      fg = Colors.white;
                    } else if (adh >= 0.4) {
                      bg = const Color(0xFFF9A825); // dark yellow � Upcoming
                      fg = Colors.white;
                    } else {
                      bg = const Color(0xFFB71C1C); // dark red � Missed
                      fg = Colors.white;
                    }
                  } else {
                    bg = Colors.white.withValues(alpha: 0.06);
                    fg = tp.textPrimary;
                  }

                  return GestureDetector(
                    onTap: () => setState(() {
                      _selected = date;
                      _summaryOpen = true;
                      _timelineOpen = false;
                    }),
                    child: Container(
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(8),
                        border: isToday && !isSelected
                            ? Border.all(
                                color: const Color(0xFF4FC3F7).withValues(alpha: 0.8),
                                width: 1.5,
                              )
                            : isFuture && isSelected
                            ? Border.all(
                                color: const Color(0xFF0277BD).withValues(alpha: 0.6),
                                width: 1,
                              )
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$day',
                            style: TextStyle(
                              fontSize: tp.fs(11),
                              fontWeight: isSelected || isToday
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: isFuture && !isSelected
                                  ? tp.textSecondary.withValues(alpha: 0.55)
                                  : fg,
                            ),
                          ),
                          if (isFuture &&
                              MedicineStore.medicines.any((m) => m.isActive))
                            Container(
                              width: 4,
                              height: 4,
                              margin: const EdgeInsets.only(top: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFD54F).withValues(alpha: 0.6),
                                shape: BoxShape.circle,
                              ),
                            )
                          else if (!isFuture &&
                              MedicineStore.medicines.isNotEmpty)
                            Container(
                              width: 4,
                              height: 4,
                              margin: const EdgeInsets.only(top: 2),
                              decoration: BoxDecoration(
                                color: fg.withValues(alpha: 0.6),
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              // Legend
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _legendDot(const Color(0xFF1B5E20), 'Taken'),
                  const SizedBox(width: 14),
                  _legendDot(const Color(0xFFF9A825), 'Upcoming'),
                  const SizedBox(width: 14),
                  _legendDot(const Color(0xFFB71C1C), 'Missed'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _calBtn(ThemeProvider tp, IconData icon, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.blueAccent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: tp.accentText, size: 22),
        ),
      );

  Widget _legendDot(Color color, String label) => Row(
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
        ),
      ),
      const SizedBox(width: 5),
      Text(
        label,
        style: TextStyle(
          fontSize: themeProvider.fs(10),
          color: themeProvider.textSecondary,
          fontWeight: FontWeight.w500,
        ),
      ),
    ],
  );

  // -- Accordion wrapper -------------------------------------
  Widget _accordion({
    required ThemeProvider tp,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required bool isOpen,
    required VoidCallback onToggle,
    required Widget child,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            color: tp.glassColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: tp.glassBorder,
              width: tp.glassBorderWidth,
            ),
          ),
          child: Column(
            children: [
              // Header
              GestureDetector(
                onTap: onToggle,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: iconColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(icon, color: iconColor, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                fontSize: tp.fs(15),
                                fontWeight: FontWeight.bold,
                                color: tp.textPrimary,
                              ),
                            ),
                            Text(
                              subtitle,
                              style: TextStyle(
                                fontSize: tp.fs(12),
                                color: tp.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AnimatedRotation(
                        turns: isOpen ? 0.5 : 0.0,
                        duration: const Duration(milliseconds: 250),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: tp.textSecondary,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Body
              AnimatedCrossFade(
                duration: const Duration(milliseconds: 280),
                crossFadeState: isOpen
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                firstChild: const SizedBox.shrink(),
                secondChild: Column(
                  children: [
                    Divider(height: 1, thickness: 0.5, color: tp.glassBorder),
                    child,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // -- Daily Summary content ---------------------------------
  Widget _buildDailySummary(ThemeProvider tp) {
    final isFuture = _selected.isAfter(DateTime.now());
    final dateStr =
        '${_monthNames[_selected.month]} ${_selected.day}, ${_selected.year}';

    // -- Future day: show scheduled medicines --------------
    if (isFuture) {
      final scheduled =
          MedicineStore.medicines.where((m) => m.isActive).toList()
            ..sort((a, b) => a.time.compareTo(b.time));
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.event_available_rounded,
                  size: 14,
                  color: Colors.blueAccent,
                ),
                const SizedBox(width: 6),
                Text(
                  dateStr,
                  style: TextStyle(
                    fontSize: tp.fs(12),
                    color: tp.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.blueAccent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.blueAccent.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: Colors.blueAccent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${scheduled.length} medicine${scheduled.length == 1 ? '' : 's'} scheduled on this day',
                      style: TextStyle(
                        fontSize: tp.fs(12),
                        color: Colors.blueAccent,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (scheduled.isEmpty) ...[
              const SizedBox(height: 12),
              Center(
                child: Text(
                  'No medicines scheduled for this day.',
                  style: TextStyle(
                    fontSize: tp.fs(12),
                    color: tp.textSecondary,
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    // -- Past / today: show adherence stats ----------------
    final logs = HistoryData.logsFor(_selected);
    final taken = logs.where((e) => e.taken).length;
    final missed = logs.where((e) => !e.taken).length;
    final pct = logs.isEmpty ? 0 : (taken / logs.length * 100).round();

    Color adherenceColor = pct >= 75
        ? Colors.green
        : pct >= 40
        ? Colors.orange
        : Colors.redAccent;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            dateStr,
            style: TextStyle(
              fontSize: tp.fs(12),
              color: tp.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),

          // Stat cards row
          Row(
            children: [
              _statCard(
                tp,
                Icons.check_circle_rounded,
                Colors.green,
                '$taken',
                'Taken',
              ),
              const SizedBox(width: 10),
              _statCard(
                tp,
                Icons.cancel_rounded,
                Colors.redAccent,
                '$missed',
                'Missed',
              ),
              const SizedBox(width: 10),
              _statCard(
                tp,
                Icons.percent_rounded,
                adherenceColor,
                '$pct%',
                'Adherence',
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Adherence bar
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Daily Adherence',
                          style: TextStyle(
                            fontSize: tp.fs(12),
                            fontWeight: FontWeight.w600,
                            color: tp.textPrimary,
                          ),
                        ),
                        Text(
                          '$pct%',
                          style: TextStyle(
                            fontSize: tp.fs(12),
                            fontWeight: FontWeight.bold,
                            color: adherenceColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: logs.isEmpty ? 0.0 : taken / logs.length,
                        minHeight: 8,
                        backgroundColor: tp.glassBorder,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          adherenceColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (logs.isEmpty) ...[
            const SizedBox(height: 12),
            Center(
              child: Text(
                'No medicines scheduled for this day.',
                style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statCard(
    ThemeProvider tp,
    IconData icon,
    Color color,
    String value,
    String label,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: tp.fs(18),
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: tp.fs(10),
                color: tp.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -- Medicine Timeline content -----------------------------
  // -- Timeline status enum ---------------------------------
  // 'taken' | 'missed' | 'pending' | 'scheduled'
  Widget _buildTimeline(ThemeProvider tp) {
    final now = DateTime.now();
    final selectedDay = DateTime(_selected.year, _selected.month, _selected.day);
    final today = DateTime(now.year, now.month, now.day);
    final isFuture = selectedDay.isAfter(today);
    final isToday = selectedDay.isAtSameMomentAs(today);

    // Build unified timeline entries: each has a status and timestamp
    final List<_TimelineEntry> entries = [];

    final activeMeds = MedicineStore.medicines.where((m) => m.isActive).toList()
      ..sort((a, b) => a.time.compareTo(b.time));

    if (isFuture) {
      // Future: all active medicines shown as scheduled
      for (final med in activeMeds) {
        entries.add(_TimelineEntry(
          name: med.name,
          dosage: med.dosage,
          time: med.time,
          status: 'scheduled',
          color: med.color,
          icon: med.icon,
          takenAt: null,
        ));
      }
    } else {
      // Today or past: merge logs with scheduled medicines
      final logs = HistoryData.logsFor(_selected);
      final loggedNames = logs.map((l) => l.medName.toLowerCase()).toSet();

      // Add all logged entries (taken or missed) with their actual taken_at timestamp
      for (final log in logs) {
        entries.add(_TimelineEntry(
          name: log.medName,
          dosage: log.dosage,
          time: log.time,
          status: log.taken ? 'taken' : 'missed',
          color: log.color,
          icon: log.icon,
          takenAt: log.takenAt,
        ));
      }

      // Add scheduled medicines not yet in logs
      for (final med in activeMeds) {
        if (!loggedNames.contains(med.name.toLowerCase())) {
          // For today: pending. For past: missed (never logged).
          entries.add(_TimelineEntry(
            name: med.name,
            dosage: med.dosage,
            time: med.time,
            status: isToday ? 'pending' : 'missed',
            color: med.color,
            icon: med.icon,
            takenAt: null,
          ));
        }
      }

      // Sort by actual taken time if available, otherwise by scheduled time
      entries.sort((a, b) {
        if (a.takenAt != null && b.takenAt != null) {
          return b.takenAt!.compareTo(a.takenAt!); // Most recent first
        } else if (a.takenAt != null) {
          return -1; // Taken entries first
        } else if (b.takenAt != null) {
          return 1;
        }
        return a.time.compareTo(b.time); // Fall back to scheduled time
      });
    }

    if (entries.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.medication_outlined, size: 36, color: tp.textSecondary.withValues(alpha: 0.4)),
              const SizedBox(height: 8),
              Text(
                'No medicines scheduled for this day.',
                style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        children: entries.asMap().entries.map((e) {
          final i = e.key;
          final entry = e.value;
          final isLast = i == entries.length - 1;

          // Colors per status
          final Color statusColor;
          final IconData statusIcon;
          final String statusLabel;
          switch (entry.status) {
            case 'taken':
              statusColor = const Color(0xFF1B5E20); // dark green
              statusIcon = Icons.check_rounded;
              statusLabel = 'Taken';
              break;
            case 'missed':
              statusColor = const Color(0xFFB71C1C); // dark red
              statusIcon = Icons.close_rounded;
              statusLabel = 'Missed';
              break;
            case 'pending':
              statusColor = const Color(0xFFF57F17); // dark yellow/amber
              statusIcon = Icons.hourglass_top_rounded;
              statusLabel = 'Pending';
              break;
            default: // scheduled
              statusColor = const Color(0xFF283593); // dark indigo
              statusIcon = Icons.schedule_rounded;
              statusLabel = 'Scheduled';
          }

          final bool isDimmed = entry.status == 'pending' || entry.status == 'scheduled';

          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // -- Spine column --------------------------
                SizedBox(
                  width: 44,
                  child: Column(
                    children: [
                      // Status dot
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: isDimmed ? 0.08 : 0.15),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: statusColor.withValues(alpha: isDimmed ? 0.4 : 1.0),
                            width: isDimmed ? 1.5 : 2,
                          ),
                        ),
                        child: Icon(
                          statusIcon,
                          size: 15,
                          color: statusColor.withValues(alpha: isDimmed ? 0.6 : 1.0),
                        ),
                      ),
                      // Connector line
                      if (!isLast)
                        Expanded(
                          child: Container(
                            width: 2,
                            margin: const EdgeInsets.symmetric(vertical: 3),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  statusColor.withValues(alpha: 0.3),
                                  tp.glassBorder.withValues(alpha: 0.3),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(1),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                // -- Card ----------------------------------
                Expanded(
                  child: Container(
                    margin: EdgeInsets.only(bottom: isLast ? 0 : 12),
                    decoration: BoxDecoration(
                      color: isDimmed
                          ? tp.glassColor.withValues(alpha: 0.5)
                          : statusColor.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: statusColor.withValues(alpha: isDimmed ? 0.15 : 0.25),
                        width: 1,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      child: Row(
                        children: [
                          // Medicine icon
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: entry.color.withValues(alpha: isDimmed ? 0.08 : 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              entry.icon,
                              color: entry.color.withValues(alpha: isDimmed ? 0.5 : 1.0),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Name + dosage + time
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.name,
                                  style: TextStyle(
                                    fontSize: tp.fs(14),
                                    fontWeight: FontWeight.w600,
                                    color: tp.textPrimary.withValues(alpha: isDimmed ? 0.6 : 1.0),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.medication_rounded,
                                      size: 11,
                                      color: tp.textSecondary.withValues(alpha: 0.7),
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      entry.dosage,
                                      style: TextStyle(
                                        fontSize: tp.fs(11),
                                        color: tp.textSecondary.withValues(alpha: isDimmed ? 0.6 : 1.0),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Icon(
                                      Icons.access_time_rounded,
                                      size: 11,
                                      color: tp.textSecondary.withValues(alpha: 0.7),
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      entry.time,
                                      style: TextStyle(
                                        fontSize: tp.fs(11),
                                        color: tp.textSecondary.withValues(alpha: isDimmed ? 0.6 : 1.0),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                // Show actual taken time if available
                                if (entry.takenAt != null) ...[
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.check_circle_rounded,
                                        size: 11,
                                        color: statusColor.withValues(alpha: 0.7),
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        'Taken at ${DateFormat('h:mm a').format(entry.takenAt!.toLocal())}',
                                        style: TextStyle(
                                          fontSize: tp.fs(10),
                                          color: statusColor.withValues(alpha: 0.8),
                                          fontWeight: FontWeight.w600,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          // Status badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: isDimmed ? 0.08 : 0.12),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: statusColor.withValues(alpha: isDimmed ? 0.2 : 0.3),
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              statusLabel,
                              style: TextStyle(
                                fontSize: tp.fs(10),
                                fontWeight: FontWeight.w600,
                                color: statusColor.withValues(alpha: isDimmed ? 0.7 : 1.0),
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // -- Adherence report inner content (used by accordion) --
  Widget _buildChartSectionContent(ThemeProvider tp) {
    final now = DateTime.now();
    final weekDays = List.generate(7, (i) {
      final mon = now.subtract(Duration(days: now.weekday - 1));
      return mon.add(Duration(days: i));
    });
    int weekTaken = 0, weekMissed = 0;
    for (final d in weekDays) {
      weekTaken += HistoryData.takenCount(d);
      weekMissed += HistoryData.missedCount(d);
    }
    final weekTotal = weekTaken + weekMissed;
    final weekPct = weekTotal == 0 ? 0 : (weekTaken / weekTotal * 100).round();

    final daysInMonth = DateTime(_calYear, _calMonth + 1, 0).day;
    int monTaken = 0, monMissed = 0;
    for (int d = 1; d <= daysInMonth; d++) {
      final date = DateTime(_calYear, _calMonth, d);
      if (date.isAfter(now)) break;
      monTaken += HistoryData.takenCount(date);
      monMissed += HistoryData.missedCount(date);
    }
    final monTotal = monTaken + monMissed;
    final monPct = monTotal == 0 ? 0 : (monTaken / monTotal * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // -- Tab switcher ------------------------------
        Container(
          height: 40,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: tp.isDark
                ? Colors.white.withValues(alpha: 0.08)
                : const Color(0xFFDDE8F5),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              _reportTabBtn(tp, 0, 'Weekly'),
              _reportTabBtn(tp, 1, 'Monthly'),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // -- Content -----------------------------------
        _reportTab == 0
            ? _reportCard(
                tp,
                title: 'This Week',
                taken: weekTaken,
                missed: weekMissed,
                pct: weekPct,
              )
            : _reportCard(
                tp,
                title: '${_monthNames[_calMonth]} $_calYear',
                taken: monTaken,
                missed: monMissed,
                pct: monPct,
              ),
      ],
    );
  }

  // -- Weekly / Monthly chart section (legacy ? unused) -----
  Widget _reportTabBtn(ThemeProvider tp, int idx, String label) {
    final sel = _reportTab == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _reportTab = idx),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            gradient: sel
                ? const LinearGradient(
                    colors: [Color(0xFF0288D1), Color(0xFF00BCD4)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            borderRadius: BorderRadius.circular(18),
            boxShadow: sel
                ? [
                    BoxShadow(
                      color: const Color(0xFF0288D1).withValues(alpha: 0.35),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: tp.fs(13),
                fontWeight: FontWeight.w700,
                color: sel ? Colors.white : tp.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _reportCard(
    ThemeProvider tp, {
    required String title,
    required int taken,
    required int missed,
    required int pct,
  }) {
    Color adherenceColor = pct >= 75
        ? Colors.green
        : pct >= 40
        ? Colors.orange
        : Colors.redAccent;
    String remark = pct >= 90
        ? 'Excellent adherence! Keep it up'
        : pct >= 75
        ? 'Great job staying on track'
        : pct >= 50
        ? 'Doing okay - try not to miss doses'
        : pct > 0
        ? 'Needs improvement - set reminders'
        : 'No data recorded yet';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: tp.isDark
            ? Colors.white.withValues(alpha: 0.04)
            : Colors.white.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tp.glassBorder, width: tp.glassBorderWidth),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: tp.fs(15),
              fontWeight: FontWeight.bold,
              color: tp.textPrimary,
            ),
          ),
          const SizedBox(height: 16),

          _reportRow(
            tp,
            Icons.check_circle_rounded,
            Colors.green,
            'Taken',
            '$taken doses',
          ),
          const SizedBox(height: 12),
          _reportRow(
            tp,
            Icons.cancel_rounded,
            Colors.redAccent,
            'Missed',
            '$missed doses',
          ),
          const SizedBox(height: 12),
          _reportRow(
            tp,
            Icons.percent_rounded,
            adherenceColor,
            'Adherence Rate',
            '$pct%',
          ),

          const SizedBox(height: 16),
          Divider(height: 1, thickness: 0.5, color: tp.glassBorder),
          const SizedBox(height: 14),

          // Adherence bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: pct / 100,
              minHeight: 10,
              backgroundColor: tp.glassBorder,
              valueColor: AlwaysStoppedAnimation<Color>(adherenceColor),
            ),
          ),
          const SizedBox(height: 10),

          // Remark
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 14,
                color: tp.textSecondary.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  remark,
                  style: TextStyle(
                    fontSize: tp.fs(12),
                    color: tp.textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _reportRow(
    ThemeProvider tp,
    IconData icon,
    Color color,
    String label,
    String value,
  ) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 12),
        Text(
          label,
          style: TextStyle(fontSize: tp.fs(14), color: tp.textSecondary),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontSize: tp.fs(15),
            fontWeight: FontWeight.bold,
            color: tp.textPrimary,
          ),
        ),
      ],
    );
  }
}

//////////////////////////////////////////////////////////////
// ?? TODAY'S MEDICINES SCREEN
//////////////////////////////////////////////////////////////

class TodaysMedicinesScreen extends StatefulWidget {
  const TodaysMedicinesScreen({super.key});
  @override
  State<TodaysMedicinesScreen> createState() => _TodaysMedicinesScreenState();
}

class _TodaysMedicinesScreenState extends State<TodaysMedicinesScreen> {
  late final VoidCallback _themeListener;
  // Track which medicines were marked done THIS session
  final Set<String> _doneTodayIds = {};

  @override
  void initState() {
    super.initState();
    _themeListener = () {
      if (mounted) setState(() {});
    };
    themeProvider.addListener(_themeListener);
  }

  @override
  void dispose() {
    themeProvider.removeListener(_themeListener);
    super.dispose();
  }

  // Parse "H:MM AM/PM" ? minutes since midnight for sorting
  static int _timeToMinutes(String t) {
    try {
      final parts = t.trim().split(' ');
      final hm = parts[0].split(':');
      int h = int.parse(hm[0]);
      final m = int.parse(hm[1]);
      final isPm = parts.length > 1 && parts[1].toUpperCase() == 'PM';
      if (isPm && h != 12) h += 12;
      if (!isPm && h == 12) h = 0;
      return h * 60 + m;
    } catch (_) {
      return 0;
    }
  }

  List<Medicine> get _activeMeds {
    final now = DateTime.now();
    final nowMins = now.hour * 60 + now.minute;
    final meds = MedicineStore.medicines.where((m) => m.isActive).toList();
    // Sort: upcoming first (nearest future time), then past times wrap around
    meds.sort((a, b) {
      final aMin = _timeToMinutes(a.time);
      final bMin = _timeToMinutes(b.time);
      // Distance from now, wrapping around midnight
      final aDist = (aMin - nowMins + 1440) % 1440;
      final bDist = (bMin - nowMins + 1440) % 1440;
      return aDist.compareTo(bDist);
    });
    return meds;
  }

  List<Medicine> get _completedToday => MedicineStore.medicines
      .where((m) => _doneTodayIds.contains(m.id))
      .toList();

  void _markDone(Medicine med) async {
    final now = DateTime.now();
    setState(() {
      med.isDone = true;
      med.completedAt = now.toIso8601String();
      MedicineStore.update(med);
      _doneTodayIds.add(med.id);
    });
    
    try {
      // Persist to Supabase - AWAIT to ensure it completes
      await supabase.from('medicines').update({
        'is_active': false,
        'completed_at': now.toIso8601String(),
      }).eq('id', med.id);
      
      // Log as taken - AWAIT to ensure it completes
      await supabase.from('medicine_logs').insert({
        'medicine_id':   med.id,
        'medicine_name': med.name,
        'dosage':        med.dosage,
        'taken_at':      now.toIso8601String(),
        'date':          '${now.year}-${now.month.toString().padLeft(2,'0')}-${now.day.toString().padLeft(2,'0')}',
        'user_email':    UserDatabase.currentUser?.email.toLowerCase() ?? '',
        'status':        'taken',
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Text('${med.name} marked as taken'),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save: $e'),
            backgroundColor: Colors.redAccent,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final active = _activeMeds;
    final completed = _completedToday;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      extendBody: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: tp.textPrimary),
        title: Text(
          "Today's Medicines",
          style: TextStyle(
            color: tp.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: tp.fs(18),
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          Positioned.fill(child: _buildBackground()),
          Positioned.fill(
            child: SafeArea(
              child: active.isEmpty && completed.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.medication_outlined,
                          size: 64,
                          color: tp.textSecondary.withValues(alpha: 0.35),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No medicines today',
                          style: TextStyle(
                            fontSize: tp.fs(16),
                            color: tp.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    children: [
                      // -- Pending --------------------------
                      if (active.isNotEmpty) ...[
                        _sectionHeader(
                          tp,
                          'To Take',
                          Icons.pending_actions_rounded,
                          Colors.orange,
                          '${active.length} remaining',
                        ),
                        const SizedBox(height: 8),
                        ...active.map(
                          (med) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _medRow(tp, med, isDone: false),
                          ),
                        ),
                      ],

                      // -- Completed today -------------------
                      if (completed.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        _sectionHeader(
                          tp,
                          'Completed',
                          Icons.check_circle_rounded,
                          Colors.green,
                          '${completed.length} taken',
                        ),
                        const SizedBox(height: 8),
                        ...completed.map(
                          (med) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _medRow(tp, med, isDone: true),
                          ),
                        ),
                      ],

                      // All done state
                      if (active.isEmpty && completed.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                              child: Container(
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: Colors.green.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.green.withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.celebration_rounded,
                                      color: Colors.green,
                                      size: 28,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'All done for today!',
                                            style: TextStyle(
                                              fontSize: tp.fs(15),
                                              fontWeight: FontWeight.bold,
                                              color: tp.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            'Great job staying on track.',
                                            style: TextStyle(
                                              fontSize: tp.fs(12),
                                              color: tp.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(
    ThemeProvider tp,
    String title,
    IconData icon,
    Color color,
    String badge,
  ) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Text(
          title.toUpperCase(),
          style: TextStyle(
            fontSize: tp.fs(11),
            fontWeight: FontWeight.w700,
            color: color,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            badge,
            style: TextStyle(
              fontSize: tp.fs(10),
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
      ],
    );
  }

  Widget _medRow(ThemeProvider tp, Medicine med, {required bool isDone}) {
    final color = isDone ? Colors.green : med.color;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: isDone
                ? Colors.green.withValues(alpha: 0.07)
                : tp.glassColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDone
                  ? Colors.green.withValues(alpha: 0.25)
                  : tp.glassBorder,
            ),
          ),
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Row(
            children: [
              // Icon
              Opacity(
                opacity: isDone ? 0.55 : 1.0,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: isDone
                      ? Icon(Icons.check_rounded, color: color, size: 22)
                      : med.imageUrl.isNotEmpty
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                med.imageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    Icon(med.icon, color: color, size: 22),
                              ),
                            )
                          : Icon(med.icon, color: color, size: 22),
                ),
              ),
              const SizedBox(width: 12),
              // Info
              Expanded(
                child: Opacity(
                  opacity: isDone ? 0.65 : 1.0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        med.name,
                        style: TextStyle(
                          fontSize: tp.fs(14),
                          fontWeight: FontWeight.bold,
                          color: tp.textPrimary,
                          decoration: isDone
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            Icons.access_time_rounded,
                            size: 11,
                            color: tp.textSecondary,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${med.time}  |  ${med.dosage}',
                            style: TextStyle(
                              fontSize: tp.fs(11),
                              color: tp.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Done / Completed button
              if (!isDone)
                GestureDetector(
                  onTap: () => _markDone(med),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF43A047), Color(0xFF66BB6A)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.green.withValues(alpha: 0.3),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      'Done',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: tp.fs(12),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.green.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_rounded,
                        color: Colors.green,
                        size: 13,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Completed',
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: tp.fs(11),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class AllMedicinesScreen extends StatelessWidget {
  const AllMedicinesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      body: Stack(
        children: [
          Positioned.fill(child: _buildBackground()),
          MedsScreen(),
        ],
      ),
    );
  }
}

//////////////////////////////////////////////////////////////
// ?? MEDS SCREEN
//////////////////////////////////////////////////////////////

class MedsScreen extends StatefulWidget {
  final VoidCallback? onMedicinesChanged;
  const MedsScreen({super.key, this.onMedicinesChanged});
  @override
  State<MedsScreen> createState() => _MedsScreenState();
}

class _MedsScreenState extends State<MedsScreen>
    with SingleTickerProviderStateMixin {
  late final VoidCallback _themeListener;
  late TabController _tabCtrl;
  String _searchQuery = '';
  String _sortOption = 'Name A-Z';

  static const List<String> _sortOptions = [
    'Name A-Z',
    'Name Z-A',
    'Time (Earliest)',
    'Time (Latest)',
    'Dosage A-Z',
    'Type A-Z',
    'Recently Added',
    'Oldest Added',
  ];

  static const List<String> _tabs = ['All', 'Active', 'Completed'];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: _tabs.length, vsync: this);
    _themeListener = () {
      if (mounted) setState(() {});
    };
    themeProvider.addListener(_themeListener);
  }

  @override
  void dispose() {
    themeProvider.removeListener(_themeListener);
    _tabCtrl.dispose();
    super.dispose();
  }

  List<Medicine> get _filtered {
    final q = _searchQuery.toLowerCase();
    final list = MedicineStore.medicines.where((m) {
      final matchSearch = q.isEmpty ||
          m.name.toLowerCase().contains(q) ||
          m.category.toLowerCase().contains(q) ||
          m.dosage.toLowerCase().contains(q);
      final tab = _tabCtrl.index;
      final matchTab = tab == 0 || (tab == 1 && m.isActive) || (tab == 2 && !m.isActive);
      return matchSearch && matchTab;
    }).toList();
    switch (_sortOption) {
      case 'Name A-Z':
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      case 'Name Z-A':
        list.sort((a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()));
      case 'Time (Earliest)':
        list.sort((a, b) => a.time.compareTo(b.time));
      case 'Time (Latest)':
        list.sort((a, b) => b.time.compareTo(a.time));
      case 'Dosage A-Z':
        list.sort((a, b) => a.dosage.toLowerCase().compareTo(b.dosage.toLowerCase()));
      case 'Type A-Z':
        list.sort((a, b) => a.type.toLowerCase().compareTo(b.type.toLowerCase()));
      case 'Recently Added':
        list.sort((a, b) => b.startDate.compareTo(a.startDate));
      case 'Oldest Added':
        list.sort((a, b) => a.startDate.compareTo(b.startDate));
    }
    return list;
  }

  void _refresh() {
    setState(() {});
    widget.onMedicinesChanged?.call();
  }

  void _confirmDelete(Medicine med) {
    final tp = themeProvider;
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.redAccent,
                  size: 30,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Delete Medicine?',
                style: TextStyle(
                  fontSize: tp.fs(18),
                  fontWeight: FontWeight.bold,
                  color: tp.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Remove "${med.name}" from your list? This cannot be undone.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: tp.fs(13),
                  color: tp.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tp.textSecondary,
                        side: BorderSide(
                          color: tp.textSecondary.withValues(alpha: 0.3),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: TextStyle(fontSize: tp.fs(14)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        MedicineStore.delete(med.id);
                        supabase.from('medicines').delete().eq('id', med.id);
                        Navigator.pop(context);
                        _refresh();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Delete',
                        style: TextStyle(
                          fontSize: tp.fs(14),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openForm({Medicine? existing}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MedicineFormScreen(existing: existing)),
    );
    _refresh();
  }

  void _showSortSheet(BuildContext context, ThemeProvider tp) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Container(
          decoration: BoxDecoration(
            color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(ctx).viewInsets.bottom + 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: tp.textSecondary.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Sort by', style: TextStyle(fontSize: tp.fs(17), fontWeight: FontWeight.bold, color: tp.textPrimary)),
              const SizedBox(height: 12),
              ..._sortOptions.map((opt) {
                final selected = opt == _sortOption;
                return GestureDetector(
                  onTap: () {
                    setState(() => _sortOption = opt);
                    setSheet(() {});
                    Navigator.pop(ctx);
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0xFF0288D1).withValues(alpha: 0.12)
                          : tp.glassColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected
                            ? const Color(0xFF0288D1).withValues(alpha: 0.5)
                            : tp.glassBorder,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(_sortIcon(opt), size: 18, color: selected ? const Color(0xFF0288D1) : tp.textSecondary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            opt,
                            style: TextStyle(
                              fontSize: tp.fs(14),
                              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                              color: selected ? const Color(0xFF0288D1) : tp.textPrimary,
                            ),
                          ),
                        ),
                        if (selected) const Icon(Icons.check_rounded, size: 18, color: Color(0xFF0288D1)),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  IconData _sortIcon(String opt) {
    switch (opt) {
      case 'Name A?Z': return Icons.sort_by_alpha_rounded;
      case 'Name Z?A': return Icons.sort_by_alpha_rounded;
      case 'Time (Earliest)': return Icons.access_time_rounded;
      case 'Time (Latest)': return Icons.access_time_filled_rounded;
      case 'Dosage A?Z': return Icons.medication_rounded;
      case 'Type A?Z': return Icons.category_rounded;
      case 'Recently Added': return Icons.fiber_new_rounded;
      case 'Oldest Added': return Icons.history_rounded;
      default: return Icons.sort_rounded;
    }
  }


  Widget _buildCompletedByMonth(ThemeProvider tp, List<Medicine> completedMeds) {
    // Group completed medicines by month
    final Map<String, List<Medicine>> groupedByMonth = {};
    
    for (final med in completedMeds) {
      if (med.completedAt.isEmpty) continue;
      try {
        final completedDate = DateTime.parse(med.completedAt).toLocal();
        final monthKey = DateFormat('MMMM yyyy').format(completedDate);
        groupedByMonth.putIfAbsent(monthKey, () => []);
        groupedByMonth[monthKey]!.add(med);
      } catch (_) {
        // Skip medicines with invalid dates
      }
    }
    
    if (groupedByMonth.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF0288D1).withValues(alpha: 0.15),
                    const Color(0xFF00BCD4).withValues(alpha: 0.15),
                  ],
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_circle_outline_rounded,
                size: 40,
                color: const Color(0xFF0288D1).withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No completed medicines yet',
              style: TextStyle(
                fontSize: tp.fs(16),
                color: tp.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Medicines you mark as done will appear here.\nCompleted medicines are archived by month.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: tp.fs(13),
                color: tp.textSecondary,
              ),
            ),
          ],
        ),
      );
    }
    
    // Sort months (most recent first)
    final sortedMonths = groupedByMonth.keys.toList()..sort((a, b) {
      try {
        final dateA = DateFormat('MMMM yyyy').parse(a);
        final dateB = DateFormat('MMMM yyyy').parse(b);
        return dateB.compareTo(dateA);
      } catch (_) {
        return 0;
      }
    });
    
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      itemCount: sortedMonths.length,
      itemBuilder: (_, monthIndex) {
        final monthKey = sortedMonths[monthIndex];
        final monthMeds = groupedByMonth[monthKey]!;
        
        // Sort medicines within month by completion date (most recent first)
        monthMeds.sort((a, b) {
          try {
            final dateA = DateTime.parse(a.completedAt);
            final dateB = DateTime.parse(b.completedAt);
            return dateB.compareTo(dateA);
          } catch (_) {
            return 0;
          }
        });
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Month header with glass morphism
            Padding(
              padding: EdgeInsets.fromLTRB(0, monthIndex == 0 ? 0 : 20, 0, 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF0288D1).withValues(alpha: tp.isDark ? 0.15 : 0.08),
                          const Color(0xFF00BCD4).withValues(alpha: tp.isDark ? 0.15 : 0.08),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFF0288D1).withValues(alpha: 0.3),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0288D1), Color(0xFF00BCD4)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF0288D1).withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.calendar_month_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                monthKey,
                                style: TextStyle(
                                  fontSize: tp.fs(15),
                                  fontWeight: FontWeight.bold,
                                  color: tp.textPrimary,
                                ),
                              ),
                              Text(
                                '${monthMeds.length} ${monthMeds.length == 1 ? 'medicine completed' : 'medicines completed'}',
                                style: TextStyle(
                                  fontSize: tp.fs(11),
                                  color: tp.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0288D1), Color(0xFF00BCD4)],
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${monthMeds.length}',
                            style: TextStyle(
                              fontSize: tp.fs(13),
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Medicines for this month
            ...monthMeds.asMap().entries.map((entry) {
              final i = entry.key;
              final med = entry.value;
              
              return Padding(
                padding: EdgeInsets.only(bottom: i == monthMeds.length - 1 ? 0 : 10),
                child: _MedCard(
                  med: med,
                  onEdit: () => _openForm(existing: med),
                  onDelete: () => _confirmDelete(med),
                  onToggleActive: () async {
                    final nowDone = !med.isDone;
                    final completedAt = nowDone ? DateTime.now().toIso8601String() : '';
                    
                    // Update local state
                    setState(() {
                      med.isDone = nowDone;
                      med.completedAt = completedAt;
                    });
                    
                    try {
                      // Update database - AWAIT to ensure it completes
                      await supabase.from('medicines').update({
                        'is_active': !nowDone,
                        'completed_at': completedAt.isEmpty ? null : completedAt,
                      }).eq('id', med.id);
                      
                      if (nowDone) {
                        final now = DateTime.now();
                        await supabase.from('medicine_logs').insert({
                          'medicine_id':   med.id,
                          'medicine_name': med.name,
                          'dosage':        med.dosage,
                          'taken_at':      now.toIso8601String(),
                          'date':          '${now.year}-${now.month.toString().padLeft(2,'0')}-${now.day.toString().padLeft(2,'0')}',
                          'user_email':    UserDatabase.currentUser?.email.toLowerCase() ?? '',
                          'status':        'taken',
                        });
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Failed to save: $e'),
                            backgroundColor: Colors.redAccent,
                            duration: const Duration(seconds: 3),
                          ),
                        );
                      }
                    }
                    
                    _refresh();
                  },
                ),
              );
            }),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final meds = _filtered;

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // -- Header --------------------------------------
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'My Medicines',
                        style: TextStyle(
                          fontSize: tp.fs(26),
                          fontWeight: FontWeight.bold,
                          color: tp.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${MedicineStore.medicines.where((m) => m.isActive).length} active  |  ${MedicineStore.medicines.length} total',
                        style: TextStyle(
                          fontSize: tp.fs(13),
                          color: tp.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => _openForm(),
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0288D1), Color(0xFF00BCD4)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(
                            0xFF0288D1,
                          ).withValues(alpha: 0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // -- Search bar ----------------------------------
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  decoration: BoxDecoration(
                    color: tp.glassColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: tp.glassBorder,
                      width: tp.glassBorderWidth,
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    children: [
                      Icon(
                        Icons.search_rounded,
                        color: tp.textSecondary,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          onChanged: (v) => setState(() => _searchQuery = v),
                          textCapitalization: TextCapitalization.none,
                          style: TextStyle(
                            fontSize: tp.fs(14),
                            color: tp.textPrimary,
                          ),
                          decoration: InputDecoration(
                            hintText: '?? Search medicines...',
                            hintStyle: TextStyle(
                              color: tp.textSecondary,
                              fontSize: tp.fs(14),
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                      if (_searchQuery.isNotEmpty)
                        GestureDetector(
                          onTap: () => setState(() => _searchQuery = ''),
                          child: Icon(
                            Icons.close_rounded,
                            color: tp.textSecondary,
                            size: 18,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // -- Tabs ----------------------------------------
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: TabBar(
                controller: _tabCtrl,
                onTap: (_) => setState(() {}),
                indicator: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0288D1), Color(0xFF00BCD4)],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelColor: Colors.white,
                unselectedLabelColor: tp.textSecondary,
                labelStyle: TextStyle(
                  fontSize: tp.fs(13),
                  fontWeight: FontWeight.w700,
                ),
                unselectedLabelStyle: TextStyle(
                  fontSize: tp.fs(13),
                  fontWeight: FontWeight.w500,
                ),
                tabs: _tabs.map((t) => Tab(text: t, height: 36)).toList(),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // -- Sort row ------------------------------------
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Row(
              children: [
                Icon(Icons.sort_rounded, size: 16, color: tp.textSecondary),
                const SizedBox(width: 6),
                Text(
                  'Sort:',
                  style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _showSortSheet(context, tp),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: tp.glassColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: tp.glassBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _sortOption,
                          style: TextStyle(fontSize: tp.fs(12), fontWeight: FontWeight.w600, color: tp.textPrimary),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: tp.textSecondary),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),


          // -- Medicine list --------------------------------
          Expanded(
            child: meds.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.medication_rounded,
                          size: 64,
                          color: tp.textSecondary.withValues(alpha: 0.3),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _searchQuery.isNotEmpty
                              ? 'No results found'
                               : 'No medicines added yet',
                          style: TextStyle(
                            fontSize: tp.fs(16),
                            color: tp.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 40),
                          child: Text(
                            _searchQuery.isNotEmpty
                                ? 'Try a different search term'
                                : 'Tap the + button to add your first medicine and start tracking your health.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: tp.fs(13),
                              color: tp.textSecondary.withValues(alpha: 0.7),
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : _tabCtrl.index == 2 // Completed tab
                    ? _buildCompletedByMonth(tp, meds)
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                        itemCount: meds.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (ctx, i) => _MedCard(
                          med: meds[i],
                          onEdit: () => _openForm(existing: meds[i]),
                          onDelete: () => _confirmDelete(meds[i]),
                          onToggleActive: () async {
                            final med = meds[i];
                            final nowDone = !med.isDone;
                            final completedAt = nowDone ? DateTime.now().toIso8601String() : '';
                            
                            // Update local state
                            setState(() {
                              med.isDone = nowDone;
                              med.completedAt = completedAt;
                            });
                            
                            try {
                              // Update database - AWAIT to ensure it completes
                              await supabase.from('medicines').update({
                                'is_active': !nowDone,
                                'completed_at': completedAt.isEmpty ? null : completedAt,
                              }).eq('id', med.id);
                              
                              // Only log as taken when marking done, never when reactivating
                              if (nowDone) {
                                final now = DateTime.now();
                                await supabase.from('medicine_logs').insert({
                                  'medicine_id':   med.id,
                                  'medicine_name': med.name,
                                  'dosage':        med.dosage,
                                  'taken_at':      now.toIso8601String(),
                                  'date':          '${now.year}-${now.month.toString().padLeft(2,'0')}-${now.day.toString().padLeft(2,'0')}',
                                  'user_email':    UserDatabase.currentUser?.email.toLowerCase() ?? '',
                                  'status':        'taken',
                                });
                                
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Row(
                                        children: [
                                          const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                                          const SizedBox(width: 10),
                                          Text('${med.name} marked as taken'),
                                        ],
                                      ),
                                      backgroundColor: Colors.green,
                                      duration: const Duration(seconds: 2),
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                  );
                                }
                              }
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Failed to save: $e'),
                                    backgroundColor: Colors.redAccent,
                                    duration: const Duration(seconds: 3),
                                  ),
                                );
                              }
                            }
                            
                            _refresh();
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

// -- Individual medicine card with Edit/Delete -------------

class _MedCard extends StatelessWidget {
  final Medicine med;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggleActive;
  const _MedCard({
    required this.med,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleActive,
  });

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final color = med.color;

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: tp.glassColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: med.isActive
                  ? tp.glassBorder
                  : tp.glassBorder.withValues(alpha: 0.4),
            ),
          ),
          child: Column(
            children: [
              // Main row
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 10, 10),
                child: Row(
                  children: [
                    // Icon / Image
                    Opacity(
                      opacity: med.isActive ? 1.0 : 0.45,
                      child: GestureDetector(
                        onTap: med.imageUrl.isNotEmpty
                            ? () => _openImageViewer(context, url: med.imageUrl)
                            : null,
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: med.imageUrl.isNotEmpty
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Image.network(
                                    med.imageUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) =>
                                        Icon(med.icon, color: color, size: 28),
                                  ),
                                )
                              : Icon(med.icon, color: color, size: 28),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  med.name,
                                  style: TextStyle(
                                    fontSize: tp.fs(15),
                                    fontWeight: FontWeight.bold,
                                    color: tp.textPrimary,
                                    decoration: med.isActive
                                        ? null
                                        : TextDecoration.lineThrough,
                                  ),
                                ),
                              ),
                              if (!med.isActive)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.green.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    'Done',
                                    style: TextStyle(
                                      fontSize: tp.fs(10),
                                      color: Colors.green,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${med.dosage}  |  ${med.type}',
                            style: TextStyle(
                              fontSize: tp.fs(12),
                              color: tp.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            children: [
                              _pill(
                                tp,
                                Icons.access_time_rounded,
                                med.time,
                                color,
                              ),
                              _pill(
                                tp,
                                Icons.repeat_rounded,
                                med.frequency,
                                color,
                              ),
                              if (med.category.isNotEmpty)
                                _pill(
                                  tp,
                                  Icons.category_rounded,
                                  med.category,
                                  color,
                                ),

                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Notes row
              if (med.notes.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 13,
                        color: tp.textSecondary.withValues(alpha: 0.7),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          med.notes,
                          style: TextStyle(
                            fontSize: tp.fs(11),
                            color: tp.textSecondary,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Divider + actions
              Divider(height: 1, thickness: 0.5, color: tp.glassBorder),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Row(
                  children: [
                    // Toggle active
                    _actionBtn(
                      tp,
                      icon: med.isActive
                          ? Icons.check_circle_outline_rounded
                          : Icons.radio_button_unchecked_rounded,
                      label: med.isActive ? 'Done' : 'Undone',
                      color: med.isActive ? Colors.green : tp.textSecondary,
                      onTap: onToggleActive,
                    ),                    Container(width: 1, height: 20, color: tp.glassBorder),
                    // Edit
                    _actionBtn(
                      tp,
                      icon: Icons.edit_rounded,
                      label: 'Edit',
                      color: tp.accentText,
                      onTap: onEdit,
                    ),
                    Container(width: 1, height: 20, color: tp.glassBorder),
                    // Delete
                    _actionBtn(
                      tp,
                      icon: Icons.delete_outline_rounded,
                      label: 'Delete',
                      color: Colors.redAccent,
                      onTap: onDelete,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pill(ThemeProvider tp, IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: tp.fs(10),
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionBtn(
    ThemeProvider tp, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: tp.fs(12),
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

//////////////////////////////////////////////////////////////
// ?? MEDICINE FORM SCREEN (Add / Edit)
//////////////////////////////////////////////////////////////

class MedicineFormScreen extends StatefulWidget {
  final Medicine? existing;
  final String? patientEmailOverride; // when guardian adds med for a patient
  const MedicineFormScreen({super.key, this.existing, this.patientEmailOverride});
  @override
  State<MedicineFormScreen> createState() => _MedicineFormScreenState();
}

class _MedicineFormScreenState extends State<MedicineFormScreen> {
  late final VoidCallback _themeListener;

  final _nameCtrl = TextEditingController();
  final _dosageCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _pillCountCtrl = TextEditingController();

  String _frequency = 'Once daily';
  String? _type;
  String? _category;
  Color _color = const Color(0xFF2196F3);
  IconData _icon = Icons.medication_rounded;
  String? _error;
  bool _loading = false;
  Uint8List? _imageBytes;

  // Scroll-time state
  int _timeHour = 8; // 1?12
  int _timeMinute = 0; // 0?59
  bool _timeIsAm = true;

  // Scroll-date state
  int _startDay = DateTime.now().day;
  int _startMonth = DateTime.now().month;
  int _startYear = DateTime.now().year;
  bool _hasEndDate = false;
  int _endDay = DateTime.now().day;
  int _endMonth = DateTime.now().month;
  int _endYear = DateTime.now().year;

  bool get _isEdit => widget.existing != null;

  static const _frequencies = [
    'Once daily',
    'Twice daily',
    'Three times daily',
    'Every 4 hours',
    'Every 6 hours',
    'Every 8 hours',
    'Weekly',
    'As needed',
  ];
  static const _types = [
    'Tablet',
    'Capsule',
    'Liquid',
    'Injection',
    'Patch',
    'Drops',
    'Inhaler',
    'Other',
  ];
  static const _categories = [
    'General',
    'Antibiotic',
    'Antiviral',
    'Antifungal',
    'Blood Pressure',
    'Diabetes',
    'Cholesterol',
    'Pain Relief',
    'Vitamin / Supplement',
    'Allergy',
    'Mental Health',
    'Thyroid',
    'Heart',
    'Respiratory',
    'Digestive',
    'Other',
  ];
  static const _monthNames = [
    '',
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  // -- Auto-detect type & category from name ----------------
  static const _nameMap = {
    // Antibiotics
    'amoxicillin': ['Capsule', 'Antibiotic'],
    'azithromycin': ['Tablet', 'Antibiotic'],
    'ciprofloxacin': ['Tablet', 'Antibiotic'],
    'doxycycline': ['Capsule', 'Antibiotic'],
    'penicillin': ['Tablet', 'Antibiotic'],
    'clindamycin': ['Capsule', 'Antibiotic'],
    // Diabetes
    'metformin': ['Tablet', 'Diabetes'],
    'insulin': ['Injection', 'Diabetes'],
    'glipizide': ['Tablet', 'Diabetes'],
    'januvia': ['Tablet', 'Diabetes'],
    // Blood Pressure
    'lisinopril': ['Tablet', 'Blood Pressure'],
    'amlodipine': ['Tablet', 'Blood Pressure'],
    'losartan': ['Tablet', 'Blood Pressure'],
    'atenolol': ['Tablet', 'Blood Pressure'],
    'valsartan': ['Tablet', 'Blood Pressure'],
    // Cholesterol
    'atorvastatin': ['Tablet', 'Cholesterol'],
    'simvastatin': ['Tablet', 'Cholesterol'],
    'rosuvastatin': ['Tablet', 'Cholesterol'],
    // Pain Relief
    'ibuprofen': ['Tablet', 'Pain Relief'],
    'paracetamol': ['Tablet', 'Pain Relief'],
    'acetaminophen': ['Tablet', 'Pain Relief'],
    'aspirin': ['Tablet', 'Pain Relief'],
    'naproxen': ['Tablet', 'Pain Relief'],
    'celecoxib': ['Capsule', 'Pain Relief'],
    // Heart
    'digoxin': ['Tablet', 'Heart'],
    'warfarin': ['Tablet', 'Heart'],
    'clopidogrel': ['Tablet', 'Heart'],
    // Vitamins
    'vitamin': ['Tablet', 'Vitamin / Supplement'],
    'multivitamin': ['Tablet', 'Vitamin / Supplement'],
    'calcium': ['Tablet', 'Vitamin / Supplement'],
    'iron': ['Tablet', 'Vitamin / Supplement'],
    'omega': ['Capsule', 'Vitamin / Supplement'],
    'zinc': ['Tablet', 'Vitamin / Supplement'],
    // Allergy
    'cetirizine': ['Tablet', 'Allergy'],
    'loratadine': ['Tablet', 'Allergy'],
    'fexofenadine': ['Tablet', 'Allergy'],
    'diphenhydramine': ['Tablet', 'Allergy'],
    // Mental Health
    'sertraline': ['Tablet', 'Mental Health'],
    'fluoxetine': ['Capsule', 'Mental Health'],
    'escitalopram': ['Tablet', 'Mental Health'],
    'alprazolam': ['Tablet', 'Mental Health'],
    // Respiratory
    'salbutamol': ['Inhaler', 'Respiratory'],
    'albuterol': ['Inhaler', 'Respiratory'],
    'fluticasone': ['Inhaler', 'Respiratory'],
    'montelukast': ['Tablet', 'Respiratory'],
    // Thyroid
    'levothyroxine': ['Tablet', 'Thyroid'],
    'synthroid': ['Tablet', 'Thyroid'],
    // Digestive
    'omeprazole': ['Capsule', 'Digestive'],
    'lansoprazole': ['Capsule', 'Digestive'],
    'ranitidine': ['Tablet', 'Digestive'],
    'loperamide': ['Capsule', 'Digestive'],
    // Antiviral
    'acyclovir': ['Tablet', 'Antiviral'],
    'oseltamivir': ['Capsule', 'Antiviral'],
    // Antifungal
    'fluconazole': ['Capsule', 'Antifungal'],
    'clotrimazole': ['Tablet', 'Antifungal'],
  };

  void _autoDetect(String name) {
    final lower = name.toLowerCase().trim();
    for (final entry in _nameMap.entries) {
      if (lower.contains(entry.key)) {
        setState(() {
          _type = entry.value[0];
          _category = entry.value[1];
        });
        return;
      }
    }
  }

  String get _timeString {
    final h = _timeHour; // no leading zero: 8, not 08
    final m = _timeMinute.toString().padLeft(2, '0');
    final period = _timeIsAm ? 'AM' : 'PM';
    return '$h:$m $period';
  }

  String get _startDateString =>
      '$_startYear-${_startMonth.toString().padLeft(2, '0')}-${_startDay.toString().padLeft(2, '0')}';
  String get _endDateString =>
      '$_endYear-${_endMonth.toString().padLeft(2, '0')}-${_endDay.toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    _themeListener = () {
      if (mounted) setState(() {});
    };
    themeProvider.addListener(_themeListener);
    _nameCtrl.addListener(() => _autoDetect(_nameCtrl.text));
    final m = widget.existing;
    if (m != null) {
      _nameCtrl.text = m.name;
      // Strip trailing 'mg' (case-insensitive) so the integer field shows only the number
      final rawDosage = m.dosage.trim();
      final dosageNum = rawDosage.toLowerCase().endsWith('mg')
          ? rawDosage.substring(0, rawDosage.length - 2).trim()
          : rawDosage;
      _dosageCtrl.text = dosageNum;
      _notesCtrl.text = m.notes;
      _frequency = m.frequency;
      _type = m.type.isNotEmpty ? m.type : null;
      _category = m.category.isNotEmpty ? m.category : null;
      _color = m.color;
      _icon = m.icon;
      // Parse time
      final tp2 = m.time.split(' ');
      if (tp2.length == 2) {
        final parts = tp2[0].split(':');
        _timeHour = int.tryParse(parts[0]) ?? 8;
        _timeMinute = int.tryParse(parts[1]) ?? 0;
        _timeIsAm = tp2[1] == 'AM';
      }
      // Parse start date
      final sd = m.startDate.split('-');
      if (sd.length == 3) {
        _startYear = int.tryParse(sd[0]) ?? _startYear;
        _startMonth = int.tryParse(sd[1]) ?? _startMonth;
        _startDay = int.tryParse(sd[2]) ?? _startDay;
      }
      // Parse end date
      if (m.endDate.isNotEmpty) {
        _hasEndDate = true;
        final ed = m.endDate.split('-');
        if (ed.length == 3) {
          _endYear = int.tryParse(ed[0]) ?? _endYear;
          _endMonth = int.tryParse(ed[1]) ?? _endMonth;
          _endDay = int.tryParse(ed[2]) ?? _endDay;
        }
      }
    }
  }

  @override
  void dispose() {
    themeProvider.removeListener(_themeListener);
    _nameCtrl.dispose();
    _dosageCtrl.dispose();
    _notesCtrl.dispose();
    _pillCountCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final tp = themeProvider;
    final result = await showModalBottomSheet<Object>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        decoration: BoxDecoration(
          color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: tp.textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Medicine Photo',
              style: TextStyle(
                fontSize: tp.fs(16),
                fontWeight: FontWeight.bold,
                color: tp.textPrimary,
              ),
            ),
            const SizedBox(height: 20),
            if (_imageBytes != null)
              ListTile(
                leading: Container(width: 40, height: 40, decoration: BoxDecoration(color: Colors.blueAccent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.visibility_rounded, color: Colors.blueAccent)),
                title: Text('View Photo', style: TextStyle(color: tp.textPrimary, fontWeight: FontWeight.w500)),
                onTap: () => Navigator.pop(sheetCtx, 'view'),
              ),
            Row(
              children: [
                Expanded(
                  child: _imageBtn(
                    tp,
                    Icons.camera_alt_rounded,
                    'Camera',
                    const Color(0xFF0288D1),
                    () => Navigator.pop(sheetCtx, ImageSource.camera),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _imageBtn(
                    tp,
                    Icons.photo_library_rounded,
                    'Gallery',
                    Colors.purple,
                    () => Navigator.pop(sheetCtx, ImageSource.gallery),
                  ),
                ),
              ],
            ),
            if (_imageBytes != null) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.pop(sheetCtx, -1),
                  icon: const Icon(Icons.delete_rounded, color: Colors.redAccent, size: 18),
                  label: const Text('Remove Photo', style: TextStyle(color: Colors.redAccent)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.redAccent),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    if (result == null) return;

    if (result == 'view') {
      _openImageViewer(context, bytes: _imageBytes);
      return;
    }

    if (result == -1) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (_) {
          final tp = themeProvider;
          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 60, height: 60,
                    decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.10), shape: BoxShape.circle),
                    child: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 28),
                  ),
                  const SizedBox(height: 16),
                  Text('Remove Medicine Photo?', style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary)),
                  const SizedBox(height: 10),
                  Text('Are you sure you want to remove this photo?', textAlign: TextAlign.center, style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5)),
                  const SizedBox(height: 24),
                  Row(children: [
                    Expanded(child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(foregroundColor: tp.textSecondary, side: BorderSide(color: tp.textSecondary.withValues(alpha: 0.3)), padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      child: Text('Cancel', style: TextStyle(fontSize: tp.fs(14))),
                    )),
                    const SizedBox(width: 12),
                    Expanded(child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
                      child: Text('Remove', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700)),
                    )),
                  ]),
                ],
              ),
            ),
          );
        },
      );
      if (confirmed != true) return;
      setState(() => _imageBytes = null);
      return;
    }

    await _loadImage(result as ImageSource);
  }

  Widget _imageBtn(
    ThemeProvider tp,
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: tp.fs(13),
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadImage(ImageSource imageSource) async {
    bool granted = false;
    if (imageSource == ImageSource.camera) {
      final status = await Permission.camera.request();
      granted = status.isGranted;
      if (!granted && status.isPermanentlyDenied && mounted) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Permission Required'),
            content: const Text('Camera access is required. Please enable it in Settings.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              TextButton(onPressed: () { openAppSettings(); Navigator.pop(context); }, child: const Text('Open Settings')),
            ],
          ),
        );
      }
    } else {
      // Try photos permission (Android 13+), fall back to storage (Android =12)
      var status = await Permission.photos.request();
      if (status.isGranted || status.isLimited) {
        granted = true;
      } else {
        status = await Permission.storage.request();
        granted = status.isGranted || status.isLimited;
      }
      if (!granted && mounted) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Permission Required'),
            content: const Text('Gallery access is required. Please enable it in Settings.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              TextButton(onPressed: () { openAppSettings(); Navigator.pop(context); }, child: const Text('Open Settings')),
            ],
          ),
        );
      }
    }
    if (!granted) return;
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: imageSource, imageQuality: 80, maxWidth: 512);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (mounted) setState(() => _imageBytes = bytes);
  }

  void _showScrollPicker({
    required String title,
    required List<String> options,
    required String selected,
    required ValueChanged<String> onSelect,
  }) {
    final tp = themeProvider;
    final initIdx = options.indexOf(selected).clamp(0, options.length - 1);
    final ctrl = FixedExtentScrollController(initialItem: initIdx);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        height: 340,
        decoration: BoxDecoration(
          color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Column(
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: tp.textSecondary.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: tp.fs(16),
                      fontWeight: FontWeight.bold,
                      color: tp.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListWheelScrollView.useDelegate(
                controller: ctrl,
                itemExtent: 48,
                diameterRatio: 1.6,
                perspective: 0.003,
                physics: const FixedExtentScrollPhysics(),
                onSelectedItemChanged: (i) => onSelect(options[i]),
                childDelegate: ListWheelChildBuilderDelegate(
                  childCount: options.length,
                  builder: (_, i) => StatefulBuilder(
                    builder: (ctx, _) => Center(
                      child: Text(
                        options[i],
                        style: TextStyle(
                          fontSize: tp.fs(15),
                          color: tp.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0288D1),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'Done',
                  style: TextStyle(
                    fontSize: tp.fs(15),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTimePicker() {
    final tp = themeProvider;
    int tempHour = _timeHour, tempMinute = _timeMinute;
    bool tempAm = _timeIsAm;

    final hourCtrl = FixedExtentScrollController(initialItem: tempHour - 1);
    final minCtrl = FixedExtentScrollController(initialItem: tempMinute);
    final periodCtrl = FixedExtentScrollController(initialItem: tempAm ? 0 : 1);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheet) => Container(
          decoration: BoxDecoration(
            color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: tp.textSecondary.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Reminder Time',
                style: TextStyle(
                  fontSize: tp.fs(16),
                  fontWeight: FontWeight.bold,
                  color: tp.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 180,
                child: Row(
                  children: [
                    // Hour (1?12)
                    Expanded(
                      child: _wheelColumn(
                        tp,
                        ctrl: hourCtrl,
                        count: 12,
                        label: (i) => (i + 1).toString().padLeft(2, '0'),
                        onChanged: (i) => setSheet(() => tempHour = i + 1),
                      ),
                    ),
                    Text(
                      ':',
                      style: TextStyle(
                        fontSize: tp.fs(22),
                        fontWeight: FontWeight.bold,
                        color: tp.textPrimary,
                      ),
                    ),
                    // Minute (00?59)
                    Expanded(
                      child: _wheelColumn(
                        tp,
                        ctrl: minCtrl,
                        count: 60,
                        label: (i) => i.toString().padLeft(2, '0'),
                        onChanged: (i) => setSheet(() => tempMinute = i),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // AM / PM
                    Expanded(
                      child: _wheelColumn(
                        tp,
                        ctrl: periodCtrl,
                        count: 2,
                        label: (i) => i == 0 ? 'AM' : 'PM',
                        onChanged: (i) => setSheet(() => tempAm = i == 0),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _timeHour = tempHour;
                    _timeMinute = tempMinute;
                    _timeIsAm = tempAm;
                  });
                  Navigator.pop(ctx);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0288D1),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'Done',
                  style: TextStyle(
                    fontSize: tp.fs(15),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDatePicker(bool isStart) {
    final tp = themeProvider;
    final now = DateTime.now();
    int tempDay = isStart ? _startDay : _endDay;
    int tempMonth = isStart ? _startMonth : _endMonth;
    int tempYear = isStart ? _startYear : _endYear;

    int daysInMonth(int y, int m) => DateTime(y, m + 1, 0).day;

    final yearList = List.generate(11, (i) => now.year + i - 1);

    final dayCtrl = FixedExtentScrollController(initialItem: tempDay - 1);
    final monthCtrl = FixedExtentScrollController(initialItem: tempMonth - 1);
    final yearCtrl = FixedExtentScrollController(
      initialItem: yearList.indexOf(tempYear).clamp(0, yearList.length - 1),
    );

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheet) => Container(
          decoration: BoxDecoration(
            color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: tp.textSecondary.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                isStart ? 'Start Date' : 'End Date',
                style: TextStyle(
                  fontSize: tp.fs(16),
                  fontWeight: FontWeight.bold,
                  color: tp.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 180,
                child: Row(
                  children: [
                    // Month
                    Expanded(
                      flex: 3,
                      child: _wheelColumn(
                        tp,
                        ctrl: monthCtrl,
                        count: 12,
                        label: (i) => _monthNames[i + 1],
                        onChanged: (i) => setSheet(() {
                          tempMonth = i + 1;
                          final maxDay = daysInMonth(tempYear, tempMonth);
                          if (tempDay > maxDay) tempDay = maxDay;
                        }),
                      ),
                    ),
                    // Day
                    Expanded(
                      flex: 2,
                      child: _wheelColumn(
                        tp,
                        ctrl: dayCtrl,
                        count: daysInMonth(tempYear, tempMonth),
                        label: (i) => (i + 1).toString().padLeft(2, '0'),
                        onChanged: (i) => setSheet(() => tempDay = i + 1),
                      ),
                    ),
                    // Year
                    Expanded(
                      flex: 3,
                      child: _wheelColumn(
                        tp,
                        ctrl: yearCtrl,
                        count: yearList.length,
                        label: (i) => yearList[i].toString(),
                        onChanged: (i) => setSheet(() {
                          tempYear = yearList[i];
                          final maxDay = daysInMonth(tempYear, tempMonth);
                          if (tempDay > maxDay) tempDay = maxDay;
                        }),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    if (isStart) {
                      _startDay = tempDay;
                      _startMonth = tempMonth;
                      _startYear = tempYear;
                    } else {
                      _endDay = tempDay;
                      _endMonth = tempMonth;
                      _endYear = tempYear;
                    }
                  });
                  Navigator.pop(ctx);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0288D1),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'Done',
                  style: TextStyle(
                    fontSize: tp.fs(15),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _wheelColumn(
    ThemeProvider tp, {
    required FixedExtentScrollController ctrl,
    required int count,
    required String Function(int) label,
    required ValueChanged<int> onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: tp.isDark
            ? Colors.white.withValues(alpha: 0.05)
            : const Color(0xFFE8F1FB),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListWheelScrollView.useDelegate(
        controller: ctrl,
        itemExtent: 44,
        diameterRatio: 1.4,
        perspective: 0.003,
        physics: const FixedExtentScrollPhysics(),
        onSelectedItemChanged: onChanged,
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: count,
          builder: (_, i) => Center(
            child: Text(
              label(i),
              style: TextStyle(
                fontSize: tp.fs(16),
                color: tp.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pickerRow(
    ThemeProvider tp,
    String label,
    String value,
    VoidCallback onTap,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: tp.fs(12),
            fontWeight: FontWeight.w600,
            color: tp.textSecondary,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: tp.isDark
                  ? const Color(0xFF0D2040)
                  : const Color(0xFFE8F1FB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: tp.glassBorder,
                width: tp.glassBorderWidth,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: tp.fs(14),
                      color: tp.textPrimary,
                    ),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: tp.textSecondary,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Future<void> _save() async {
    setState(() {
      _error = null;
      _loading = true;
    });

    if (_nameCtrl.text.trim().isEmpty) {
      setState(() { _error = 'Medicine name is required.'; _loading = false; });
      return;
    }
    if (_dosageCtrl.text.trim().isEmpty) {
      setState(() { _error = 'Dosage is required.'; _loading = false; });
      return;
    }
    final dosageInt = int.tryParse(_dosageCtrl.text.trim());
    if (dosageInt == null || dosageInt <= 0) {
      setState(() { _error = 'Dosage must be a whole number (e.g. 500).'; _loading = false; });
      return;
    }

    final m = Medicine(
      id: _isEdit ? widget.existing!.id : MedicineStore.generateId(),
      name: _nameCtrl.text.trim(),
      dosage: '${dosageInt}mg',
      frequency: _frequency,
      time: _timeString,
      startDate: _startDateString,
      endDate: _hasEndDate ? _endDateString : '',
      notes: _notesCtrl.text.trim(),
      type: _type ?? '',
      category: _category ?? '',
      color: _color,
      icon: _icon,
      pillCount: int.tryParse(_pillCountCtrl.text.trim()) ?? 0,
      userEmail: _isEdit ? widget.existing!.userEmail : (widget.patientEmailOverride ?? UserDatabase.currentUser?.email.toLowerCase() ?? ''),
    );

    try {
      if (_isEdit) {
        MedicineStore.update(m);
        await supabase
            .from('medicines')
            .update(m.toMap())
            .eq('id', m.id);
      } else {
        final map = m.toMap();
        // Use patientEmailOverride if guardian is adding for a patient
        map['user_email'] = widget.patientEmailOverride
            ?? UserDatabase.currentUser?.email.toLowerCase()
            ?? '';
        await supabase.from('medicines').insert(map);
        MedicineStore.add(m);
      }
      // Upload medicine image if picked
      if (_imageBytes != null) {
        try {
          final fileName = '${m.id}.jpg';
          await supabase.storage.from('medicine_images').uploadBinary(
            fileName, _imageBytes!,
            fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'),
          );
          final imgUrl = supabase.storage.from('medicine_images').getPublicUrl(fileName);
          await supabase.from('medicines').update({'image_url': imgUrl}).eq('id', m.id);
          m.imageUrl = imgUrl;
          // Update local store with imageUrl
          MedicineStore.update(m);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Image uploaded successfully'), backgroundColor: Colors.green, duration: Duration(seconds: 2)),
            );
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Image upload failed: $e'), backgroundColor: Colors.redAccent),
            );
          }
        }
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;

    Widget field(
      String label,
      TextEditingController ctrl, {
      String? hint,
      int maxLines = 1,
      TextInputType? keyboard,
      TextCapitalization textCapitalization = TextCapitalization.words,
      List<TextInputFormatter>? inputFormatters,
      Widget? suffix,
      ValueChanged<String>? onChanged,
    }) {
      List<TextInputFormatter> formatters = inputFormatters ?? [];
      if (inputFormatters == null) {
        if (textCapitalization == TextCapitalization.words) {
          formatters = [CapitalizeWordsFormatter()];
        } else if (textCapitalization == TextCapitalization.sentences) {
          formatters = [CapitalizeSentencesFormatter()];
        }
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: tp.fs(12),
              fontWeight: FontWeight.w600,
              color: tp.textSecondary,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: ctrl,
            maxLines: maxLines,
            keyboardType: keyboard,
            textCapitalization: textCapitalization,
            inputFormatters: formatters,
            onChanged: onChanged,
            style: TextStyle(fontSize: tp.fs(14), color: tp.textPrimary),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                color: tp.textSecondary.withValues(alpha: 0.6),
                fontSize: tp.fs(14),
              ),
              suffixIcon: suffix != null
                  ? Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Align(widthFactor: 1.0, heightFactor: 1.0, child: suffix),
                    )
                  : null,
              filled: true,
              fillColor: tp.isDark
                  ? const Color(0xFF0D2040)
                  : const Color(0xFFE8F1FB),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: tp.glassBorder,
                  width: tp.glassBorderWidth,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: tp.glassBorder,
                  width: tp.glassBorderWidth,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFF0288D1),
                  width: 2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      extendBody: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: tp.textPrimary),
        title: Text(
          _isEdit ? 'Edit Medicine' : 'Add Medicine',
          style: TextStyle(
            color: tp.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: tp.fs(18),
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          Positioned.fill(child: _buildBackground()),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // -- Appearance ---------------------
                        Text(
                          'Appearance',
                          style: TextStyle(
                            fontSize: tp.fs(12),
                            fontWeight: FontWeight.w600,
                            color: tp.textSecondary,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: tp.glassColor,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: tp.glassBorder,
                                  width: tp.glassBorderWidth,
                                ),
                              ),
                              child: Column(
                                children: [
                                  // Preview + photo
                                  Row(
                                    children: [
                                      GestureDetector(
                                        onTap: _pickImage,
                                        child: Stack(
                                          children: [
                                            Container(
                                              width: 64,
                                              height: 64,
                                              decoration: BoxDecoration(
                                                color: _color.withValues(alpha: 0.15),
                                                borderRadius: BorderRadius.circular(16),
                                                border: Border.all(
                                                  color: _color.withValues(alpha: 0.4),
                                                  width: 1.5,
                                                ),
                                              ),
                                              child: _imageBytes != null
                                                  ? ClipRRect(
                                                      borderRadius: BorderRadius.circular(14),
                                                      child: Image.memory(_imageBytes!, fit: BoxFit.cover),
                                                    )
                                                  : Icon(_icon, color: _color, size: 32),
                                            ),
                                            Positioned(
                                              right: 0,
                                              bottom: 0,
                                              child: Container(
                                                width: 22,
                                                height: 22,
                                                decoration: BoxDecoration(
                                                  color: const Color(
                                                    0xFF0288D1,
                                                  ),
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: Colors.white,
                                                    width: 1.5,
                                                  ),
                                                ),
                                                child: const Icon(
                                                  Icons.camera_alt_rounded,
                                                  color: Colors.white,
                                                  size: 12,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              _nameCtrl.text.isEmpty
                                                  ? 'Medicine Preview'
                                                  : _nameCtrl.text,
                                              style: TextStyle(
                                                fontSize: tp.fs(14),
                                                fontWeight: FontWeight.bold,
                                                color: tp.textPrimary,
                                              ),
                                            ),
                                            Text(
                                              _dosageCtrl.text.isEmpty
                                                  ? 'Dosage'
                                                  : '${_dosageCtrl.text}mg',
                                              style: TextStyle(
                                                fontSize: tp.fs(12),
                                                color: tp.textSecondary,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                if (_type != null)
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 2,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: _color.withValues(
                                                      alpha: 0.12,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          8,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    _type!,
                                                    style: TextStyle(
                                                      fontSize: tp.fs(10),
                                                      color: _color,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ),
                                                if (_type != null) const SizedBox(width: 6),
                                                if (_category != null)
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 2,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: Colors.teal
                                                        .withValues(
                                                          alpha: 0.12,
                                                        ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          8,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    _category!,
                                                    style: TextStyle(
                                                      fontSize: tp.fs(10),
                                                      color: Colors.teal,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  // Color palette
                                  Text(
                                    'Color',
                                    style: TextStyle(
                                      fontSize: tp.fs(11),
                                      color: tp.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    children: MedicineStore.palette.map((c) {
                                      final sel =
                                          c.toARGB32() == _color.toARGB32();
                                      return GestureDetector(
                                        onTap: () => setState(() => _color = c),
                                        child: Container(
                                          width: 30,
                                          height: 30,
                                          decoration: BoxDecoration(
                                            color: c,
                                            shape: BoxShape.circle,
                                            border: sel
                                                ? Border.all(
                                                    color: tp.textPrimary,
                                                    width: 2.5,
                                                  )
                                                : null,
                                            boxShadow: sel
                                                ? [
                                                    BoxShadow(
                                                      color: c.withValues(
                                                        alpha: 0.5,
                                                      ),
                                                      blurRadius: 6,
                                                    ),
                                                  ]
                                                : null,
                                          ),
                                          child: sel
                                              ? const Icon(
                                                  Icons.check_rounded,
                                                  color: Colors.white,
                                                  size: 16,
                                                )
                                              : null,
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                  const SizedBox(height: 14),
                                  // Icon picker
                                  Text(
                                    'Icon',
                                    style: TextStyle(
                                      fontSize: tp.fs(11),
                                      color: tp.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    children: MedicineStore.icons.map((ic) {
                                      final sel = ic == _icon;
                                      return GestureDetector(
                                        onTap: () => setState(() => _icon = ic),
                                        child: Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            color: sel
                                                ? _color.withValues(alpha: 0.20)
                                                : tp.inputFill,
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            border: sel
                                                ? Border.all(
                                                    color: _color,
                                                    width: 1.5,
                                                  )
                                                : null,
                                          ),
                                          child: Icon(
                                            ic,
                                            color: sel
                                                ? _color
                                                : tp.textSecondary,
                                            size: 20,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // -- Basic info ---------------------
                        field(
                          'MEDICINE NAME',
                          _nameCtrl,
                          hint: 'e.g. Amoxicillin',
                          onChanged: (_) => setState(() {}),
                        ),
                        field(
                          'DOSAGE (mg)',
                          _dosageCtrl,
                          hint: 'e.g. 500',
                          keyboard: TextInputType.number,
                          textCapitalization: TextCapitalization.none,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          suffix: Text('mg', style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, fontWeight: FontWeight.w500)),
                          onChanged: (_) => setState(() {}),
                        ),
                        // Auto-detected fields (read-only display)
                        Row(
                          children: [
                            Expanded(
                              child: _pickerRow(
                                tp,
                                'MEDICINE TYPE (optional)',
                                _type ?? '� Not set',
                                () => _showScrollPicker(
                                  title: 'Medicine Type',
                                  options: ['� Not set', ..._types],
                                  selected: _type ?? '� Not set',
                                  onSelect: (v) => setState(() => _type = v == '� Not set' ? null : v),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _pickerRow(
                                tp,
                                'CATEGORY (optional)',
                                _category ?? '� Not set',
                                () => _showScrollPicker(
                                  title: 'Category',
                                  options: ['� Not set', ..._categories],
                                  selected: _category ?? '� Not set',
                                  onSelect: (v) => setState(() => _category = v == '� Not set' ? null : v),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Row(
                            children: [
                              Icon(
                                Icons.auto_awesome_rounded,
                                size: 12,
                                color: Colors.amber,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Auto-detected from medicine name. Tap to change.',
                                style: TextStyle(
                                  fontSize: tp.fs(10),
                                  color: tp.textSecondary,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // -- Schedule -----------------------
                        Text(
                          'SCHEDULE',
                          style: TextStyle(
                            fontSize: tp.fs(11),
                            fontWeight: FontWeight.w700,
                            color: tp.sectionLabel,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const SizedBox(height: 12),

                        _pickerRow(
                          tp,
                          'FREQUENCY',
                          _frequency,
                          () => _showScrollPicker(
                            title: 'Frequency',
                            options: _frequencies,
                            selected: _frequency,
                            onSelect: (v) => setState(() => _frequency = v),
                          ),
                        ),

                        // Reminder time scroll
                        _pickerRow(
                          tp,
                          'REMINDER TIME',
                          _timeString,
                          () => _showTimePicker(),
                        ),

                        // Start date scroll
                        _pickerRow(
                          tp,
                          'START DATE',
                          '${_monthNames[_startMonth]} $_startDay, $_startYear',
                          () => _showDatePicker(true),
                        ),

                        // End date
                        Row(
                          children: [
                            Checkbox(
                              value: _hasEndDate,
                              activeColor: const Color(0xFF0288D1),
                              onChanged: (v) =>
                                  setState(() => _hasEndDate = v ?? false),
                            ),
                            Text(
                              'Set end date',
                              style: TextStyle(
                                fontSize: tp.fs(13),
                                color: tp.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        if (_hasEndDate) ...[
                          const SizedBox(height: 8),
                          _pickerRow(
                            tp,
                            'END DATE',
                            '${_monthNames[_endMonth]} $_endDay, $_endYear',
                            () => _showDatePicker(false),
                          ),
                        ],

                        // -- Notes --------------------------
                        const SizedBox(height: 4),
                        Text(
                          'NOTES & INSTRUCTIONS',
                          style: TextStyle(
                            fontSize: tp.fs(11),
                            fontWeight: FontWeight.w700,
                            color: tp.sectionLabel,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const SizedBox(height: 12),
                        field(
                          'NOTES',
                          _notesCtrl,
                          hint: 'e.g. Take after meal, Avoid alcohol?',
                          maxLines: 3,
                          textCapitalization: TextCapitalization.sentences,
                        ),

                        if (_error != null)
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: tp.errorBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: tp.errorBorder),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.error_outline_rounded,
                                  color: Colors.redAccent,
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _error!,
                                    style: TextStyle(
                                      fontSize: tp.fs(13),
                                      color: Colors.redAccent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),

                // -- Save button ----------------------------
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _loading ? null : _save,
                      icon: _loading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Icon(
                              _isEdit ? Icons.save_rounded : Icons.add_rounded,
                              size: 20,
                            ),
                      label: Text(
                        _loading
                            ? 'Saving..'
                            : _isEdit ? 'Save Changes' : 'Add Medicine',
                        style: TextStyle(
                          fontSize: tp.fs(16),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0288D1),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                    ),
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

//////////////////////////////////////////////////////////////
// ?? SHARED HELPERS
//////////////////////////////////////////////////////////////

const List<Map<String, dynamic>> kCountries = [
  {'flag': 'PH', 'code': '+63', 'name': 'Philippines', 'digits': 10},
  {'flag': 'US', 'code': '+1',  'name': 'United States', 'digits': 10},
  {'flag': 'GB', 'code': '+44', 'name': 'United Kingdom', 'digits': 10},
  {'flag': 'JP', 'code': '+81', 'name': 'Japan', 'digits': 10},
  {'flag': 'KR', 'code': '+82', 'name': 'South Korea', 'digits': 9},
  {'flag': 'SG', 'code': '+65', 'name': 'Singapore', 'digits': 8},
  {'flag': 'MY', 'code': '+60', 'name': 'Malaysia', 'digits': 9},
  {'flag': 'ID', 'code': '+62', 'name': 'Indonesia', 'digits': 10},
  {'flag': 'AU', 'code': '+61', 'name': 'Australia', 'digits': 9},
  {'flag': 'CA', 'code': '+1',  'name': 'Canada', 'digits': 10},
  {'flag': 'IN', 'code': '+91', 'name': 'India', 'digits': 11},
  {'flag': 'CN', 'code': '+86', 'name': 'China', 'digits': 11},
];

Widget _buildPasswordStrength(String password) {
  final checks = [
    {'label': '8+ characters', 'pass': password.length >= 8},
    {'label': 'Uppercase (A-Z)', 'pass': password.contains(RegExp(r'[A-Z]'))},
    {'label': 'Lowercase (a-z)', 'pass': password.contains(RegExp(r'[a-z]'))},
    {'label': 'Number (0-9)', 'pass': password.contains(RegExp(r'[0-9]'))},
  ];
  final passedCount = checks.where((c) => c['pass'] as bool).length;
  final barColor = passedCount <= 1
      ? Colors.redAccent
      : passedCount == 2
      ? Colors.orange
      : passedCount == 3
      ? Colors.amber
      : Colors.green;
  final strengthLabel = passedCount <= 1
      ? 'Weak'
      : passedCount == 2
      ? 'Fair'
      : passedCount == 3
      ? 'Good'
      : 'Strong';

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: List.generate(4, (i) {
          return Expanded(
            child: Container(
              margin: EdgeInsets.only(right: i < 3 ? 4 : 0),
              height: 4,
              decoration: BoxDecoration(
                color: i < passedCount
                    ? barColor
                    : Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          );
        }),
      ),
      const SizedBox(height: 6),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Password strength: $strengthLabel',
            style: TextStyle(
              fontSize: 12,
              color: barColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      const SizedBox(height: 6),
      ...checks.map((c) {
        final ok = c['pass'] as bool;
        return Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Row(
            children: [
              Icon(
                ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                size: 14,
                color: ok ? Colors.green : Colors.grey,
              ),
              const SizedBox(width: 6),
              Text(
                c['label'] as String,
                style: TextStyle(
                  fontSize: 12,
                  color: ok ? Colors.green : themeProvider.textSecondary,
                ),
              ),
            ],
          ),
        );
      }),
    ],
  );
}

bool _isStrongPassword(String p) {
  return p.length >= 8 &&
      p.contains(RegExp(r'[A-Z]')) &&
      p.contains(RegExp(r'[a-z]')) &&
      p.contains(RegExp(r'[0-9]'));
}

bool _isValidPhWithCode(String rawNumber, String dialCode) {
  final digits = rawNumber.replaceAll(RegExp(r'\D'), '');
  if (dialCode == '+63') {
    return (digits.length == 10 && digits.startsWith('9')) ||
        (digits.length == 11 && digits.startsWith('09'));
  }
  return digits.length >= 7 && digits.length <= 15;
}

class _PhoneFieldWidget extends StatelessWidget {
  final TextEditingController controller;
  final String countryCode;
  final ValueChanged<String> onCountryChanged;
  final ValueChanged<String>? onChanged;
  const _PhoneFieldWidget({
    required this.controller,
    required this.countryCode,
    required this.onCountryChanged,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final country = kCountries.firstWhere(
      (c) => c['code'] == countryCode,
      orElse: () => kCountries[0],
    );
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: tp.inputFill,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => pickCountry(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3), decoration: BoxDecoration(color: const Color(0xFF0288D1).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6)), child: Text(country['flag'] as String, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0288D1), letterSpacing: 0.5))),



                  const SizedBox(width: 4),
                  Text(
                    countryCode,
                    style: TextStyle(
                      color: tp.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Icon(Icons.arrow_drop_down, color: tp.iconColor, size: 18),
                ],
              ),
            ),
          ),
          Container(
            width: 1,
            height: 28,
            color: tp.textSecondary.withValues(alpha: 0.3),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.phone,
              maxLength: country['digits'] as int,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: onChanged,
              style: TextStyle(color: tp.textPrimary),
              decoration: InputDecoration(
                hintText: countryCode == '+63'
                    ? '9XX XXX XXXX'
                    : 'Phone number',
                hintStyle: TextStyle(color: tp.textSecondary),
                border: InputBorder.none,
                counterText: '',
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void pickCountry(BuildContext context) {
    final tp = themeProvider;
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Select Country",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: tp.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              ...(kCountries.map(
                (c) => ListTile(
                  dense: true,
                  leading: Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3), decoration: BoxDecoration(color: const Color(0xFF0288D1).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6)), child: Text(c['flag'] as String, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0288D1), letterSpacing: 0.5))),



                  title: Text(
                    c['name'] as String,
                    style: TextStyle(color: tp.textPrimary, fontSize: 14),
                  ),
                  trailing: Text(
                    c['code'] as String,
                    style: TextStyle(color: tp.textSecondary, fontSize: 13),
                  ),
                  selected: c['code'] == countryCode,
                  selectedColor: const Color(0xFF0096C7),
                  onTap: () {
                    onCountryChanged(c['code'] as String);
                    Navigator.pop(context);
                  },
                ),
              )),
            ],
          ),
        ),
      ),
    );
  }
}

// -- Full-screen zoomable image viewer ------------------------
void _openImageViewer(BuildContext context, {Uint8List? bytes, String? url}) {
  assert(bytes != null || url != null);
  Navigator.push(
    context,
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _ImageViewerScreen(bytes: bytes, url: url),
    ),
  );
}

class _ImageViewerScreen extends StatefulWidget {
  final Uint8List? bytes;
  final String? url;
  const _ImageViewerScreen({this.bytes, this.url});
  @override
  State<_ImageViewerScreen> createState() => _ImageViewerScreenState();
}

class _ImageViewerScreenState extends State<_ImageViewerScreen> {
  final TransformationController _ctrl = TransformationController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget img;
    if (widget.bytes != null) {
      img = Image.memory(widget.bytes!, fit: BoxFit.contain);
    } else {
      img = Image.network(
        widget.url!,
        fit: BoxFit.contain,
        loadingBuilder: (_, child, progress) => progress == null
            ? child
            : const Center(child: CircularProgressIndicator(color: Colors.white)),
        errorBuilder: (_, _, _) => const Icon(Icons.broken_image_rounded, color: Colors.white54, size: 64),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.zoom_out_map_rounded),
            tooltip: 'Reset zoom',
            onPressed: () => _ctrl.value = Matrix4.identity(),
          ),
        ],
      ),
      body: Center(
        child: InteractiveViewer(
          transformationController: _ctrl,
          minScale: 0.5,
          maxScale: 6.0,
          child: img,
        ),
      ),
    );
  }
}

void _showCenterDialog(
  BuildContext context, {
  required IconData icon,
  required Color iconColor,
  required String title,
  required String message,
  required VoidCallback onDismiss,
}) {
  final tp = themeProvider;
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 38),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: tp.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: tp.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0096C7),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  onDismiss();
                },
                child: const Text(
                  "OK",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _buildThemeToggle() {
  return GestureDetector(
    onTap: () => themeProvider.toggle(),
    child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: Icon(
        themeProvider.isDark ? Icons.wb_sunny_outlined : Icons.nightlight_round,
        key: ValueKey(themeProvider.isDark),
        color: themeProvider.isDark ? Colors.amber : Colors.indigo,
        size: 26,
      ),
    ),
  );
}

Widget _buildBackground() {
  final tp = themeProvider;
  return Container(
    decoration: BoxDecoration(
      gradient: RadialGradient(
        center: Alignment.center,
        radius: 1.2,
        colors: [tp.background1, tp.background2],
      ),
    ),
  );
}

Widget _buildGlassContainer({required Widget child, required double width}) {
  final tp = themeProvider;
  return ClipRRect(
    borderRadius: BorderRadius.circular(25),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
      child: Container(
        width: width,
        padding: const EdgeInsets.all(25),
        decoration: BoxDecoration(
          color: tp.glassColor,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: tp.glassBorder, width: tp.glassBorderWidth),
        ),
        child: child,
      ),
    ),
  );
}

InputDecoration _inputDecoration(String hint, IconData icon) {
  final tp = themeProvider;
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: tp.textSecondary),
    prefixIcon: Icon(icon, color: tp.iconColor),
    filled: true,
    fillColor: tp.inputFill,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(30),
      borderSide: BorderSide.none,
    ),
  );
}

Widget _buildTextField({
  required TextEditingController controller,
  required String hint,
  required IconData icon,
  bool isPassword = false,
  bool obscure = false,
  VoidCallback? onToggle,
  bool enabled = true,
  TextInputType? keyboardType,
  ValueChanged<String>? onChanged,
  TextCapitalization textCapitalization = TextCapitalization.words,
}) {
  final tp = themeProvider;
  List<TextInputFormatter> formatters = [];
  if (!isPassword && textCapitalization == TextCapitalization.words) {
    formatters = [CapitalizeWordsFormatter()];
  } else if (!isPassword &&
      textCapitalization == TextCapitalization.sentences) {
    formatters = [CapitalizeSentencesFormatter()];
  }
  return TextField(
    controller: controller,
    obscureText: obscure,
    enabled: enabled,
    keyboardType: keyboardType,
    onChanged: onChanged,
    textCapitalization: textCapitalization,
    inputFormatters: formatters,
    style: TextStyle(color: tp.textPrimary),
    decoration: _inputDecoration(hint, icon).copyWith(
      suffixIcon: isPassword
          ? IconButton(
              icon: Icon(
                obscure ? Icons.visibility_off : Icons.visibility,
                color: tp.iconColor,
              ),
              onPressed: onToggle,
            )
          : null,
    ),
  );
}

Widget _buildPrimaryButton(String text, VoidCallback onPressed) {
  final tp = themeProvider;
  return SizedBox(
    width: double.infinity,
    child: ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: tp.buttonBg,
        foregroundColor: tp.buttonText,
        padding: const EdgeInsets.symmetric(vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
      onPressed: onPressed,
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
    ),
  );
}

Widget _buildInlineDropdown<T>({
  required String hint,
  required IconData icon,
  required T? value,
  required List<T> items,
  List<IconData>? itemIcons,
  required ValueChanged<T?> onChanged,
}) {
  return _OverlayDropdown<T>(
    hint: hint,
    icon: icon,
    value: value,
    items: items,
    itemIcons: itemIcons,
    onChanged: onChanged,
  );
}

class _OverlayDropdown<T> extends StatefulWidget {
  final String hint;
  final IconData icon;
  final T? value;
  final List<T> items;
  final List<IconData>? itemIcons;
  final ValueChanged<T?> onChanged;

  const _OverlayDropdown({
    required this.hint,
    required this.icon,
    required this.value,
    required this.items,
    this.itemIcons,
    required this.onChanged,
  });

  @override
  State<_OverlayDropdown<T>> createState() => _OverlayDropdownState<T>();
}

class _OverlayDropdownState<T> extends State<_OverlayDropdown<T>>
    with SingleTickerProviderStateMixin {
  OverlayEntry? overlayEntry;
  final LayerLink layerLink = LayerLink();
  bool open = false;
  late AnimationController controller0;
  late Animation<double> sizeFactor;
  late Animation<double> rotation;

  @override
  void initState() {
    super.initState();
    controller0 = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    sizeFactor = CurvedAnimation(parent: controller0, curve: Curves.easeOut);
    rotation = Tween<double>(
      begin: 0,
      end: 0.5,
    ).animate(CurvedAnimation(parent: controller0, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    removeOverlay();
    controller0.dispose();
    super.dispose();
  }

  void removeOverlay() {
    overlayEntry?.remove();
    overlayEntry = null;
  }

  void toggle() {
    if (open) {
      close();
    } else {
      openDropdown();
    }
  }

  void close() {
    controller0.reverse().then((_) {
      removeOverlay();
      if (mounted) setState(() => open = false);
    });
  }

  void openDropdown() {
    setState(() => open = true);
    overlayEntry = buildOverlayEntry();
    Overlay.of(context).insert(overlayEntry!);
    controller0.forward();
  }

  void select(T item) {
    widget.onChanged(item);
    close();
  }

  OverlayEntry buildOverlayEntry() {
    final tp = themeProvider;
    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final double dropdownWidth = renderBox.size.width;

    return OverlayEntry(
      builder: (context) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: close,
                child: const SizedBox.expand(),
              ),
            ),
            Positioned(
              width: dropdownWidth,
              child: CompositedTransformFollower(
                link: layerLink,
                showWhenUnlinked: false,
                offset: const Offset(0, 60),
                child: AnimatedBuilder(
                  animation: sizeFactor,
                  builder: (context, child) => ClipRect(
                    child: Align(
                      alignment: Alignment.topCenter,
                      heightFactor: sizeFactor.value,
                      child: child,
                    ),
                  ),
                  child: StatefulBuilder(
                    builder: (context, setSub) {
                      final selected = widget.value;
                      final selectedIndex = selected != null
                          ? widget.items.indexOf(selected)
                          : -1;
                      return Material(
                        color: Colors.transparent,
                        child: Container(
                          decoration: BoxDecoration(
                            color: tp.dropdownBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: tp.glassBorder,
                              width: tp.glassBorderWidth,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.18),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(widget.items.length, (i) {
                              final item = widget.items[i];
                              final isSelected = i == selectedIndex;
                              final isFirst = i == 0;
                              final isLast = i == widget.items.length - 1;
                              final radius = BorderRadius.only(
                                topLeft: isFirst
                                    ? const Radius.circular(16)
                                    : Radius.zero,
                                topRight: isFirst
                                    ? const Radius.circular(16)
                                    : Radius.zero,
                                bottomLeft: isLast
                                    ? const Radius.circular(16)
                                    : Radius.zero,
                                bottomRight: isLast
                                    ? const Radius.circular(16)
                                    : Radius.zero,
                              );
                              return InkWell(
                                onTap: () => select(item),
                                borderRadius: radius,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Colors.blueAccent.withValues(
                                            alpha: 0.15,
                                          )
                                        : Colors.transparent,
                                    borderRadius: radius,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        widget.itemIcons?[i] ?? Icons.circle,
                                        size: 18,
                                        color: isSelected
                                            ? Colors.blueAccent
                                            : tp.iconColor,
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        item.toString(),
                                        style: TextStyle(
                                          color: isSelected
                                              ? Colors.blueAccent
                                              : tp.textPrimary,
                                          fontWeight: isSelected
                                              ? FontWeight.w600
                                              : FontWeight.normal,
                                        ),
                                      ),
                                      const Spacer(),
                                      if (isSelected)
                                        Icon(
                                          Icons.check,
                                          size: 16,
                                          color: tp.accentText,
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final selected = widget.value;

    return CompositedTransformTarget(
      link: layerLink,
      child: GestureDetector(
        onTap: toggle,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: tp.inputFill,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            children: [
              Icon(widget.icon, color: tp.iconColor, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  selected != null ? selected.toString() : widget.hint,
                  style: TextStyle(
                    color: selected != null ? tp.textPrimary : tp.textSecondary,
                    fontSize: 16,
                  ),
                ),
              ),
              RotationTransition(
                turns: rotation,
                child: Icon(Icons.keyboard_arrow_down, color: tp.iconColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// QR SCANNER SCREEN ? for guardians to scan patient QR codes
// -----------------------------------------------------------------------------
class _QrScannerScreen extends StatefulWidget {
  const _QrScannerScreen();
  @override
  State<_QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<_QrScannerScreen> {
  late final MobileScannerController _ctrl;
  bool _scanned = false;
  bool _permissionDenied = false;

  @override
  void initState() {
    super.initState();
    _ctrl = MobileScannerController(
      facing: CameraFacing.back,
      autoStart: false, // we start manually after permission check
    );
    _requestPermissionAndStart();
  }

  Future<void> _requestPermissionAndStart() async {
    final status = await Permission.camera.request();
    if (!mounted) return;
    if (status.isGranted) {
      await _ctrl.start();
    } else {
      setState(() => _permissionDenied = true);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_scanned) return;
    final code = capture.barcodes.firstOrNull?.rawValue;
    if (code == null || code.isEmpty) return;
    _scanned = true;
    _ctrl.stop();
    Navigator.pop(context, code);
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;

    if (_permissionDenied) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          iconTheme: const IconThemeData(color: Colors.white),
          title: const Text('Scan Patient QR', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.camera_alt_outlined, color: Colors.white54, size: 64),
              const SizedBox(height: 16),
              const Text('Camera permission denied', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('Please allow camera access in your device settings to scan QR codes.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 14)),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                icon: const Icon(Icons.settings_rounded),
                label: const Text('Open Settings'),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                onPressed: () => openAppSettings(),
              ),
            ]),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('Scan Patient QR', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          // Torch toggle
          ValueListenableBuilder(
            valueListenable: _ctrl,
            builder: (_, state, _) {
              final torchOn = state.torchState == TorchState.on;
              return IconButton(
                icon: Icon(torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded, color: torchOn ? Colors.yellow : Colors.white),
                onPressed: () => _ctrl.toggleTorch(),
              );
            },
          ),
        ],
      ),
      body: Stack(children: [
        // Camera preview
        MobileScanner(
          controller: _ctrl,
          onDetect: _onDetect,
          errorBuilder: (context, error, child) {
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.error_outline_rounded, color: Colors.white54, size: 48),
                const SizedBox(height: 12),
                Text(
                  'Camera error: ${error.errorCode.name}',
                  style: const TextStyle(color: Colors.white54, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
              ]),
            );
          },
        ),
        // Dimmed overlay with scan window cutout
        Positioned.fill(
          child: CustomPaint(painter: _ScannerOverlayPainter()),
        ),
        // Corner brackets on the scan window
        Center(
          child: SizedBox(
            width: MediaQuery.of(context).size.width * 0.7,
            height: MediaQuery.of(context).size.width * 0.7,
            child: CustomPaint(painter: _ScannerCornerPainter()),
          ),
        ),
        // Instruction label
        Positioned(
          bottom: 48,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Align the QR code within the frame',
                style: TextStyle(color: Colors.white, fontSize: tp.fs(13), fontWeight: FontWeight.w500),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

// Dimmed overlay with transparent cutout
class _ScannerOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cutoutSize = size.width * 0.7;
    final cutoutRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: cutoutSize,
      height: cutoutSize,
    );
    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(RRect.fromRectAndRadius(cutoutRect, const Radius.circular(16)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, Paint()..color = Colors.black.withValues(alpha: 0.62));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Animated corner brackets
class _ScannerCornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const len = 28.0;
    const thick = 3.5;
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = thick
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    // Top-left
    canvas.drawLine(const Offset(0, len), const Offset(0, 0), paint);
    canvas.drawLine(const Offset(0, 0), const Offset(len, 0), paint);
    // Top-right
    canvas.drawLine(Offset(size.width - len, 0), Offset(size.width, 0), paint);
    canvas.drawLine(Offset(size.width, 0), Offset(size.width, len), paint);
    // Bottom-left
    canvas.drawLine(Offset(0, size.height - len), Offset(0, size.height), paint);
    canvas.drawLine(Offset(0, size.height), Offset(len, size.height), paint);
    // Bottom-right
    canvas.drawLine(Offset(size.width - len, size.height), Offset(size.width, size.height), paint);
    canvas.drawLine(Offset(size.width, size.height - len), Offset(size.width, size.height), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// -----------------------------------------------------------------------------
// ACCOUNT MENU SHEET ? Facebook-style profile menu
// -----------------------------------------------------------------------------
class _AccountMenuSheet extends StatelessWidget {
  final ThemeProvider tp;
  final UserAccount user;
  final String fullName;
  final String role;
  final Uint8List? profileImageBytes;
  final VoidCallback onProfileTap;
  final VoidCallback onSwitchAccount;
  final VoidCallback onCreateAccount;
  final VoidCallback onDeleteAccount;
  final VoidCallback onSettings;
  final VoidCallback onLogout;

  const _AccountMenuSheet({
    required this.tp,
    required this.user,
    required this.fullName,
    required this.role,
    required this.profileImageBytes,
    required this.onProfileTap,
    required this.onSwitchAccount,
    required this.onCreateAccount,
    required this.onDeleteAccount,
    required this.onSettings,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final initials = fullName.trim().split(' ')
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
        .take(2).join();

    return Container(
      decoration: BoxDecoration(
        color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: tp.textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),

          // -- User preview (tappable ? full profile) ------
          GestureDetector(
            onTap: onProfileTap,
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: tp.isDark
                    ? Colors.white.withValues(alpha: 0.06)
                    : const Color(0xFFF0F6FF),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: tp.isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : const Color(0xFFBDD8F5),
                ),
              ),
              child: Row(children: [
                // Avatar
                Container(
                  width: 56, height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: profileImageBytes == null
                        ? const LinearGradient(
                            colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF1565C0).withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: profileImageBytes != null
                        ? Image.memory(profileImageBytes!, fit: BoxFit.cover)
                        : Center(
                            child: Text(
                              initials.isNotEmpty ? initials : 'U',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: tp.fs(20),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    fullName.isNotEmpty ? fullName : 'User',
                    style: TextStyle(fontSize: tp.fs(16), fontWeight: FontWeight.bold, color: tp.textPrimary),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    user.email,
                    style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.blueAccent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(role, style: TextStyle(fontSize: tp.fs(10), color: tp.accentText, fontWeight: FontWeight.w700)),
                  ),
                ])),
                Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 20),
              ]),
            ),
          ),

          const SizedBox(height: 12),

          // -- Menu items -----------------------------------
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(children: [
              _menuItem(context, Icons.settings_rounded, 'Settings', Colors.blueGrey, onSettings),
              _divider(),
              _menuItem(context, Icons.swap_horiz_rounded, 'Switch Account', Colors.teal, onSwitchAccount),
              _menuItem(context, Icons.person_add_rounded, 'Create Account', Colors.green, onCreateAccount),
              _divider(),
              _menuItem(context, Icons.delete_forever_rounded, 'Delete Account', Colors.redAccent, onDeleteAccount, isDestructive: true),
              _menuItem(context, Icons.logout_rounded, 'Log Out', Colors.orange, onLogout, isDestructive: true),
            ]),
          ),

          // Safe area bottom padding
          SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
        ],
      ),
    );
  }

  Widget _menuItem(
    BuildContext context,
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap, {
    bool isDestructive = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 13),
        child: Row(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDestructive ? 0.10 : 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: tp.fs(14),
                fontWeight: FontWeight.w500,
                color: isDestructive ? color : tp.textPrimary,
              ),
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: tp.textSecondary.withValues(alpha: 0.5), size: 16),
        ]),
      ),
    );
  }

  Widget _divider() => Divider(
    height: 1,
    thickness: 0.5,
    color: tp.textSecondary.withValues(alpha: 0.12),
    indent: 50,
  );
}

Widget _buildErrorBox(String msg) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  decoration: BoxDecoration(
    color: Colors.redAccent.withValues(alpha: 0.2),
    borderRadius: BorderRadius.circular(10),
    border: Border.all(color: Colors.redAccent.withValues(alpha: 0.5)),
  ),
  child: Row(
    children: [
      const Icon(Icons.error_outline, color: Colors.redAccent, size: 18),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          msg,
          style: const TextStyle(color: Colors.redAccent, fontSize: 13),
        ),
      ),
    ],
  ),
);

//////////////////////////////////////////////////////////////
// ?? MISSING SCREEN CLASSES
//////////////////////////////////////////////////////////////

class _PatientDetailScreen extends StatefulWidget {
  final String patientEmail;
  final String patientName;
  const _PatientDetailScreen({required this.patientEmail, required this.patientName});
  @override
  State<_PatientDetailScreen> createState() => _PatientDetailScreenState();
}

class _PatientDetailScreenState extends State<_PatientDetailScreen> with SingleTickerProviderStateMixin {
  late TabController _tabs;
  late final VoidCallback _themeListener;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    _themeListener = () { if (mounted) setState(() {}); };
    themeProvider.addListener(_themeListener);
  }

  @override
  void dispose() {
    themeProvider.removeListener(_themeListener);
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      extendBody: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: tp.textPrimary),
        title: Text(widget.patientName, style: TextStyle(color: tp.textPrimary, fontWeight: FontWeight.bold, fontSize: tp.fs(17))),
        bottom: TabBar(
          controller: _tabs,
          labelColor: Colors.teal,
          unselectedLabelColor: tp.textSecondary,
          indicatorColor: Colors.teal,
          indicatorSize: TabBarIndicatorSize.label,
          labelStyle: TextStyle(fontSize: tp.fs(12), fontWeight: FontWeight.w700),
          tabs: const [Tab(text: 'Overview'), Tab(text: 'Meds'), Tab(text: 'Logs'), Tab(text: 'Alerts')],
        ),
      ),
      body: Stack(children: [
        Positioned.fill(child: _buildBackground()),
        Positioned.fill(
          child: SafeArea(
            child: TabBarView(controller: _tabs, children: [
              _PatientOverviewTab(patientEmail: widget.patientEmail, patientName: widget.patientName),
              _PatientMedsTab(patientEmail: widget.patientEmail),
              _PatientLogsTab(patientEmail: widget.patientEmail),
              _PatientAlertsTab(patientEmail: widget.patientEmail, patientName: widget.patientName),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _ManageGuardiansScreen extends StatefulWidget {
  const _ManageGuardiansScreen();

  @override
  State<_ManageGuardiansScreen> createState() => _ManageGuardiansScreenState();
}

class _ManageGuardiansScreenState extends State<_ManageGuardiansScreen> {
  late final VoidCallback _themeListener;
  List<Map<String, dynamic>> _guardians = [];
  List<Map<String, dynamic>> _pendingRequests = []; // guardian requests awaiting patient approval
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _themeListener = () { if (mounted) setState(() {}); };
    themeProvider.addListener(_themeListener);
    _loadGuardians();
  }

  @override
  void dispose() {
    themeProvider.removeListener(_themeListener);
    super.dispose();
  }

  Future<void> _loadGuardians() async {
    setState(() => _loading = true);
    final me = UserDatabase.currentUser;
    if (me == null) { setState(() => _loading = false); return; }
    try {
      final rows = await supabase
          .from('guardian_connections')
          .select()
          .eq('patient_email', me.email.toLowerCase())
          .eq('status', 'accepted')
          .order('created_at');
      // Load pending edit access requests from guardians
      List<Map<String, dynamic>> pending = [];
      try {
        final reqRows = await supabase
            .from('medication_access_requests')
            .select()
            .eq('patient_email', me.email.toLowerCase())
            .eq('status', 'pending')
            .order('created_at', ascending: false);
        pending = List<Map<String, dynamic>>.from(reqRows as List);
      } catch (_) {}
      setState(() {
        _guardians = List<Map<String, dynamic>>.from(rows as List);
        _pendingRequests = pending;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _toggleEditPermission(Map<String, dynamic> guardian, bool newValue) async {
    final tp = themeProvider;
    final name = guardian['guardian_name'] ?? 'This guardian';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 64, height: 64,
              decoration: BoxDecoration(
                color: (newValue ? Colors.teal : Colors.redAccent).withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                newValue ? Icons.edit_rounded : Icons.edit_off_rounded,
                color: newValue ? Colors.teal : Colors.redAccent,
                size: 30,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              newValue ? 'Allow Edit Access?' : 'Remove Edit Access?',
              style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              newValue
                  ? 'Allow $name to edit your medications?'
                  : 'Remove $name\'s ability to edit your medications?',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5),
            ),
            const SizedBox(height: 24),
            Row(children: [
              Expanded(child: OutlinedButton(
                onPressed: () => Navigator.pop(context, false),
                style: OutlinedButton.styleFrom(
                  foregroundColor: tp.textSecondary,
                  side: BorderSide(color: tp.textSecondary.withValues(alpha: 0.3)),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text('Cancel', style: TextStyle(fontSize: tp.fs(14))),
              )),
              const SizedBox(width: 12),
              Expanded(child: ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: newValue ? Colors.teal : Colors.redAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(newValue ? 'Allow' : 'Remove', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.bold)),
              )),
            ]),
          ]),
        ),
      ),
    );

    if (confirmed != true) return;

    try {
      final me = UserDatabase.currentUser!;
      await supabase
          .from('guardian_connections')
          .update({'can_edit_medications': newValue})
          .eq('patient_email', me.email.toLowerCase())
          .eq('guardian_email', guardian['guardian_email'] as String);
      setState(() {
        final idx = _guardians.indexOf(guardian);
        if (idx != -1) _guardians[idx] = {...guardian, 'can_edit_medications': newValue};
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  // Respond to a guardian's edit access request (patient accepts or declines)
  Future<void> _respondToGuardianRequest(Map<String, dynamic> req, bool accept) async {
    final me = UserDatabase.currentUser;
    if (me == null) return;
    final guardianEmail = req['guardian_email'] as String;
    final guardianName = req['guardian_name'] as String? ?? guardianEmail;
    try {
      await supabase.from('medication_access_requests')
          .update({
            'status': accept ? 'accepted' : 'declined',
            'responded_at': DateTime.now().toIso8601String(),
          })
          .eq('patient_email', me.email.toLowerCase())
          .eq('guardian_email', guardianEmail);

      if (accept) {
        await supabase.from('guardian_connections')
            .update({'can_edit_medications': true})
            .eq('patient_email', me.email.toLowerCase())
            .eq('guardian_email', guardianEmail);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(accept
              ? 'Edit access granted to $guardianName'
              : 'Request from $guardianName declined'),
          backgroundColor: accept ? Colors.teal : Colors.blueGrey,
        ));
        _loadGuardians();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _removeGuardian(Map<String, dynamic> guardian) async {    final tp = themeProvider;
    final name = guardian['guardian_name'] ?? 'this guardian';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 64, height: 64,
              decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: const Icon(Icons.person_remove_rounded, color: Colors.redAccent, size: 30),
            ),
            const SizedBox(height: 16),
            Text('Remove Guardian?', style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary)),
            const SizedBox(height: 10),
            Text('Remove $name from your guardians? They will no longer monitor your activity.', textAlign: TextAlign.center, style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5)),
            const SizedBox(height: 24),
            Row(children: [
              Expanded(child: OutlinedButton(
                onPressed: () => Navigator.pop(context, false),
                style: OutlinedButton.styleFrom(foregroundColor: tp.textSecondary, side: BorderSide(color: tp.textSecondary.withValues(alpha: 0.3)), padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: Text('Cancel', style: TextStyle(fontSize: tp.fs(14))),
              )),
              const SizedBox(width: 12),
              Expanded(child: ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: Text('Remove', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.bold)),
              )),
            ]),
          ]),
        ),
      ),
    );
    if (confirmed != true) return;
    try {
      final me = UserDatabase.currentUser!;
      await supabase.from('guardian_connections').delete()
          .eq('patient_email', me.email.toLowerCase())
          .eq('guardian_email', guardian['guardian_email'] as String);
      setState(() => _guardians.remove(guardian));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.redAccent));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [tp.background1, tp.background2],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // -- App bar ----------------------------------
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 12, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.arrow_back_ios_new_rounded, color: tp.textPrimary, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Manage Guardians',
                        style: TextStyle(fontSize: tp.fs(20), fontWeight: FontWeight.bold, color: tp.textPrimary),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.refresh_rounded, color: tp.iconColor, size: 22),
                      onPressed: _loadGuardians,
                      tooltip: 'Refresh',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              // -- Body -------------------------------------
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _guardians.isEmpty
                        ? _buildEmpty(tp)
                        : _buildList(tp),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty(ThemeProvider tp) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(color: Colors.indigo.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: Icon(Icons.people_outline_rounded, size: 40, color: Colors.indigo.withValues(alpha: 0.6)),
            ),
            const SizedBox(height: 16),
            Text('No Guardians Yet', style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary)),
            const SizedBox(height: 8),
            Text('Add a guardian from the Guardian tab to get started.', textAlign: TextAlign.center, style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary)),
          ],
        ),
      ),
    );
  }

  Widget _buildList(ThemeProvider tp) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        // -- Pending edit access requests from guardians --
        if (_pendingRequests.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              const Icon(Icons.notifications_active_rounded, size: 14, color: Colors.deepPurple),
              const SizedBox(width: 6),
              Text('EDIT ACCESS REQUESTS', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: Colors.deepPurple, letterSpacing: 0.8)),
            ]),
          ),
          ..._pendingRequests.map((req) {
            final guardianName = req['guardian_name'] as String? ?? req['guardian_email'] as String? ?? 'Guardian';
            final initials = guardianName.trim().split(' ').map((w) => w.isNotEmpty ? w[0].toUpperCase() : '').take(2).join();
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.deepPurple.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.deepPurple.withValues(alpha: 0.3)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(
                    width: 40, height: 40,
                    decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF0D9488), Color(0xFF0891B2)]), shape: BoxShape.circle),
                    child: Center(child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(guardianName, style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700, color: tp.textPrimary)),
                    Text('Requesting permission to edit your medications', style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary)),
                  ])),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: OutlinedButton(
                    onPressed: () => _respondToGuardianRequest(req, false),
                    style: OutlinedButton.styleFrom(foregroundColor: tp.textSecondary, side: BorderSide(color: tp.textSecondary.withValues(alpha: 0.3)), padding: const EdgeInsets.symmetric(vertical: 10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                    child: Text('Decline', style: TextStyle(fontSize: tp.fs(13))),
                  )),
                  const SizedBox(width: 10),
                  Expanded(child: ElevatedButton(
                    onPressed: () => _respondToGuardianRequest(req, true),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), elevation: 0),
                    child: Text('Accept', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.bold)),
                  )),
                ]),
              ]),
            );
          }),
          if (_guardians.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(children: [
                const Icon(Icons.people_rounded, size: 14, color: Color(0xFF0288D1)),
                const SizedBox(width: 6),
                Text('MY GUARDIANS', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: const Color(0xFF0288D1), letterSpacing: 0.8)),
              ]),
            ),
          ],
        ],
        // -- Guardian cards --
        ..._guardians.asMap().entries.map((e) => Padding(
          padding: EdgeInsets.only(bottom: e.key < _guardians.length - 1 ? 12 : 0),
          child: _buildGuardianCard(tp, e.value),
        )),
      ],
    );
  }

  Widget _buildGuardianCard(ThemeProvider tp, Map<String, dynamic> g) {
    final name = (g['guardian_name'] as String? ?? '').trim();
    final email = g['guardian_email'] as String? ?? '';
    final canEdit = g['can_edit_medications'] == true;
    final initials = name.isNotEmpty
        ? name.trim().split(' ').map((w) => w.isNotEmpty ? w[0].toUpperCase() : '').take(2).join()
        : email.isNotEmpty ? email[0].toUpperCase() : '?';

    return Container(
      decoration: BoxDecoration(
        color: tp.glassColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tp.glassBorder.withValues(alpha: 0.5), width: tp.glassBorderWidth),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // -- Header row -------------------------------
            Row(
              children: [
                // Avatar
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0D9488), Color(0xFF0891B2)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name.isNotEmpty ? name : 'Unknown',
                        style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.w700, color: tp.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(Icons.email_outlined, size: 12, color: tp.textSecondary),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              email,
                              style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Remove button
                IconButton(
                  icon: Icon(Icons.person_remove_outlined, color: Colors.redAccent.withValues(alpha: 0.8), size: 20),
                  onPressed: () => _removeGuardian(g),
                  tooltip: 'Remove guardian',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // -- Divider ----------------------------------
            Divider(color: tp.glassBorder.withValues(alpha: 0.4), height: 1),
            const SizedBox(height: 12),
            // -- Permission row (read-only; guardian requests, patient approves) --
            Row(
              children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: (canEdit ? Colors.teal : tp.textSecondary).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    canEdit ? Icons.edit_rounded : Icons.edit_off_rounded,
                    size: 18,
                    color: canEdit ? Colors.teal : tp.textSecondary.withValues(alpha: 0.5),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Edit Medications',
                        style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w600, color: tp.textPrimary),
                      ),
                      Text(
                        canEdit ? 'Can add, edit & delete medications' : 'View only - cannot modify medications',
                        style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // -- Edit access status (read-only for patient; guardian requests, patient approves) --
            if (canEdit)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.teal.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.teal.withValues(alpha: 0.25)),
                ),
                child: Row(children: [
                  const Icon(Icons.edit_rounded, size: 14, color: Colors.teal),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Has edit access to your medications', style: TextStyle(fontSize: tp.fs(12), color: Colors.teal, fontWeight: FontWeight.w500))),
                  GestureDetector(
                    onTap: () => _toggleEditPermission(g, false),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(8)),
                      child: Text('Revoke', style: TextStyle(fontSize: tp.fs(11), color: Colors.redAccent, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ]),
              ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// EMERGENCY SOS SCREEN
// -----------------------------------------------------------------------------
class _EmergencySOSScreen extends StatefulWidget {
  const _EmergencySOSScreen();
  @override
  State<_EmergencySOSScreen> createState() => _EmergencySOSScreenState();
}

class _EmergencySOSScreenState extends State<_EmergencySOSScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulse;
  bool _sending = false;
  bool _sent = false;
  List<Map<String, dynamic>> _guardians = [];
  List<Map<String, dynamic>> _history = [];
  bool _loadingGuardians = true;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))
      ..repeat(reverse: true);
    _loadData();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final me = UserDatabase.currentUser;
    if (me == null) return;
    try {
      final guardiansRaw = await supabase
          .from('guardian_connections')
          .select('guardian_name, guardian_email')
          .eq('patient_email', me.email.toLowerCase())
          .eq('status', 'accepted');
      final historyRaw = await supabase
          .from('sos_alerts')
          .select('message, sent_at')
          .eq('patient_email', me.email.toLowerCase())
          .order('sent_at', ascending: false)
          .limit(5);
      if (mounted) {
        setState(() {
          _guardians = List<Map<String, dynamic>>.from(guardiansRaw as List);
          _history = List<Map<String, dynamic>>.from(historyRaw as List);
          _loadingGuardians = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingGuardians = false);
    }
  }

  Future<void> _sendSOS(String message) async {
    final me = UserDatabase.currentUser;
    if (me == null) return;
    setState(() => _sending = true);
    try {
      await supabase.from('sos_alerts').insert({
        'patient_email': me.email.toLowerCase(),
        'patient_name': me.fullName,
        'message': message,
        'sent_at': DateTime.now().toIso8601String(),
      });
      await _loadData();
      if (mounted) setState(() { _sending = false; _sent = true; });
      await Future.delayed(const Duration(seconds: 3));
      if (mounted) setState(() => _sent = false);
    } catch (e) {
      if (mounted) {
        setState(() => _sending = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to send SOS: $e'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
    }
  }

  void _confirmSOS(String type, String message) {
    final tp = themeProvider;
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 64, height: 64,
              decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: const Icon(Icons.sos_rounded, color: Colors.redAccent, size: 34),
            ),
            const SizedBox(height: 14),
            Text('Send $type Alert?', style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text('This will immediately notify all ${_guardians.length} connected guardian${_guardians.length == 1 ? '' : 's'}.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.4)),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: tp.textSecondary,
                  side: BorderSide(color: tp.textSecondary.withValues(alpha: 0.3)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text('Cancel', style: TextStyle(fontSize: tp.fs(14))),
              )),
              const SizedBox(width: 10),
              Expanded(child: ElevatedButton(
                onPressed: () { Navigator.pop(context); _sendSOS(message); },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent, foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0,
                ),
                child: Text('Send Now', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700)),
              )),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _glassCard(ThemeProvider tp, {required Widget child, EdgeInsets? padding, Color? borderColor}) =>
    ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: double.infinity,
          padding: padding ?? const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: tp.glassColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor ?? tp.glassBorder, width: tp.glassBorderWidth),
          ),
          child: child,
        ),
      ),
    );

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final me = UserDatabase.currentUser;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      extendBody: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: tp.textPrimary),
        title: Text('Emergency SOS', style: TextStyle(color: tp.textPrimary, fontWeight: FontWeight.bold, fontSize: tp.fs(18))),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: tp.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          Positioned.fill(child: _buildBackground()),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [

                // -- Big SOS button ------------------------------------------
                Center(
                  child: AnimatedBuilder(
                    animation: _pulse,
                    builder: (_, _) => GestureDetector(
                      onTap: _sending ? null : () {
                        final name = me?.fullName ?? 'Patient';
                        _confirmSOS('Emergency', '?? EMERGENCY: $name needs immediate help!');
                      },
                      child: Stack(alignment: Alignment.center, children: [
                        // Outer pulse ring
                        Container(
                          width: 160 + _pulse.value * 20,
                          height: 160 + _pulse.value * 20,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.redAccent.withValues(alpha: 0.08 + _pulse.value * 0.08),
                          ),
                        ),
                        // Middle ring
                        Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.redAccent.withValues(alpha: 0.12 + _pulse.value * 0.08),
                            border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3 + _pulse.value * 0.3), width: 2),
                          ),
                        ),
                        // Core button
                        Container(
                          width: 110, height: 110,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(colors: [
                              Colors.red.shade400,
                              Colors.redAccent.shade700,
                            ]),
                            boxShadow: [BoxShadow(color: Colors.redAccent.withValues(alpha: 0.5), blurRadius: 20, spreadRadius: 4)],
                          ),
                          child: _sending
                              ? const Center(child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                              : _sent
                                  ? const Icon(Icons.check_rounded, color: Colors.white, size: 48)
                                  : const Icon(Icons.sos_rounded, color: Colors.white, size: 52),
                        ),
                      ]),
                    ),
                  ),
                ),

                const SizedBox(height: 12),
                Center(child: Text(
                  _sent ? '? SOS Sent Successfully!' : 'Tap to send emergency alert',
                  style: TextStyle(
                    fontSize: tp.fs(14),
                    fontWeight: FontWeight.w600,
                    color: _sent ? Colors.green : tp.textSecondary,
                  ),
                )),

                const SizedBox(height: 24),

                // -- Quick action buttons ------------------------------------
                Text('Quick Actions', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700, color: tp.textSecondary)),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: _actionButton(tp,
                    icon: Icons.alarm_off_rounded, color: Colors.orange,
                    label: 'Missed Dose',
                    onTap: () {
                      final name = me?.fullName ?? 'Patient';
                      _confirmSOS('Missed Dose', '?? MISSED DOSE: $name has missed their medication and may need assistance.');
                    },
                  )),
                  const SizedBox(width: 10),
                  Expanded(child: _actionButton(tp,
                    icon: Icons.sick_rounded, color: Colors.purple,
                    label: 'Feeling Unwell',
                    onTap: () {
                      final name = me?.fullName ?? 'Patient';
                      _confirmSOS('Unwell', '?? UNWELL: $name is not feeling well and needs attention.');
                    },
                  )),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: _actionButton(tp,
                    icon: Icons.local_hospital_rounded, color: Colors.redAccent,
                    label: 'Need Doctor',
                    onTap: () {
                      final name = me?.fullName ?? 'Patient';
                      _confirmSOS('Doctor Needed', '?? URGENT: $name needs to see a doctor immediately.');
                    },
                  )),
                  const SizedBox(width: 10),
                  Expanded(child: _actionButton(tp,
                    icon: Icons.call_rounded, color: Colors.green,
                    label: 'Call Emergency',
                    onTap: () async {
                      final uri = Uri(scheme: 'tel', path: '911');
                      if (await canLaunchUrl(uri)) launchUrl(uri);
                    },
                  )),
                ]),

                const SizedBox(height: 20),

                // -- Connected guardians -------------------------------------
                Text('Connected Guardians (${_guardians.length})',
                  style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700, color: tp.textSecondary)),
                const SizedBox(height: 10),
                _loadingGuardians
                    ? const Center(child: CircularProgressIndicator())
                    : _guardians.isEmpty
                        ? _glassCard(tp, child: Row(children: [
                            Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 20),
                            const SizedBox(width: 10),
                            Expanded(child: Text('No guardians connected. Add a guardian to enable SOS alerts.',
                              style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary))),
                          ]))
                        : Column(children: _guardians.map((g) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _glassCard(tp, child: Row(children: [
                              Container(
                                width: 40, height: 40,
                                decoration: BoxDecoration(color: Colors.teal.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                                child: Center(child: Text(
                                  (g['guardian_name'] as String? ?? 'G')[0].toUpperCase(),
                                  style: const TextStyle(color: Colors.teal, fontWeight: FontWeight.bold, fontSize: 18),
                                )),
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(g['guardian_name'] as String? ?? '', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700, color: tp.textPrimary)),
                                Text(g['guardian_email'] as String? ?? '', style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
                              ])),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                                child: Text('Will be alerted', style: TextStyle(fontSize: tp.fs(10), color: Colors.green, fontWeight: FontWeight.w600)),
                              ),
                            ])),
                          )).toList()),

                const SizedBox(height: 20),

                // -- SOS history ---------------------------------------------
                if (_history.isNotEmpty) ...[
                  Text('Recent SOS History', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700, color: tp.textSecondary)),
                  const SizedBox(height: 10),
                  ..._history.map((h) {
                    DateTime? dt;
                    try { dt = DateTime.parse(h['sent_at'] as String? ?? ''); } catch (_) {}
                    final timeStr = dt != null ? DateFormat('MMM d, h:mm a').format(dt.toLocal()) : '';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _glassCard(tp,
                        borderColor: Colors.redAccent.withValues(alpha: 0.3),
                        child: Row(children: [
                          Container(
                            width: 36, height: 36,
                            decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                            child: const Icon(Icons.sos_rounded, color: Colors.redAccent, size: 18),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(h['message'] as String? ?? '', style: TextStyle(fontSize: tp.fs(12), color: tp.textPrimary), maxLines: 2, overflow: TextOverflow.ellipsis),
                            Text(timeStr, style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
                          ])),
                        ]),
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton(ThemeProvider tp, {required IconData icon, required Color color, required String label, required VoidCallback onTap}) =>
    GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 6),
              Text(label, style: TextStyle(fontSize: tp.fs(12), fontWeight: FontWeight.w700, color: color), textAlign: TextAlign.center),
            ]),
          ),
        ),
      ),
    );
}

// -----------------------------------------------------------------------------
// ACTIVITY REPORT SCREEN
// -----------------------------------------------------------------------------
class _ActivityReportScreen extends StatefulWidget {
  const _ActivityReportScreen();
  @override
  State<_ActivityReportScreen> createState() => _ActivityReportScreenState();
}

class _ActivityReportScreenState extends State<_ActivityReportScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  bool _loading = true;

  // Aggregated data
  List<Map<String, dynamic>> _logs = [];
  List<Map<String, dynamic>> _actions = [];
  List<Map<String, dynamic>> _allMeds = [];

  // Selected range: 0=Today, 1=7 days, 2=30 days
  int _rangeIndex = 0;
  static const _ranges = ['Today', '7 Days', '30 Days'];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  DateTime get _rangeStart {
    final now = DateTime.now();
    if (_rangeIndex == 0) return DateTime(now.year, now.month, now.day);
    if (_rangeIndex == 1) return DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6));
    return DateTime(now.year, now.month, now.day).subtract(const Duration(days: 29));
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final me = UserDatabase.currentUser;
    if (me == null) { setState(() => _loading = false); return; }
    final start = _rangeStart;
    final end = DateTime.now().add(const Duration(days: 1));
    try {
      final logsRaw = await supabase
          .from('medicine_logs')
          .select('medicine_name, dosage, taken_at, status')
          .eq('user_email', me.email.toLowerCase())
          .gte('taken_at', start.toIso8601String())
          .lt('taken_at', end.toIso8601String())
          .order('taken_at', ascending: false);
      final actionsRaw = await supabase
          .from('patient_alarm_actions')
          .select('medicine_name, action, detail, acted_at')
          .eq('patient_email', me.email.toLowerCase())
          .gte('acted_at', start.toIso8601String())
          .lt('acted_at', end.toIso8601String())
          .order('acted_at', ascending: false);
      final medsRaw = await supabase
          .from('medicines')
          .select('name, dosage, time, type')
          .eq('user_email', me.email.toLowerCase())
          .eq('is_active', true);
      if (mounted) {
        setState(() {
          _logs = List<Map<String, dynamic>>.from(logsRaw as List);
          _actions = List<Map<String, dynamic>>.from(actionsRaw as List);
          _allMeds = List<Map<String, dynamic>>.from(medsRaw as List);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  // -- Stats ------------------------------------------------------------------
  int get _takenCount => _logs.where((l) => l['status'] == 'taken').length;
  int get _missedCount {
    // Count active meds that have no taken log in range
    final takenNames = _logs.where((l) => l['status'] == 'taken').map((l) => l['medicine_name'] as String).toSet();
    return _allMeds.where((m) => !takenNames.contains(m['name'])).length;
  }
  int get _snoozeCount => _actions.where((a) => (a['action'] as String? ?? '').startsWith('snoozed_')).length;
  int get _assistedCount => _logs.where((l) => l['status'] == 'assisted').length;

  double get _adherenceRate {
    final total = _takenCount + _missedCount;
    if (total == 0) return 0;
    return (_takenCount / total * 100).clamp(0, 100);
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      extendBody: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: tp.textPrimary),
        title: Text('Activity Reports', style: TextStyle(color: tp.textPrimary, fontWeight: FontWeight.bold, fontSize: tp.fs(18))),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: tp.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        bottom: TabBar(
          controller: _tab,
          labelColor: tp.isDark ? Colors.blueAccent : const Color(0xFF1565C0),
          unselectedLabelColor: tp.textSecondary,
          indicatorColor: tp.isDark ? Colors.blueAccent : const Color(0xFF1565C0),
          indicatorSize: TabBarIndicatorSize.label,
          labelStyle: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700),
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'History'),
            Tab(text: 'Insights'),
          ],
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(child: _buildBackground()),
          SafeArea(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    controller: _tab,
                    children: [
                      _buildOverview(tp),
                      _buildHistory(tp),
                      _buildInsights(tp),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  // -- Range selector ---------------------------------------------------------
  Widget _rangeSelector(ThemeProvider tp) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
    child: Row(
      children: List.generate(_ranges.length, (i) {
        final sel = i == _rangeIndex;
        return Expanded(
          child: GestureDetector(
            onTap: () { setState(() => _rangeIndex = i); _load(); },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: EdgeInsets.only(right: i < _ranges.length - 1 ? 8 : 0),
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: sel
                    ? (tp.isDark ? Colors.blueAccent : const Color(0xFF1565C0))
                    : tp.glassColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: sel ? Colors.transparent : tp.glassBorder),
              ),
              child: Text(
                _ranges[i],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: tp.fs(12),
                  fontWeight: FontWeight.w700,
                  color: sel ? Colors.white : tp.textSecondary,
                ),
              ),
            ),
          ),
        );
      }),
    ),
  );

  // -- Overview tab -----------------------------------------------------------
  Widget _buildOverview(ThemeProvider tp) {
    final rate = _adherenceRate;
    final rateColor = rate >= 80 ? Colors.green : rate >= 50 ? Colors.orange : Colors.redAccent;

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        _rangeSelector(tp),
        const SizedBox(height: 16),

        // Adherence ring
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _glassCard(tp, child: Column(children: [
            Text('Adherence Rate', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700, color: tp.textSecondary)),
            const SizedBox(height: 16),
            SizedBox(
              width: 130, height: 130,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox(
                  width: 130, height: 130,
                  child: CircularProgressIndicator(
                    value: rate / 100,
                    strokeWidth: 12,
                    backgroundColor: tp.textSecondary.withValues(alpha: 0.15),
                    valueColor: AlwaysStoppedAnimation<Color>(rateColor),
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('${rate.toStringAsFixed(0)}%',
                    style: TextStyle(fontSize: tp.fs(28), fontWeight: FontWeight.w900, color: rateColor)),
                  Text('on time', style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
                ]),
              ]),
            ),
            const SizedBox(height: 16),
            Text(
              rate >= 80 ? '?? Excellent adherence! Keep it up.'
                  : rate >= 50 ? '?? Room for improvement. Try not to miss doses.'
                  : '?? Low adherence. Please take your medicines on time.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary, height: 1.4),
            ),
          ])),
        ),

        const SizedBox(height: 12),

        // Stat cards row
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            Expanded(child: _statCard(tp, Icons.check_circle_rounded, 'Taken', '$_takenCount', Colors.green)),
            const SizedBox(width: 10),
            Expanded(child: _statCard(tp, Icons.cancel_rounded, 'Missed', '$_missedCount', Colors.redAccent)),
            const SizedBox(width: 10),
            Expanded(child: _statCard(tp, Icons.snooze_rounded, 'Snoozed', '$_snoozeCount', Colors.orange)),
            const SizedBox(width: 10),
            Expanded(child: _statCard(tp, Icons.handshake_rounded, 'Assisted', '$_assistedCount', Colors.teal)),
          ]),
        ),

        const SizedBox(height: 12),

        // Per-medicine breakdown
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text('Per Medicine', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700, color: tp.textSecondary)),
        ),
        const SizedBox(height: 8),
        ..._allMeds.map((med) {
          final name = med['name'] as String? ?? '';
          final takenLogs = _logs.where((l) => l['medicine_name'] == name && l['status'] == 'taken').length;
          final snoozeLogs = _actions.where((a) => a['medicine_name'] == name && (a['action'] as String? ?? '').startsWith('snoozed_')).length;
          final isTaken = takenLogs > 0;
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: _glassCard(tp, child: Row(children: [
              Container(
                width: 42, height: 42,
                decoration: BoxDecoration(
                  color: (isTaken ? Colors.green : Colors.redAccent).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(isTaken ? Icons.check_rounded : Icons.close_rounded,
                  color: isTaken ? Colors.green : Colors.redAccent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700, color: tp.textPrimary)),
                Text('${med['time'] ?? ''} � ${med['dosage'] ?? ''} � ${med['type'] ?? ''}',
                  style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
              ])),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: (isTaken ? Colors.green : Colors.redAccent).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(isTaken ? 'Taken' : 'Missed',
                    style: TextStyle(fontSize: tp.fs(10), fontWeight: FontWeight.w700,
                      color: isTaken ? Colors.green : Colors.redAccent)),
                ),
                if (snoozeLogs > 0) ...[
                  const SizedBox(height: 3),
                  Text('Snoozed $snoozeLogs�', style: TextStyle(fontSize: tp.fs(10), color: Colors.orange)),
                ],
              ]),
            ])),
          );
        }),
      ],
    );
  }

  // -- History tab ------------------------------------------------------------
  Widget _buildHistory(ThemeProvider tp) {
    if (_logs.isEmpty && _actions.isEmpty) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.history_rounded, size: 56, color: tp.textSecondary.withValues(alpha: 0.3)),
        const SizedBox(height: 12),
        Text('No activity yet', style: TextStyle(fontSize: tp.fs(15), color: tp.textSecondary)),
      ]));
    }

    // Merge logs + actions into a unified timeline
    final List<Map<String, dynamic>> timeline = [
      ..._logs.map((l) => {
        'time': l['taken_at'] as String? ?? '',
        'name': l['medicine_name'] as String? ?? '',
        'detail': '${l['dosage'] ?? ''} � ${l['status'] == 'assisted' ? 'Assisted by guardian' : 'Self-administered'}',
        'type': l['status'] as String? ?? 'taken',
      }),
      ..._actions.where((a) => (a['action'] as String? ?? '').startsWith('snoozed_')).map((a) => {
        'time': a['acted_at'] as String? ?? '',
        'name': a['medicine_name'] as String? ?? '',
        'detail': a['detail'] as String? ?? '',
        'type': 'snoozed',
      }),
    ];
    timeline.sort((a, b) => (b['time'] as String).compareTo(a['time'] as String));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        _rangeSelector(tp),
        const SizedBox(height: 16),
        ...timeline.map((item) {
          final type = item['type'] as String;
          final isTaken = type == 'taken';
          final isAssisted = type == 'assisted';
          final isSnoozed = type == 'snoozed';
          final color = isTaken ? Colors.green : isAssisted ? Colors.teal : isSnoozed ? Colors.orange : Colors.redAccent;
          final icon = isTaken ? Icons.check_circle_rounded : isAssisted ? Icons.handshake_rounded : isSnoozed ? Icons.snooze_rounded : Icons.cancel_rounded;
          final label = isTaken ? 'Taken' : isAssisted ? 'Assisted' : isSnoozed ? 'Snoozed' : 'Missed';
          DateTime? dt;
          try { dt = DateTime.parse(item['time'] as String); } catch (_) {}
          final timeStr = dt != null ? DateFormat('MMM d � h:mm a').format(dt.toLocal()) : '';
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _glassCard(tp, child: Row(children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item['name'] as String, style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700, color: tp.textPrimary)),
                Text(item['detail'] as String, style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary), maxLines: 1, overflow: TextOverflow.ellipsis),
              ])),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                  child: Text(label, style: TextStyle(fontSize: tp.fs(10), fontWeight: FontWeight.w700, color: color)),
                ),
                const SizedBox(height: 3),
                Text(timeStr, style: TextStyle(fontSize: tp.fs(10), color: tp.textSecondary)),
              ]),
            ])),
          );
        }),
      ],
    );
  }

  // -- Insights tab -----------------------------------------------------------
  Widget _buildInsights(ThemeProvider tp) {
    // Best streak: consecutive days with 100% adherence
    // Most snoozed medicine
    final snoozeByMed = <String, int>{};
    for (final a in _actions) {
      if ((a['action'] as String? ?? '').startsWith('snoozed_')) {
        final name = a['medicine_name'] as String? ?? '';
        snoozeByMed[name] = (snoozeByMed[name] ?? 0) + 1;
      }
    }
    final mostSnoozed = snoozeByMed.entries.isEmpty ? null
        : snoozeByMed.entries.reduce((a, b) => a.value >= b.value ? a : b);

    final takenByMed = <String, int>{};
    for (final l in _logs) {
      if (l['status'] == 'taken') {
        final name = l['medicine_name'] as String? ?? '';
        takenByMed[name] = (takenByMed[name] ?? 0) + 1;
      }
    }
    final mostConsistent = takenByMed.entries.isEmpty ? null
        : takenByMed.entries.reduce((a, b) => a.value >= b.value ? a : b);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        _rangeSelector(tp),
        const SizedBox(height: 16),

        _insightTile(tp,
          icon: Icons.emoji_events_rounded, color: Colors.amber,
          title: 'Best Adherence',
          value: '${_adherenceRate.toStringAsFixed(0)}%',
          subtitle: _rangeIndex == 0 ? 'Today' : 'Over ${_ranges[_rangeIndex]}',
        ),
        const SizedBox(height: 10),
        _insightTile(tp,
          icon: Icons.local_fire_department_rounded, color: Colors.deepOrange,
          title: 'Most Consistent',
          value: mostConsistent?.key ?? '�',
          subtitle: mostConsistent != null ? 'Taken ${mostConsistent.value}� in range' : 'No data yet',
        ),
        const SizedBox(height: 10),
        _insightTile(tp,
          icon: Icons.snooze_rounded, color: Colors.orange,
          title: 'Most Snoozed',
          value: mostSnoozed?.key ?? '�',
          subtitle: mostSnoozed != null ? 'Snoozed ${mostSnoozed.value}� in range' : 'No snoozes recorded',
        ),
        const SizedBox(height: 10),
        _insightTile(tp,
          icon: Icons.medication_rounded, color: Colors.blue,
          title: 'Active Medicines',
          value: '${_allMeds.length}',
          subtitle: 'Currently scheduled',
        ),
        const SizedBox(height: 10),
        _insightTile(tp,
          icon: Icons.handshake_rounded, color: Colors.teal,
          title: 'Guardian Assists',
          value: '$_assistedCount',
          subtitle: 'Times a guardian helped',
        ),

        const SizedBox(height: 20),
        _glassCard(tp, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('?? Tips', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700, color: tp.textPrimary)),
          const SizedBox(height: 10),
          ...[
            'Set a consistent daily routine to improve adherence.',
            'Use snooze only when necessary � too many snoozes can lead to missed doses.',
            'Connect a guardian to get reminders when you forget.',
            'Check your History tab regularly to spot patterns.',
          ].map((tip) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('� ', style: TextStyle(color: tp.textSecondary, fontSize: tp.fs(13))),
              Expanded(child: Text(tip, style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary, height: 1.4))),
            ]),
          )),
        ])),
      ],
    );
  }

  Widget _statCard(ThemeProvider tp, IconData icon, String label, String value, Color color) =>
    _glassCard(tp, padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, color: color, size: 22),
      const SizedBox(height: 6),
      Text(value, style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.w900, color: color)),
      Text(label, style: TextStyle(fontSize: tp.fs(10), color: tp.textSecondary), textAlign: TextAlign.center),
    ]));

  Widget _insightTile(ThemeProvider tp, {required IconData icon, required Color color, required String title, required String value, required String subtitle}) =>
    _glassCard(tp, child: Row(children: [
      Container(width: 46, height: 46, decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: color, size: 24)),
      const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary)),
        Text(value, style: TextStyle(fontSize: tp.fs(16), fontWeight: FontWeight.w800, color: tp.textPrimary)),
        Text(subtitle, style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
      ])),
    ]));

  Widget _glassCard(ThemeProvider tp, {required Widget child, EdgeInsets? padding}) =>
    ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: double.infinity,
          padding: padding ?? const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: tp.glassColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: tp.glassBorder, width: tp.glassBorderWidth),
          ),
          child: child,
        ),
      ),
    );
}

// -----------------------------------------------------------------------------
// HEALTH SUMMARY SCREEN
// -----------------------------------------------------------------------------
class _HealthSummaryScreen extends StatefulWidget {
  final UserAccount user;
  const _HealthSummaryScreen({required this.user});
  @override
  State<_HealthSummaryScreen> createState() => _HealthSummaryScreenState();
}

class _HealthSummaryScreenState extends State<_HealthSummaryScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _meds = [];
  int _takenThisWeek = 0;
  int _missedThisWeek = 0;
  int _snoozeThisWeek = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final me = widget.user;
    final now = DateTime.now();
    final weekStart = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6));
    try {
      final medsRaw = await supabase
          .from('medicines')
          .select('name, dosage, time, type, category, notes')
          .eq('user_email', me.email.toLowerCase())
          .eq('is_active', true);
      final logsRaw = await supabase
          .from('medicine_logs')
          .select('medicine_name, status')
          .eq('user_email', me.email.toLowerCase())
          .gte('taken_at', weekStart.toIso8601String());
      final actionsRaw = await supabase
          .from('patient_alarm_actions')
          .select('action')
          .eq('patient_email', me.email.toLowerCase())
          .gte('acted_at', weekStart.toIso8601String());
      if (mounted) {
        final logs = List<Map<String, dynamic>>.from(logsRaw as List);
        final actions = List<Map<String, dynamic>>.from(actionsRaw as List);
        final meds = List<Map<String, dynamic>>.from(medsRaw as List);
        final taken = logs.where((l) => l['status'] == 'taken').length;
        final snooze = actions.where((a) => (a['action'] as String? ?? '').startsWith('snoozed_')).length;
        final missed = (meds.length * 7) - taken;
        setState(() {
          _meds = meds;
          _takenThisWeek = taken;
          _missedThisWeek = missed.clamp(0, 9999);
          _snoozeThisWeek = snooze;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  // -- PDF generation ---------------------------------------------------------

  Future<void> _downloadPdf() async {
    final u = widget.user;
    final now = DateTime.now();
    final adherence = (_takenThisWeek + _missedThisWeek) == 0 ? 0.0
        : (_takenThisWeek / (_takenThisWeek + _missedThisWeek) * 100).clamp(0.0, 100.0);

    // Show progress
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Row(children: [
        SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
        SizedBox(width: 12),
        Text('Generating PDF�'),
      ]),
      duration: Duration(seconds: 10),
      backgroundColor: Color(0xFF1565C0),
      behavior: SnackBarBehavior.floating,
    ));

    try {
      final pdfBytes = await _buildPdf(u, adherence, now);
      final dir = await getTemporaryDirectory();
      final fileName = 'MediTrack_HealthSummary_${DateFormat('yyyyMMdd_HHmm').format(now)}.pdf';
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(pdfBytes);

      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      // Share the file � on Android this opens the system sheet (Save / Open with)
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/pdf')],
        subject: 'MediTrack Health Summary � ${u.fullName}',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Failed to generate PDF: $e'),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
    }
  }

  Future<Uint8List> _buildPdf(UserAccount u, double adherence, DateTime now) async {
    final pdf = pw.Document();

    // -- Colour palette ------------------------------------------------------
    const primary  = PdfColor(0.08, 0.40, 0.75);   // #1565C0
    const accent   = PdfColor(0.01, 0.53, 0.82);   // #0288D1
    const green    = PdfColor(0.22, 0.56, 0.24);   // #388E3C
    const red      = PdfColor(0.83, 0.18, 0.18);   // #D32F2F
    const orange   = PdfColor(0.96, 0.49, 0.00);   // #F57C00
    const bgLight  = PdfColor(0.96, 0.97, 0.98);   // #F5F7FA
    const bgCard   = PdfColors.white;
    const textDark = PdfColor(0.05, 0.11, 0.16);   // #0D1B2A
    const textGrey = PdfColor(0.33, 0.43, 0.48);   // #546E7A
    const divClr   = PdfColor(0.81, 0.85, 0.87);   // #CFD8DC
    const headerBg = PdfColor(0.08, 0.40, 0.75);   // same as primary

    final adherenceColor = adherence >= 80 ? green : adherence >= 50 ? orange : red;

    // -- Reusable builders ---------------------------------------------------
    pw.Widget sectionHeader(String title, PdfColor color) => pw.Container(
      margin: const pw.EdgeInsets.only(top: 16, bottom: 6),
      decoration: pw.BoxDecoration(color: bgLight),
      child: pw.Row(children: [
        // Left accent bar � separate container avoids borderRadius + non-uniform border conflict
        pw.Container(width: 3, height: 28, color: color),
        pw.SizedBox(width: 8),
        pw.Text(title,
          style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: color)),
      ]),
    );

    pw.Widget infoRow(String label, String value) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(children: [
        pw.SizedBox(width: 130,
          child: pw.Text(label,
            style: pw.TextStyle(fontSize: 9.5, color: textGrey))),
        pw.Expanded(child: pw.Text(value.isEmpty ? '\u2014' : value,
          style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: textDark))),
      ]),
    );

    pw.Widget dividerLine() => pw.Divider(color: divClr, thickness: 0.5, height: 8);

    pw.Widget statBox(String label, String value, PdfColor color) => pw.Expanded(
      child: pw.Container(
        margin: const pw.EdgeInsets.symmetric(horizontal: 3),
        padding: const pw.EdgeInsets.symmetric(vertical: 10),
        decoration: pw.BoxDecoration(
          color: bgLight,
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
          border: pw.Border.all(color: color, width: 1),
        ),
        child: pw.Column(children: [
          pw.Text(value,
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: color)),
          pw.SizedBox(height: 2),
          pw.Text(label,
            style: pw.TextStyle(fontSize: 8, color: textGrey)),
        ]),
      ),
    );

    pw.Widget medRow(Map<String, dynamic> m) => pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 5),
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        color: bgCard,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
        border: pw.Border.all(color: divClr, width: 0.6),
      ),
      child: pw.Row(children: [
        pw.Container(
          width: 6, height: 6,
          decoration: const pw.BoxDecoration(color: green, shape: pw.BoxShape.circle),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(m['name'] as String? ?? '',
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: textDark)),
            pw.Text(
              '${m['dosage'] ?? ''}  \u00b7  ${m['type'] ?? ''}  \u00b7  ${m['time'] ?? ''}',
              style: pw.TextStyle(fontSize: 8.5, color: textGrey)),
            if ((m['notes'] as String? ?? '').isNotEmpty)
              pw.Text(m['notes'] as String,
                style: pw.TextStyle(fontSize: 8, color: textGrey,
                  fontStyle: pw.FontStyle.italic)),
          ],
        )),
      ]),
    );

    // -- Page ----------------------------------------------------------------
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.symmetric(horizontal: 36, vertical: 36),
      build: (ctx) => [

        // -- Header banner (solid colour � gradients not supported) ---------
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: pw.BoxDecoration(
            color: headerBg,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text('MediTrack',
                  style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white)),
                pw.Text('Health Summary Report',
                  style: pw.TextStyle(fontSize: 11, color: PdfColors.grey300)),
              ]),
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                pw.Text(DateFormat('MMMM d, yyyy').format(now),
                  style: pw.TextStyle(fontSize: 9, color: PdfColors.grey300)),
                pw.Text(DateFormat('h:mm a').format(now),
                  style: pw.TextStyle(fontSize: 9, color: PdfColors.grey300)),
              ]),
            ],
          ),
        ),

        pw.SizedBox(height: 14),

        // -- Patient identity -----------------------------------------------
        pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: bgCard,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            border: pw.Border.all(color: divClr, width: 0.8),
          ),
          child: pw.Row(children: [
            pw.Container(
              width: 44, height: 44,
              decoration: const pw.BoxDecoration(color: primary, shape: pw.BoxShape.circle),
              child: pw.Center(child: pw.Text(
                u.firstName.isNotEmpty ? u.firstName[0].toUpperCase() : 'U',
                style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white),
              )),
            ),
            pw.SizedBox(width: 12),
            pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text(u.fullName,
                style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold,
                  color: textDark)),
              pw.Text(u.email,
                style: pw.TextStyle(fontSize: 9, color: textGrey)),
              pw.SizedBox(height: 3),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: pw.BoxDecoration(
                  color: bgLight,
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                  border: pw.Border.all(color: accent, width: 0.8),
                ),
                child: pw.Text(u.role,
                  style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold,
                    color: accent)),
              ),
            ]),
          ]),
        ),

        // -- This-week stats ------------------------------------------------
        sectionHeader('This Week\'s Adherence', primary),
        pw.Row(children: [
          statBox('Taken',   '$_takenThisWeek',  green),
          statBox('Missed',  '$_missedThisWeek', red),
          statBox('Snoozed', '$_snoozeThisWeek', orange),
          statBox('Rate',    '${adherence.toStringAsFixed(0)}%', adherenceColor),
        ]),
        pw.SizedBox(height: 8),

        // Adherence bar � outer track
        pw.Stack(children: [
          pw.Container(
            height: 10,
            decoration: pw.BoxDecoration(
              color: divClr,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
            ),
          ),
          pw.Container(
            height: 10,
            width: (PdfPageFormat.a4.availableWidth - 72) *
                (adherence / 100).clamp(0.0, 1.0),
            decoration: pw.BoxDecoration(
              color: adherenceColor,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
            ),
          ),
        ]),
        pw.SizedBox(height: 4),
        pw.Text(
          adherence >= 80
              ? 'Excellent adherence \u2014 keep it up!'
              : adherence >= 50
                  ? 'Room for improvement \u2014 try not to miss doses.'
                  : 'Low adherence \u2014 please take your medicines on time.',
          style: pw.TextStyle(fontSize: 8.5, color: adherenceColor,
            fontStyle: pw.FontStyle.italic),
        ),

        // -- Personal information -------------------------------------------
        sectionHeader('Personal Information', primary),
        pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: bgLight,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
          ),
          child: pw.Column(children: [
            infoRow('Date of Birth', u.dob),
            dividerLine(),
            infoRow('Gender',        u.gender),
            dividerLine(),
            infoRow('Phone',         u.phone),
          ]),
        ),

        // -- Health information ---------------------------------------------
        sectionHeader('Health Information', red),
        pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: bgLight,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
          ),
          child: pw.Column(children: [
            infoRow('Blood Type', u.bloodType),
            dividerLine(),
            infoRow('Weight',     u.weight.isEmpty ? '' : '${u.weight} kg'),
            dividerLine(),
            infoRow('Height',     u.height.isEmpty ? '' : '${u.height} cm'),
            dividerLine(),
            infoRow('Allergies',  u.allergies.isEmpty ? 'None' : u.allergies),
          ]),
        ),

        // -- Active medicines -----------------------------------------------
        sectionHeader('Active Medicines (${_meds.length})', green),
        if (_meds.isEmpty)
          pw.Text('No active medicines on record.',
            style: pw.TextStyle(fontSize: 9, color: textGrey,
              fontStyle: pw.FontStyle.italic))
        else
          pw.Column(children: _meds.map(medRow).toList()),

        // -- Emergency contact ----------------------------------------------
        sectionHeader('Emergency Contact', red),
        pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: const PdfColor(1.0, 0.95, 0.95),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            border: pw.Border.all(color: red, width: 0.6),
          ),
          child: pw.Column(children: [
            infoRow('Name',         u.emergencyName),
            dividerLine(),
            infoRow('Relationship', u.emergencyRelationship),
            dividerLine(),
            infoRow('Phone',        u.emergencyPhone),
          ]),
        ),

        pw.SizedBox(height: 24),

        // -- Footer ---------------------------------------------------------
        pw.Divider(color: divClr, thickness: 0.5),
        pw.SizedBox(height: 4),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Generated by MediTrack \u00b7 ${DateFormat('MMM d, yyyy \u00b7 h:mm a').format(now)}',
              style: pw.TextStyle(fontSize: 7.5, color: textGrey)),
            pw.Text('CONFIDENTIAL \u2014 For medical use only',
              style: pw.TextStyle(fontSize: 7.5, color: textGrey,
                fontStyle: pw.FontStyle.italic)),
          ],
        ),
      ],
    ));

    return pdf.save();
  }

  Widget _glassCard(ThemeProvider tp, {required Widget child, EdgeInsets? padding}) =>
    ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: double.infinity,
          padding: padding ?? const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: tp.glassColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: tp.glassBorder, width: tp.glassBorderWidth),
          ),
          child: child,
        ),
      ),
    );

  Widget _infoRow(ThemeProvider tp, IconData icon, String label, String value, Color color) =>
    Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Container(
          width: 34, height: 34,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 17),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary))),
        Text(value.isEmpty ? '�' : value,
          style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700, color: tp.textPrimary)),
      ]),
    );

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final u = widget.user;
    final adherence = (_takenThisWeek + _missedThisWeek) == 0 ? 0.0
        : (_takenThisWeek / (_takenThisWeek + _missedThisWeek) * 100).clamp(0.0, 100.0);
    final adherenceColor = adherence >= 80 ? Colors.green : adherence >= 50 ? Colors.orange : Colors.redAccent;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      extendBody: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: tp.textPrimary),
        title: Text('Health Summary', style: TextStyle(color: tp.textPrimary, fontWeight: FontWeight.bold, fontSize: tp.fs(18))),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: tp.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.download_rounded),
            tooltip: 'Download PDF',
            onPressed: _downloadPdf,
          ),
          IconButton(
            icon: const Icon(Icons.share_rounded),
            tooltip: 'Share Summary',
            onPressed: () {
              final buf = StringBuffer();
              buf.writeln('?? Health Summary � ${u.fullName}');
              buf.writeln('Generated: ${DateFormat('MMM d, yyyy').format(DateTime.now())}');
              buf.writeln('');
              buf.writeln('?? Personal Info');
              buf.writeln('  DOB: ${u.dob.isEmpty ? "�" : u.dob}');
              buf.writeln('  Gender: ${u.gender.isEmpty ? "�" : u.gender}');
              buf.writeln('  Blood Type: ${u.bloodType.isEmpty ? "�" : u.bloodType}');
              buf.writeln('  Weight: ${u.weight.isEmpty ? "�" : "${u.weight} kg"}');
              buf.writeln('  Height: ${u.height.isEmpty ? "�" : "${u.height} cm"}');
              buf.writeln('  Allergies: ${u.allergies.isEmpty ? "None" : u.allergies}');
              buf.writeln('');
              buf.writeln('?? Active Medicines (${_meds.length})');
              for (final m in _meds) {
                buf.writeln('  � ${m['name']} � ${m['dosage']} at ${m['time']}');
              }
              buf.writeln('');
              buf.writeln('?? This Week');
              buf.writeln('  Taken: $_takenThisWeek  Missed: $_missedThisWeek  Snoozed: $_snoozeThisWeek');
              buf.writeln('  Adherence: ${adherence.toStringAsFixed(0)}%');
              buf.writeln('');
              buf.writeln('?? Emergency Contact');
              buf.writeln('  ${u.emergencyName.isEmpty ? "�" : u.emergencyName} (${u.emergencyRelationship.isEmpty ? "�" : u.emergencyRelationship})');
              buf.writeln('  ${u.emergencyPhone.isEmpty ? "�" : u.emergencyPhone}');
              Share.share(buf.toString());
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(child: _buildBackground()),
          SafeArea(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                    children: [
                      // Profile header
                      _glassCard(tp, child: Row(children: [
                        Container(
                          width: 60, height: 60,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
                              begin: Alignment.topLeft, end: Alignment.bottomRight,
                            ),
                          ),
                          child: Center(child: Text(
                            u.firstName.isNotEmpty ? u.firstName[0].toUpperCase() : 'U',
                            style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
                          )),
                        ),
                        const SizedBox(width: 14),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(u.fullName, style: TextStyle(fontSize: tp.fs(17), fontWeight: FontWeight.w800, color: tp.textPrimary)),
                          Text(u.email, style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary)),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.blue.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(u.role, style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: Colors.blue)),
                          ),
                        ])),
                      ])),

                      const SizedBox(height: 12),

                      // This week stats
                      Row(children: [
                        Expanded(child: _glassCard(tp, padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8), child: Column(children: [
                          Icon(Icons.check_circle_rounded, color: Colors.green, size: 24),
                          const SizedBox(height: 6),
                          Text('$_takenThisWeek', style: TextStyle(fontSize: tp.fs(20), fontWeight: FontWeight.w900, color: Colors.green)),
                          Text('Taken', style: TextStyle(fontSize: tp.fs(10), color: tp.textSecondary)),
                        ]))),
                        const SizedBox(width: 8),
                        Expanded(child: _glassCard(tp, padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8), child: Column(children: [
                          Icon(Icons.cancel_rounded, color: Colors.redAccent, size: 24),
                          const SizedBox(height: 6),
                          Text('$_missedThisWeek', style: TextStyle(fontSize: tp.fs(20), fontWeight: FontWeight.w900, color: Colors.redAccent)),
                          Text('Missed', style: TextStyle(fontSize: tp.fs(10), color: tp.textSecondary)),
                        ]))),
                        const SizedBox(width: 8),
                        Expanded(child: _glassCard(tp, padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8), child: Column(children: [
                          Icon(Icons.snooze_rounded, color: Colors.orange, size: 24),
                          const SizedBox(height: 6),
                          Text('$_snoozeThisWeek', style: TextStyle(fontSize: tp.fs(20), fontWeight: FontWeight.w900, color: Colors.orange)),
                          Text('Snoozed', style: TextStyle(fontSize: tp.fs(10), color: tp.textSecondary)),
                        ]))),
                        const SizedBox(width: 8),
                        Expanded(child: _glassCard(tp, padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8), child: Column(children: [
                          Icon(Icons.bar_chart_rounded, color: adherenceColor, size: 24),
                          const SizedBox(height: 6),
                          Text('${adherence.toStringAsFixed(0)}%', style: TextStyle(fontSize: tp.fs(16), fontWeight: FontWeight.w900, color: adherenceColor)),
                          Text('Rate', style: TextStyle(fontSize: tp.fs(10), color: tp.textSecondary)),
                        ]))),
                      ]),

                      const SizedBox(height: 12),

                      // Personal info
                      _sectionHeader(tp, Icons.person_rounded, 'Personal Information', Colors.blue),
                      const SizedBox(height: 8),
                      _glassCard(tp, child: Column(children: [
                        _infoRow(tp, Icons.cake_rounded, 'Date of Birth', u.dob, Colors.pink),
                        _divider(tp),
                        _infoRow(tp, Icons.wc_rounded, 'Gender', u.gender, Colors.purple),
                        _divider(tp),
                        _infoRow(tp, Icons.phone_rounded, 'Phone', u.phone, Colors.teal),
                      ])),

                      const SizedBox(height: 12),

                      // Health info
                      _sectionHeader(tp, Icons.favorite_rounded, 'Health Information', Colors.redAccent),
                      const SizedBox(height: 8),
                      _glassCard(tp, child: Column(children: [
                        _infoRow(tp, Icons.bloodtype_rounded, 'Blood Type', u.bloodType, Colors.red),
                        _divider(tp),
                        _infoRow(tp, Icons.monitor_weight_rounded, 'Weight', u.weight.isEmpty ? '' : '${u.weight} kg', Colors.orange),
                        _divider(tp),
                        _infoRow(tp, Icons.height_rounded, 'Height', u.height.isEmpty ? '' : '${u.height} cm', Colors.blue),
                        _divider(tp),
                        _infoRow(tp, Icons.warning_amber_rounded, 'Allergies', u.allergies.isEmpty ? 'None' : u.allergies, Colors.amber),
                      ])),

                      const SizedBox(height: 12),

                      // Active medicines
                      _sectionHeader(tp, Icons.medication_rounded, 'Active Medicines (${_meds.length})', Colors.green),
                      const SizedBox(height: 8),
                      if (_meds.isEmpty)
                        _glassCard(tp, child: Center(child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text('No active medicines', style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary)),
                        )))
                      else
                        ..._meds.map((m) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _glassCard(tp, child: Row(children: [
                            Container(
                              width: 40, height: 40,
                              decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                              child: const Icon(Icons.medication_rounded, color: Colors.green, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(m['name'] as String? ?? '', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700, color: tp.textPrimary)),
                              Text('${m['dosage'] ?? ''} � ${m['type'] ?? ''} � ${m['time'] ?? ''}',
                                style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
                              if ((m['notes'] as String? ?? '').isNotEmpty)
                                Text(m['notes'] as String, style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary, fontStyle: FontStyle.italic)),
                            ])),
                          ])),
                        )),

                      const SizedBox(height: 12),

                      // Emergency contact
                      _sectionHeader(tp, Icons.emergency_rounded, 'Emergency Contact', Colors.redAccent),
                      const SizedBox(height: 8),
                      _glassCard(tp, child: Column(children: [
                        _infoRow(tp, Icons.person_rounded, 'Name', u.emergencyName, Colors.redAccent),
                        _divider(tp),
                        _infoRow(tp, Icons.people_rounded, 'Relationship', u.emergencyRelationship, Colors.orange),
                        _divider(tp),
                        Row(children: [
                          Container(
                            width: 34, height: 34,
                            decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                            child: const Icon(Icons.phone_rounded, color: Colors.green, size: 17),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Text('Phone', style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary))),
                          if (u.emergencyPhone.isNotEmpty)
                            GestureDetector(
                              onTap: () async {
                                final uri = Uri(scheme: 'tel', path: u.emergencyPhone);
                                if (await canLaunchUrl(uri)) launchUrl(uri);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  const Icon(Icons.call_rounded, color: Colors.green, size: 14),
                                  const SizedBox(width: 4),
                                  Text(u.emergencyPhone, style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700, color: Colors.green)),
                                ]),
                              ),
                            )
                          else
                            Text('�', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700, color: tp.textPrimary)),
                        ]),
                      ])),

                      const SizedBox(height: 20),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(ThemeProvider tp, IconData icon, String title, Color color) =>
    Row(children: [
      Container(width: 30, height: 30, decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)), child: Icon(icon, color: color, size: 16)),
      const SizedBox(width: 8),
      Text(title, style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700, color: tp.textSecondary, letterSpacing: 0.3)),
    ]);

  Widget _divider(ThemeProvider tp) => Divider(height: 12, thickness: 0.5, color: tp.textSecondary.withValues(alpha: 0.15));
}

