// ignore_for_file: use_build_context_synchronously
part of 'main.dart';

// ─────────────────────────────────────────────────────────────────────────────
// ALARM SERVICE
// ─────────────────────────────────────────────────────────────────────────────

/// Parses "H:MM AM/PM" or "HH:MM" into minutes since midnight.
int _parseMins(String time) {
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
  } catch (_) {
    return 0;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ALARM SERVICE
// ─────────────────────────────────────────────────────────────────────────────

final FlutterLocalNotificationsPlugin _notifPlugin =
    FlutterLocalNotificationsPlugin();

bool _alarmServiceInitialized = false;

// Debug log  -  visible in the test panel
final List<String> alarmDebugLog = [];
void _log(String msg) {
  final t = DateFormat('HH:mm:ss').format(DateTime.now());
  alarmDebugLog.insert(0, '[$t] $msg');
  if (alarmDebugLog.length > 50) alarmDebugLog.removeLast();
  debugPrint('[ALARM] $msg');
}

Future<void> initAlarmService() async {
  if (_alarmServiceInitialized) return;
  _alarmServiceInitialized = true;
  tzdata.initializeTimeZones();
  const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: androidInit);
  await _notifPlugin.initialize(
    initSettings,
    onDidReceiveNotificationResponse: _onNotifTap,
    onDidReceiveBackgroundNotificationResponse: _onNotifTapBackground,
  );

  // Pre-create both notification channels so Android registers the sounds
  final plugin = _notifPlugin.resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin>();
  await plugin?.createNotificationChannel(const AndroidNotificationChannel(
    'med_alarm_channel',
    'Medicine Alarms',
    description: 'Alerts when it is time to take medicine',
    importance: Importance.max,
    playSound: true,
  ));
  await plugin?.createNotificationChannel(AndroidNotificationChannel(
    'med_alarm_gentle',
    'Medicine Alarms (Gentle)',
    description: 'Gentle tone alerts when it is time to take medicine',
    importance: Importance.max,
    playSound: true,
    sound: const RawResourceAndroidNotificationSound('gentle_alarm'),
  ));

  _log('Alarm service initialized');
}

@pragma('vm:entry-point')
void _onNotifTapBackground(NotificationResponse resp) {}

void _onNotifTap(NotificationResponse resp) {
  _log('Notification tapped: ${resp.payload}');
}

// ── Schedule all active medicines ────────────────────────────────────────────
Future<void> scheduleAllAlarms(List<Medicine> medicines, String role) async {
  await _notifPlugin.cancelAll();
  final now = tz.TZDateTime.now(tz.local);
  int count = 0;

  for (final med in medicines) {
    if (!med.isActive) continue;
    final medMins = _parseMins(med.time);
    final h = medMins ~/ 60;
    final m = medMins % 60;

    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, h, m);
    if (scheduled.isBefore(now.add(const Duration(seconds: 5)))) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    await _scheduleNotification(
      id: med.id.hashCode.abs() % 100000,
      title: role == 'Patient' ? '💊 Time to take ${med.name}' : '👁 Patient medicine: ${med.name}',
      body: '${med.dosage}  -  ${med.type}',
      scheduledTime: scheduled,
      payload: '${med.id}|${med.name}|$role',
    );
    count++;
    _log('Scheduled: ${med.name} at ${med.time} (next: ${scheduled.toString().substring(0, 16)})');
  }
  _log('Total scheduled: $count alarms');
}

Future<void> _scheduleNotification({
  required int id,
  required String title,
  required String body,
  required tz.TZDateTime scheduledTime,
  required String payload,
  // Pass false for one-shot alarms (snooze). True = repeats daily at same time.
  bool repeatDaily = true,
}) async {
  // Respect push enabled setting
  if (!themeProvider.pushEnabled) return;

  final tp = themeProvider;
  final useGentleSound = tp.alarmSoundIndex == 1;

  // Use a separate channel for the gentle sound so Android picks up the right audio
  final channelId   = useGentleSound ? 'med_alarm_gentle' : 'med_alarm_channel';
  final channelName = useGentleSound ? 'Medicine Alarms (Gentle)' : 'Medicine Alarms';
  final soundSource = useGentleSound
      ? const RawResourceAndroidNotificationSound('gentle_alarm')
      : null; // null = system default

  final androidDetails = AndroidNotificationDetails(
    channelId,
    channelName,
    channelDescription: 'Alerts when it is time to take medicine',
    importance: Importance.max,
    priority: Priority.max,
    fullScreenIntent: true,
    category: AndroidNotificationCategory.alarm,
    playSound: true,
    sound: soundSource,
    enableVibration: tp.vibration,
    vibrationPattern: tp.vibration
        ? Int64List.fromList([0, 500, 200, 500, 200, 500])
        : null,
    ongoing: false,
    autoCancel: true,
  );

  await _notifPlugin.zonedSchedule(
    id, title, body, scheduledTime,
    NotificationDetails(android: androidDetails),
    androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
    payload: payload,
    // Daily alarms repeat at the same time every day.
    // Snooze alarms are one-shot — null means fire once at the exact datetime.
    matchDateTimeComponents: repeatDaily ? DateTimeComponents.time : null,
  );
}

