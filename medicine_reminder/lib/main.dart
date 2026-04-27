import 'dart:ui' as ui;
import 'dart:ui';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

// ── Capitalize first letter of every word ─────────────────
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

// ── Capitalize first letter of each sentence ──────────────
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

// ── Force all characters to uppercase ─────────────────────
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
// 🎨 THEME PROVIDER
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
  }

  void toggle() {
    _isDark = !_isDark;
    notifyListeners();
  }

  // ── Notification Settings ─────────────────────────────
  bool medicineReminders = true;
  // alarmSound: 0 = Default, 1 = From Files
  int alarmSoundIndex = 0;
  static const List<String> alarmSoundLabels = ['Default', 'From Files'];
  bool vibration = true;
  // snoozeDuration slider
  double snoozeDurationMin = 10; // 5–30 mins
  int snoozeCount = 3; // 0–10 snoozes

  // ── Reminder Settings ─────────────────────────────────
  bool autoSnooze = false;
  bool repeatUntilTaken = true;
  // notificationVolume: 0=0%, 1=20%, 2=40%, 3=60%, 4=80%, 5=100%
  int notificationVolumeIndex = 4;
  static const List<String> volumeLabels = [
    '0%',
    '20%',
    '40%',
    '60%',
    '80%',
    '100%',
  ];

  // ── Personalization ───────────────────────────────────
  // language index
  int languageIndex = 0;
  static const List<Map<String, String>> languages = [
    {'name': 'English', 'flag': '🇺🇸'},
    {'name': 'Filipino', 'flag': '🇵🇭'},
    {'name': 'Korean', 'flag': '🇰🇷'},
    {'name': 'Japanese', 'flag': '🇯🇵'},
  ];

  // ── Privacy & Security ────────────────────────────────
  // appLock: 0=Off, 1=PIN4, 2=PIN8, 3=Fingerprint
  int appLockMode = 0;
  String appLockPin = '';

  void update(VoidCallback fn) {
    fn();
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
// 🗄️ USER DATABASE SYSTEM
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
// 💊 MEDICINE MODEL
//////////////////////////////////////////////////////////////

class Medicine {
  String id;
  String name;
  String dosage;
  String frequency; // e.g. "Once daily", "Twice daily"
  String time; // primary time e.g. "8:00 AM"
  String startDate;
  String endDate;
  String notes;
  String type; // Tablet, Capsule, Liquid, Injection, Other
  String category; // e.g. Antibiotic, Vitamin, etc.
  bool isActive;
  Color color;
  IconData icon;

  Medicine({
    required this.id,
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.time,
    required this.startDate,
    this.endDate = '',
    this.notes = '',
    this.type = 'Tablet',
    this.category = 'General',
    this.isActive = true,
    required this.color,
    required this.icon,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'dosage': dosage,
    'frequency': frequency,
    'time': time,
    'startDate': startDate,
    'endDate': endDate,
    'notes': notes,
    'type': type,
    'category': category,
    'isActive': isActive,
    'color': color,
    'icon': icon,
  };
}

class MedicineStore {
  static final List<Medicine> medicines = [
    Medicine(
      id: '1',
      name: 'Amoxicillin',
      dosage: '500mg',
      frequency: 'Twice daily',
      time: '8:00 AM',
      startDate: '2025-01-01',
      endDate: '2025-01-14',
      notes: 'Take after meal',
      type: 'Capsule',
      category: 'Antibiotic',
      color: const Color(0xFF4CAF50),
      icon: Icons.medication_liquid_rounded,
    ),
    Medicine(
      id: '2',
      name: 'Metformin',
      dosage: '850mg',
      frequency: 'Once daily',
      time: '12:00 PM',
      startDate: '2025-01-01',
      notes: 'Take with food',
      type: 'Tablet',
      category: 'Diabetes',
      color: const Color(0xFF2196F3),
      icon: Icons.medication_rounded,
    ),
    Medicine(
      id: '3',
      name: 'Lisinopril',
      dosage: '10mg',
      frequency: 'Once daily',
      time: '8:00 PM',
      startDate: '2025-01-01',
      notes: 'Avoid alcohol',
      type: 'Tablet',
      category: 'Blood Pressure',
      color: const Color(0xFFFF9800),
      icon: Icons.favorite_rounded,
    ),
  ];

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

  static String generateId() =>
      DateTime.now().millisecondsSinceEpoch.toString();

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

Future<void> addUser() async {
  await supabase.from('users').insert({
    'name': 'Sabrina',
    'email': 'sabrina@email.com',
  });
}

Future<List<dynamic>> getUsers() async {
  return await supabase.from('users').select();
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://yafebxkroenufhajlefs.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InlhZmVieGtyb2VudWZoYWpsZWZzIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzQ5NDg3NDMsImV4cCI6MjA5MDUyNDc0M30.eE_SjDDJAoH2lVVf_7Tliul0FFse3qeThoWF0FWuvio',
  );

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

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
      theme: ThemeData(
        brightness: themeProvider.isDark ? Brightness.dark : Brightness.light,
        colorSchemeSeed: Colors.blue,
      ),
      home: const OnboardingScreen(),
    );
  }
}

//////////////////////////////////////////////////////////////
// 🚀 ONBOARDING SCREEN
//////////////////////////////////////////////////////////////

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
// 🔔 NOTIFICATION PERMISSION SCREEN
//////////////////////////////////////////////////////////////

class NotificationPermissionScreen extends StatelessWidget {
  const NotificationPermissionScreen({super.key});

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
                    onTap: () => Navigator.pop(context),
                    child: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Color(0xFF78909C),
                      size: 20,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(
                            0xFF29B6F6,
                          ).withValues(alpha: 0.25),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.medical_services_rounded,
                      color: Color(0xFF29B6F6),
                      size: 24,
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(width: 20),
                ],
              ),
              const SizedBox(height: 32),
              const Text(
                'Turn on Notification',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0D1B2A),
                ),
              ),
              const SizedBox(height: 28),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF4FF),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFB3DFF7)),
                ),
                child: Column(
                  children: [
                    Container(
                      height: 8,
                      width: 60,
                      decoration: BoxDecoration(
                        color: const Color(0xFFB3DFF7),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFF29B6F6,
                            ).withValues(alpha: 0.12),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: const BoxDecoration(
                              color: Color(0xFFEAF4FF),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.notifications_active_rounded,
                              color: Color(0xFF29B6F6),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'MediTrack',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0D1B2A),
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                'Best medicine reminder App !',
                                style: TextStyle(
                                  color: Color(0xFF78909C),
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              color: Color(0xFF29B6F6),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
              const SizedBox(height: 36),
              _notifFeature('Remaining days notification'),
              const SizedBox(height: 18),
              _notifFeature('Medicine reminder alarm'),
              const SizedBox(height: 18),
              _notifFeature('Health tips notification'),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF29B6F6),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    elevation: 4,
                    shadowColor: const Color(0xFF29B6F6).withValues(alpha: 0.4),
                  ),
                  onPressed: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const AuthScreen()),
                  ),
                  child: const Text(
                    'TURN ON',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 19,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                ),
                child: const Text(
                  'Skip this',
                  style: TextStyle(color: Color(0xFF78909C), fontSize: 18),
                ),
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }

  Widget _notifFeature(String label) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: Color(0xFF29B6F6),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 16),
        Text(
          label,
          style: const TextStyle(fontSize: 19, color: Color(0xFF37474F)),
        ),
      ],
    );
  }
}

