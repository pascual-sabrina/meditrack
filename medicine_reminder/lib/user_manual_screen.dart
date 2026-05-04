// ignore_for_file: use_build_context_synchronously
part of 'main.dart';

// =============================================================================
// USER MANUAL SCREEN
// =============================================================================

class UserManualScreen extends StatefulWidget {
  const UserManualScreen({super.key});
  @override
  State<UserManualScreen> createState() => _UserManualScreenState();
}

class _UserManualScreenState extends State<UserManualScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  final String _appVersion = '1.0.0';
  final String _lastUpdated = 'May 2026';

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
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
        title: Text('User Manual',
            style: TextStyle(color: tp.textPrimary, fontWeight: FontWeight.bold, fontSize: tp.fs(18))),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: tp.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        bottom: TabBar(
          controller: _tab,
          labelColor: tp.isDark ? Colors.deepPurpleAccent : const Color(0xFF4527A0),
          unselectedLabelColor: tp.textSecondary,
          indicatorColor: tp.isDark ? Colors.deepPurpleAccent : const Color(0xFF4527A0),
          indicatorSize: TabBarIndicatorSize.label,
          labelStyle: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700),
          tabs: const [
            Tab(text: 'Patient'),
            Tab(text: 'Guardian / Family'),
          ],
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(child: _buildBackground()),
          SafeArea(
            child: TabBarView(
              controller: _tab,
              children: [
                _buildPatientManual(tp),
                _buildGuardianManual(tp),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Shared widgets ──────────────────────────────────────────────────────────

  Widget _card(ThemeProvider tp, {required Widget child}) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: tp.glassColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: tp.glassBorder, width: tp.glassBorderWidth),
        ),
        child: child,
      ),
    ),
  );

  Widget _sectionTitle(ThemeProvider tp, String text, IconData icon, Color color) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 8),
    child: Row(children: [
      Container(
        width: 30, height: 30,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, color: color, size: 16),
      ),
      const SizedBox(width: 10),
      Text(text.toUpperCase(),
          style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w800,
              color: color, letterSpacing: 0.8)),
    ]),
  );

  Widget _step(ThemeProvider tp, String number, String title, String desc) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: 26, height: 26,
        decoration: BoxDecoration(
          color: Colors.deepPurple.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: Center(child: Text(number,
            style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w800, color: Colors.deepPurple))),
      ),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700, color: tp.textPrimary)),
        const SizedBox(height: 2),
        Text(desc, style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary, height: 1.4)),
      ])),
    ]),
  );

  Widget _bullet(ThemeProvider tp, String text, {Color? color}) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Container(width: 5, height: 5,
            decoration: BoxDecoration(color: color ?? Colors.deepPurple, shape: BoxShape.circle)),
      ),
      const SizedBox(width: 10),
      Expanded(child: Text(text,
          style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary, height: 1.4))),
    ]),
  );

  Widget _changelogEntry(ThemeProvider tp, String version, String date, List<String> changes) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _card(tp, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.deepPurple.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text('v$version',
                style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w800, color: Colors.deepPurple)),
          ),
          const SizedBox(width: 8),
          Text(date, style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
        ]),
        const SizedBox(height: 10),
        ...changes.map((c) => _bullet(tp, c, color: Colors.deepPurple)),
      ])),
    );

  Widget _versionBanner(ThemeProvider tp) => _card(tp,
    child: Row(children: [
      Container(
        width: 44, height: 44,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF4527A0), Color(0xFF7B1FA2)],
            begin: Alignment.topLeft, end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.menu_book_rounded, color: Colors.white, size: 22),
      ),
      const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('MediTrack User Manual',
            style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.w800, color: tp.textPrimary)),
        Text('Version $_appVersion  ·  Updated $_lastUpdated',
            style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
      ])),
    ]),
  );

  // ── PATIENT MANUAL ──────────────────────────────────────────────────────────

  Widget _buildPatientManual(ThemeProvider tp) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
    children: [
      _versionBanner(tp),

      _sectionTitle(tp, 'What is MediTrack?', Icons.info_outline_rounded, Colors.blue),
      _card(tp, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('MediTrack is a personal medicine reminder app designed to help patients take their medications on time, track their health history, and stay connected with their guardians or family members.',
            style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5)),
        const SizedBox(height: 10),
        Text('As a Patient, you are the primary user. You manage your own medicines, receive alarms, and can connect with guardians who monitor your health.',
            style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5)),
      ])),

      _sectionTitle(tp, 'Getting Started', Icons.rocket_launch_rounded, Colors.deepPurple),
      _card(tp, child: Column(children: [
        _step(tp, '1', 'Create an Account', 'Open the app, tap "Create Account", fill in your name, email, date of birth, and select "Patient" as your role.'),
        _step(tp, '2', 'Add Your Medicines', 'Go to the Meds tab and tap the + button. Enter the medicine name, dosage, type, and scheduled time.'),
        _step(tp, '3', 'Allow Notifications', 'When prompted, allow notification permissions so alarms can reach you even when the app is in the background.'),
        _step(tp, '4', 'Connect a Guardian (Optional)', 'Go to the Guardian tab and tap "Share Access Link" to invite a family member or guardian to monitor you.'),
      ])),

      _sectionTitle(tp, 'Medicine Alarms', Icons.alarm_rounded, Colors.orange),
      _card(tp, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('How alarms work:', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700, color: tp.textPrimary)),
        const SizedBox(height: 8),
        _bullet(tp, 'Alarms fire at or just after the scheduled time (within a 3-minute window). They will NOT fire early.'),
        _bullet(tp, 'A full-screen overlay appears with the medicine name, dosage, and two options: Take Now or Snooze.'),
        _bullet(tp, 'Snooze 5m or Snooze 10m delays the alarm. It will reappear automatically after the snooze ends.'),
        _bullet(tp, 'The alarm keeps repeating after each snooze until you tap "Take Now".'),
        _bullet(tp, 'Once you tap "Take Now", the medicine is logged and the alarm stops for the day.'),
        const SizedBox(height: 10),
        Text('Push notifications:', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700, color: tp.textPrimary)),
        const SizedBox(height: 8),
        _bullet(tp, 'A push notification also fires at the scheduled time as a backup (useful when the app is in the background).'),
        _bullet(tp, 'Snoozed alarms send a push notification exactly when the snooze expires — not before, not after.'),
      ])),

      _sectionTitle(tp, 'Dashboard', Icons.dashboard_rounded, Colors.teal),
      _card(tp, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _bullet(tp, '"No medicines yet" — shown when your account is new or no medicines have been added.'),
        _bullet(tp, '"No medicines taken yet" — medicines are scheduled but none have been taken today.'),
        _bullet(tp, '"All done for today!" — shown only after you have actually taken at least one medicine today.'),
        _bullet(tp, 'The priority box shows the next medicine due. Tap it to mark as taken or snooze.'),
        _bullet(tp, 'The debug panel (bug icon, top-right) shows the alarm log — useful for troubleshooting.'),
      ])),

      _sectionTitle(tp, 'Tracking & Reports', Icons.bar_chart_rounded, Colors.blue),
      _card(tp, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Activity Reports (Guardian tab → Activity Reports):', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700, color: tp.textPrimary)),
        const SizedBox(height: 8),
        _bullet(tp, 'Overview tab — adherence ring, stat cards (Taken / Missed / Snoozed / Assisted), per-medicine breakdown.'),
        _bullet(tp, 'History tab — full timeline of every taken, snoozed, and assisted dose.'),
        _bullet(tp, 'Insights tab — most consistent medicine, most snoozed, adherence tips.'),
        _bullet(tp, 'Use the Today / 7 Days / 30 Days selector to change the reporting window.'),
      ])),

      _sectionTitle(tp, 'Health Summary', Icons.medical_services_rounded, Colors.green),
      _card(tp, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _bullet(tp, 'Found in Guardian tab → Health Summary.'),
        _bullet(tp, 'Shows your personal info, health details, active medicines, and emergency contact.'),
        _bullet(tp, 'Tap the download icon (top-right) to generate and save a PDF of your health summary.'),
        _bullet(tp, 'Tap the share icon to share a plain-text version via any app.'),
        _bullet(tp, 'The PDF includes your adherence rate, medicine list, and emergency contact — formatted for medical use.'),
      ])),

      _sectionTitle(tp, 'Emergency SOS', Icons.sos_rounded, Colors.redAccent),
      _card(tp, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _bullet(tp, 'Found in Guardian tab → Emergency SOS.'),
        _bullet(tp, 'Tap the large red SOS button to alert all connected guardians immediately.'),
        _bullet(tp, 'Quick action buttons: Missed Dose, Feeling Unwell, Need Doctor, Call Emergency (911).'),
        _bullet(tp, 'Each alert requires confirmation before sending.'),
        _bullet(tp, 'Your guardians will receive a full-screen popup and an entry in their Alerts tab.'),
        _bullet(tp, 'SOS history shows your last 5 alerts with timestamps.'),
      ])),

      _sectionTitle(tp, 'Guardians & Family', Icons.family_restroom_rounded, Colors.purple),
      _card(tp, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _bullet(tp, 'Go to Guardian tab → Share Access Link to invite a guardian or family member.'),
        _bullet(tp, 'Share via the system share sheet, copy the link, or let them scan the QR code.'),
        _bullet(tp, 'Once connected, your guardian can see your medicine schedule, logs, and receive your alarms.'),
        _bullet(tp, 'Guardians can send you reminders that appear as popups on your screen.'),
        _bullet(tp, 'You can manage or remove guardians at any time from "Manage Guardians".'),
      ])),

      _sectionTitle(tp, 'App Lock', Icons.lock_rounded, Colors.indigo),
      _card(tp, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Settings → Privacy & Security → App Lock', style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary)),
        const SizedBox(height: 8),
        _bullet(tp, '4-Digit PIN — set a 4-digit PIN to lock the app on every open.'),
        _bullet(tp, '8-Digit PIN — stronger PIN option for extra security.'),
        _bullet(tp, 'Fingerprint — uses your device\'s enrolled fingerprint. Your device must have a fingerprint set up in Android Settings → Security first.'),
        _bullet(tp, 'The app locks automatically when you send it to the background and reopen it.'),
        _bullet(tp, 'If fingerprint fails, tap "Can\'t use fingerprint?" to disable the lock and regain access.'),
        _bullet(tp, 'Fingerprint is tied to your device — it is NOT synced to any server.'),
      ])),

      _sectionTitle(tp, 'Settings Overview', Icons.settings_rounded, Colors.blueGrey),
      _card(tp, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _bullet(tp, 'Notification Settings — toggle medicine reminders, missed dose alerts, alarm sound, vibration.'),
        _bullet(tp, 'Reminder Intervals — set snooze duration and repeat count.'),
        _bullet(tp, 'Alert Frequency — Instant (fires at scheduled time), Every 1 Hour, or Daily Digest (8 AM summary).'),
        _bullet(tp, 'Personalization — change language, font size, and theme (light/dark).'),
        _bullet(tp, 'Account Management — update profile, change password, manage health info and emergency contact.'),
      ])),

      _sectionTitle(tp, 'Changelog', Icons.update_rounded, Colors.deepPurple),
      _changelogEntry(tp, '1.0.0', 'May 2026', [
        'Initial release of MediTrack.',
        'Medicine scheduling with exact-time alarms (no early triggers).',
        'Snooze system — alarms repeat after snooze until marked as taken.',
        'Push notifications fire at exact snooze expiry time (one-shot, not repeating daily).',
        'Activity Reports with Overview, History, and Insights tabs.',
        'Health Summary screen with PDF download and share.',
        'Emergency SOS with quick action buttons and guardian notification.',
        'Guardian/Family connection via link, QR code, or email.',
        'App Lock — 4-digit PIN, 8-digit PIN, and Fingerprint modes.',
        'Fingerprint setup now verifies device enrollment before enabling.',
        'Dashboard correctly shows "No medicines yet", "No medicines taken yet", or "All done for today!" based on actual data.',
        'Share Access Link — removed email copy row; kept Share Link button and QR code.',
        'Alarm Debug Panel accessible via bug icon on dashboard.',
      ]),
    ],
  );

  // ── GUARDIAN / FAMILY MANUAL ────────────────────────────────────────────────

  Widget _buildGuardianManual(ThemeProvider tp) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
    children: [
      _versionBanner(tp),

      _sectionTitle(tp, 'Guardian vs Family — What is the difference?', Icons.info_outline_rounded, Colors.teal),
      _card(tp, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Both Guardian and Family accounts have the same features and dashboard view in MediTrack.',
            style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5)),
        const SizedBox(height: 10),
        Text('The difference is context:', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700, color: tp.textPrimary)),
        const SizedBox(height: 8),
        _bullet(tp, 'Guardian — typically a caregiver, nurse, or non-family person responsible for the patient\'s medication.', color: Colors.teal),
        _bullet(tp, 'Family — a relative (parent, sibling, spouse, child) who monitors the patient using the same app features.', color: Colors.purple),
        const SizedBox(height: 8),
        Text('When a patient connects with you, they see your role label (Guardian or Family). Everything else works identically.',
            style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5)),
      ])),

      _sectionTitle(tp, 'Getting Started', Icons.rocket_launch_rounded, Colors.deepPurple),
      _card(tp, child: Column(children: [
        _step(tp, '1', 'Create an Account', 'Open the app, tap "Create Account", and select "Guardian" or "Family" as your role.'),
        _step(tp, '2', 'Connect to a Patient', 'Ask the patient to share their access link or QR code. Paste the link in the Guardian tab → Connect via Link, or scan the QR code.'),
        _step(tp, '3', 'Allow Notifications', 'Allow notification permissions so you receive medicine alarms and SOS alerts from your patients.'),
        _step(tp, '4', 'Monitor Your Patients', 'Once connected, your dashboard shows all connected patients, their medicine schedules, and recent activity.'),
      ])),

      _sectionTitle(tp, 'Dashboard', Icons.monitor_heart_rounded, Colors.teal),
      _card(tp, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _bullet(tp, 'The Guardian dashboard shows all connected patients with their next scheduled medicine.'),
        _bullet(tp, 'Tap a patient card to see their full profile, medicine list, logs, and alerts.'),
        _bullet(tp, 'The Meds tab shows all medicines across all connected patients.'),
        _bullet(tp, 'The Logs tab shows a history of taken, missed, and snoozed doses.'),
        _bullet(tp, 'The Alerts tab shows SOS alerts, medication alerts, and patient activity.'),
      ])),

      _sectionTitle(tp, 'Medicine Alarms (Guardian View)', Icons.alarm_rounded, Colors.orange),
      _card(tp, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _bullet(tp, 'When a patient\'s medicine time arrives, you receive a full-screen overlay showing the patient name, medicine, and dosage.'),
        _bullet(tp, 'You can tap "Remind Patient" to send a push notification to the patient\'s device.'),
        _bullet(tp, 'You can tap "Mark as Assisted" if you physically helped the patient take their medicine.'),
        _bullet(tp, 'Alarms only fire at or after the scheduled time — never early.'),
        _bullet(tp, 'Guardian alarms are separate from patient alarms — both fire independently.'),
      ])),

      _sectionTitle(tp, 'SOS Emergency Alerts', Icons.sos_rounded, Colors.redAccent),
      _card(tp, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('When a patient sends an SOS:', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700, color: tp.textPrimary)),
        const SizedBox(height: 8),
        _bullet(tp, 'A full-screen pulsing red overlay appears on your screen within 30 seconds of the SOS being sent.'),
        _bullet(tp, 'The overlay shows the patient name, the SOS message, and how long ago it was sent.'),
        _bullet(tp, 'Tap "Call Patient" to dial the patient\'s phone number directly.'),
        _bullet(tp, 'Tap "Acknowledge & Dismiss" to close the overlay.'),
        const SizedBox(height: 10),
        Text('In the Alerts tab:', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700, color: tp.textPrimary)),
        const SizedBox(height: 8),
        _bullet(tp, 'SOS alerts appear at the very top of the Alerts tab with a red SOS badge.'),
        _bullet(tp, 'Each SOS card shows the message, timestamp, a Call button, and a Respond button.'),
        _bullet(tp, '"Respond" sends a message back to the patient: "I have received your SOS and am on the way."'),
        _bullet(tp, 'SOS history is kept for 7 days.'),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.orange.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.info_outline_rounded, color: Colors.orange, size: 16),
            const SizedBox(width: 8),
            Expanded(child: Text(
              'SOS overlays only appear for alerts sent AFTER you opened the app. Older alerts are shown in the Alerts tab only.',
              style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary, height: 1.4),
            )),
          ]),
        ),
      ])),

      _sectionTitle(tp, 'Sending Reminders to Patients', Icons.notifications_active_rounded, Colors.blue),
      _card(tp, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _bullet(tp, 'From the medicine alarm overlay, tap "Remind Patient" to send a push reminder.'),
        _bullet(tp, 'The patient receives a popup on their screen with your name and the medicine name.'),
        _bullet(tp, 'You can also send reminders from the patient detail screen.'),
      ])),

      _sectionTitle(tp, 'Alerts Tab', Icons.warning_amber_rounded, Colors.redAccent),
      _card(tp, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('The Alerts tab has three sections:', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700, color: tp.textPrimary)),
        const SizedBox(height: 8),
        _bullet(tp, 'SOS Emergency Alerts — top priority, shown in red. Sent by patients in emergencies.'),
        _bullet(tp, 'Medication Alerts — medicines that are overdue (30+ minutes past scheduled time) or low on supply.'),
        _bullet(tp, 'Patient Activity — real-time feed of taken and snoozed doses from all connected patients.'),
        const SizedBox(height: 8),
        _bullet(tp, 'Pull down to refresh the alerts list.'),
        _bullet(tp, 'The badge count includes SOS alerts + medication alerts.'),
      ])),

      _sectionTitle(tp, 'Edit Access Requests', Icons.edit_rounded, Colors.deepPurple),
      _card(tp, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _bullet(tp, 'You can request edit access to a patient\'s medicine list from the patient detail screen.'),
        _bullet(tp, 'The patient must approve the request before you can add or edit their medicines.'),
        _bullet(tp, 'Request status (Pending / Accepted / Declined) is shown in the Alerts tab.'),
        _bullet(tp, 'You can cancel a pending request at any time.'),
      ])),

      _sectionTitle(tp, 'Settings Overview', Icons.settings_rounded, Colors.blueGrey),
      _card(tp, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _bullet(tp, 'Notification Settings — toggle push notifications, alarm sound, and vibration.'),
        _bullet(tp, 'Personalization — change language, font size, and theme.'),
        _bullet(tp, 'App Lock — same as Patient: PIN or Fingerprint lock available.'),
        _bullet(tp, 'Account Management — update your profile and contact information.'),
      ])),

      _sectionTitle(tp, 'Changelog', Icons.update_rounded, Colors.deepPurple),
      _changelogEntry(tp, '1.0.0', 'May 2026', [
        'Initial release of MediTrack Guardian/Family view.',
        'Full-screen SOS overlay — fires within 30 seconds of patient sending SOS.',
        'SOS alerts section at top of Alerts tab with Call and Respond buttons.',
        'Medicine alarm overlay with Remind Patient and Mark as Assisted actions.',
        'Patient activity feed in Alerts tab (taken/snoozed doses in real time).',
        'Edit access request system — request and track medicine edit permissions.',
        'Guardian alarms fire at or after scheduled time (no early triggers).',
        'Guardian and Family roles clarified — same features, different context.',
      ]),
    ],
  );
}