Future<void> cancelAlarm(String medId) async {
  await _notifPlugin.cancel(medId.hashCode.abs() % 100000);
}

Future<void> snoozeAlarm(Medicine med, int minutes, String role) async {
  final snoozeTime = tz.TZDateTime.now(tz.local).add(Duration(minutes: minutes));

  // Record snooze expiry so the in-app checker waits before re-firing
  _snoozeUntil[med.id] = DateTime.now().add(Duration(minutes: minutes));

  // Remove the fired-alarm key so the overlay can re-appear after snooze
  final now = DateTime.now();
  final todayKey = '${now.year}${now.month.toString().padLeft(2,'0')}${now.day.toString().padLeft(2,'0')}';
  final medMins = _parseMins(med.time);
  final alarmKey = '${med.id}_${todayKey}_$medMins';
  _firedAlarms.remove(alarmKey);

  await _scheduleNotification(
    id: (med.id.hashCode.abs() % 100000) + 50000,
    title: '💊 Snoozed: ${med.name}',
    body: '${med.dosage}  -  ${med.type}  (snoozed $minutes min)',
    scheduledTime: snoozeTime,
    payload: '${med.id}|${med.name}|$role|snooze',
    repeatDaily: false, // one-shot — fire exactly once when snooze expires
  );
  _log('Snoozed ${med.name} for $minutes min — will re-fire at ${snoozeTime.toString().substring(11, 16)}');
}

// ─────────────────────────────────────────────────────────────────────────────
// IN-APP ALARM CHECKER
// Runs every 30s. Fires at or after the scheduled time (not before).
// Re-fires after snooze until the patient marks the medicine as taken.
// ─────────────────────────────────────────────────────────────────────────────

// Key = "medId_YYYYMMDD_HHmm"  -  reset each new day automatically via the key
// Value = DateTime when the alarm was last fired (used to enforce snooze gap)
final Map<String, DateTime> _firedAlarms = {};

// Tracks snooze end times per medicine: key = medId, value = DateTime when snooze expires
final Map<String, DateTime> _snoozeUntil = {};

// Tracks SOS alert IDs already shown to this guardian session
final Set<int> _shownSosIds = {};

// Time when the alarm service started — SOS alerts before this are silently pre-seeded
DateTime? _alarmServiceStartTime;

Timer startAlarmChecker(BuildContext context, String role) {
  _log('Alarm checker started for role: $role');
  _alarmServiceStartTime = DateTime.now();
  _checkAndShowAlarm(context, role);
  return Timer.periodic(const Duration(seconds: 30), (_) {
    _checkAndShowAlarm(context, role);
  });
}