//////////////////////////////////////////////////////////////
// 🔐 AUTH SCREEN
//////////////////////////////////////////////////////////////

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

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

  void _login() {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    setState(() {
      if (_selectedRole == null) {
        _loginError = "Please select your role.";
      } else if (UserDatabase.find(email, _selectedRole!) != null &&
          UserDatabase.find(email, _selectedRole!)!.password == pass) {
        UserDatabase.currentUser = UserDatabase.find(email, _selectedRole!);
        UserDatabase.recordLogin(UserDatabase.currentUser!);
        _loginError = "";
        _passCtrl.clear();
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
        );
      } else {
        _loginError = "Invalid email, password, or role.";
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final size = MediaQuery.of(context).size;

    return Scaffold(
      extendBodyBehindAppBar: true,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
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
                              // ── Logo + title ────────────────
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

                              // ── Fields ──────────────────────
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

// ── Sweeping light border painter ─────────────────────────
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

    // Base border — very faint, always visible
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

    // Draw glow layers — outermost widest and faintest, innermost sharp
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
// 📝 CREATE ACCOUNT SCREEN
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

  void _handleRegistration() {
    final email = emailController.text.trim();
    final phone = phoneController.text.trim();
    setState(() {
      if (firstNameController.text.isEmpty ||
          lastNameController.text.isEmpty ||
          email.isEmpty ||
          passwordController.text.isEmpty ||
          dobController.text.isEmpty ||
          phone.isEmpty ||
          selectedGender == null ||
          selectedRole == null) {
        registerError = "All fields are required.";
      } else if (!_isValidPhWithCode(phone, _countryCode)) {
        registerError = _countryCode == "+63"
            ? "Enter a valid PH number (e.g. 9171234567 or 09171234567)."
            : "Enter a valid phone number for the selected country.";
      } else if (UserDatabase.hasAccount(email, selectedRole!)) {
        registerError = "An account with this email and role already exists.";
      } else if (!_isStrongPassword(passwordController.text)) {
        registerError =
            "Password must be 8+ chars with uppercase, lowercase, and a number.";
      } else if (passwordController.text != confirmPasswordController.text) {
        registerError = "Passwords don't match.";
      } else {
        final newAcc = UserAccount(
          firstName: firstNameController.text.trim(),
          lastName: lastNameController.text.trim(),
          email: email,
          password: passwordController.text,
          dob: dobController.text,
          gender: selectedGender!,
          role: selectedRole!,
          phone: '$_countryCode $phone',
        );
        UserDatabase.add(newAcc);
        registerError = "";
        final createdRole = selectedRole!;
        if (widget.isAddAccountMode) {
          // Switch to the new account immediately
          UserDatabase.currentUser = newAcc;
          UserDatabase.recordLogin(newAcc);
          _showCenterDialog(
            context,
            icon: Icons.check_circle_rounded,
            iconColor: Colors.green,
            title: "Account Added!",
            message: "Switched to your new $createdRole account.",
            onDismiss: () => Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const DashboardScreen()),
              (route) => false,
            ),
          );
        } else {
          _showCenterDialog(
            context,
            icon: Icons.check_circle_rounded,
            iconColor: Colors.green,
            title: "Account Created!",
            message:
                "Your $createdRole account has been created successfully. You can now log in.",
            onDismiss: () => Navigator.pop(context),
          );
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return Scaffold(
      extendBodyBehindAppBar: true,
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
// 🔑 FORGOT PASSWORD SCREEN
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

  void sendCode() {
    String email = emailController.text.trim();
    setState(() {
      if (UserDatabase.accounts.values.any(
        (a) => a.email.toLowerCase() == email.toLowerCase(),
      )) {
        generatedCode = (Random().nextInt(9000) + 1000).toString();
        resetError = "";
        _showCenterDialog(
          context,
          icon: Icons.mark_email_read_rounded,
          iconColor: Colors.blueAccent,
          title: "Code Sent",
          message: "Your verification code is: $generatedCode",
          onDismiss: () {},
        );
        step = 2;
      } else {
        resetError = "Email not found. Sign up on MediTrack!";
      }
    });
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

  void finalizeReset() {
    String email = emailController.text.trim();
    setState(() {
      if (newPassController.text.isEmpty ||
          confirmPassController.text.isEmpty) {
        resetError = "Password shouldn't be empty!";
      } else if (!_isStrongPassword(newPassController.text)) {
        resetError =
            "Password must be 8+ chars with uppercase, lowercase, and a number.";
      } else if (newPassController.text != confirmPassController.text) {
        resetError = "Passwords don't match!";
      } else {
        UserDatabase.accounts.forEach((k, v) {
          if (v.email.toLowerCase() == email.toLowerCase()) {
            v.password = newPassController.text;
          }
        });
        resetError = "";
        _showCenterDialog(
          context,
          icon: Icons.lock_open_rounded,
          iconColor: Colors.green,
          title: "Password Updated!",
          message: "Your password has been changed successfully.",
          onDismiss: () => Navigator.pop(context),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return Scaffold(
      extendBodyBehindAppBar: true,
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
// 📅 DASHBOARD SCREEN
//////////////////////////////////////////////////////////////

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int selectedIndex = 0;
  late final VoidCallback _themeListener;

  int _calendarMonth = DateTime.now().month;
  int _calendarYear = DateTime.now().year;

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

  void _onItemTapped(int index) => setState(() => selectedIndex = index);

  // ── Time-based greeting ───────────────────────────────────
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
    'Hope you have a wonderful day ahead!',
    'Stay healthy and keep smiling today. 😊',
    'Remember to take your medicines on time! 💊',
    "You're doing amazing — keep it up! 💪",
    'Wishing you a day full of good health.',
    'Small steps every day lead to big changes.',
    'Stay hydrated and take care of yourself! 💧',
    'A healthy you is a happy you. 🌈',
    'Today is a great day to feel your best!',
    'Sending you positive vibes today! ✨',
    'Take care of your body — it is your home.',
    "One day at a time — you've got this!",
    'Your health journey matters. Keep going!',
    'Every dose on time is a win. 🏆',
    'Breathe deep, stay calm, have a great day.',
    'Make today count — you deserve the best!',
    'Good health is the greatest wealth. 🌻',
    'Believe in yourself — today is your day!',
    "Life's better when you're feeling well! 🌸",
    'Stay consistent — your future self will thank you.',
    "You're stronger than you think. Keep shining! ✨",
    'Enjoy today to the fullest — you deserve it.',
    'Your wellness is our priority. Have a great day!',
    "Don't forget: rest is part of healing too. 💙",
    'Great days start with healthy habits!',
    "We're rooting for you every step of the way.",
    'Cherish your health — it is your greatest asset.',
    'A little progress each day adds up to big results.',
    'Keep going — every step forward counts!',
    'Here is to a happy, healthy day ahead! 🌟',
  ];

  String _dailyMessage(String name) {
    final now = DateTime.now();
    final seed = now.year * 10000 + now.month * 100 + now.day;
    return _messages[seed % _messages.length];
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final String firstName =
        UserDatabase.currentUser?.fullName.split(' ').first ?? "User";

    final List<Widget> pages = [
      _buildMainDashboard(firstName),
      MedsScreen(onMedicinesChanged: () => setState(() {})),
      HistoryScreen(),
      _buildGuardianPage(),
      _buildSettingsPage(),
    ];

    return Scaffold(
      body: Stack(children: [_buildBackground(), pages[selectedIndex]]),
      bottomNavigationBar: _buildPillNavBar(tp),
    );
  }

  // ── PILL-STYLE NAVIGATION BAR ────────────────────────────

  Widget _buildPillNavBar(ThemeProvider tp) {
    final items = [
      {'icon': Icons.calendar_month_rounded, 'label': 'Schedule'},
      {'icon': Icons.medication_rounded, 'label': 'Meds'},
      {'icon': Icons.history_rounded, 'label': 'History'},
      {'icon': Icons.family_restroom_rounded, 'label': 'Guardian'},
      {'icon': Icons.settings_rounded, 'label': 'Settings'},
    ];

    return Container(
      color: tp.bottomNavBg,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 20),
      child: Container(
        height: 62,
        decoration: BoxDecoration(
          color: tp.isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFDDE8F5),
          borderRadius: BorderRadius.circular(36),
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

  // ── MAIN DASHBOARD ──────────────────────────────────────

  Widget _buildMainDashboard(String firstName) {
    final tp = themeProvider;
    final activeMeds = MedicineStore.medicines.where((m) => m.isActive).toList()
      ..sort((a, b) => a.time.compareTo(b.time));

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          // ── Header ──────────────────────────────────────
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
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ProfileScreen(),
                          ),
                        ).then((_) => setState(() {})),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: const Color(
                                  0xFF1565C0,
                                ).withValues(alpha: 0.35),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              UserDatabase.currentUser?.firstName.isNotEmpty ==
                                      true
                                  ? UserDatabase.currentUser!.firstName[0]
                                        .toUpperCase()
                                  : 'U',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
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

          // ── Greeting card ──────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: _buildGlassContainer(
                width: double.infinity,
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

          // ── "Today's Medicines" label ──────────────────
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

          // ── Priority medicine box (next to take) ──────────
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
                          child: Row(
                            children: [
                              Icon(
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
                                      'No more medicines remaining.',
                                      style: TextStyle(
                                        fontSize: tp.fs(14),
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
                    )
                  : _buildPriorityMedBox(activeMeds.first, tp),
            ),
          ),

          // ── Remaining count hint ──────────────────────────
          if (activeMeds.length > 1)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: Row(
                  children: [
                    Icon(
                      Icons.medication_rounded,
                      size: 18,
                      color: tp.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '+ ${activeMeds.length - 1} more medicine${activeMeds.length - 1 == 1 ? '' : 's'}',
                      style: TextStyle(
                        fontSize: tp.fs(14),
                        fontWeight: FontWeight.w500,
                        color: tp.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TodaysMedicinesScreen(),
                        ),
                      ).then((_) => setState(() {})),
                      child: Text(
                        'View all',
                        style: TextStyle(
                          fontSize: tp.fs(13),
                          color: tp.accentText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // ── Compact full-month calendar ────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: _buildCompactCalendar(tp),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  // ── PRIORITY MEDICINE BOX ───────────────────────────────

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
                    child: Icon(med.icon, color: color, size: 28),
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
                          '${med.dosage} · ${med.type}',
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

  // ── COMPACT FULL-MONTH CALENDAR ──────────────────────────

  Widget _buildCompactCalendar(ThemeProvider tp) {
    final now = DateTime.now();
    final daysInMonth = DateTime(_calendarYear, _calendarMonth + 1, 0).day;
    final firstWeekday = DateTime(_calendarYear, _calendarMonth, 1).weekday % 7;
    const dayLabels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    final displayedMonthName = DateFormat(
      'MMMM yyyy',
    ).format(DateTime(_calendarYear, _calendarMonth)).toUpperCase();

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          decoration: BoxDecoration(
            color: tp.glassColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: tp.glassBorder,
              width: tp.glassBorderWidth,
            ),
          ),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            children: [
              // ── Month navigation row ──────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Prev button
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        if (_calendarMonth == 1) {
                          _calendarMonth = 12;
                          _calendarYear--;
                        } else {
                          _calendarMonth--;
                        }
                      });
                    },
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Colors.blueAccent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.chevron_left_rounded,
                        color: tp.accentText,
                        size: 22,
                      ),
                    ),
                  ),

                  // Month + year label — tap to jump to today's month
                  GestureDetector(
                    onTap: () => setState(() {
                      _calendarMonth = now.month;
                      _calendarYear = now.year;
                    }),
                    child: Column(
                      children: [
                        Text(
                          displayedMonthName,
                          style: TextStyle(
                            fontSize: tp.fs(13),
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.8,
                            color: tp.textPrimary,
                          ),
                        ),
                        if (_calendarMonth != now.month ||
                            _calendarYear != now.year)
                          Text(
                            'tap to go back',
                            style: TextStyle(
                              fontSize: tp.fs(9),
                              color: Colors.blueAccent.withValues(alpha: 0.7),
                              letterSpacing: 0.5,
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Next button
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        if (_calendarMonth == 12) {
                          _calendarMonth = 1;
                          _calendarYear++;
                        } else {
                          _calendarMonth++;
                        }
                      });
                    },
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Colors.blueAccent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.chevron_right_rounded,
                        color: tp.accentText,
                        size: 22,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // ── Day-of-week headers ───────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: dayLabels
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

              // ── Date grid ────────────────────────────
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
                itemBuilder: (context, index) {
                  if (index < firstWeekday) return const SizedBox.shrink();
                  final day = index - firstWeekday + 1;
                  final isToday =
                      day == now.day &&
                      _calendarMonth == now.month &&
                      _calendarYear == now.year;
                  return Container(
                    decoration: BoxDecoration(
                      color: isToday ? Colors.blueAccent : tp.calendarOther,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        '$day',
                        style: TextStyle(
                          fontSize: tp.fs(11),
                          fontWeight: isToday
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: isToday ? Colors.white : tp.textPrimary,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── GUARDIAN / FAMILY TRACKING PAGE ─────────────────────

  Widget _buildGuardianPage() {
    final tp = themeProvider;

    Widget featureCard({
      required IconData icon,
      required Color color,
      required String title,
      required String subtitle,
      String? badge,
    }) {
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
          // ── Header ────────────────────────────────────────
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
                  // ── Status banner ─────────────────────────
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: tp.isDark
                                ? [
                                    Colors.teal.withValues(alpha: 0.25),
                                    Colors.cyan.withValues(alpha: 0.15),
                                  ]
                                : [
                                    Colors.teal.withValues(alpha: 0.18),
                                    Colors.cyan.withValues(alpha: 0.10),
                                  ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.teal.withValues(alpha: 0.3),
                          ),
                        ),
                        padding: const EdgeInsets.all(18),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: Colors.teal.withValues(alpha: 0.2),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.shield_rounded,
                                color: Colors.teal,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Monitoring Active',
                                    style: TextStyle(
                                      fontSize: tp.fs(15),
                                      fontWeight: FontWeight.w700,
                                      color: tp.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '0 guardians connected · Set up to get started',
                                    style: TextStyle(
                                      fontSize: tp.fs(12),
                                      color: tp.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                color: Colors.teal,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // ── Guardians section ─────────────────────
                  sectionTitle('Guardians & Family'),
                  Column(
                    children: [
                      featureCard(
                        icon: Icons.person_add_rounded,
                        color: Colors.teal,
                        title: 'Add Guardian',
                        subtitle:
                            'Invite a family member or caregiver to monitor your medication.',
                      ),
                      const SizedBox(height: 10),
                      featureCard(
                        icon: Icons.people_rounded,
                        color: Colors.indigo,
                        title: 'Manage Guardians',
                        subtitle:
                            'View and manage who has access to your health activity.',
                        badge: 'Coming Soon',
                      ),
                      const SizedBox(height: 10),
                      featureCard(
                        icon: Icons.link_rounded,
                        color: Colors.deepPurple,
                        title: 'Share Access Link',
                        subtitle:
                            'Generate a secure link to share your medication schedule.',
                        badge: 'Coming Soon',
                      ),
                    ],
                  ),

                  // ── Tracking & Alerts section ─────────────
                  sectionTitle('Tracking & Alerts'),
                  Column(
                    children: [
                      featureCard(
                        icon: Icons.notifications_active_rounded,
                        color: Colors.orange,
                        title: 'Missed Dose Alerts',
                        subtitle:
                            'Guardians get notified automatically when you miss a dose.',
                        badge: 'Coming Soon',
                      ),
                      const SizedBox(height: 10),
                      featureCard(
                        icon: Icons.location_on_rounded,
                        color: Colors.pink,
                        title: 'Location Sharing',
                        subtitle:
                            'Optionally share your location with trusted guardians.',
                        badge: 'Coming Soon',
                      ),
                      const SizedBox(height: 10),
                      featureCard(
                        icon: Icons.bar_chart_rounded,
                        color: Colors.blue,
                        title: 'Activity Reports',
                        subtitle:
                            'Weekly medication adherence reports sent to your guardians.',
                        badge: 'Coming Soon',
                      ),
                    ],
                  ),

                  // ── Emergency section ─────────────────────
                  sectionTitle('Emergency'),
                  featureCard(
                    icon: Icons.sos_rounded,
                    color: Colors.redAccent,
                    title: 'Emergency SOS',
                    subtitle:
                        'Alert all your guardians instantly in case of an emergency.',
                    badge: 'Coming Soon',
                  ),
                  const SizedBox(height: 10),
                  featureCard(
                    icon: Icons.medical_services_rounded,
                    color: Colors.green,
                    title: 'Health Summary',
                    subtitle:
                        'Share a snapshot of your health info with emergency contacts.',
                    badge: 'Coming Soon',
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

  // ── SETTINGS PAGE ────────────────────────────────────────

  Widget _buildSettingsPage() {
    final tp = themeProvider;

    Widget sRow({
      required IconData icon,
      required String label,
      String? subtitle,
      Widget trailing = const SizedBox.shrink(),
      VoidCallback? onTap,
      Color? iconBg,
      Color? iconColor,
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
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: ic, size: tp.fs(17)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: tp.fs(14),
                            fontWeight: FontWeight.w500,
                            color: tp.textPrimary,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: TextStyle(
                              fontSize: tp.fs(11),
                              color: tp.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  trailing,
                ],
              ),
            ),
          ),
          if (showDivider)
            Divider(
              height: 1,
              thickness: 0.5,
              indent: 52,
              color: tp.textSecondary.withValues(alpha: 0.13),
            ),
        ],
      );
    }

    Widget sHeader(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 6),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: tp.fs(11),
          fontWeight: FontWeight.w700,
          color: tp.sectionLabel,
          letterSpacing: 1.1,
        ),
      ),
    );

    Widget sCard(List<Widget> rows) => ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          decoration: BoxDecoration(
            color: tp.glassColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: tp.glassBorder,
              width: tp.glassBorderWidth,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(children: rows),
        ),
      ),
    );

    Widget chevron() =>
        Icon(Icons.chevron_right_rounded, color: tp.textSecondary, size: 18);

    Widget liveToggle(bool val, Function(bool) onChange) => Transform.scale(
      scale: 0.85,
      child: Switch(
        value: val,
        activeThumbColor: Colors.blueAccent,
        onChanged: (v) {
          onChange(v);
          setState(() {});
        },
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );

    Widget valueLabel(String v) => Text(
      v,
      style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary),
    );

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
            child: Text(
              "Settings",
              style: TextStyle(
                fontSize: tp.fs(26),
                fontWeight: FontWeight.bold,
                color: tp.textPrimary,
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sHeader('Notification Settings'),
                  sCard([
                    sRow(
                      icon: Icons.notifications_active_rounded,
                      label: 'Medicine Reminders',
                      iconBg: Colors.blueAccent.withValues(alpha: 0.10),
                      iconColor: Colors.blueAccent,
                      trailing: liveToggle(
                        tp.medicineReminders,
                        (v) => tp.update(() => tp.medicineReminders = v),
                      ),
                    ),
                    sRow(
                      icon: Icons.volume_up_rounded,
                      label: 'Alarm Sound',
                      iconBg: Colors.purple.withValues(alpha: 0.10),
                      iconColor: Colors.purple,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          valueLabel(
                            ThemeProvider.alarmSoundLabels[tp.alarmSoundIndex],
                          ),
                          const SizedBox(width: 4),
                          chevron(),
                        ],
                      ),
                      onTap: () => _showAlarmSoundSheet(context),
                    ),
                    sRow(
                      icon: Icons.vibration_rounded,
                      label: 'Vibration',
                      subtitle: 'Vibrates only when alarm is active',
                      iconBg: Colors.teal.withValues(alpha: 0.10),
                      iconColor: Colors.teal,
                      trailing: liveToggle(
                        tp.vibration,
                        (v) => tp.update(() => tp.vibration = v),
                      ),
                    ),
                    sRow(
                      icon: Icons.snooze_rounded,
                      label: 'Snooze Duration',
                      iconBg: Colors.orange.withValues(alpha: 0.10),
                      iconColor: Colors.orange,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          valueLabel(
                            '${tp.snoozeDurationMin.round()} min · ${tp.snoozeCount}×',
                          ),
                          const SizedBox(width: 4),
                          chevron(),
                        ],
                      ),
                      onTap: () => _showSnoozeDurationSheet(context),
                      showDivider: false,
                    ),
                  ]),

                  sHeader('Reminder Settings'),
                  sCard([
                    sRow(
                      icon: Icons.replay_rounded,
                      label: 'Auto Snooze',
                      iconBg: Colors.indigo.withValues(alpha: 0.10),
                      iconColor: Colors.indigo,
                      trailing: liveToggle(
                        tp.autoSnooze,
                        (v) => tp.update(() => tp.autoSnooze = v),
                      ),
                    ),
                    sRow(
                      icon: Icons.repeat_on_rounded,
                      label: 'Repeat Until Taken',
                      iconBg: Colors.cyan.withValues(alpha: 0.10),
                      iconColor: Colors.cyan,
                      trailing: liveToggle(
                        tp.repeatUntilTaken,
                        (v) => tp.update(() => tp.repeatUntilTaken = v),
                      ),
                    ),
                    sRow(
                      icon: Icons.graphic_eq_rounded,
                      label: 'Notification Volume',
                      iconBg: Colors.deepOrange.withValues(alpha: 0.10),
                      iconColor: Colors.deepOrange,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          valueLabel(
                            ThemeProvider.volumeLabels[tp
                                .notificationVolumeIndex],
                          ),
                          const SizedBox(width: 4),
                          chevron(),
                        ],
                      ),
                      onTap: () => _showPickerSheet(
                        context,
                        title: 'Notification Volume',
                        icon: Icons.graphic_eq_rounded,
                        iconColor: Colors.deepOrange,
                        options: ThemeProvider.volumeLabels,
                        selectedIndex: tp.notificationVolumeIndex,
                        onSelect: (i) =>
                            tp.update(() => tp.notificationVolumeIndex = i),
                      ),
                      showDivider: false,
                    ),
                  ]),

                  sHeader('Personalization'),
                  sCard([
                    sRow(
                      icon: tp.isDark
                          ? Icons.dark_mode_rounded
                          : Icons.light_mode_rounded,
                      label: tp.isDark ? 'Dark Mode' : 'Light Mode',
                      iconBg: tp.isDark
                          ? Colors.blueGrey.withValues(alpha: 0.18)
                          : Colors.amber.withValues(alpha: 0.13),
                      iconColor: tp.isDark
                          ? Colors.blueGrey
                          : Colors.amber.shade700,
                      trailing: liveToggle(tp.isDark, (_) => tp.toggle()),
                      onTap: () => tp.toggle(),
                    ),
                    sRow(
                      icon: Icons.language_rounded,
                      label: 'Language',
                      iconBg: Colors.green.withValues(alpha: 0.10),
                      iconColor: Colors.green,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            ThemeProvider.languages[tp.languageIndex]['flag']!,
                            style: const TextStyle(fontSize: 18),
                          ),
                          const SizedBox(width: 6),
                          valueLabel(
                            ThemeProvider.languages[tp.languageIndex]['name']!,
                          ),
                          const SizedBox(width: 4),
                          chevron(),
                        ],
                      ),
                      onTap: () => _showLanguageSheet(context),
                    ),
                    sRow(
                      icon: Icons.text_fields_rounded,
                      label: 'Font Size',
                      iconBg: Colors.blueAccent.withValues(alpha: 0.10),
                      iconColor: Colors.blueAccent,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          valueLabel(
                            ThemeProvider.fontSizeLabels[tp.fontSizeIndex],
                          ),
                          const SizedBox(width: 4),
                          chevron(),
                        ],
                      ),
                      onTap: () => _showFontSizeSheet(context),
                      showDivider: false,
                    ),
                  ]),

                  sHeader('Privacy and Security'),
                  sCard([
                    sRow(
                      icon: Icons.lock_reset_rounded,
                      label: 'Change Password',
                      iconBg: Colors.redAccent.withValues(alpha: 0.10),
                      iconColor: Colors.redAccent,
                      trailing: chevron(),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ForgotPasswordScreen(),
                        ),
                      ),
                    ),
                    sRow(
                      icon: Icons.fingerprint_rounded,
                      label: 'App Lock',
                      subtitle: tp.appLockMode == 0
                          ? 'PIN or Fingerprint'
                          : tp.appLockMode == 3
                          ? 'Fingerprint enabled'
                          : 'PIN (${tp.appLockMode == 1 ? 4 : 8} digits) enabled',
                      iconBg: Colors.deepPurple.withValues(alpha: 0.10),
                      iconColor: Colors.deepPurple,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (tp.appLockMode != 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.deepPurple.withValues(
                                  alpha: 0.12,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'ON',
                                style: TextStyle(
                                  fontSize: tp.fs(11),
                                  color: Colors.deepPurple,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          const SizedBox(width: 4),
                          chevron(),
                        ],
                      ),
                      onTap: () => _showAppLockSheet(context),
                    ),
                    sRow(
                      icon: Icons.policy_outlined,
                      label: 'Data Privacy Policy',
                      iconBg: Colors.teal.withValues(alpha: 0.10),
                      iconColor: Colors.teal,
                      trailing: chevron(),
                      onTap: () {},
                      showDivider: false,
                    ),
                  ]),

                  sHeader('Help and Support'),
                  sCard([
                    sRow(
                      icon: Icons.help_outline_rounded,
                      label: 'Help Center',
                      iconBg: Colors.blue.withValues(alpha: 0.10),
                      iconColor: Colors.blue,
                      trailing: chevron(),
                      onTap: () {},
                    ),
                    sRow(
                      icon: Icons.support_agent_rounded,
                      label: 'Contact Support',
                      iconBg: Colors.green.withValues(alpha: 0.10),
                      iconColor: Colors.green,
                      trailing: chevron(),
                      onTap: () {},
                    ),
                    sRow(
                      icon: Icons.flag_outlined,
                      label: 'Report a Problem',
                      iconBg: Colors.orange.withValues(alpha: 0.10),
                      iconColor: Colors.orange,
                      trailing: chevron(),
                      onTap: () {},
                    ),
                    sRow(
                      icon: Icons.quiz_outlined,
                      label: 'FAQ',
                      iconBg: Colors.purple.withValues(alpha: 0.10),
                      iconColor: Colors.purple,
                      trailing: chevron(),
                      onTap: () {},
                      showDivider: false,
                    ),
                  ]),

                  sHeader('About App'),
                  sCard([
                    sRow(
                      icon: Icons.info_outline_rounded,
                      label: 'App Version',
                      iconBg: Colors.blueGrey.withValues(alpha: 0.10),
                      iconColor: Colors.blueGrey,
                      trailing: valueLabel('v1.0.0'),
                    ),
                    sRow(
                      icon: Icons.code_rounded,
                      label: 'Developers',
                      iconBg: Colors.indigo.withValues(alpha: 0.10),
                      iconColor: Colors.indigo,
                      trailing: chevron(),
                      onTap: () {},
                    ),
                    sRow(
                      icon: Icons.description_outlined,
                      label: 'Terms and Conditions',
                      iconBg: Colors.cyan.withValues(alpha: 0.10),
                      iconColor: Colors.cyan,
                      trailing: chevron(),
                      onTap: () {},
                      showDivider: false,
                    ),
                  ]),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── BASE BOTTOM SHEET ─────────────────────────────────────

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

  // ── GENERIC PICKER SHEET ──────────────────────────────────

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

              // ── Snooze duration (min) ──────────────────────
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

              // ── Number of snoozes ─────────────────────────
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

              // ── Buttons ────────────────────────────────────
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

  void _showPickerSheet(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color iconColor,
    required List<String> options,
    required int selectedIndex,
    required Function(int) onSelect,
  }) {
    final tp = themeProvider;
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
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: tp.fs(18),
                  fontWeight: FontWeight.bold,
                  color: tp.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...List.generate(options.length, (i) {
            final sel = i == selectedIndex;
            return GestureDetector(
              onTap: () {
                onSelect(i);
                setSheet(() {});
                setState(() {});
                Navigator.pop(context);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: sel
                      ? iconColor.withValues(alpha: 0.10)
                      : tp.isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : const Color(0xFFE3EAF2),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: sel
                        ? iconColor.withValues(alpha: 0.4)
                        : Colors.transparent,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        options[i],
                        style: TextStyle(
                          fontSize: tp.fs(15),
                          fontWeight: sel ? FontWeight.w600 : FontWeight.w400,
                          color: sel ? iconColor : tp.textPrimary,
                        ),
                      ),
                    ),
                    if (sel)
                      Icon(
                        Icons.check_circle_rounded,
                        color: iconColor,
                        size: 20,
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

  // ── ALARM SOUND SHEET ─────────────────────────────────────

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

  // ── LANGUAGE SHEET ────────────────────────────────────────

  void _showLanguageSheet(BuildContext context) {
    final tp = themeProvider;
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
                  color: Colors.green.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.language_rounded,
                  color: Colors.green,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Language',
                style: TextStyle(
                  fontSize: tp.fs(18),
                  fontWeight: FontWeight.bold,
                  color: tp.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...List.generate(ThemeProvider.languages.length, (i) {
            final lang = ThemeProvider.languages[i];
            final sel = i == tp.languageIndex;
            return GestureDetector(
              onTap: () {
                tp.update(() => tp.languageIndex = i);
                setSheet(() {});
                setState(() {});
                Navigator.pop(context);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: sel
                      ? Colors.green.withValues(alpha: 0.09)
                      : tp.isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : const Color(0xFFE3EAF2),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: sel
                        ? Colors.green.withValues(alpha: 0.4)
                        : Colors.transparent,
                  ),
                ),
                child: Row(
                  children: [
                    Text(lang['flag']!, style: const TextStyle(fontSize: 24)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        lang['name']!,
                        style: TextStyle(
                          fontSize: tp.fs(15),
                          fontWeight: sel ? FontWeight.w600 : FontWeight.w400,
                          color: sel ? Colors.green : tp.textPrimary,
                        ),
                      ),
                    ),
                    if (sel)
                      const Icon(
                        Icons.check_circle_rounded,
                        color: Colors.green,
                        size: 20,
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

  // ── APP LOCK SHEET ────────────────────────────────────────

  void _showAppLockSheet(BuildContext context) {
    final tp = themeProvider;
    _showSheet(context, (setSheet) {
      void pickMode(int mode) {
        Navigator.pop(context);
        if (mode == 3) {
          _showFingerprintSetup(context, setSheet);
        } else {
          _showPinSetup(context, mode, setSheet);
        }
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
                tp.update(() {
                  tp.appLockMode = 0;
                  tp.appLockPin = '';
                });
                setSheet(() {});
                setState(() {});
                Navigator.pop(context);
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

  // ── PIN SETUP ─────────────────────────────────────────────

  void _showPinSetup(
    BuildContext context,
    int mode,
    StateSetter parentSetSheet,
  ) {
    final tp = themeProvider;
    final pinLength = mode == 1 ? 4 : 8;
    final pinCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? errorMsg;
    bool showConfirm = false;

    _showSheet(context, (setSheet) {
      void trySubmit() {
        if (!showConfirm) {
          if (pinCtrl.text.length == pinLength) {
            setSheet(() {
              showConfirm = true;
              errorMsg = null;
            });
          } else {
            setSheet(() => errorMsg = 'Enter a $pinLength-digit PIN.');
          }
        } else {
          if (confirmCtrl.text == pinCtrl.text) {
            tp.update(() {
              tp.appLockMode = mode;
              tp.appLockPin = pinCtrl.text;
            });
            parentSetSheet(() {});
            setState(() {});
            Navigator.pop(context);
            _showCenterDialog(
              context,
              icon: Icons.lock_rounded,
              iconColor: Colors.deepPurple,
              title: 'App Lock Enabled',
              message: '$pinLength-digit PIN has been set successfully.',
              onDismiss: () {},
            );
          } else {
            setSheet(() {
              errorMsg = 'PINs do not match. Try again.';
              confirmCtrl.clear();
            });
          }
        }
      }

      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sheetHandle(tp),
          const SizedBox(height: 18),
          Text(
            showConfirm ? 'Confirm PIN' : 'Set $pinLength-Digit PIN',
            style: TextStyle(
              fontSize: tp.fs(18),
              fontWeight: FontWeight.bold,
              color: tp.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            showConfirm
                ? 'Re-enter your PIN to confirm.'
                : 'Enter a $pinLength-digit PIN to lock the app.',
            style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(pinLength, (i) {
              final filled =
                  (showConfirm ? confirmCtrl : pinCtrl).text.length > i;
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 6),
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: filled ? Colors.deepPurple : Colors.transparent,
                  border: Border.all(
                    color: Colors.deepPurple.withValues(alpha: 0.5),
                    width: 2,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          if (errorMsg != null)
            Center(
              child: Text(
                errorMsg!,
                style: TextStyle(fontSize: tp.fs(12), color: Colors.redAccent),
              ),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: showConfirm ? confirmCtrl : pinCtrl,
            keyboardType: TextInputType.number,
            maxLength: pinLength,
            obscureText: true,
            autofocus: true,
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              counterText: '',
              filled: true,
              fillColor: tp.inputFill,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              hintText: '•' * pinLength,
              hintStyle: TextStyle(color: tp.textSecondary, letterSpacing: 8),
            ),
            style: TextStyle(
              color: tp.textPrimary,
              letterSpacing: 8,
              fontSize: tp.fs(20),
            ),
            onChanged: (_) => setSheet(() {
              errorMsg = null;
            }),
            onSubmitted: (_) => trySubmit(),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: trySubmit,
              child: Text(
                showConfirm ? 'Confirm PIN' : 'Next',
                style: TextStyle(
                  fontSize: tp.fs(15),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      );
    });
  }

  // ── FINGERPRINT SETUP ─────────────────────────────────────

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
              onPressed: () {
                tp.update(() => tp.appLockMode = 3);
                parentSetSheet(() {});
                setState(() {});
                Navigator.pop(context);
                _showCenterDialog(
                  context,
                  icon: Icons.fingerprint_rounded,
                  iconColor: Colors.teal,
                  title: 'Fingerprint Enabled',
                  message: 'App lock via fingerprint has been enabled.',
                  onDismiss: () {},
                );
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

  // ── FONT SIZE BOTTOM SHEET ───────────────────────────────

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
// 👤 PROFILE SCREEN
//////////////////////////////////////////////////////////////

//////////////////////////////////////////////////////////////
// ✏️ HEALTH INFO SHEET
//////////////////////////////////////////////////////////////

//////////////////////////////////////////////////////////////
// ✏️ HEALTH INFO SHEET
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

  void _save() {
    final w = _weightCtrl.text.trim();
    final h = _heightCtrl.text.trim();
    widget.user.weight = w.isNotEmpty ? '$w kg' : '';
    widget.user.height = h.isNotEmpty ? '$h cm' : '';
    widget.user.bloodType = _bloodCtrl.text.trim().toUpperCase();
    widget.user.allergies = _allergiesCtrl.text.trim();
    Navigator.pop(context);
    widget.onSaved();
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
// ✏️ EMERGENCY CONTACT SHEET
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

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.user.emergencyName);
    _relCtrl = TextEditingController(text: widget.user.emergencyRelationship);
    // Split saved phone into code + number if present
    final saved = widget.user.emergencyPhone;
    final spaceIdx = saved.indexOf(' ');
    if (spaceIdx > 0 && saved.startsWith('+')) {
      _countryCode = saved.substring(0, spaceIdx);
      _phoneCtrl = TextEditingController(text: saved.substring(spaceIdx + 1));
    } else {
      _phoneCtrl = TextEditingController(text: saved);
    }
    _themeListener = () {
      if (mounted) setState(() {});
    };
    themeProvider.addListener(_themeListener);
  }

  @override
  void dispose() {
    themeProvider.removeListener(_themeListener);
    _nameCtrl.dispose();
    _relCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _save() {
    widget.user.emergencyName = _nameCtrl.text.trim();
    widget.user.emergencyRelationship = _relCtrl.text.trim();
    final num = _phoneCtrl.text.trim();
    widget.user.emergencyPhone = num.isEmpty ? '' : '$_countryCode $num';
    Navigator.pop(context);
    widget.onSaved();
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
                    _ProfileField(
                      tp: tp,
                      label: 'Contact Person',
                      ctrl: _nameCtrl,
                      hint: 'e.g. Maria Santos',
                      icon: Icons.person_pin_rounded,
                      keyboard: TextInputType.name,
                    ),
                    _ProfileField(
                      tp: tp,
                      label: 'Relationship',
                      ctrl: _relCtrl,
                      hint: 'e.g. Mother, Spouse',
                      icon: Icons.people_alt_outlined,
                      keyboard: TextInputType.text,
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
                  onPressed: _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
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
// 🔧 SHARED PROFILE FIELD WIDGETS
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
  }

  @override
  void dispose() {
    themeProvider.removeListener(_themeListener);
    super.dispose();
  }

  Future<void> _pickImage() async {
    _showCenterDialog(
      context,
      icon: Icons.photo_camera_rounded,
      iconColor: Colors.blueAccent,
      title: 'Profile Photo',
      message:
          'Add image_picker to pubspec.yaml to enable photo upload from gallery or camera.',
      onDismiss: () {},
    );
  }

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

  void _editEmergencyContact() {
    final user = UserDatabase.currentUser;
    if (user == null) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) =>
          _EmergencyContactSheet(user: user, onSaved: () => setState(() {})),
    );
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
                      value.isNotEmpty ? value : '—',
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
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
              child: Column(
                children: [
                  // ── Avatar with camera button ───────────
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

                  // ── Full name ───────────────────────────
                  Text(
                    fullName.isNotEmpty ? fullName : 'User',
                    style: TextStyle(
                      fontSize: tp.fs(22),
                      fontWeight: FontWeight.bold,
                      color: tp.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),

                  // ── Email below name ────────────────────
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

                  // ── Role badge ──────────────────────────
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

                  // ── Profile info card ───────────────────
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
                              fullName.isNotEmpty ? fullName : '—',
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
                              isLast: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Health Information card ─────────────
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(0, 14, 0, 10),
                              child: Row(
                                children: [
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: Colors.redAccent.withValues(
                                        alpha: 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: const Icon(
                                      Icons.favorite_rounded,
                                      color: Colors.redAccent,
                                      size: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Health Information',
                                    style: TextStyle(
                                      fontSize: tp.fs(13),
                                      fontWeight: FontWeight.bold,
                                      color: tp.sectionLabel,
                                    ),
                                  ),
                                  const Spacer(),
                                  GestureDetector(
                                    onTap: _editHealthInfo,
                                    child: Container(
                                      width: 30,
                                      height: 30,
                                      decoration: BoxDecoration(
                                        color: Colors.redAccent.withValues(
                                          alpha: 0.10,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        Icons.edit_rounded,
                                        color: Colors.redAccent,
                                        size: 15,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Divider(
                              height: 1,
                              thickness: 0.5,
                              color: tp.textSecondary.withValues(alpha: 0.15),
                            ),
                            _infoRow(
                              tp,
                              Icons.monitor_weight_outlined,
                              'WEIGHT',
                              user?.weight ?? '',
                            ),
                            _infoRow(
                              tp,
                              Icons.height_rounded,
                              'HEIGHT',
                              user?.height ?? '',
                            ),
                            _infoRow(
                              tp,
                              Icons.bloodtype_outlined,
                              'BLOOD TYPE',
                              user?.bloodType ?? '',
                            ),
                            _infoRow(
                              tp,
                              Icons.warning_amber_rounded,
                              'ALLERGIES',
                              user?.allergies ?? '',
                              isLast: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Emergency Contact card ──────────────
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(0, 14, 0, 10),
                              child: Row(
                                children: [
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: Colors.orange.withValues(
                                        alpha: 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: const Icon(
                                      Icons.emergency_rounded,
                                      color: Colors.orange,
                                      size: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Emergency Contact',
                                    style: TextStyle(
                                      fontSize: tp.fs(13),
                                      fontWeight: FontWeight.bold,
                                      color: tp.sectionLabel,
                                    ),
                                  ),
                                  const Spacer(),
                                  GestureDetector(
                                    onTap: _editEmergencyContact,
                                    child: Container(
                                      width: 30,
                                      height: 30,
                                      decoration: BoxDecoration(
                                        color: Colors.orange.withValues(
                                          alpha: 0.10,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        Icons.edit_rounded,
                                        color: Colors.orange,
                                        size: 15,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Divider(
                              height: 1,
                              thickness: 0.5,
                              color: tp.textSecondary.withValues(alpha: 0.15),
                            ),
                            _infoRow(
                              tp,
                              Icons.person_pin_rounded,
                              'CONTACT PERSON',
                              user?.emergencyName ?? '',
                            ),
                            _infoRow(
                              tp,
                              Icons.people_alt_outlined,
                              'RELATIONSHIP',
                              user?.emergencyRelationship ?? '',
                            ),
                            _infoRow(
                              tp,
                              Icons.phone_outlined,
                              'PHONE NUMBER',
                              user?.emergencyPhone ?? '',
                              isLast: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // ── Switch Account button ───────────────
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SwitchAccountScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.swap_horiz_rounded, size: 20),
                      label: Text(
                        'Switch Account',
                        style: TextStyle(
                          fontSize: tp.fs(15),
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
                  const SizedBox(height: 12),

                  // ── Create Account button ──────────────────
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const CreateAccountScreen(isAddAccountMode: true),
                        ),
                      ),
                      icon: const Icon(Icons.person_add_rounded, size: 20),
                      label: Text(
                        'Create Account',
                        style: TextStyle(
                          fontSize: tp.fs(15),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.green,
                        side: BorderSide(
                          color: Colors.green.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ── Log Out button ──────────────────────
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => showDialog(
                        context: context,
                        builder: (_) => Dialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          backgroundColor: tp.isDark
                              ? const Color(0xFF0A1628)
                              : Colors.white,
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent.withValues(
                                      alpha: 0.10,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.logout_rounded,
                                    color: Colors.redAccent,
                                    size: 30,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Log Out?',
                                  style: TextStyle(
                                    fontSize: tp.fs(20),
                                    fontWeight: FontWeight.bold,
                                    color: tp.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Are you sure you want to log out of your account?',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: tp.fs(13),
                                    color: tp.textSecondary,
                                    height: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 26),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => Navigator.pop(context),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: tp.textSecondary,
                                          side: BorderSide(
                                            color: tp.textSecondary.withValues(
                                              alpha: 0.3,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 13,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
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
                                        onPressed: () => Navigator.of(context)
                                            .pushAndRemoveUntil(
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    const AuthScreen(),
                                              ),
                                              (route) => false,
                                            ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.redAccent,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 13,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          elevation: 0,
                                        ),
                                        child: Text(
                                          'Log Out',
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
                      ),
                      icon: const Icon(Icons.logout_rounded, size: 20),
                      label: Text(
                        'Log Out',
                        style: TextStyle(
                          fontSize: tp.fs(15),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.redAccent,
                        side: BorderSide(
                          color: Colors.redAccent.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

//////////////////////////////////////////////////////////////
// 🔄 SWITCH ACCOUNT SCREEN
//////////////////////////////////////////////////////////////

class SwitchAccountScreen extends StatefulWidget {
  const SwitchAccountScreen({super.key});
  @override
  State<SwitchAccountScreen> createState() => _SwitchAccountScreenState();
}

class _SwitchAccountScreenState extends State<SwitchAccountScreen> {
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
                'Remove Account?',
                style: TextStyle(
                  fontSize: tp.fs(18),
                  fontWeight: FontWeight.bold,
                  color: tp.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Remove ${acc.fullName} (${acc.role}) from this device? You can still log back in later.',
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
                        Navigator.pop(context);
                        setState(() => UserDatabase.removeFromDevice(acc));
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Remove',
                        style: TextStyle(
                          fontSize: tp.fs(14),
                          fontWeight: FontWeight.w600,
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

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final accounts = UserDatabase.loggedInAccounts;
    final current = UserDatabase.currentUser;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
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
          _buildBackground(),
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
                                    leading: Container(
                                      width: 46,
                                      height: 46,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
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
                                        : PopupMenuButton<String>(
                                            icon: Icon(
                                              Icons.more_vert_rounded,
                                              color: tp.textSecondary,
                                              size: 20,
                                            ),
                                            color: tp.isDark
                                                ? const Color(0xFF0A1628)
                                                : Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                            ),
                                            itemBuilder: (_) => [
                                              PopupMenuItem(
                                                value: 'remove',
                                                child: Row(
                                                  children: [
                                                    const Icon(
                                                      Icons
                                                          .delete_outline_rounded,
                                                      color: Colors.redAccent,
                                                      size: 18,
                                                    ),
                                                    const SizedBox(width: 10),
                                                    Text(
                                                      'Remove',
                                                      style: TextStyle(
                                                        fontSize: tp.fs(14),
                                                        color: Colors.redAccent,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                            onSelected: (val) {
                                              if (val == 'remove') {
                                                _confirmRemove(acc);
                                              }
                                            },
                                          ),
                                    onTap: isCurrent
                                        ? null
                                        : () {
                                            UserDatabase.currentUser = acc;
                                            Navigator.of(
                                              context,
                                            ).pushAndRemoveUntil(
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    const DashboardScreen(),
                                              ),
                                              (route) => false,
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
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const CreateAccountScreen(isAddAccountMode: true),
                        ),
                      ),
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
// 💊 ALL MEDICINES SCREEN
//////////////////////////////////////////////////////////////

//////////////////////////////////////////////////////////////
// 📅 HISTORY SCREEN
//////////////////////////////////////////////////////////////

// ── Simulated history data ────────────────────────────────

class MedLogEntry {
  final String medName;
  final String dosage;
  final String time;
  final bool taken;
  final Color color;
  final IconData icon;
  const MedLogEntry({
    required this.medName,
    required this.dosage,
    required this.time,
    required this.taken,
    required this.color,
    required this.icon,
  });
}

class HistoryData {
  // Returns fake log entries for a given date
  static List<MedLogEntry> logsFor(DateTime date) {
    final seed = date.day + date.month * 31;
    final meds = MedicineStore.medicines;
    if (meds.isEmpty) return [];
    return meds.asMap().entries.map((e) {
      final taken = (seed + e.key * 7) % 4 != 0; // ~75% adherence
      return MedLogEntry(
        medName: e.value.name,
        dosage: e.value.dosage,
        time: e.value.time,
        taken: taken,
        color: e.value.color,
        icon: e.value.icon,
      );
    }).toList();
  }

  static int takenCount(DateTime d) => logsFor(d).where((e) => e.taken).length;
  static int missedCount(DateTime d) =>
      logsFor(d).where((e) => !e.taken).length;
  static double adherence(DateTime d) {
    final logs = logsFor(d);
    if (logs.isEmpty) return 0;
    return logsFor(d).where((e) => e.taken).length / logs.length;
  }

  // Weekly adherence: Mon–Sun of the week containing [anchor]
  static List<double> weeklyAdherence(DateTime anchor) {
    final mon = anchor.subtract(Duration(days: anchor.weekday - 1));
    return List.generate(7, (i) => adherence(mon.add(Duration(days: i))));
  }

  // Monthly adherence: day 1..daysInMonth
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
  }

  @override
  void dispose() {
    themeProvider.removeListener(_themeListener);
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────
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

            // ── Calendar ────────────────────────────────
            _buildCalendar(tp),
            const SizedBox(height: 12),

            // ── Daily Summary accordion ──────────────────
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

            // ── Medicine Timeline accordion ───────────────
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

            // ── Adherence Report accordion ────────────────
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

  // ── Subtitle for summary accordion ───────────────────────
  String _summarySubtitle() {
    final isFuture = _selected.isAfter(DateTime.now());
    if (isFuture) {
      final scheduled = MedicineStore.medicines.where((m) => m.isActive).length;
      return '$scheduled medicine${scheduled == 1 ? '' : 's'} scheduled';
    }
    final taken = HistoryData.takenCount(_selected);
    final missed = HistoryData.missedCount(_selected);
    final pct = (HistoryData.adherence(_selected) * 100).round();
    return '$taken taken · $missed missed · $pct%';
  }

  // ── Calendar ─────────────────────────────────────────────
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
                    () => setState(() {
                      if (_calMonth == 1) {
                        _calMonth = 12;
                        _calYear--;
                      } else {
                        _calMonth--;
                      }
                    }),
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
                    () => setState(() {
                      if (_calMonth == 12) {
                        _calMonth = 1;
                        _calYear++;
                      } else {
                        _calMonth++;
                      }
                    }),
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
                    bg = tp.isDark
                        ? Colors.blueAccent
                        : const Color(0xFF1565C0);
                    fg = Colors.white;
                  } else if (isToday) {
                    bg = tp.isDark
                        ? Colors.blueAccent.withValues(alpha: 0.3)
                        : const Color(0xFFBBDEFB);
                    fg = tp.isDark
                        ? Colors.blueAccent
                        : const Color(0xFF1565C0);
                  } else if (!isFuture && adh >= 0) {
                    if (adh >= 0.75) {
                      bg = Colors.green.withValues(alpha: 0.18);
                      fg = Colors.green.shade700;
                    } else if (adh >= 0.4) {
                      bg = Colors.orange.withValues(alpha: 0.18);
                      fg = Colors.orange.shade700;
                    } else {
                      bg = Colors.red.withValues(alpha: 0.15);
                      fg = Colors.redAccent;
                    }
                  } else {
                    bg = tp.calendarOther;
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
                                color: tp.accentText.withValues(alpha: 0.5),
                                width: 1,
                              )
                            : isFuture && isSelected
                            ? Border.all(
                                color: Colors.blueAccent.withValues(alpha: 0.6),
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
                                color: Colors.blueAccent.withValues(alpha: 0.5),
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
                  _legendDot(Colors.green, 'Good'),
                  const SizedBox(width: 14),
                  _legendDot(Colors.orange, 'Partial'),
                  const SizedBox(width: 14),
                  _legendDot(Colors.redAccent, 'Missed'),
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
          color: color.withValues(alpha: 0.7),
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

  // ── Accordion wrapper ─────────────────────────────────────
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

  // ── Daily Summary content ─────────────────────────────────
  Widget _buildDailySummary(ThemeProvider tp) {
    final isFuture = _selected.isAfter(DateTime.now());
    final dateStr =
        '${_monthNames[_selected.month]} ${_selected.day}, ${_selected.year}';

    // ── Future day: show scheduled medicines ──────────────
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

    // ── Past / today: show adherence stats ────────────────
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
                        value: logs.isEmpty ? 0 : taken / logs.length,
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

  // ── Medicine Timeline content ─────────────────────────────
  Widget _buildTimeline(ThemeProvider tp) {
    final isFuture = _selected.isAfter(DateTime.now());

    // ── Future day: show scheduled medicines ─────────────
    if (isFuture) {
      final scheduled =
          MedicineStore.medicines.where((m) => m.isActive).toList()
            ..sort((a, b) => a.time.compareTo(b.time));
      if (scheduled.isEmpty) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: Text(
              'No medicines scheduled.',
              style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary),
            ),
          ),
        );
      }
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          children: scheduled.asMap().entries.map((e) {
            final i = e.key;
            final med = e.value;
            final isLast = i == scheduled.length - 1;
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Spine
                  SizedBox(
                    width: 36,
                    child: Column(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: Colors.blueAccent.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.blueAccent,
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.schedule_rounded,
                            size: 14,
                            color: Colors.blueAccent,
                          ),
                        ),
                        if (!isLast)
                          Expanded(
                            child: Container(
                              width: 2,
                              color: tp.glassBorder.withValues(alpha: 0.6),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Card
                  Expanded(
                    child: Container(
                      margin: EdgeInsets.only(bottom: isLast ? 0 : 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blueAccent.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.blueAccent.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: med.color.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(med.icon, color: med.color, size: 18),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  med.name,
                                  style: TextStyle(
                                    fontSize: tp.fs(14),
                                    fontWeight: FontWeight.bold,
                                    color: tp.textPrimary,
                                  ),
                                ),
                                Text(
                                  '${med.dosage} · ${med.time}',
                                  style: TextStyle(
                                    fontSize: tp.fs(11),
                                    color: tp.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blueAccent.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Scheduled',
                              style: TextStyle(
                                fontSize: tp.fs(11),
                                fontWeight: FontWeight.bold,
                                color: Colors.blueAccent,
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
          }).toList(),
        ),
      );
    }

    // ── Past / today: show taken/missed logs ──────────────
    final logs = HistoryData.logsFor(_selected);
    if (logs.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: Text(
            'No entries for this day.',
            style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        children: logs.asMap().entries.map((e) {
          final i = e.key;
          final entry = e.value;
          final isLast = i == logs.length - 1;
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Timeline spine
                SizedBox(
                  width: 36,
                  child: Column(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: entry.taken
                              ? Colors.green.withValues(alpha: 0.15)
                              : Colors.redAccent.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: entry.taken
                                ? Colors.green
                                : Colors.redAccent,
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          entry.taken
                              ? Icons.check_rounded
                              : Icons.close_rounded,
                          size: 14,
                          color: entry.taken ? Colors.green : Colors.redAccent,
                        ),
                      ),
                      if (!isLast)
                        Expanded(
                          child: Container(
                            width: 2,
                            color: tp.glassBorder.withValues(alpha: 0.6),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // Entry card
                Expanded(
                  child: Container(
                    margin: EdgeInsets.only(bottom: isLast ? 0 : 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: entry.taken
                          ? Colors.green.withValues(alpha: 0.06)
                          : Colors.redAccent.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: entry.taken
                            ? Colors.green.withValues(alpha: 0.2)
                            : Colors.redAccent.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: entry.color.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(entry.icon, color: entry.color, size: 18),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.medName,
                                style: TextStyle(
                                  fontSize: tp.fs(14),
                                  fontWeight: FontWeight.bold,
                                  color: tp.textPrimary,
                                ),
                              ),
                              Text(
                                '${entry.dosage} · ${entry.time}',
                                style: TextStyle(
                                  fontSize: tp.fs(11),
                                  color: tp.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: entry.taken
                                ? Colors.green.withValues(alpha: 0.12)
                                : Colors.redAccent.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            entry.taken ? '✓ Taken' : '✕ Missed',
                            style: TextStyle(
                              fontSize: tp.fs(11),
                              fontWeight: FontWeight.bold,
                              color: entry.taken
                                  ? Colors.green.shade700
                                  : Colors.redAccent,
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
        }).toList(),
      ),
    );
  }

  // ── Adherence report inner content (used by accordion) ──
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
        // ── Tab switcher ──────────────────────────────
        Container(
          decoration: BoxDecoration(
            color: tp.isDark
                ? Colors.white.withValues(alpha: 0.08)
                : const Color(0xFFDDEEF8),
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

        // ── Content ───────────────────────────────────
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

  // ── Weekly / Monthly chart section (legacy — unused) ─────
  Widget _reportTabBtn(ThemeProvider tp, int idx, String label) {
    final sel = _reportTab == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _reportTab = idx),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            gradient: sel
                ? const LinearGradient(
                    colors: [Color(0xFF0288D1), Color(0xFF00BCD4)],
                  )
                : null,
            borderRadius: BorderRadius.circular(20),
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
        ? 'Excellent adherence! Keep it up 🎉'
        : pct >= 75
        ? 'Great job staying on track 👍'
        : pct >= 50
        ? 'Doing okay — try not to miss doses'
        : pct > 0
        ? 'Needs improvement — set reminders'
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
// 📋 TODAY'S MEDICINES SCREEN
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

  List<Medicine> get _activeMeds =>
      MedicineStore.medicines.where((m) => m.isActive).toList()
        ..sort((a, b) => a.time.compareTo(b.time));

  List<Medicine> get _completedToday => MedicineStore.medicines
      .where((m) => _doneTodayIds.contains(m.id))
      .toList();

  void _markDone(Medicine med) {
    setState(() {
      med.isActive = false;
      MedicineStore.update(med);
      _doneTodayIds.add(med.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final active = _activeMeds;
    final completed = _completedToday;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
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
          SafeArea(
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
                      // ── Pending ──────────────────────────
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

                      // ── Completed today ───────────────────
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
                                            'All done for today! 🎉',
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
                  child: Icon(
                    isDone ? Icons.check_rounded : med.icon,
                    color: color,
                    size: 22,
                  ),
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
                            '${med.time} · ${med.dosage}',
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
// 💊 MEDS SCREEN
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
    return MedicineStore.medicines.where((m) {
      final matchSearch =
          q.isEmpty ||
          m.name.toLowerCase().contains(q) ||
          m.category.toLowerCase().contains(q) ||
          m.dosage.toLowerCase().contains(q);
      final tab = _tabCtrl.index;
      final matchTab =
          tab == 0 || (tab == 1 && m.isActive) || (tab == 2 && !m.isActive);
      return matchSearch && matchTab;
    }).toList();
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

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final meds = _filtered;

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────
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
                        '${MedicineStore.medicines.where((m) => m.isActive).length} active · ${MedicineStore.medicines.length} total',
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

          // ── Search bar ──────────────────────────────────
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
                            hintText: 'Search medicines…',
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

          // ── Tabs ────────────────────────────────────────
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

          // ── Medicine list ────────────────────────────────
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
                              : 'No medicines yet',
                          style: TextStyle(
                            fontSize: tp.fs(16),
                            color: tp.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _searchQuery.isNotEmpty
                              ? 'Try a different search term'
                              : 'Tap + to add your first medicine',
                          style: TextStyle(
                            fontSize: tp.fs(13),
                            color: tp.textSecondary.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: meds.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (ctx, i) => _MedCard(
                      med: meds[i],
                      onEdit: () => _openForm(existing: meds[i]),
                      onDelete: () => _confirmDelete(meds[i]),
                      onToggleActive: () {
                        meds[i].isActive = !meds[i].isActive;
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

// ── Individual medicine card with Edit/Delete ─────────────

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
                    // Icon
                    Opacity(
                      opacity: med.isActive ? 1.0 : 0.45,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(med.icon, color: color, size: 26),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Info
                    Expanded(
                      child: Opacity(
                        opacity: med.isActive ? 1.0 : 0.55,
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
                                      color: tp.textSecondary.withValues(
                                        alpha: 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'Completed',
                                      style: TextStyle(
                                        fontSize: tp.fs(10),
                                        color: tp.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${med.dosage} · ${med.type}',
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
                      label: med.isActive ? 'Active' : 'Inactive',
                      color: med.isActive ? Colors.green : tp.textSecondary,
                      onTap: onToggleActive,
                    ),
                    Container(width: 1, height: 20, color: tp.glassBorder),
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
// 📝 MEDICINE FORM SCREEN (Add / Edit)
//////////////////////////////////////////////////////////////

class MedicineFormScreen extends StatefulWidget {
  final Medicine? existing;
  const MedicineFormScreen({super.key, this.existing});
  @override
  State<MedicineFormScreen> createState() => _MedicineFormScreenState();
}

class _MedicineFormScreenState extends State<MedicineFormScreen> {
  late final VoidCallback _themeListener;

  final _nameCtrl = TextEditingController();
  final _dosageCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String _frequency = 'Once daily';
  String _type = 'Tablet';
  String _category = 'General';
  Color _color = const Color(0xFF2196F3);
  IconData _icon = Icons.medication_rounded;
  String? _error;
  Uint8List? _imageBytes;

  // Scroll-time state
  int _timeHour = 8; // 1–12
  int _timeMinute = 0; // 0 or 30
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

  // ── Auto-detect type & category from name ────────────────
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
    final h = _timeHour.toString().padLeft(2, '0');
    final m = _timeMinute == 0 ? '00' : '30';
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
      _dosageCtrl.text = m.dosage;
      _notesCtrl.text = m.notes;
      _frequency = m.frequency;
      _type = m.type;
      _category = m.category;
      _color = m.color;
      _icon = m.icon;
      // Parse time
      final tp2 = m.time.split(' ');
      if (tp2.length == 2) {
        final parts = tp2[0].split(':');
        _timeHour = int.tryParse(parts[0]) ?? 8;
        _timeMinute = int.tryParse(parts[1]) == 30 ? 30 : 0;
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
    super.dispose();
  }

  Future<void> _pickImage() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) {
        final tp = themeProvider;
        return Container(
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
                'Add Medicine Photo',
                style: TextStyle(
                  fontSize: tp.fs(16),
                  fontWeight: FontWeight.bold,
                  color: tp.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _imageBtn(
                      tp,
                      Icons.camera_alt_rounded,
                      'Camera',
                      const Color(0xFF0288D1),
                      () => _loadImage('camera'),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _imageBtn(
                      tp,
                      Icons.photo_library_rounded,
                      'Gallery',
                      Colors.purple,
                      () => _loadImage('gallery'),
                    ),
                  ),
                ],
              ),
              if (_imageBytes != null) ...[
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      setState(() => _imageBytes = null);
                      Navigator.pop(context);
                    },
                    icon: const Icon(
                      Icons.delete_rounded,
                      color: Colors.redAccent,
                      size: 18,
                    ),
                    label: const Text(
                      'Remove Photo',
                      style: TextStyle(color: Colors.redAccent),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.redAccent),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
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

  Future<void> _loadImage(String source) async {
    Navigator.pop(context);
    // Simulate picking — in production use image_picker package
    // For demo, generate a placeholder colored block
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 200, 200),
      Paint()..color = _color.withValues(alpha: 0.3),
    );
    final pic = recorder.endRecording();
    final img = await pic.toImage(200, 200);
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    if (byteData != null && mounted) {
      setState(() => _imageBytes = byteData.buffer.asUint8List());
    }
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
    final minCtrl = FixedExtentScrollController(
      initialItem: tempMinute == 0 ? 0 : 1,
    );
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
                    // Hour (1–12)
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
                    // Minute (00 / 30)
                    Expanded(
                      child: _wheelColumn(
                        tp,
                        ctrl: minCtrl,
                        count: 2,
                        label: (i) => i == 0 ? '00' : '30',
                        onChanged: (i) =>
                            setSheet(() => tempMinute = i == 0 ? 0 : 30),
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

  void _save() {
    setState(() => _error = null);
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Medicine name is required.');
      return;
    }
    if (_dosageCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Dosage is required.');
      return;
    }

    final m = Medicine(
      id: _isEdit ? widget.existing!.id : MedicineStore.generateId(),
      name: _nameCtrl.text.trim(),
      dosage: _dosageCtrl.text.trim(),
      frequency: _frequency,
      time: _timeString,
      startDate: _startDateString,
      endDate: _hasEndDate ? _endDateString : '',
      notes: _notesCtrl.text.trim(),
      type: _type,
      category: _category,
      color: _color,
      icon: _icon,
    );
    if (_isEdit) {
      MedicineStore.update(m);
    } else {
      MedicineStore.add(m);
    }
    Navigator.pop(context);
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
      ValueChanged<String>? onChanged,
    }) {
      List<TextInputFormatter> formatters = [];
      if (textCapitalization == TextCapitalization.words) {
        formatters = [CapitalizeWordsFormatter()];
      } else if (textCapitalization == TextCapitalization.sentences) {
        formatters = [CapitalizeSentencesFormatter()];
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
                        // ── Appearance ─────────────────────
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
                                crossAxisAlignment: CrossAxisAlignment.start,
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
                                                color: _color.withValues(
                                                  alpha: 0.15,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(16),
                                                border: Border.all(
                                                  color: _color.withValues(
                                                    alpha: 0.4,
                                                  ),
                                                  width: 1.5,
                                                ),
                                              ),
                                              child: _imageBytes != null
                                                  ? ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            14,
                                                          ),
                                                      child: Image.memory(
                                                        _imageBytes!,
                                                        fit: BoxFit.cover,
                                                      ),
                                                    )
                                                  : Icon(
                                                      _icon,
                                                      color: _color,
                                                      size: 32,
                                                    ),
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
                                                  : _dosageCtrl.text,
                                              style: TextStyle(
                                                fontSize: tp.fs(12),
                                                color: tp.textSecondary,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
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
                                                    _type,
                                                    style: TextStyle(
                                                      fontSize: tp.fs(10),
                                                      color: _color,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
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
                                                    _category,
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

                        // ── Basic info ─────────────────────
                        field(
                          'MEDICINE NAME',
                          _nameCtrl,
                          hint: 'e.g. Amoxicillin',
                          onChanged: (_) => setState(() {}),
                        ),
                        field(
                          'DOSAGE',
                          _dosageCtrl,
                          hint: 'e.g. 500mg',
                          onChanged: (_) => setState(() {}),
                        ),

                        // Auto-detected fields (read-only display)
                        Row(
                          children: [
                            Expanded(
                              child: _pickerRow(
                                tp,
                                'MEDICINE TYPE',
                                _type,
                                () => _showScrollPicker(
                                  title: 'Medicine Type',
                                  options: _types,
                                  selected: _type,
                                  onSelect: (v) => setState(() => _type = v),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _pickerRow(
                                tp,
                                'CATEGORY',
                                _category,
                                () => _showScrollPicker(
                                  title: 'Category',
                                  options: _categories,
                                  selected: _category,
                                  onSelect: (v) =>
                                      setState(() => _category = v),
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

                        // ── Schedule ───────────────────────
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

                        // ── Notes ──────────────────────────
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
                          hint: 'e.g. Take after meal, Avoid alcohol…',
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

                // ── Save button ────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _save,
                      icon: Icon(
                        _isEdit ? Icons.save_rounded : Icons.add_rounded,
                        size: 20,
                      ),
                      label: Text(
                        _isEdit ? 'Save Changes' : 'Add Medicine',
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
// 🎨 SHARED HELPERS
//////////////////////////////////////////////////////////////

const List<Map<String, dynamic>> _kCountries = [
  {'flag': '🇵🇭', 'code': '+63', 'name': 'Philippines', 'digits': 10},
  {'flag': '🇺🇸', 'code': '+1', 'name': 'United States', 'digits': 10},
  {'flag': '🇬🇧', 'code': '+44', 'name': 'United Kingdom', 'digits': 10},
  {'flag': '🇯🇵', 'code': '+81', 'name': 'Japan', 'digits': 10},
  {'flag': '🇰🇷', 'code': '+82', 'name': 'South Korea', 'digits': 9},
  {'flag': '🇸🇬', 'code': '+65', 'name': 'Singapore', 'digits': 8},
  {'flag': '🇲🇾', 'code': '+60', 'name': 'Malaysia', 'digits': 9},
  {'flag': '🇮🇩', 'code': '+62', 'name': 'Indonesia', 'digits': 10},
  {'flag': '🇦🇺', 'code': '+61', 'name': 'Australia', 'digits': 9},
  {'flag': '🇨🇦', 'code': '+1', 'name': 'Canada', 'digits': 10},
  {'flag': '🇮🇳', 'code': '+91', 'name': 'India', 'digits': 10},
  {'flag': '🇨🇳', 'code': '+86', 'name': 'China', 'digits': 11},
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
  const _PhoneFieldWidget({
    required this.controller,
    required this.countryCode,
    required this.onCountryChanged,
  });

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final country = _kCountries.firstWhere(
      (c) => c['code'] == countryCode,
      orElse: () => _kCountries[0],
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
            onTap: () => _pickCountry(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    country['flag'] as String,
                    style: const TextStyle(fontSize: 20),
                  ),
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

  void _pickCountry(BuildContext context) {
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
              ...(_kCountries.map(
                (c) => ListTile(
                  dense: true,
                  leading: Text(
                    c['flag'] as String,
                    style: const TextStyle(fontSize: 22),
                  ),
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
  OverlayEntry? _overlayEntry;
  final LayerLink _layerLink = LayerLink();
  bool _open = false;
  late AnimationController _controller;
  late Animation<double> _sizeFactor;
  late Animation<double> _rotation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _sizeFactor = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _rotation = Tween<double>(
      begin: 0,
      end: 0.5,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _removeOverlay();
    _controller.dispose();
    super.dispose();
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _toggle() {
    if (_open) {
      _close();
    } else {
      _openDropdown();
    }
  }

  void _close() {
    _controller.reverse().then((_) {
      _removeOverlay();
      if (mounted) setState(() => _open = false);
    });
  }

  void _openDropdown() {
    setState(() => _open = true);
    _overlayEntry = _buildOverlayEntry();
    Overlay.of(context).insert(_overlayEntry!);
    _controller.forward();
  }

  void _select(T item) {
    widget.onChanged(item);
    _close();
  }

  OverlayEntry _buildOverlayEntry() {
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
                onTap: _close,
                child: const SizedBox.expand(),
              ),
            ),
            Positioned(
              width: dropdownWidth,
              child: CompositedTransformFollower(
                link: _layerLink,
                showWhenUnlinked: false,
                offset: const Offset(0, 60),
                child: AnimatedBuilder(
                  animation: _sizeFactor,
                  builder: (context, child) => ClipRect(
                    child: Align(
                      alignment: Alignment.topCenter,
                      heightFactor: _sizeFactor.value,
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
                                onTap: () => _select(item),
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
      link: _layerLink,
      child: GestureDetector(
        onTap: _toggle,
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
                turns: _rotation,
                child: Icon(Icons.keyboard_arrow_down, color: tp.iconColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