Future<void> _checkAndShowAlarm(BuildContext context, String role) async {
  if (!context.mounted) return;

  final now = DateTime.now();
  final nowMins = now.hour * 60 + now.minute;
  final todayKey = '${now.year}${now.month.toString().padLeft(2,'0')}${now.day.toString().padLeft(2,'0')}';

  _log('Checking alarms  -  now=${now.hour}:${now.minute.toString().padLeft(2,'0')} role=$role meds=${MedicineStore.medicines.length}');

  final me = UserDatabase.currentUser;
  if (me == null) { _log('No user logged in'); return; }

  // ── GUARDIAN path ─────────────────────────────────────────────────────────
  if (role != 'Patient') {
    try {
      final rows = await supabase
          .from('guardian_connections')
          .select('patient_email, patient_name')
          .eq('guardian_email', me.email.toLowerCase())
          .eq('status', 'accepted');
      final patients = List<Map<String, dynamic>>.from(rows as List);
      _log('Guardian: ${patients.length} connected patients');

      for (final patient in patients) {
        final patientEmail = patient['patient_email'] as String;
        final patientName = patient['patient_name'] as String? ?? patientEmail;

        final medRows = await supabase
            .from('medicines')
            .select('name, dosage, time, type')
            .eq('user_email', patientEmail)
            .eq('is_active', true);

        for (final r in (medRows as List)) {
          final timeStr = r['time'] as String? ?? '';
          final medMins = _parseMins(timeStr);
          // Positive = past due, negative = not yet due
          final diff = nowMins - medMins;
          final alarmKey = 'g_${patientEmail}_${r['name']}_${todayKey}_$medMins';

          _log('  Patient $patientName med=${r['name']} time=$timeStr diff=${diff}min');

          // Only fire at or after the scheduled time (0 to +3 min window)
          if (diff >= 0 && diff <= 3 && !_firedAlarms.containsKey(alarmKey)) {
            _firedAlarms[alarmKey] = now;
            _log('  → FIRING guardian alarm for ${r['name']}');
            if (context.mounted) {
              _showGuardianAlarmOverlay(context,
                patientName: patientName,
                patientEmail: patientEmail,
                medName: r['name'] as String? ?? '',
                dosage: r['dosage'] as String? ?? '',
                medTime: timeStr,
              );
            }
          }
        }
      }
      // ── SOS alert polling ──────────────────────────────────────────────
      // Fetch SOS alerts from the last 12 hours for connected patients.
      // Alerts sent BEFORE the app opened are pre-seeded silently (no popup).
      // Alerts sent AFTER the app opened trigger the full-screen overlay.
      try {
        final since = DateTime.now().subtract(const Duration(hours: 12)).toIso8601String();
        final patientEmails = patients.map((p) => p['patient_email'] as String).toList();
        if (patientEmails.isNotEmpty) {
          final sosRows = await supabase
              .from('sos_alerts')
              .select('id, patient_email, patient_name, message, sent_at')
              .inFilter('patient_email', patientEmails)
              .gte('sent_at', since)
              .order('sent_at', ascending: false);

          for (final sos in (sosRows as List)) {
            final sosId = sos['id'] as int? ?? 0;
            if (_shownSosIds.contains(sosId)) continue;

            // Parse when this SOS was sent
            DateTime? sentDt;
            try { sentDt = DateTime.parse(sos['sent_at'] as String? ?? ''); } catch (_) {}

            final startTime = _alarmServiceStartTime;
            final isNew = startTime != null && sentDt != null &&
                sentDt.isAfter(startTime.subtract(const Duration(seconds: 5)));

            // Always mark as seen so we don't re-process
            _shownSosIds.add(sosId);

            if (isNew) {
              // Sent after the app opened — show the full-screen overlay
              _log('  → FIRING SOS overlay for ${sos['patient_name']} (sent $sentDt)');
              if (context.mounted) {
                _showSOSOverlay(
                  context,
                  patientName: sos['patient_name'] as String? ?? 'Patient',
                  patientEmail: sos['patient_email'] as String? ?? '',
                  message: sos['message'] as String? ?? '',
                  sentAt: sos['sent_at'] as String? ?? '',
                );
              }
            } else {
              // Sent before the app opened — silently pre-seed, no popup
              _log('  Pre-seeding old SOS id=$sosId (sent before app start)');
            }
          }
        }
      } catch (e) {
        _log('SOS check error: $e');
      }
    } catch (e) {
      _log('Guardian check error: $e');
    }
    return;
  }

  // ── PATIENT path ──────────────────────────────────────────────────────────
  // Load today's taken medicines
  Set<String> takenNames = {};
  try {
    final today = DateTime(now.year, now.month, now.day);
    final rows = await supabase
        .from('medicine_logs')
        .select('medicine_name')
        .eq('user_email', me.email.toLowerCase())
        .gte('taken_at', today.toIso8601String())
        .lt('taken_at', today.add(const Duration(days: 1)).toIso8601String());
    takenNames = (rows as List).map((r) => r['medicine_name'] as String).toSet();
    _log('Taken today: ${takenNames.join(', ')}');
  } catch (e) {
    _log('Error loading logs: $e');
  }

  // Check guardian reminders
  try {
    final reminders = await supabase
        .from('guardian_reminders')
        .select('id, medicine_name, guardian_name, message')
        .eq('patient_email', me.email.toLowerCase())
        .eq('shown', false)
        .limit(5);
    for (final r in (reminders as List)) {
      final remId = r['id'];
      final key = 'reminder_$remId';
      if (!_firedAlarms.containsKey(key)) {
        // Mark in local cache FIRST — prevents re-show on the next 30s tick
        // even if the DB update hasn't completed yet
        _firedAlarms[key] = now;
        // Await the DB update so shown=true is persisted before next poll
        try {
          await supabase
              .from('guardian_reminders')
              .update({'shown': true})
              .eq('id', remId);
        } catch (e) {
          _log('Reminder mark-shown error: $e');
        }
        if (context.mounted) {
          _showGuardianReminderBanner(context,
            guardianName: r['guardian_name'] as String? ?? 'Guardian',
            medName: r['medicine_name'] as String? ?? '',
            message: r['message'] as String? ?? '',
          );
        }
      }
    }
  } catch (e) {
    _log('Reminder check error: $e');
  }

  // Check each medicine
  for (final med in MedicineStore.medicines) {
    if (!med.isActive) continue;

    // Respect the Medication Reminder Alerts toggle
    if (!themeProvider.medicineReminders) continue;

    final medMins = _parseMins(med.time);
    // Only fire at or after the scheduled time (not before)
    final diff = nowMins - medMins; // positive = past due, negative = not yet
    final alarmKey = '${med.id}_${todayKey}_$medMins';

    _log('  Med=${med.name} time=${med.time} diff=${diff}min taken=${takenNames.contains(med.name)}');

    // Skip if medicine is already taken today
    if (takenNames.contains(med.name)) continue;

    // Skip if currently in a snooze window
    final snoozeExpiry = _snoozeUntil[med.id];
    if (snoozeExpiry != null && now.isBefore(snoozeExpiry)) {
      _log('  Snoozed until ${snoozeExpiry.toString().substring(11, 16)}, skipping');
      continue;
    }

    // Alert frequency: 0=Instant (fire at scheduled time, ±1 min tolerance), 1=Every 1 hour, 2=Daily digest
    bool shouldFire = false;
    final freq = themeProvider.alertFrequency;
    if (freq == 0) {
      // Instant — fire at or just after scheduled time (0 to +3 min window)
      shouldFire = diff >= 0 && diff <= 3;
    } else if (freq == 1) {
      // Every 1 hour — fire if within the current hour window of the scheduled time
      final hourWindow = (nowMins ~/ 60) == (medMins ~/ 60);
      shouldFire = hourWindow && diff >= 0 && diff <= 30;
    } else if (freq == 2) {
      // Daily digest — fire once at 8:00 AM with all medicines for the day
      shouldFire = now.hour == 8 && now.minute < 3;
    }

    if (shouldFire) {
      // If snooze just expired, clear the fired key so the overlay shows again
      if (snoozeExpiry != null && !now.isBefore(snoozeExpiry)) {
        _snoozeUntil.remove(med.id);
        _firedAlarms.remove(alarmKey);
        _log('  Snooze expired for ${med.name}, re-arming alarm');
      }

      if (!_firedAlarms.containsKey(alarmKey)) {
        _firedAlarms[alarmKey] = now;
        _log('  → FIRING patient alarm for ${med.name} (freq=$freq)');
        if (context.mounted) {
          _showPatientAlarmOverlay(context, med);
        }
      }
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DEBUG PANEL  -  tap the clock icon in dashboard to open
// ─────────────────────────────────────────────────────────────────────────────

class AlarmDebugPanel extends StatefulWidget {
  const AlarmDebugPanel({super.key});
  @override
  State<AlarmDebugPanel> createState() => _AlarmDebugPanelState();
}

class _AlarmDebugPanelState extends State<AlarmDebugPanel> {
  List<ActiveNotification> _pending = [];

  @override
  void initState() {
    super.initState();
    _loadPending();
  }

  Future<void> _loadPending() async {
    final list = await _notifPlugin.getActiveNotifications();
    if (mounted) setState(() => _pending = list);
  }

  Future<void> _testNow() async {
    final role = UserDatabase.currentUser?.role ?? 'Patient';
    _log('Manual test triggered');
    await _checkAndShowAlarm(context, role);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return Scaffold(
      backgroundColor: tp.isDark ? const Color(0xFF060D1A) : const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('Alarm Debug', style: TextStyle(color: tp.textPrimary, fontWeight: FontWeight.bold)),
        iconTheme: IconThemeData(color: tp.textPrimary),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () { _loadPending(); setState(() {}); },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Current time
          _card(tp, [
            _row(tp, Icons.access_time_rounded, 'Current time',
              DateFormat('HH:mm:ss  -  EEE d MMM').format(DateTime.now())),
            _row(tp, Icons.person_rounded, 'Logged in as',
              '${UserDatabase.currentUser?.fullName ?? 'None'} (${UserDatabase.currentUser?.role ?? '?'})'),
            _row(tp, Icons.medication_rounded, 'Active medicines',
              '${MedicineStore.medicines.where((m) => m.isActive).length}'),
          ]),

          const SizedBox(height: 12),

          // Medicine schedule
          Text('Medicine Schedule', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.bold, color: tp.textSecondary)),
          const SizedBox(height: 8),
          ...MedicineStore.medicines.where((m) => m.isActive).map((med) {
            final now = DateTime.now();
            final nowMins = now.hour * 60 + now.minute;
            final medMins = _parseMins(med.time);
            final diff = nowMins - medMins;
            final status = diff.abs() <= 3 ? '🔴 DUE NOW' : diff > 3 ? '✅ Past' : '⏳ Upcoming';
            return _card(tp, [
              _row(tp, Icons.medication_rounded, med.name, '${med.time}  $status  (diff: ${diff}min)'),
            ]);
          }),

          const SizedBox(height: 12),

          // Test button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _testNow,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Run Alarm Check Now'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Pending notifications
          Text('Scheduled Notifications (${_pending.length})',
            style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.bold, color: tp.textSecondary)),
          const SizedBox(height: 8),
          if (_pending.isEmpty)
            _card(tp, [_row(tp, Icons.info_outline_rounded, 'No active notifications', 'Alarms fire and disappear')])
          else
            ..._pending.map((n) => _card(tp, [
              _row(tp, Icons.notifications_rounded, n.title ?? '(no title)', n.body ?? ''),
            ])),

          const SizedBox(height: 12),

          // Debug log
          Text('Debug Log', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.bold, color: tp.textSecondary)),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: tp.glassBorder),
            ),
            padding: const EdgeInsets.all(12),
            child: alarmDebugLog.isEmpty
                ? Text('No logs yet', style: TextStyle(color: tp.textSecondary, fontSize: tp.fs(12)))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: alarmDebugLog.map((l) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(l, style: TextStyle(
                        fontSize: tp.fs(11),
                        color: l.contains('FIRING') ? Colors.green
                            : l.contains('error') || l.contains('Error') ? Colors.redAccent
                            : tp.textSecondary,
                        fontFamily: 'monospace',
                      )),
                    )).toList(),
                  ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _card(ThemeProvider tp, List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: tp.glassBorder),
    ),
    child: Column(children: children),
  );

  Widget _row(ThemeProvider tp, IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [
      Icon(icon, size: 16, color: tp.textSecondary),
      const SizedBox(width: 8),
      Text('$label: ', style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary)),
      Expanded(child: Text(value, style: TextStyle(fontSize: tp.fs(12), color: tp.textPrimary, fontWeight: FontWeight.w600))),
    ]),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// SOS OVERLAY  -  shown to guardians when a patient sends an SOS
// ─────────────────────────────────────────────────────────────────────────────

void _showSOSOverlay(BuildContext context, {
  required String patientName,
  required String patientEmail,
  required String message,
  required String sentAt,
}) {
  showGeneralDialog(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black87,
    transitionDuration: const Duration(milliseconds: 300),
    transitionBuilder: (_, anim, _, child) => ScaleTransition(
      scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack), child: child),
    pageBuilder: (ctx, _, _) => _SOSAlertDialog(
      patientName: patientName,
      patientEmail: patientEmail,
      message: message,
      sentAt: sentAt,
    ),
  );
}

class _SOSAlertDialog extends StatefulWidget {
  final String patientName, patientEmail, message, sentAt;
  const _SOSAlertDialog({
    required this.patientName, required this.patientEmail,
    required this.message, required this.sentAt,
  });
  @override
  State<_SOSAlertDialog> createState() => _SOSAlertDialogState();
}

class _SOSAlertDialogState extends State<_SOSAlertDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulse;
  bool _calling = false;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))
      ..repeat(reverse: true);
  }

  @override
  void dispose() { _pulse.dispose(); super.dispose(); }

  String get _timeAgo {
    try {
      final dt = DateTime.parse(widget.sentAt).toLocal();
      final diff = DateTime.now().difference(dt);
      if (diff.inSeconds < 60) return 'Just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      return DateFormat('h:mm a').format(dt);
    } catch (_) { return ''; }
  }

  Future<void> _callPatient() async {
    // Try to get patient phone from users table
    setState(() => _calling = true);
    try {
      final rows = await supabase
          .from('users')
          .select('phone')
          .eq('email', widget.patientEmail.toLowerCase())
          .limit(1);
      final phone = (rows as List).isNotEmpty ? rows[0]['phone'] as String? ?? '' : '';
      if (phone.isNotEmpty) {
        final uri = Uri(scheme: 'tel', path: phone);
        if (await canLaunchUrl(uri)) await launchUrl(uri);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('No phone number on file for this patient.'),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
          ));
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _calling = false);
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final initials = widget.patientName.trim().split(' ')
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '').take(2).join();

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (_, _) => Container(
          decoration: BoxDecoration(
            color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: Colors.redAccent.withValues(alpha: 0.4 + _pulse.value * 0.4),
              width: 2,
            ),
            boxShadow: [BoxShadow(
              color: Colors.redAccent.withValues(alpha: 0.3 + _pulse.value * 0.2),
              blurRadius: 30 + _pulse.value * 10,
              spreadRadius: 4,
            )],
          ),
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [

            // Pulsing SOS icon
            Container(
              width: 90, height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.redAccent.withValues(alpha: 0.1 + _pulse.value * 0.12),
                border: Border.all(
                  color: Colors.redAccent.withValues(alpha: 0.5 + _pulse.value * 0.4),
                  width: 2.5,
                ),
              ),
              child: const Icon(Icons.sos_rounded, color: Colors.redAccent, size: 46),
            ),

            const SizedBox(height: 16),

            // Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text('EMERGENCY ALERT',
                style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w800,
                  color: Colors.redAccent, letterSpacing: 1.2)),
            ),

            const SizedBox(height: 14),

            // Patient name
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                width: 32, height: 32,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [Color(0xFF0288D1), Color(0xFF00BCD4)]),
                  shape: BoxShape.circle,
                ),
                child: Center(child: Text(initials,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13))),
              ),
              const SizedBox(width: 8),
              Text(widget.patientName,
                style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.w900, color: tp.textPrimary)),
            ]),

            const SizedBox(height: 8),

            Text(widget.message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.4)),

            const SizedBox(height: 6),

            Text(_timeAgo,
              style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),

            const SizedBox(height: 24),

            // Call button
            SizedBox(width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _calling ? null : _callPatient,
                icon: _calling
                    ? const SizedBox(width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.call_rounded, size: 20),
                label: Text(_calling ? 'Opening dialer…' : 'Call Patient',
                  style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green, foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
              ),
            ),

            const SizedBox(height: 10),

            // Dismiss
            SizedBox(width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: tp.textSecondary,
                  side: BorderSide(color: tp.textSecondary.withValues(alpha: 0.3)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: Text('Acknowledge & Dismiss',
                  style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w600)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// GUARDIAN REMINDER BANNER
// ─────────────────────────────────────────────────────────────────────────────

void _showGuardianReminderBanner(BuildContext context, {
  required String guardianName, required String medName, required String message,
}) {
  showDialog(context: context, barrierDismissible: true, builder: (_) {
    final tp = themeProvider;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: Container(
        decoration: BoxDecoration(
          color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.teal.withValues(alpha: 0.5), width: 2),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 64, height: 64,
            decoration: BoxDecoration(shape: BoxShape.circle,
              color: Colors.teal.withValues(alpha: 0.12),
              border: Border.all(color: Colors.teal.withValues(alpha: 0.4))),
            child: const Icon(Icons.notifications_active_rounded, color: Colors.teal, size: 32)),
          const SizedBox(height: 16),
          Text('Reminder from $guardianName',
            style: TextStyle(fontSize: tp.fs(16), fontWeight: FontWeight.bold, color: tp.textPrimary),
            textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(message.isNotEmpty ? message : 'Time to take $medName',
            style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary), textAlign: TextAlign.center),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 0),
              child: Text('Got it', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.bold)))),
        ]),
      ),
    );
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// LOG PATIENT ALARM ACTION (visible to guardians in Alerts tab)
// ─────────────────────────────────────────────────────────────────────────────

Future<void> _logPatientAction({
  required String patientEmail,
  required String patientName,
  required String medName,
  required String action,
  required String detail,
}) async {
  try {
    await supabase.from('patient_alarm_actions').insert({
      'patient_email': patientEmail,
      'patient_name': patientName,
      'medicine_name': medName,
      'action': action,
      'detail': detail,
      'acted_at': DateTime.now().toIso8601String(),
    });
    _log('Action logged: $action for $medName');
  } catch (e) {
    _log('Log action error: $e');
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PATIENT ALARM OVERLAY
// ─────────────────────────────────────────────────────────────────────────────

void _showPatientAlarmOverlay(BuildContext context, Medicine med) {
  showGeneralDialog(
    context: context, barrierDismissible: false, barrierColor: Colors.black87,
    transitionDuration: const Duration(milliseconds: 300),
    transitionBuilder: (_, anim, _, child) => ScaleTransition(
      scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack), child: child),
    pageBuilder: (ctx, _, _) => _PatientAlarmDialog(med: med),
  );
}

class _PatientAlarmDialog extends StatefulWidget {
  final Medicine med;
  const _PatientAlarmDialog({required this.med});
  @override
  State<_PatientAlarmDialog> createState() => _PatientAlarmDialogState();
}

class _PatientAlarmDialogState extends State<_PatientAlarmDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
  }

  @override
  void dispose() { _pulse.dispose(); super.dispose(); }

  Future<void> _markTaken() async {
    Navigator.of(context).pop();
    final me = UserDatabase.currentUser;
    if (me == null) return;
    final now = DateTime.now();
    // Clear any pending snooze for this medicine
    _snoozeUntil.remove(widget.med.id);
    try {
      await supabase.from('medicine_logs').insert({
        'medicine_id': widget.med.id,
        'medicine_name': widget.med.name,
        'dosage': widget.med.dosage,
        'taken_at': now.toIso8601String(),
        'date': '${now.year}-${now.month.toString().padLeft(2,'0')}-${now.day.toString().padLeft(2,'0')}',
        'user_email': me.email.toLowerCase(),
        'status': 'taken',
      });
      _log('Marked taken: ${widget.med.name}');
    } catch (e) { _log('Mark taken error: $e'); }
    await _logPatientAction(
      patientEmail: me.email.toLowerCase(),
      patientName: me.fullName,
      medName: widget.med.name,
      action: 'taken',
      detail: '${me.fullName} took ${widget.med.name}',
    );
    await cancelAlarm(widget.med.id);
  }

  Future<void> _snooze(int minutes) async {
    Navigator.of(context).pop();
    final me = UserDatabase.currentUser;
    await snoozeAlarm(widget.med, minutes, 'Patient');
    if (me != null) {
      await _logPatientAction(
        patientEmail: me.email.toLowerCase(),
        patientName: me.fullName,
        medName: widget.med.name,
        action: 'snoozed_${minutes}m',
        detail: '${me.fullName} snoozed ${widget.med.name} for $minutes minutes',
      );
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Snoozed for $minutes minutes'),
      backgroundColor: Colors.orange, behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      duration: const Duration(seconds: 2)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final color = widget.med.color;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        decoration: BoxDecoration(
          color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: color.withValues(alpha: 0.5), width: 2),
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 30, spreadRadius: 4)],
        ),
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          AnimatedBuilder(animation: _pulse, builder: (_, _) => Container(
            width: 90, height: 90,
            decoration: BoxDecoration(shape: BoxShape.circle,
              color: color.withValues(alpha: 0.1 + _pulse.value * 0.15),
              border: Border.all(color: color.withValues(alpha: 0.4 + _pulse.value * 0.4), width: 2.5)),
            child: Icon(Icons.medication_rounded, color: color, size: 44))),
          const SizedBox(height: 20),
          Text('Time to take your medicine!',
            style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary),
            textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(widget.med.name,
            style: TextStyle(fontSize: tp.fs(22), fontWeight: FontWeight.w900, color: color),
            textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text('${widget.med.dosage}  -  ${widget.med.type}  -  ${widget.med.time}',
            style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary), textAlign: TextAlign.center),
          if (widget.med.notes.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(widget.med.notes,
              style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary, fontStyle: FontStyle.italic),
              textAlign: TextAlign.center),
          ],
          const SizedBox(height: 28),
          SizedBox(width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _markTaken,
              icon: const Icon(Icons.check_circle_rounded, size: 20),
              label: Text('Take Now', style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), elevation: 0))),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: OutlinedButton.icon(
              onPressed: () => _snooze(5),
              icon: const Icon(Icons.snooze_rounded, size: 16),
              label: Text('Snooze 5m', style: TextStyle(fontSize: tp.fs(13))),
              style: OutlinedButton.styleFrom(foregroundColor: Colors.orange,
                side: const BorderSide(color: Colors.orange),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))))),
            const SizedBox(width: 10),
            Expanded(child: OutlinedButton.icon(
              onPressed: () => _snooze(10),
              icon: const Icon(Icons.snooze_rounded, size: 16),
              label: Text('Snooze 10m', style: TextStyle(fontSize: tp.fs(13))),
              style: OutlinedButton.styleFrom(foregroundColor: Colors.orange,
                side: const BorderSide(color: Colors.orange),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))))),
          ]),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// GUARDIAN ALARM OVERLAY
// ─────────────────────────────────────────────────────────────────────────────

void _showGuardianAlarmOverlay(BuildContext context, {
  required String patientName, required String patientEmail,
  required String medName, required String dosage, required String medTime,
}) {
  showGeneralDialog(
    context: context, barrierDismissible: false, barrierColor: Colors.black87,
    transitionDuration: const Duration(milliseconds: 300),
    transitionBuilder: (_, anim, _, child) => ScaleTransition(
      scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack), child: child),
    pageBuilder: (ctx, _, _) => _GuardianAlarmDialog(
      patientName: patientName, patientEmail: patientEmail,
      medName: medName, dosage: dosage, medTime: medTime),
  );
}

class _GuardianAlarmDialog extends StatefulWidget {
  final String patientName, patientEmail, medName, dosage, medTime;
  const _GuardianAlarmDialog({
    required this.patientName, required this.patientEmail,
    required this.medName, required this.dosage, required this.medTime});
  @override
  State<_GuardianAlarmDialog> createState() => _GuardianAlarmDialogState();
}

class _GuardianAlarmDialogState extends State<_GuardianAlarmDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulse;
  bool _sending = false, _assisted = false;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
  }

  @override
  void dispose() { _pulse.dispose(); super.dispose(); }

  Future<void> _remindPatient() async {
    setState(() => _sending = true);
    try {
      await supabase.from('guardian_reminders').insert({
        'patient_email': widget.patientEmail,
        'medicine_name': widget.medName,
        'sent_at': DateTime.now().toIso8601String(),
        'guardian_name': UserDatabase.currentUser?.fullName ?? 'Guardian',
        'message': '${UserDatabase.currentUser?.fullName ?? 'Your guardian'} is reminding you to take ${widget.medName}',
      });
      _log('Reminder sent to ${widget.patientEmail} for ${widget.medName}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Row(children: [
          Icon(Icons.send_rounded, color: Colors.white, size: 18), SizedBox(width: 8), Text('Reminder sent')]),
        backgroundColor: Colors.teal, behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2)));
      }
    } catch (e) { _log('Remind error: $e'); }
    setState(() => _sending = false);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _markAssisted() async {
    setState(() => _assisted = true);
    try {
      final me = UserDatabase.currentUser;
      final now = DateTime.now();
      await supabase.from('medicine_logs').insert({
        'medicine_name': widget.medName, 'dosage': widget.dosage,
        'taken_at': now.toIso8601String(),
        'date': '${now.year}-${now.month.toString().padLeft(2,'0')}-${now.day.toString().padLeft(2,'0')}',
        'user_email': widget.patientEmail, 'status': 'assisted',
        'assisted_by': me?.email ?? '',
      });
      _log('Marked assisted: ${widget.medName} for ${widget.patientEmail}');
    } catch (e) { _log('Assisted error: $e'); }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        decoration: BoxDecoration(
          color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.teal.withValues(alpha: 0.5), width: 2),
          boxShadow: [BoxShadow(color: Colors.teal.withValues(alpha: 0.25), blurRadius: 30, spreadRadius: 4)],
        ),
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          AnimatedBuilder(animation: _pulse, builder: (_, _) => Container(
            width: 90, height: 90,
            decoration: BoxDecoration(shape: BoxShape.circle,
              color: Colors.teal.withValues(alpha: 0.1 + _pulse.value * 0.15),
              border: Border.all(color: Colors.teal.withValues(alpha: 0.4 + _pulse.value * 0.4), width: 2.5)),
            child: const Icon(Icons.shield_rounded, color: Colors.teal, size: 44))),
          const SizedBox(height: 20),
          Text('Patient Medicine Time',
            style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary),
            textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(color: Colors.teal.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.teal.withValues(alpha: 0.3))),
            child: Text(widget.patientName,
              style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700, color: Colors.teal))),
          const SizedBox(height: 12),
          Text(widget.medName,
            style: TextStyle(fontSize: tp.fs(20), fontWeight: FontWeight.w900, color: tp.textPrimary),
            textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text('${widget.dosage}  -  ${widget.medTime}',
            style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary), textAlign: TextAlign.center),
          const SizedBox(height: 28),
          SizedBox(width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _sending ? null : _remindPatient,
              icon: _sending
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.notifications_active_rounded, size: 20),
              label: Text(_sending ? 'Sending…' : 'Remind Patient',
                style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), elevation: 0))),
          const SizedBox(height: 10),
          SizedBox(width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _assisted ? null : _markAssisted,
              icon: Icon(_assisted ? Icons.check_circle_rounded : Icons.handshake_rounded, size: 18),
              label: Text(_assisted ? 'Marked as Assisted' : 'Mark as Assisted',
                style: TextStyle(fontSize: tp.fs(14))),
              style: OutlinedButton.styleFrom(foregroundColor: Colors.indigo,
                side: const BorderSide(color: Colors.indigo),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))))),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Dismiss', style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary))),
        ]),
      ),
    );
  }
}
