// ignore_for_file: use_build_context_synchronously
part of 'main.dart';

// -----------------------------------------------------------------------------
// GUARDIAN SCREENS  -  Dashboard, Medications, Logs, Alerts, Settings
// -----------------------------------------------------------------------------

// -- Top-level helpers used by guardian screens --------------------------------
Widget _buildGuardianAvatar(ThemeProvider tp, double size) {
  final user = UserDatabase.currentUser;
  final name = user?.fullName ?? '';
  final initials = name.trim().split(' ').map((w) => w.isNotEmpty ? w[0].toUpperCase() : '').take(2).join();
  final photoUrl = user?.photoUrl ?? '';
  return Container(
    width: size, height: size,
    decoration: BoxDecoration(
      gradient: photoUrl.isEmpty
          ? const LinearGradient(colors: [Color(0xFF0288D1), Color(0xFF00BCD4)])
          : null,
      shape: BoxShape.circle,
    ),
    child: ClipOval(
      child: photoUrl.isNotEmpty
          ? Image.network(photoUrl, fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF0288D1), Color(0xFF00BCD4)])),
                child: Center(child: Text(initials.isNotEmpty ? initials : 'G', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: size * 0.38)))))
          : Center(child: Text(initials.isNotEmpty ? initials : 'G', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: size * 0.38))),
    ),
  );
}

// Interactive guardian avatar  -  tappable to change photo
class _GuardianAvatarWidget extends StatefulWidget {
  final double size;
  const _GuardianAvatarWidget({required this.size});
  @override
  State<_GuardianAvatarWidget> createState() => _GuardianAvatarWidgetState();
}

class _GuardianAvatarWidgetState extends State<_GuardianAvatarWidget> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _loadPhoto();
  }

  Future<void> _loadPhoto() async {
    final user = UserDatabase.currentUser;
    if (user == null || user.photoUrl.isEmpty) return;
    try {
      final folder = user.email.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
      final bytes = await supabase.storage.from('avatars').download('$folder/avatar.jpg');
      if (mounted) setState(() => _bytes = bytes);
    } catch (_) {}
  }

  Future<void> _pickAndUpload() async {
    final tp = themeProvider;
    final user = UserDatabase.currentUser;
    if (user == null) return;

    final src = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(color: tp.isDark ? const Color(0xFF0A1628) : Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: tp.textSecondary.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          Text('Profile Photo', style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary)),
          const SizedBox(height: 16),
          ListTile(leading: Container(width: 40, height: 40, decoration: BoxDecoration(color: Colors.blueAccent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.photo_library_rounded, color: Colors.blueAccent)), title: Text('Choose from Gallery', style: TextStyle(color: tp.textPrimary)), onTap: () => Navigator.pop(context, ImageSource.gallery)),
          ListTile(leading: Container(width: 40, height: 40, decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.camera_alt_rounded, color: Colors.green)), title: Text('Take a Photo', style: TextStyle(color: tp.textPrimary)), onTap: () => Navigator.pop(context, ImageSource.camera)),
        ]),
      ),
    );
    if (src == null) return;

    final status = src == ImageSource.camera ? await Permission.camera.request() : await Permission.photos.request();
    if (!status.isGranted) return;

    final picker = ImagePicker();
    final picked = await picker.pickImage(source: src, imageQuality: 80, maxWidth: 800);
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    // Use UID-based folder to match the download path in the profile screen
    final uid = supabase.auth.currentUser?.id;
    final folder = (uid != null && uid.isNotEmpty)
        ? uid
        : user.email.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
    try {
      await supabase.storage.from('avatars').uploadBinary(
        '$folder/avatar.jpg', bytes,
        fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'),
      );
      final url = supabase.storage.from('avatars').getPublicUrl('$folder/avatar.jpg');
      await supabase.from('users').update({'photo_url': url})
          .eq('email', user.email.toLowerCase())
          .eq('role', user.role);
      user.photoUrl = url;
      themeProvider.refresh(); // refresh dashboard avatar
      if (mounted) setState(() => _bytes = bytes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: $e'), backgroundColor: Colors.redAccent),
      );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final user = UserDatabase.currentUser;
    final name = user?.fullName ?? '';
    final initials = name.trim().split(' ').map((w) => w.isNotEmpty ? w[0].toUpperCase() : '').take(2).join();
    final size = widget.size;

    return GestureDetector(
      onTap: _pickAndUpload,
      child: Stack(children: [
        Container(
          width: size, height: size,
          decoration: BoxDecoration(
            gradient: _bytes == null ? const LinearGradient(colors: [Color(0xFF0288D1), Color(0xFF00BCD4)]) : null,
            shape: BoxShape.circle,
          ),
          child: ClipOval(
            child: _bytes != null
                ? Image.memory(_bytes!, fit: BoxFit.cover)
                : Center(child: Text(initials.isNotEmpty ? initials : 'G', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: size * 0.38))),
          ),
        ),
        Positioned(
          bottom: 0, right: 0,
          child: Container(
            width: size * 0.32, height: size * 0.32,
            decoration: BoxDecoration(color: Colors.blueAccent, shape: BoxShape.circle, border: Border.all(color: tp.isDark ? const Color(0xFF001529) : Colors.white, width: 2)),
            child: Icon(Icons.camera_alt_rounded, color: Colors.white, size: size * 0.18),
          ),
        ),
      ]),
    );
  }
}

// Standalone account menu for guardian screens
void _showAccountMenuStandalone(BuildContext context) {
  final user = UserDatabase.currentUser;
  if (user == null) return;
  final tp = themeProvider;

  // Load profile photo bytes before showing sheet
  Future<Uint8List?> loadPhoto() async {
    if (user.photoUrl.isEmpty) return null;
    try {
      final folder = user.email.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
      return await supabase.storage.from('avatars').download('$folder/avatar.jpg');
    } catch (_) { return null; }
  }

  loadPhoto().then((photoBytes) {
    if (!context.mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _AccountMenuSheet(
        tp: tp,
        user: user,
        fullName: user.fullName,
        role: user.role,
        profileImageBytes: photoBytes,
        onProfileTap: () {
          Navigator.pop(context);
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
        },
        onSwitchAccount: () {
          Navigator.pop(context);
          Navigator.push(context, MaterialPageRoute(builder: (_) => const SwitchAccountScreen()));
        },
        onCreateAccount: () {
          Navigator.pop(context);
          Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateAccountScreen()));
        },
        onDeleteAccount: () {
          Navigator.pop(context);
          showDialog(
            context: context,
            builder: (_) => Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
              child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 64, height: 64, decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.10), shape: BoxShape.circle), child: const Icon(Icons.delete_forever_rounded, color: Colors.redAccent, size: 30)),
                const SizedBox(height: 16),
                Text('Delete Account?', style: TextStyle(fontSize: tp.fs(20), fontWeight: FontWeight.bold, color: tp.textPrimary)),
                const SizedBox(height: 10),
                Text('This will permanently delete your account and all data. This cannot be undone.', textAlign: TextAlign.center, style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary, height: 1.5)),
                const SizedBox(height: 24),
                Row(children: [
                  Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), style: OutlinedButton.styleFrom(foregroundColor: tp.textSecondary, side: BorderSide(color: tp.textSecondary.withValues(alpha: 0.3)), padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: Text('Cancel', style: TextStyle(fontSize: tp.fs(14))))),
                  const SizedBox(width: 12),
                  Expanded(child: ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(context);
                      final email = user.email.toLowerCase();
                      final role = user.role;
                      try {
                        await supabase.from('medicine_logs').delete().eq('user_email', email);
                        await supabase.from('medicines').delete().eq('user_email', email);
                        await supabase.from('users').delete().eq('email', email).eq('role', role);
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.remove('session_email');
                        await prefs.remove('session_role');
                        UserDatabase.currentUser = null;
                        MedicineStore.medicines.clear();
                        if (context.mounted) Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const AuthScreen()), (r) => false);
                      } catch (e) {
                        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Delete failed: $e'), backgroundColor: Colors.redAccent));
                      }
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
                    child: Text('Delete', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700)),
                  )),
                ]),
              ])),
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
                        MedicineStore.medicines.clear();
                        if (context.mounted) Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const AuthScreen()), (r) => false);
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
  });
}

// Standalone connect-via-link sheet (used outside _DashboardScreenState)
void _showConnectViaLinkSheetStandalone(BuildContext context, {VoidCallback? onConnected}) {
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
            Text('Paste the link or email shared by your patient.', style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary)),
            const SizedBox(height: 16),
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
                  onPressed: () async {
                    final data = await Clipboard.getData(Clipboard.kTextPlain);
                    if (data?.text != null) { linkCtrl.text = data!.text!; setSheet(() {}); }
                  },
                ),
              ),
            ),
            if (error != null) ...[const SizedBox(height: 8), Text(error!, style: const TextStyle(color: Colors.redAccent, fontSize: 13))],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 0),
                onPressed: loading ? null : () async {
                  final input = linkCtrl.text.trim();
                  if (input.isEmpty) { setSheet(() => error = 'Paste a link or email first.'); return; }
                  final patientEmail = _DashboardScreenState._extractPatientEmail(input);
                  if (patientEmail == null) { setSheet(() => error = 'Could not find a valid patient email.'); return; }
                  setSheet(() { loading = true; error = null; });
                  try {
                    final rows = await supabase.from('users').select('email, first_name, last_name, role').eq('email', patientEmail).inFilter('role', ['Patient']).limit(1);
                    if ((rows as List).isEmpty) { setSheet(() { loading = false; error = 'No Patient account found.'; }); return; }
                    final p = rows[0];
                    final me = UserDatabase.currentUser!;
                    final patientName = '${p['first_name']} ${p['last_name']}';
                    await supabase.from('guardian_connections').upsert({'patient_email': patientEmail, 'patient_name': patientName, 'guardian_email': me.email.toLowerCase(), 'guardian_name': me.fullName, 'status': 'accepted'}, onConflict: 'patient_email,guardian_email');
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      _showCenterDialog(context, icon: Icons.check_circle_rounded, iconColor: Colors.deepPurple, title: 'Connected!', message: 'You are now monitoring $patientName.', onDismiss: () => onConnected?.call());
                    }
                  } catch (e) { setSheet(() { loading = false; error = 'Failed: $e'; }); }
                },
                child: loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text('Connect', style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.bold)),
              ),
            ),
          ]),
        ),
      ),
    ),
  );
}

// -- Shared helper: load connected patients for current guardian ---------------
Future<List<Map<String, dynamic>>> _loadGuardianPatients() async {
  final me = UserDatabase.currentUser;
  if (me == null) return [];
  try {
    final rows = await supabase
        .from('guardian_connections')
        .select('patient_email, patient_name, status, can_edit_medications')
        .eq('guardian_email', me.email.toLowerCase())
        .eq('status', 'accepted');
    return List<Map<String, dynamic>>.from(rows as List);
  } catch (_) {
    return [];
  }
}

// -- Shared helper: load medicines for a patient -------------------------------
Future<List<Map<String, dynamic>>> _loadPatientMeds(String patientEmail) async {
  try {
    final rows = await supabase
        .from('medicines')
        .select()
        .eq('user_email', patientEmail.toLowerCase())
        .order('time');
    return List<Map<String, dynamic>>.from(rows as List);
  } catch (_) {
    return [];
  }
}

// -- Shared helper: load logs for a patient ------------------------------------
Future<List<Map<String, dynamic>>> _loadPatientLogs(String patientEmail, {int days = 30}) async {
  try {
    final since = DateTime.now().subtract(Duration(days: days));
    final sinceStr = '${since.year}-${since.month.toString().padLeft(2,'0')}-${since.day.toString().padLeft(2,'0')}';
    final rows = await supabase
        .from('medicine_logs')
        .select()
        .eq('user_email', patientEmail.toLowerCase())
        .gte('date', sinceStr)
        .order('taken_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows as List);
  } catch (_) {
    return [];
  }
}

// -----------------------------------------------------------------------------
// 1. GUARDIAN DASHBOARD SCREEN
// -----------------------------------------------------------------------------
class GuardianDashboardScreen extends StatefulWidget {
  final String role;
  const GuardianDashboardScreen({super.key, required this.role});
  @override
  State<GuardianDashboardScreen> createState() => _GuardianDashboardScreenState();
}

class _GuardianDashboardScreenState extends State<GuardianDashboardScreen> {
  late final VoidCallback _themeListener;
  List<Map<String, dynamic>> _patients = [];
  // patientEmail ? {meds, logs}
  final Map<String, Map<String, dynamic>> _patientData = {};
  bool _loading = true;
  String? _selectedPatient; // email of currently viewed patient

  @override
  void initState() {
    super.initState();
    _themeListener = () { if (mounted) setState(() {}); };
    themeProvider.addListener(_themeListener);
    _load();
  }

  @override
  void dispose() {
    themeProvider.removeListener(_themeListener);
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final patients = await _loadGuardianPatients();
    final Map<String, Map<String, dynamic>> data = {};
    for (final p in patients) {
      final email = p['patient_email'] as String;
      final meds = await _loadPatientMeds(email);
      final logs = await _loadPatientLogs(email, days: 1);
      data[email] = {'meds': meds, 'logs': logs};
    }
    if (mounted) {
      setState(() {
        _patients = patients;
        _patientData.addAll(data);
        if (_selectedPatient == null && patients.isNotEmpty) {
          _selectedPatient = patients[0]['patient_email'] as String;
        }
        _loading = false;
      });
    }
  }

  // Parse "H:MM AM/PM" ? minutes since midnight
  static int _toMins(String t) {
    try {
      final p = t.trim().split(' ');
      final hm = p[0].split(':');
      int h = int.parse(hm[0]);
      final m = int.parse(hm[1]);
      final pm = p.length > 1 && p[1].toUpperCase() == 'PM';
      if (pm && h != 12) h += 12;
      if (!pm && h == 12) h = 0;
      return h * 60 + m;
    } catch (_) { return 0; }
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final me = UserDatabase.currentUser;
    final firstName = me?.firstName ?? 'Guardian';

    return SafeArea(
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              // -- Header ----------------------------------
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('MediTrack', style: TextStyle(fontSize: tp.fs(24), fontWeight: FontWeight.bold, color: tp.textPrimary)),
                    Text('${widget.role}  -  $firstName', style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary)),
                  ])),
                  _buildThemeToggle(),
                  const SizedBox(width: 6),
                  // Scan QR button
                  GestureDetector(
                    onTap: () => _openScanner(context),
                    child: Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: Colors.deepPurple.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.qr_code_scanner_rounded, color: Colors.deepPurple, size: 20),
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => _showAccountMenuStandalone(context),
                    child: _buildGuardianAvatar(tp, 42),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              // -- Patient selector -------------------------
              if (_patients.isEmpty)
                Expanded(child: _buildNoPatients(tp))
              else ...[
                if (_patients.length > 1)
                  SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _patients.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final p = _patients[i];
                        final email = p['patient_email'] as String;
                        final name = (p['patient_name'] as String? ?? email).split(' ').first;
                        final sel = email == _selectedPatient;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedPatient = email),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: sel ? Colors.teal : tp.glassColor,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: sel ? Colors.teal : tp.glassBorder),
                            ),
                            child: Text(name, style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w600, color: sel ? Colors.white : tp.textPrimary)),
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 12),
                Expanded(child: _buildPatientOverview(tp)),
              ],
            ]),
    );
  }

  Widget _buildNoPatients(ThemeProvider tp) {
    return Center(child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.person_search_rounded, size: 64, color: tp.textSecondary.withValues(alpha: 0.3)),
        const SizedBox(height: 16),
        Text('No patients connected', style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary)),
        const SizedBox(height: 8),
        Text('Scan a patient\'s QR code or paste their link to connect.', textAlign: TextAlign.center, style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary)),
        const SizedBox(height: 24),
        // Scan QR button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            icon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
            label: Text('Scan QR Code', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            onPressed: () => _openScanner(context),
          ),
        ),
        const SizedBox(height: 10),
        // Paste link button
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.link_rounded, size: 18),
            label: Text('Paste Link / Email', style: TextStyle(fontSize: tp.fs(13))),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.deepPurple,
              side: BorderSide(color: Colors.deepPurple.withValues(alpha: 0.4)),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () => _openConnectSheet(context),
          ),
        ),
      ]),
    ));
  }

  Future<void> _openScanner(BuildContext context) async {
    final scanned = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const _QrScannerScreen()),
    );
    if (scanned != null && scanned.isNotEmpty && context.mounted) {
      await _processScannedCode(context, scanned);
    }
  }

  Future<void> _processScannedCode(BuildContext context, String code) async {
    final patientEmail = _DashboardScreenState._extractPatientEmail(code);
    if (patientEmail == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not find a valid patient email in that QR code.'), backgroundColor: Colors.redAccent),
      );
      }
      return;
    }
    // Show loading
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Connecting...'), duration: Duration(seconds: 10)),
    );
    }
    try {
      final rows = await supabase.from('users').select('email, first_name, last_name, role').eq('email', patientEmail).inFilter('role', ['Patient']).limit(1);
      if (context.mounted) ScaffoldMessenger.of(context).hideCurrentSnackBar();
      if ((rows as List).isEmpty) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No Patient account found.'), backgroundColor: Colors.redAccent));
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
          onDismiss: () { if (mounted) _load(); },
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.redAccent));
      }
    }
  }

  void _openConnectSheet(BuildContext context) {
    // Delegate to the existing sheet in _DashboardScreenState via a standalone approach
    _showConnectViaLinkSheetStandalone(context, onConnected: _load);
  }

  Widget _buildPatientOverview(ThemeProvider tp) {
    final email = _selectedPatient!;
    final pInfo = _patients.firstWhere((p) => p['patient_email'] == email, orElse: () => {});
    final name = pInfo['patient_name'] as String? ?? email;
    final data = _patientData[email] ?? {};
    final meds = (data['meds'] as List<Map<String, dynamic>>?) ?? [];
    final logs = (data['logs'] as List<Map<String, dynamic>>?) ?? [];

    final now = DateTime.now();
    final nowMins = now.hour * 60 + now.minute;

    // Classify each med for today
    int taken = 0, missed = 0, upcoming = 0;
    String? nextMedName, nextMedTime;
    int nextDist = 9999;

    for (final med in meds) {
      final isActive = med['is_active'] == true;
      final timeStr = med['time'] as String? ?? '';
      final medName = med['name'] as String? ?? '';
      final medMins = _toMins(timeStr);
      final loggedToday = logs.any((l) => l['medicine_name'] == medName);

      if (!isActive || loggedToday) {
        taken++;
      } else {
        final dist = (medMins - nowMins + 1440) % 1440;
        if (medMins < nowMins && dist > 60) {
          missed++;
        } else {
          upcoming++;
          if (dist < nextDist) { nextDist = dist; nextMedName = medName; nextMedTime = timeStr; }
        }
      }
    }

    // Load patient profile photo
    return FutureBuilder<String?>(
      future: _loadPatientPhoto(email),
      builder: (context, snapshot) {
        final photoUrl = snapshot.data;
        return RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              // Patient info card
              _infoCard(tp, name, email, photoUrl),
              const SizedBox(height: 14),
              // Today's status row
              Row(children: [
                _statTile(tp, '$taken', 'Taken', const Color(0xFF1B5E20), Icons.check_circle_rounded),
                const SizedBox(width: 10),
                _statTile(tp, '$missed', 'Missed', const Color(0xFFB71C1C), Icons.cancel_rounded),
                const SizedBox(width: 10),
                _statTile(tp, '$upcoming', 'Upcoming', const Color(0xFFF57F17), Icons.schedule_rounded),
              ]),
              const SizedBox(height: 14),
              // Next schedule
              if (nextMedName != null)
                _nextScheduleCard(tp, nextMedName, nextMedTime ?? ''),
              const SizedBox(height: 14),
              // Quick med list
              Text("Today's Patient Medicines", style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700, color: tp.textPrimary)),
              const SizedBox(height: 8),
              ...meds.map((med) {
                final isActive = med['is_active'] == true;
                final timeStr = med['time'] as String? ?? '';
                final medName = med['name'] as String? ?? '';
                final medMins = _toMins(timeStr);
                final loggedToday = logs.any((l) => l['medicine_name'] == medName);
                Color statusColor;
                String statusLabel;
                if (!isActive || loggedToday) {
                  statusColor = const Color(0xFF1B5E20); statusLabel = 'Taken';
                } else if (medMins < nowMins && (medMins - nowMins + 1440) % 1440 > 60) {
                  statusColor = const Color(0xFFB71C1C); statusLabel = 'Missed';
                } else {
                  statusColor = const Color(0xFFF57F17); statusLabel = 'Upcoming';
                }
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: statusColor.withValues(alpha: 0.25)),
                  ),
                  child: Row(children: [
                    Container(width: 10, height: 10, decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle)),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(medName, style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w600, color: tp.textPrimary)),
                      Text('${med['dosage'] ?? ''}  -  $timeStr${(med['notes'] as String? ?? '').isNotEmpty ? '  -  ${med['notes']}' : ''}',
                          style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
                    ])),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                      child: Text(statusLabel, style: TextStyle(fontSize: tp.fs(10), color: statusColor, fontWeight: FontWeight.w700)),
                    ),
                  ]),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Future<String?> _loadPatientPhoto(String email) async {
    try {
      final rows = await supabase.from('users').select('photo_url').eq('email', email.toLowerCase()).limit(1);
      if (rows.isNotEmpty) {
        return rows[0]['photo_url'] as String?;
      }
    } catch (_) {}
    return null;
  }

  Widget _infoCard(ThemeProvider tp, String name, String email, String? photoUrl) {
    final initials = name.trim().split(' ').map((w) => w.isNotEmpty ? w[0].toUpperCase() : '').take(2).join();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tp.glassColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tp.glassBorder, width: tp.glassBorderWidth),
      ),
      child: Row(children: [
        GestureDetector(
          onTap: () {
            if (photoUrl != null && photoUrl.isNotEmpty) {
              _openImageViewer(context, url: photoUrl);
            }
          },
          child: Container(
            width: 52, height: 52,
            decoration: BoxDecoration(
              gradient: photoUrl == null || photoUrl.isEmpty
                  ? const LinearGradient(colors: [Color(0xFF0288D1), Color(0xFF00BCD4)])
                  : null,
              shape: BoxShape.circle,
            ),
            child: ClipOval(
              child: photoUrl != null && photoUrl.isNotEmpty
                  ? Image.network(
                      photoUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF0288D1), Color(0xFF00BCD4)])),
                        child: Center(child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18))),
                      ),
                    )
                  : Center(child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18))),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.w700, color: tp.textPrimary)),
          Text(email, style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary), overflow: TextOverflow.ellipsis),
        ])),
        GestureDetector(
          onTap: () => showModalBottomSheet(
            context: context,
            backgroundColor: Colors.transparent,
            isScrollControlled: true,
            builder: (_) => _PatientProfileSheet(patientEmail: email, patientName: name),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: Colors.teal.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
            child: Text('Details', style: TextStyle(fontSize: tp.fs(11), color: Colors.teal, fontWeight: FontWeight.w600)),
          ),
        ),
      ]),
    );
  }

  Widget _statTile(ThemeProvider tp, String value, String label, Color color, IconData icon) {
    return Expanded(child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: tp.fs(20), fontWeight: FontWeight.bold, color: color)),
        Text(label, style: TextStyle(fontSize: tp.fs(10), color: tp.textSecondary, fontWeight: FontWeight.w500)),
      ]),
    ));
  }

  Widget _nextScheduleCard(ThemeProvider tp, String name, String time) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF57F17).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF57F17).withValues(alpha: 0.3)),
      ),
      child: Row(children: [
        const Icon(Icons.alarm_rounded, color: Color(0xFFF57F17), size: 22),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Next Dose', style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary, fontWeight: FontWeight.w500)),
          Text('$name at $time', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700, color: tp.textPrimary)),
        ])),
      ]),
    );
  }
}

// -----------------------------------------------------------------------------
// 2. GUARDIAN MEDICATIONS SCREEN
// -----------------------------------------------------------------------------
class GuardianMedicationsScreen extends StatefulWidget {
  const GuardianMedicationsScreen({super.key});
  @override
  State<GuardianMedicationsScreen> createState() => _GuardianMedicationsScreenState();
}

class _GuardianMedicationsScreenState extends State<GuardianMedicationsScreen> {
  late final VoidCallback _themeListener;
  List<Map<String, dynamic>> _patients = [];
  String? _selectedEmail;
  List<Map<String, dynamic>> _meds = [];
  List<Map<String, dynamic>> _todayLogs = [];
  bool _loading = true;
  bool _canEdit = false; // whether guardian has edit permission for selected patient

  @override
  void initState() {
    super.initState();
    _themeListener = () { if (mounted) setState(() {}); };
    themeProvider.addListener(_themeListener);
    _load();
  }

  @override
  void dispose() { themeProvider.removeListener(_themeListener); super.dispose(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final patients = await _loadGuardianPatients();
    if (mounted) {
      setState(() { _patients = patients; });
      if (patients.isNotEmpty) {
        _selectedEmail ??= patients[0]['patient_email'] as String;
        await _loadForPatient(_selectedEmail!);
      } else {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _loadForPatient(String email) async {
    setState(() => _loading = true);
    final meds = await _loadPatientMeds(email);
    final logs = await _loadPatientLogs(email, days: 1);
    // Find can_edit_medications for this patient
    final conn = _patients.firstWhere(
      (p) => p['patient_email'] == email,
      orElse: () => {},
    );
    if (mounted) {
      setState(() {
      _meds = meds;
      _todayLogs = logs;
      _canEdit = conn['can_edit_medications'] == true;
      _loading = false;
    });
    }
  }

  Future<void> _requestEditAccess() async {
    final me = UserDatabase.currentUser;
    if (me == null || _selectedEmail == null) return;
    final conn = _patients.firstWhere(
      (p) => p['patient_email'] == _selectedEmail,
      orElse: () => {},
    );
    final patientName = conn['patient_name'] as String? ?? _selectedEmail!;
    try {
      await supabase.from('medication_access_requests').upsert({
        'patient_email': _selectedEmail!.toLowerCase(),
        'patient_name': patientName,
        'guardian_email': me.email.toLowerCase(),
        'guardian_name': me.fullName,
        'status': 'pending',
      }, onConflict: 'patient_email,guardian_email');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Edit access request sent to $patientName'),
            backgroundColor: Colors.deepPurple,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _deleteMed(Map<String, dynamic> med) async {
    final tp = themeProvider;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
        child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 56, height: 56, decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.12), shape: BoxShape.circle), child: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 26)),
          const SizedBox(height: 14),
          Text('Delete Medicine?', style: TextStyle(fontSize: tp.fs(17), fontWeight: FontWeight.bold, color: tp.textPrimary)),
          const SizedBox(height: 8),
          Text('Remove "${med['name']}" from ${_patientName()}\'s list?', textAlign: TextAlign.center, style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary)),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context, false), style: OutlinedButton.styleFrom(foregroundColor: tp.textSecondary, side: BorderSide(color: tp.textSecondary.withValues(alpha: 0.3)), padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: Text('Cancel', style: TextStyle(fontSize: tp.fs(13))))),
            const SizedBox(width: 12),
            Expanded(child: ElevatedButton(onPressed: () => Navigator.pop(context, true), style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0), child: Text('Delete', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.bold)))),
          ]),
        ])),
      ),
    );
    if (confirmed != true) return;
    try {
      await supabase.from('medicines').delete().eq('id', med['id'] as String);
      await _loadForPatient(_selectedEmail!);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.redAccent));
    }
  }

  String _patientName() {
    final p = _patients.firstWhere((p) => p['patient_email'] == _selectedEmail, orElse: () => {});
    return p['patient_name'] as String? ?? _selectedEmail ?? 'Patient';
  }

  static int _toMins(String t) {
    try {
      final p = t.trim().split(' ');
      final hm = p[0].split(':');
      int h = int.parse(hm[0]);
      final m = int.parse(hm[1]);
      final pm = p.length > 1 && p[1].toUpperCase() == 'PM';
      if (pm && h != 12) h += 12;
      if (!pm && h == 12) h = 0;
      return h * 60 + m;
    } catch (_) { return 0; }
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final now = DateTime.now();
    final nowMins = now.hour * 60 + now.minute;

    return SafeArea(child: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
        child: Row(children: [
          Expanded(child: Text('Medications', style: TextStyle(fontSize: tp.fs(22), fontWeight: FontWeight.bold, color: tp.textPrimary))),
          if (_canEdit)
            GestureDetector(
              onTap: () async {
                if (_selectedEmail == null) return;
                await Navigator.push(context, MaterialPageRoute(
                  builder: (_) => _GuardianAddMedScreen(patientEmail: _selectedEmail!, patientName: _patientName()),
                ));
                await _loadForPatient(_selectedEmail!);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(color: Colors.teal.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.teal.withValues(alpha: 0.3))),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.add_rounded, color: Colors.teal, size: 16),
                  const SizedBox(width: 4),
                  Text('Add', style: TextStyle(fontSize: tp.fs(12), color: Colors.teal, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
          if (!_canEdit && _selectedEmail != null)
            GestureDetector(
              onTap: _requestEditAccess,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(color: Colors.deepPurple.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.deepPurple.withValues(alpha: 0.3))),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.send_rounded, color: Colors.deepPurple, size: 14),
                  const SizedBox(width: 4),
                  Text('Request Edit', style: TextStyle(fontSize: tp.fs(12), color: Colors.deepPurple, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
          const SizedBox(width: 4),
          IconButton(icon: Icon(Icons.refresh_rounded, color: tp.iconColor), onPressed: _load),
        ]),
      ),
      // Patient selector
      if (_patients.length > 1)
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _patients.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final p = _patients[i];
              final email = p['patient_email'] as String;
              final name = (p['patient_name'] as String? ?? email).split(' ').first;
              final sel = email == _selectedEmail;
              return GestureDetector(
                onTap: () { setState(() => _selectedEmail = email); _loadForPatient(email); },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: sel ? Colors.teal : tp.glassColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: sel ? Colors.teal : tp.glassBorder),
                  ),
                  child: Text(name, style: TextStyle(fontSize: tp.fs(12), fontWeight: FontWeight.w600, color: sel ? Colors.white : tp.textPrimary)),
                ),
              );
            },
          ),
        ),
      const SizedBox(height: 8),
      Expanded(child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _patients.isEmpty
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.people_outline_rounded, size: 48, color: tp.textSecondary.withValues(alpha: 0.4)), const SizedBox(height: 12), Text('No patients connected', style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.w600, color: tp.textPrimary)), const SizedBox(height: 6), Text('Connect a patient to view their medicine schedule here.', textAlign: TextAlign.center, style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary))])))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: _meds.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final med = _meds[i];
                      final isActive = med['is_active'] == true;
                      final timeStr = med['time'] as String? ?? '';
                      final medName = med['name'] as String? ?? '';
                      final medMins = _toMins(timeStr);
                      final loggedToday = _todayLogs.any((l) => l['medicine_name'] == medName);
                      Color statusColor;
                      String statusLabel;
                      if (!isActive || loggedToday) {
                        statusColor = const Color(0xFF1B5E20); statusLabel = 'Taken';
                      } else if (medMins < nowMins && (medMins - nowMins + 1440) % 1440 > 60) {
                        statusColor = const Color(0xFFB71C1C); statusLabel = 'Missed';
                      } else {
                        statusColor = const Color(0xFFF57F17); statusLabel = 'Upcoming';
                      }
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: statusColor.withValues(alpha: 0.25)),
                        ),
                        child: Row(children: [
                          Container(
                            width: 48, height: 48,
                            decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                            child: (med['image_url'] as String? ?? '').isNotEmpty
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.network(
                                      med['image_url'] as String,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) {
                                        // Restore icon from database
                                        final iconCodePoint = med['icon_codepoint'] as int?;
                                        final icon = iconCodePoint != null ? IconData(iconCodePoint, fontFamily: 'MaterialIcons') : Icons.medication_rounded;
                                        return Icon(icon, color: statusColor, size: 26);
                                      },
                                    ),
                                  )
                                : () {
                                    // Restore icon from database
                                    final iconCodePoint = med['icon_codepoint'] as int?;
                                    final icon = iconCodePoint != null ? IconData(iconCodePoint, fontFamily: 'MaterialIcons') : Icons.medication_rounded;
                                    return Icon(icon, color: statusColor, size: 26);
                                  }(),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(medName, style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700, color: tp.textPrimary)),
                            const SizedBox(height: 2),
                            Text('${med['dosage'] ?? ''}  -  ${med['frequency'] ?? ''}', style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
                            if ((med['notes'] as String? ?? '').isNotEmpty)
                              Text(med['notes'] as String, style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary, fontStyle: FontStyle.italic)),
                          ])),
                          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                              child: Text(statusLabel, style: TextStyle(fontSize: tp.fs(10), color: statusColor, fontWeight: FontWeight.w700)),
                            ),
                            const SizedBox(height: 4),
                            Text(timeStr, style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary, fontWeight: FontWeight.w500)),
                            if (_canEdit) ...[
                              const SizedBox(height: 6),
                              Row(mainAxisSize: MainAxisSize.min, children: [
                                GestureDetector(
                                  onTap: () async {
                                    // Restore color and icon from database
                                    final colorValue = med['color'] as int?;
                                    final color = colorValue != null ? Color(colorValue) : Colors.teal;
                                    final iconCodePoint = med['icon_codepoint'] as int?;
                                    final icon = iconCodePoint != null ? IconData(iconCodePoint, fontFamily: 'MaterialIcons') : Icons.medication_rounded;
                                    
                                    final existing = Medicine(
                                      id: med['id'] as String? ?? '',
                                      name: med['name'] as String? ?? '',
                                      dosage: med['dosage'] as String? ?? '',
                                      frequency: med['frequency'] as String? ?? '',
                                      time: med['time'] as String? ?? '',
                                      startDate: med['start_date'] as String? ?? '',
                                      endDate: med['end_date'] as String? ?? '',
                                      notes: med['notes'] as String? ?? '',
                                      type: med['type'] as String? ?? '',
                                      category: med['category'] as String? ?? '',
                                      isDone: med['is_active'] != true,
                                      userEmail: _selectedEmail!,
                                      color: color,
                                      icon: icon,
                                    );
                                    // Push to form  -  don't touch MedicineStore, reload from Supabase after
                                    await Navigator.push(context, MaterialPageRoute(builder: (_) => MedicineFormScreen(existing: existing)));
                                    await _loadForPatient(_selectedEmail!);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(color: Colors.teal.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(8)),
                                    child: Text('Edit', style: TextStyle(fontSize: tp.fs(10), color: Colors.teal, fontWeight: FontWeight.w600)),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                GestureDetector(
                                  onTap: () => _deleteMed(med),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(8)),
                                    child: Text('Delete', style: TextStyle(fontSize: tp.fs(10), color: Colors.redAccent, fontWeight: FontWeight.w600)),
                                  ),
                                ),
                              ]),
                            ],
                          ]),
                        ]),
                      );
                    },
                  ),
                )),
    ]));
  }
}

// -----------------------------------------------------------------------------
// 3. GUARDIAN LOGS SCREEN
// -----------------------------------------------------------------------------
class GuardianLogsScreen extends StatefulWidget {
  const GuardianLogsScreen({super.key});
  @override
  State<GuardianLogsScreen> createState() => _GuardianLogsScreenState();
}

class _GuardianLogsScreenState extends State<GuardianLogsScreen> {
  late final VoidCallback _themeListener;
  List<Map<String, dynamic>> _patients = [];
  String? _selectedEmail;
  List<Map<String, dynamic>> _logs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _themeListener = () { if (mounted) setState(() {}); };
    themeProvider.addListener(_themeListener);
    _load();
  }

  @override
  void dispose() { themeProvider.removeListener(_themeListener); super.dispose(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final patients = await _loadGuardianPatients();
    if (mounted) {
      setState(() => _patients = patients);
      if (patients.isNotEmpty) {
        _selectedEmail ??= patients[0]['patient_email'] as String;
        await _loadLogs(_selectedEmail!);
      } else {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _loadLogs(String email) async {
    setState(() => _loading = true);
    final logs = await _loadPatientLogs(email, days: 30);
    if (mounted) setState(() { _logs = logs; _loading = false; });
  }

  // Detect patterns: find medicine names that appear frequently as missed
  List<String> _detectPatterns() {
    final missedCounts = <String, int>{};
    for (final log in _logs) {
      if ((log['status'] as String? ?? '') == 'missed') {
        final name = log['medicine_name'] as String? ?? '';
        missedCounts[name] = (missedCounts[name] ?? 0) + 1;
      }
    }
    return missedCounts.entries
        .where((e) => e.value >= 2)
        .map((e) => '${e.key} missed ${e.value}x in 30 days')
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final patterns = _detectPatterns();

    return SafeArea(child: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
        child: Row(children: [
          Expanded(child: Text('Logs', style: TextStyle(fontSize: tp.fs(22), fontWeight: FontWeight.bold, color: tp.textPrimary))),
          IconButton(icon: Icon(Icons.refresh_rounded, color: tp.iconColor), onPressed: _load),
        ]),
      ),
      if (_patients.length > 1)
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _patients.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final p = _patients[i];
              final email = p['patient_email'] as String;
              final name = (p['patient_name'] as String? ?? email).split(' ').first;
              final sel = email == _selectedEmail;
              return GestureDetector(
                onTap: () { setState(() => _selectedEmail = email); _loadLogs(email); },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: sel ? Colors.teal : tp.glassColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: sel ? Colors.teal : tp.glassBorder),
                  ),
                  child: Text(name, style: TextStyle(fontSize: tp.fs(12), fontWeight: FontWeight.w600, color: sel ? Colors.white : tp.textPrimary)),
                ),
              );
            },
          ),
        ),
      const SizedBox(height: 8),
      Expanded(child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _patients.isEmpty
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.history_rounded, size: 48, color: tp.textSecondary.withValues(alpha: 0.4)), const SizedBox(height: 12), Text('No logs available', style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.w600, color: tp.textPrimary)), const SizedBox(height: 6), Text('Medicine logs for connected patients will appear here.', textAlign: TextAlign.center, style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary))])))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    children: [
                      // Pattern detection banner
                      if (patterns.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF57F17).withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFF57F17).withValues(alpha: 0.35)),
                          ),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              const Icon(Icons.insights_rounded, color: Color(0xFFF57F17), size: 16),
                              const SizedBox(width: 6),
                              Text('Pattern Detected', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700, color: const Color(0xFFF57F17))),
                            ]),
                            const SizedBox(height: 6),
                            ...patterns.map((p) => Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Row(children: [
                                const Icon(Icons.warning_amber_rounded, size: 12, color: Color(0xFFF57F17)),
                                const SizedBox(width: 5),
                                Text(p, style: TextStyle(fontSize: tp.fs(12), color: tp.textPrimary)),
                              ]),
                            )),
                          ]),
                        ),
                        const SizedBox(height: 12),
                      ],
                      // Log entries
                      ..._logs.map((log) {
                        final status = log['status'] as String? ?? 'taken';
                        final isTaken = status == 'taken';
                        final color = isTaken ? const Color(0xFF1B5E20) : const Color(0xFFB71C1C);
                        final takenAt = log['taken_at'] as String? ?? '';
                        String timeLabel = '';
                        try {
                          final dt = DateTime.parse(takenAt).toLocal();
                          timeLabel = DateFormat('MMM d, h:mm a').format(dt);
                        } catch (_) { timeLabel = log['date'] as String? ?? ''; }
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: color.withValues(alpha: 0.2)),
                          ),
                          child: Row(children: [
                            Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                            const SizedBox(width: 10),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(log['medicine_name'] as String? ?? '', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w600, color: tp.textPrimary)),
                              Text('${log['dosage'] ?? ''}  -  $timeLabel', style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
                            ])),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                              child: Text(isTaken ? 'Taken' : 'Missed', style: TextStyle(fontSize: tp.fs(10), color: color, fontWeight: FontWeight.w700)),
                            ),
                          ]),
                        );
                      }),
                      if (_logs.isEmpty)
                        Center(child: Padding(
                          padding: const EdgeInsets.only(top: 40),
                            child: Text('No medicine logs in the last 30 days.\nLogs appear here once a patient marks a dose as taken.', textAlign: TextAlign.center, style: TextStyle(color: tp.textSecondary, fontSize: tp.fs(12))),
                        )),
                    ],
                  ),
                )),
    ]));
  }
}

// -----------------------------------------------------------------------------
// 4. GUARDIAN ALERTS SCREEN
// -----------------------------------------------------------------------------
class GuardianAlertsScreen extends StatefulWidget {
  const GuardianAlertsScreen({super.key});
  @override
  State<GuardianAlertsScreen> createState() => _GuardianAlertsScreenState();
}

class _GuardianAlertsScreenState extends State<GuardianAlertsScreen> {
  late final VoidCallback _themeListener;
  List<_GuardianAlert> _alerts = [];
  List<Map<String, dynamic>> _accessRequests = [];
  List<Map<String, dynamic>> _activityFeed = [];
  List<Map<String, dynamic>> _sosAlerts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _themeListener = () { if (mounted) setState(() {}); };
    themeProvider.addListener(_themeListener);
    _load();
  }

  @override
  void dispose() { themeProvider.removeListener(_themeListener); super.dispose(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final me = UserDatabase.currentUser;

    // Load outgoing edit access requests from this guardian (to see their status)
    List<Map<String, dynamic>> requests = [];
    if (me != null) {
      try {
        final rows = await supabase
            .from('medication_access_requests')
            .select()
            .eq('guardian_email', me.email.toLowerCase())
            .order('created_at', ascending: false);
        requests = List<Map<String, dynamic>>.from(rows as List);
      } catch (_) {}
    }

    // Load medication alerts + activity feed
    final patients = await _loadGuardianPatients();
    final List<_GuardianAlert> alerts = [];
    final List<Map<String, dynamic>> activity = [];
    final List<Map<String, dynamic>> sosList = [];
    final now = DateTime.now();
    final nowMins = now.hour * 60 + now.minute;
    final since24h = now.subtract(const Duration(hours: 24)).toIso8601String();

    // ── Fetch SOS alerts from connected patients ──────────────────────────
    if (me != null) {
      try {
        final patientEmails = patients.map((p) => p['patient_email'] as String).toList();
        if (patientEmails.isNotEmpty) {
          final sosRows = await supabase
              .from('sos_alerts')
              .select('id, patient_email, patient_name, message, sent_at')
              .inFilter('patient_email', patientEmails)
              .gte('sent_at', now.subtract(const Duration(days: 7)).toIso8601String())
              .order('sent_at', ascending: false);
          sosList.addAll(List<Map<String, dynamic>>.from(sosRows as List));
        }
      } catch (_) {}
    }

    for (final p in patients) {
      final email = p['patient_email'] as String;
      final name = p['patient_name'] as String? ?? email;
      final meds = await _loadPatientMeds(email);
      final logs = await _loadPatientLogs(email, days: 1);

      // Fetch recent patient alarm actions (last 24 h) for activity feed
      try {
        final actionRows = await supabase
            .from('patient_alarm_actions')
            .select()
            .eq('patient_email', email.toLowerCase())
            .gte('acted_at', since24h)
            .order('acted_at', ascending: false);
        for (final row in (actionRows as List)) {
          activity.add(Map<String, dynamic>.from(row as Map));
        }
      } catch (_) {}

      // Build set of medicine names that have been snoozed (but not yet taken)
      // so we can mark them as "pending" rather than "missed"
      final snoozedMedNames = <String>{};
      try {
        final snoozeRows = await supabase
            .from('patient_alarm_actions')
            .select('medicine_name, action')
            .eq('patient_email', email.toLowerCase())
            .gte('acted_at', since24h);
        for (final row in (snoozeRows as List)) {
          final action = row['action'] as String? ?? '';
          final medName = row['medicine_name'] as String? ?? '';
          if (action.startsWith('snoozed_')) snoozedMedNames.add(medName);
        }
      } catch (_) {}

      int missedToday = 0;
      for (final med in meds) {
        if (med['is_active'] != true) continue;
        final timeStr = med['time'] as String? ?? '';
        final medName = med['name'] as String? ?? '';
        final medMins = _GuardianDashboardScreenState._toMins(timeStr);
        final loggedToday = logs.any((l) => l['medicine_name'] == medName && l['status'] == 'taken');
        final isSnoozed = snoozedMedNames.contains(medName);

        if (!loggedToday && medMins < nowMins && (medMins - nowMins + 1440) % 1440 > 60) {
          if (isSnoozed) {
            // Snoozed — show as medium (pending), not missed
            alerts.add(_GuardianAlert(
              patientName: name,
              message: '$name  -  "${med['name']}" snoozed, pending',
              severity: _AlertSeverity.medium,
              time: now,
            ));
          } else {
            missedToday++;
            final overdueMins = nowMins - medMins;
            if (overdueMins >= 30) {
              alerts.add(_GuardianAlert(
                patientName: name,
                message: '$name  -  "${med['name']}" not taken after ${overdueMins}min',
                severity: _AlertSeverity.high,
                time: now,
              ));
            }
          }
        }
        final pillCount = med['pill_count'] as int? ?? 0;
        if (pillCount > 0 && pillCount <= 5) {
          alerts.add(_GuardianAlert(patientName: name, message: '$name  -  Low supply: "${med['name']}" ($pillCount pills left)', severity: _AlertSeverity.medium, time: now));
        }
      }
      if (missedToday >= 2) {
        alerts.add(_GuardianAlert(patientName: name, message: '$name missed $missedToday dose${missedToday > 1 ? 's' : ''} today', severity: _AlertSeverity.high, time: now));
      }
    }

    alerts.sort((a, b) => b.severity.index.compareTo(a.severity.index));
    // Sort activity newest first
    activity.sort((a, b) {
      final ta = DateTime.tryParse(a['acted_at'] as String? ?? '') ?? DateTime(0);
      final tb = DateTime.tryParse(b['acted_at'] as String? ?? '') ?? DateTime(0);
      return tb.compareTo(ta);
    });

    if (mounted) {
      setState(() {
      _alerts = alerts;
      _accessRequests = requests;
      _activityFeed = activity;
      _sosAlerts = sosList;
      _loading = false;
    });
    }
  }

  Future<void> _cancelEditRequest(Map<String, dynamic> req) async {
    final me = UserDatabase.currentUser;
    if (me == null) return;
    final patientEmail = req['patient_email'] as String;
    try {
      await supabase.from('medication_access_requests')
          .delete()
          .eq('patient_email', patientEmail)
          .eq('guardian_email', me.email.toLowerCase());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Edit access request cancelled'),
          backgroundColor: Colors.blueGrey,
        ));
        _load();
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.redAccent));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final pendingRequestCount = _accessRequests.where((r) => (r['status'] as String? ?? '') == 'pending').length;
    final totalCount = pendingRequestCount + _alerts.length + _sosAlerts.length;

    return SafeArea(child: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
        child: Row(children: [
          Expanded(child: Text('Alerts', style: TextStyle(fontSize: tp.fs(22), fontWeight: FontWeight.bold, color: tp.textPrimary))),
          if (totalCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
              child: Text('$totalCount', style: TextStyle(fontSize: tp.fs(12), color: Colors.redAccent, fontWeight: FontWeight.bold)),
            ),
          const SizedBox(width: 8),
          IconButton(icon: Icon(Icons.refresh_rounded, color: tp.iconColor), onPressed: _load),
        ]),
      ),
      Expanded(child: _loading
          ? const Center(child: CircularProgressIndicator())
          : (totalCount == 0 && _activityFeed.isEmpty && _accessRequests.isEmpty)
              ? Center(child: Padding(padding: const EdgeInsets.all(32), child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.check_circle_outline_rounded, size: 56, color: const Color(0xFF1B5E20).withValues(alpha: 0.5)),
                  const SizedBox(height: 16),
                  Text('All clear', style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary)),
                  const SizedBox(height: 8),
                  Text('No alerts right now. Your patients are on track.', textAlign: TextAlign.center, style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary)),
                ])))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    children: [
                      // -- SOS Emergency Alerts (top priority) ----------
                      if (_sosAlerts.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(children: [
                            const Icon(Icons.sos_rounded, size: 14, color: Colors.redAccent),
                            const SizedBox(width: 6),
                            Text('SOS EMERGENCY ALERTS',
                              style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w800,
                                color: Colors.redAccent, letterSpacing: 0.8)),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.redAccent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text('${_sosAlerts.length}',
                                style: TextStyle(fontSize: tp.fs(10), color: Colors.redAccent,
                                  fontWeight: FontWeight.bold)),
                            ),
                          ]),
                        ),
                        ..._sosAlerts.map((sos) => _buildSosCard(tp, sos)),
                        const SizedBox(height: 4),
                      ],
                      // -- Edit access request statuses (outgoing) ------
                      if (_accessRequests.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(children: [
                            const Icon(Icons.send_rounded, size: 14, color: Colors.deepPurple),
                            const SizedBox(width: 6),
                            Text('EDIT ACCESS REQUESTS', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: Colors.deepPurple, letterSpacing: 0.8)),
                          ]),
                        ),
                        ..._accessRequests.map((req) {
                          final patientName = req['patient_name'] as String? ?? req['patient_email'] as String? ?? 'Patient';
                          final status = req['status'] as String? ?? 'pending';
                          final initials = patientName.trim().split(' ').map((w) => w.isNotEmpty ? w[0].toUpperCase() : '').take(2).join();
                          Color statusColor;
                          IconData statusIcon;
                          String statusLabel;
                          if (status == 'accepted') {
                            statusColor = Colors.teal;
                            statusIcon = Icons.check_circle_rounded;
                            statusLabel = 'Accepted';
                          } else if (status == 'declined') {
                            statusColor = Colors.redAccent;
                            statusIcon = Icons.cancel_rounded;
                            statusLabel = 'Declined';
                          } else {
                            statusColor = Colors.deepPurple;
                            statusIcon = Icons.hourglass_top_rounded;
                            statusLabel = 'Pending';
                          }
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.07),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                            ),
                            child: Row(children: [
                              Container(
                                width: 40, height: 40,
                                decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF0288D1), Color(0xFF00BCD4)]), shape: BoxShape.circle),
                                child: Center(child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14))),
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(patientName, style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700, color: tp.textPrimary)),
                                Text(
                                  status == 'accepted'
                                      ? 'Granted edit access to medications'
                                      : status == 'declined'
                                          ? 'Request was declined'
                                          : 'Waiting for patient to respond',
                                  style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary),
                                ),
                              ])),
                              const SizedBox(width: 8),
                              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                                    Icon(statusIcon, size: 12, color: statusColor),
                                    const SizedBox(width: 4),
                                    Text(statusLabel, style: TextStyle(fontSize: tp.fs(10), color: statusColor, fontWeight: FontWeight.w700)),
                                  ]),
                                ),
                                if (status == 'pending') ...[
                                  const SizedBox(height: 6),
                                  GestureDetector(
                                    onTap: () => _cancelEditRequest(req),
                                    child: Text('Cancel', style: TextStyle(fontSize: tp.fs(10), color: tp.textSecondary, decoration: TextDecoration.underline)),
                                  ),
                                ],
                              ]),
                            ]),
                          );
                        }),
                        if (_alerts.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(children: [
                              const Icon(Icons.warning_amber_rounded, size: 14, color: Color(0xFFB71C1C)),
                              const SizedBox(width: 6),
                              Text('MEDICATION ALERTS', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: const Color(0xFFB71C1C), letterSpacing: 0.8)),
                            ]),
                          ),
                        ],
                      ],
                      // -- Medication alerts --------------------
                      if (_alerts.isNotEmpty && _accessRequests.isEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(children: [
                            const Icon(Icons.warning_amber_rounded, size: 14, color: Color(0xFFB71C1C)),
                            const SizedBox(width: 6),
                            Text('MEDICATION ALERTS', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: const Color(0xFFB71C1C), letterSpacing: 0.8)),
                          ]),
                        ),
                      ],
                      ..._alerts.map((alert) {
                        final color = alert.severity == _AlertSeverity.high ? const Color(0xFFB71C1C) : const Color(0xFFF57F17);
                        final icon = alert.severity == _AlertSeverity.high ? Icons.error_rounded : Icons.warning_amber_rounded;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(color: color.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withValues(alpha: 0.3))),
                          child: Row(children: [
                            Container(width: 40, height: 40, decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle), child: Icon(icon, color: color, size: 20)),
                            const SizedBox(width: 12),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(alert.message, style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w600, color: tp.textPrimary, height: 1.4)),
                              const SizedBox(height: 3),
                              Text(DateFormat('h:mm a').format(alert.time), style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
                            ])),
                          ]),
                        );
                      }),
                      // -- Patient activity feed ----------------
                      if (_activityFeed.isNotEmpty) ...[
                        if (_alerts.isNotEmpty || _accessRequests.isNotEmpty) const SizedBox(height: 4),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(children: [
                            const Icon(Icons.history_rounded, size: 14, color: Color(0xFF0288D1)),
                            const SizedBox(width: 6),
                            Text('PATIENT ACTIVITY', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: const Color(0xFF0288D1), letterSpacing: 0.8)),
                          ]),
                        ),
                        ..._activityFeed.map((item) => _buildActivityCard(tp, item)),
                      ],
                    ],
                  ),
                )),
    ]));
  }

  Widget _buildSosCard(ThemeProvider tp, Map<String, dynamic> sos) {
    final patientName = sos['patient_name'] as String? ?? 'Patient';
    final patientEmail = sos['patient_email'] as String? ?? '';
    final message = sos['message'] as String? ?? '';
    final sentAtStr = sos['sent_at'] as String? ?? '';

    DateTime? sentAt;
    try { sentAt = DateTime.parse(sentAtStr).toLocal(); } catch (_) {}
    final diff = sentAt != null ? DateTime.now().difference(sentAt) : null;
    String timeLabel = '';
    if (diff != null) {
      if (diff.inSeconds < 60) {
        timeLabel = 'Just now';
      } else if (diff.inMinutes < 60) timeLabel = '${diff.inMinutes}m ago';
      else if (diff.inHours < 24) timeLabel = '${diff.inHours}h ago';
      else timeLabel = DateFormat('MMM d, h:mm a').format(sentAt!);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.redAccent.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4), width: 1.5),
        boxShadow: [BoxShadow(
          color: Colors.redAccent.withValues(alpha: 0.08),
          blurRadius: 12, offset: const Offset(0, 4),
        )],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 44, height: 44,
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Colors.redAccent, Color(0xFFB71C1C)]),
              shape: BoxShape.circle,
            ),
            child: const Center(child: Icon(Icons.sos_rounded, color: Colors.white, size: 22)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(patientName,
                style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.w800,
                  color: tp.textPrimary))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('SOS', style: TextStyle(fontSize: tp.fs(10),
                  fontWeight: FontWeight.w800, color: Colors.redAccent, letterSpacing: 1)),
              ),
            ]),
            Text(timeLabel, style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
          ])),
        ]),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.redAccent.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(message,
            style: TextStyle(fontSize: tp.fs(13), color: tp.textPrimary, height: 1.4)),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: ElevatedButton.icon(
            onPressed: () async {
              try {
                final rows = await supabase
                    .from('users').select('phone')
                    .eq('email', patientEmail.toLowerCase()).limit(1);
                final phone = (rows as List).isNotEmpty
                    ? rows[0]['phone'] as String? ?? '' : '';
                if (phone.isNotEmpty) {
                  final uri = Uri(scheme: 'tel', path: phone);
                  if (await canLaunchUrl(uri)) launchUrl(uri);
                } else {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('No phone number on file for this patient.'),
                    backgroundColor: Colors.orange, behavior: SnackBarBehavior.floating,
                  ));
                  }
                }
              } catch (_) {}
            },
            icon: const Icon(Icons.call_rounded, size: 16),
            label: Text('Call', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green, foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
          )),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton.icon(
            onPressed: () async {
              final me = UserDatabase.currentUser;
              if (me == null) return;
              try {
                await supabase.from('guardian_reminders').insert({
                  'patient_email': patientEmail,
                  'medicine_name': 'Emergency',
                  'guardian_name': me.fullName,
                  'message': '${me.fullName} has received your SOS and is on the way.',
                  'sent_at': DateTime.now().toIso8601String(),
                });
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: const Text('Response sent to patient'),
                  backgroundColor: Colors.teal, behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ));
                }
              } catch (_) {}
            },
            icon: const Icon(Icons.reply_rounded, size: 16),
            label: Text('Respond', style: TextStyle(fontSize: tp.fs(13))),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.redAccent,
              side: const BorderSide(color: Colors.redAccent),
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          )),
        ]),
      ]),
    );
  }

  Widget _buildActivityCard(ThemeProvider tp, Map<String, dynamic> item) {
    final action = item['action'] as String? ?? '';
    final medName = item['medicine_name'] as String? ?? '';
    final patientName = item['patient_name'] as String? ?? '';
    final actedAt = DateTime.tryParse(item['acted_at'] as String? ?? '') ?? DateTime.now();
    final isTaken = action == 'taken';
    final isSnoozed = action.startsWith('snoozed_');

    String snoozeMinutes = '';
    if (isSnoozed) {
      final match = RegExp(r'snoozed_(\d+)m').firstMatch(action);
      snoozeMinutes = match?.group(1) ?? '';
    }

    String message;
    if (isTaken) {
      message = '$patientName has taken $medName.';
    } else if (isSnoozed && snoozeMinutes.isNotEmpty) {
      message = '$patientName snoozed $medName for $snoozeMinutes minute${snoozeMinutes == '1' ? '' : 's'}.';
    } else {
      message = item['detail'] as String? ?? '$patientName performed action on $medName.';
    }

    final color = isTaken ? const Color(0xFF1B5E20) : const Color(0xFFF57F17);
    final icon = isTaken ? Icons.check_circle_rounded : Icons.snooze_rounded;

    final diff = DateTime.now().difference(actedAt);
    String timeLabel;
    if (diff.inMinutes < 1) {
      timeLabel = 'Just now';
    } else if (diff.inMinutes < 60) {
      timeLabel = '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      timeLabel = '${diff.inHours}h ago';
    } else {
      timeLabel = DateFormat('MMM d, h:mm a').format(actedAt);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 20.0),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(message, style: TextStyle(fontSize: tp.fs(13.0), fontWeight: FontWeight.w600, color: tp.textPrimary, height: 1.4)),
          const SizedBox(height: 3),
          Row(children: [
            Icon(isTaken ? Icons.task_alt_rounded : Icons.pending_rounded, size: 11.0, color: color),
            const SizedBox(width: 4),
            Text(
              isTaken ? 'Completed  ·  $timeLabel' : 'Pending  ·  $timeLabel',
              style: TextStyle(fontSize: tp.fs(11.0), color: color, fontWeight: FontWeight.w500),
            ),
          ]),
        ])),
      ]),
    );
  }
}

enum _AlertSeverity { medium, high }

class _GuardianAlert {
  final String patientName;
  final String message;
  final _AlertSeverity severity;
  final DateTime time;
  const _GuardianAlert({required this.patientName, required this.message, required this.severity, required this.time});
}

// -----------------------------------------------------------------------------
// 5. GUARDIAN SETTINGS SCREEN
// -----------------------------------------------------------------------------
class GuardianSettingsScreen extends StatefulWidget {
  const GuardianSettingsScreen({super.key});
  @override
  State<GuardianSettingsScreen> createState() => _GuardianSettingsScreenState();
}

class _GuardianSettingsScreenState extends State<GuardianSettingsScreen> {
  late final VoidCallback _themeListener;
  bool _medReminders = true;
  bool _missedAlerts = true;
  bool _pushEnabled = true;
  int _alertFreq = 0; // 0=Instant, 1=Hourly, 2=Daily
  List<Map<String, dynamic>> _patients = [];
  bool _loadingPatients = true;

  static const _freqLabels = ['Instant', 'Every 1 hour', 'Daily digest'];

  @override
  void initState() {
    super.initState();
    _themeListener = () { if (mounted) setState(() {}); };
    themeProvider.addListener(_themeListener);
    _loadPatients();
  }

  @override
  void dispose() { themeProvider.removeListener(_themeListener); super.dispose(); }

  Future<void> _loadPatients() async {
    setState(() => _loadingPatients = true);
    final p = await _loadGuardianPatients();
    if (mounted) setState(() { _patients = p; _loadingPatients = false; });
  }

  Future<void> _unlinkPatient(Map<String, dynamic> p) async {
    final tp = themeProvider;
    final name = p['patient_name'] as String? ?? 'this patient';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
        child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 60, height: 60, decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.12), shape: BoxShape.circle), child: const Icon(Icons.link_off_rounded, color: Colors.redAccent, size: 28)),
          const SizedBox(height: 16),
          Text('Unlink Patient?', style: TextStyle(fontSize: tp.fs(17), fontWeight: FontWeight.bold, color: tp.textPrimary)),
          const SizedBox(height: 8),
          Text('Stop monitoring $name?', textAlign: TextAlign.center, style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary)),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context, false), style: OutlinedButton.styleFrom(foregroundColor: tp.textSecondary, side: BorderSide(color: tp.textSecondary.withValues(alpha: 0.3)), padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: Text('Cancel', style: TextStyle(fontSize: tp.fs(13))))),
            const SizedBox(width: 12),
            Expanded(child: ElevatedButton(onPressed: () => Navigator.pop(context, true), style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0), child: Text('Unlink', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.bold)))),
          ]),
        ])),
      ),
    );
    if (confirmed != true) return;
    final me = UserDatabase.currentUser!;
    try {
      await supabase.from('guardian_connections').delete()
          .eq('guardian_email', me.email.toLowerCase())
          .eq('patient_email', p['patient_email'] as String);
      _loadPatients();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.redAccent));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;

    Widget sectionLabel(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(2, 20, 2, 10),
      child: Text(text.toUpperCase(), style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: tp.sectionLabel, letterSpacing: 1.1)),
    );

    Widget toggleRow(String label, String sub, bool val, ValueChanged<bool> onChanged) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w500, color: tp.textPrimary)),
          Text(sub, style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
        ])),
        Switch(value: val, onChanged: onChanged, activeThumbColor: Colors.teal),
      ]),
    );

    return SafeArea(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
        child: Text('Settings', style: TextStyle(fontSize: tp.fs(22), fontWeight: FontWeight.bold, color: tp.textPrimary)),
      ),
      Expanded(child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Notification Settings
          sectionLabel('Notification Settings'),
          toggleRow('Medication Reminders', 'Get notified when patient dose is due', _medReminders, (v) => setState(() => _medReminders = v)),
          toggleRow('Missed Dose Alerts', 'Alert when patient misses a dose', _missedAlerts, (v) => setState(() => _missedAlerts = v)),

          // Notification Methods
          sectionLabel('Notification Methods'),
          toggleRow('Push Notification', 'In-app alerts', _pushEnabled, (v) => setState(() => _pushEnabled = v)),
          toggleRow('Email', 'Coming soon - alerts sent to your email', false, (_) {}),
          toggleRow('SMS', 'Coming soon - alerts sent via text message', false, (_) {}),
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.orange.withValues(alpha: 0.25))),
              child: Row(children: [const Icon(Icons.info_outline_rounded, color: Colors.orange, size: 14), const SizedBox(width: 8), Expanded(child: Text('Email and SMS delivery will be available in a future update.', style: TextStyle(fontSize: tp.fs(11), color: Colors.orange.shade700)))]),
            ),
          ),

          // Alert Frequency
          sectionLabel('Alert Frequency'),
          ...List.generate(_freqLabels.length, (i) => RadioListTile<int>(
            value: i,
            groupValue: _alertFreq,
            onChanged: (v) => setState(() => _alertFreq = v!),
            title: Text(_freqLabels[i], style: TextStyle(fontSize: tp.fs(13), color: tp.textPrimary)),
            activeColor: Colors.teal,
            contentPadding: EdgeInsets.zero,
            dense: true,
          )),

          // Theme
          sectionLabel('Appearance'),
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Dark Mode', style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w500, color: tp.textPrimary)),
              Text('Switch app theme', style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
            ])),
            Switch(value: tp.isDark, onChanged: (_) => tp.toggle(), activeThumbColor: Colors.teal),
          ]),

          // Account Management
          sectionLabel('Account Management'),
          Text('Linked Patients', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w600, color: tp.textPrimary)),
          const SizedBox(height: 8),
          if (_loadingPatients)
            const Center(child: CircularProgressIndicator())
          else if (_patients.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('No patients linked yet.', style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary)),
            )
          else
            ..._patients.map((p) {
              final name = p['patient_name'] as String? ?? p['patient_email'] as String;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: tp.glassColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: tp.glassBorder),
                ),
                child: Row(children: [
                  Container(
                    width: 36, height: 36,
                    decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF0288D1), Color(0xFF00BCD4)]), shape: BoxShape.circle),
                    child: Center(child: Text(name.isNotEmpty ? name[0].toUpperCase() : 'P', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(name, style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w600, color: tp.textPrimary)),
                    Text(p['patient_email'] as String? ?? '', style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary), overflow: TextOverflow.ellipsis),
                  ])),
                  GestureDetector(
                    onTap: () => _unlinkPatient(p),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(8)),
                      child: Text('Unlink', style: TextStyle(fontSize: tp.fs(11), color: Colors.redAccent, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ]),
              );
            }),

          // Profile
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.person_rounded, size: 18),
              label: Text('Edit Profile', style: TextStyle(fontSize: tp.fs(14))),
              style: OutlinedButton.styleFrom(
                foregroundColor: tp.textPrimary,
                side: BorderSide(color: tp.glassBorder),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.menu_book_rounded, size: 18),
              label: Text('User Manual', style: TextStyle(fontSize: tp.fs(14))),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.deepPurple,
                side: BorderSide(color: Colors.deepPurple.withValues(alpha: 0.4)),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UserManualScreen())),
            ),
          ),
          const SizedBox(height: 24),
        ]),
      )),
    ]));
  }
}

// -----------------------------------------------------------------------------
// PATIENT DETAIL TABS (used by _PatientDetailScreen in main.dart)
// -----------------------------------------------------------------------------
class _PatientOverviewTab extends StatefulWidget {
  final String patientEmail;
  final String patientName;
  const _PatientOverviewTab({required this.patientEmail, required this.patientName});
  @override
  State<_PatientOverviewTab> createState() => _PatientOverviewTabState();
}

class _PatientOverviewTabState extends State<_PatientOverviewTab> {
  List<Map<String, dynamic>> _meds = [];
  List<Map<String, dynamic>> _logs = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final meds = await _loadPatientMeds(widget.patientEmail);
    final logs = await _loadPatientLogs(widget.patientEmail, days: 1);
    if (mounted) setState(() { _meds = meds; _logs = logs; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    if (_loading) return const Center(child: CircularProgressIndicator());
    final now = DateTime.now();
    final nowMins = now.hour * 60 + now.minute;
    int taken = 0, missed = 0, upcoming = 0;
    String? nextName, nextTime;
    int nextDist = 9999;
    for (final med in _meds) {
      final isActive = med['is_active'] == true;
      final timeStr = med['time'] as String? ?? '';
      final medName = med['name'] as String? ?? '';
      final medMins = _GuardianDashboardScreenState._toMins(timeStr);
      final logged = _logs.any((l) => l['medicine_name'] == medName);
      if (!isActive || logged) { taken++; }
      else if (medMins < nowMins && (medMins - nowMins + 1440) % 1440 > 60) { missed++; }
      else {
        upcoming++;
        final dist = (medMins - nowMins + 1440) % 1440;
        if (dist < nextDist) { nextDist = dist; nextName = medName; nextTime = timeStr; }
      }
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          _sTile(tp, '$taken', 'Taken', const Color(0xFF1B5E20), Icons.check_circle_rounded),
          const SizedBox(width: 10),
          _sTile(tp, '$missed', 'Missed', const Color(0xFFB71C1C), Icons.cancel_rounded),
          const SizedBox(width: 10),
          _sTile(tp, '$upcoming', 'Upcoming', const Color(0xFFF57F17), Icons.schedule_rounded),
        ]),
        if (nextName != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFFF57F17).withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFF57F17).withValues(alpha: 0.3))),
            child: Row(children: [
              const Icon(Icons.alarm_rounded, color: Color(0xFFF57F17), size: 20),
              const SizedBox(width: 10),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Next Dose', style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
                Text('$nextName at $nextTime', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w700, color: tp.textPrimary)),
              ]),
            ]),
          ),
        ],
      ]),
    );
  }

  Widget _sTile(ThemeProvider tp, String v, String l, Color c, IconData ic) => Expanded(child: Container(
    padding: const EdgeInsets.symmetric(vertical: 14),
    decoration: BoxDecoration(color: c.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14), border: Border.all(color: c.withValues(alpha: 0.2))),
    child: Column(children: [Icon(ic, color: c, size: 20), const SizedBox(height: 4), Text(v, style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: c)), Text(l, style: TextStyle(fontSize: tp.fs(10), color: tp.textSecondary))]),
  ));
}

class _PatientMedsTab extends StatefulWidget {
  final String patientEmail;
  const _PatientMedsTab({required this.patientEmail});
  @override
  State<_PatientMedsTab> createState() => _PatientMedsTabState();
}

class _PatientMedsTabState extends State<_PatientMedsTab> {
  List<Map<String, dynamic>> _meds = [];
  List<Map<String, dynamic>> _logs = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final meds = await _loadPatientMeds(widget.patientEmail);
    final logs = await _loadPatientLogs(widget.patientEmail, days: 1);
    if (mounted) setState(() { _meds = meds; _logs = logs; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    if (_loading) return const Center(child: CircularProgressIndicator());
    final now = DateTime.now();
    final nowMins = now.hour * 60 + now.minute;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _meds.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final med = _meds[i];
          final isActive = med['is_active'] == true;
          final timeStr = med['time'] as String? ?? '';
          final medName = med['name'] as String? ?? '';
          final medMins = _GuardianDashboardScreenState._toMins(timeStr);
          final logged = _logs.any((l) => l['medicine_name'] == medName);
          Color c; String label;
          if (!isActive || logged) { c = const Color(0xFF1B5E20); label = 'Taken'; }
          else if (medMins < nowMins && (medMins - nowMins + 1440) % 1440 > 60) { c = const Color(0xFFB71C1C); label = 'Missed'; }
          else { c = const Color(0xFFF57F17); label = 'Upcoming'; }
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: c.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(16), border: Border.all(color: c.withValues(alpha: 0.25))),
            child: Row(children: [
              Container(width: 46, height: 46, decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                child: (med['image_url'] as String? ?? '').isNotEmpty
                    ? ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.network(med['image_url'] as String, fit: BoxFit.cover, errorBuilder: (_, _, _) => Icon(Icons.medication_rounded, color: c, size: 24)))
                    : Icon(Icons.medication_rounded, color: c, size: 24)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(medName, style: TextStyle(fontSize: tp.fs(14), fontWeight: FontWeight.w700, color: tp.textPrimary)),
                Text('${med['dosage'] ?? ''}  -  ${med['frequency'] ?? ''}', style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
                if ((med['notes'] as String? ?? '').isNotEmpty) Text(med['notes'] as String, style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary, fontStyle: FontStyle.italic)),
              ])),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)), child: Text(label, style: TextStyle(fontSize: tp.fs(10), color: c, fontWeight: FontWeight.w700))),
                const SizedBox(height: 4),
                Text(timeStr, style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary)),
              ]),
            ]),
          );
        },
      ),
    );
  }
}

class _PatientLogsTab extends StatefulWidget {
  final String patientEmail;
  const _PatientLogsTab({required this.patientEmail});
  @override
  State<_PatientLogsTab> createState() => _PatientLogsTabState();
}

class _PatientLogsTabState extends State<_PatientLogsTab> {
  List<Map<String, dynamic>> _logs = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final logs = await _loadPatientLogs(widget.patientEmail, days: 30);
    if (mounted) setState(() { _logs = logs; _loading = false; });
  }

  // Analyze patterns in missed medicines
  Map<String, dynamic> _analyzePatterns() {
    final missedLogs = _logs.where((log) => (log['status'] as String? ?? '') == 'missed').toList();
    
    if (missedLogs.isEmpty) {
      return {'hasPatterns': false};
    }
    
    // Count missed doses by time of day
    final Map<String, int> timePatterns = {
      'Morning (6AM-12PM)': 0,
      'Afternoon (12PM-6PM)': 0,
      'Evening (6PM-10PM)': 0,
      'Night (10PM-6AM)': 0,
    };
    
    // Count missed doses by medicine name
    final Map<String, int> medicinePatterns = {};
    
    for (final log in missedLogs) {
      try {
        final takenAt = DateTime.parse(log['taken_at'] as String).toLocal();
        final hour = takenAt.hour;
        
        // Categorize by time of day
        if (hour >= 6 && hour < 12) {
          timePatterns['Morning (6AM-12PM)'] = (timePatterns['Morning (6AM-12PM)'] ?? 0) + 1;
        } else if (hour >= 12 && hour < 18) {
          timePatterns['Afternoon (12PM-6PM)'] = (timePatterns['Afternoon (12PM-6PM)'] ?? 0) + 1;
        } else if (hour >= 18 && hour < 22) {
          timePatterns['Evening (6PM-10PM)'] = (timePatterns['Evening (6PM-10PM)'] ?? 0) + 1;
        } else {
          timePatterns['Night (10PM-6AM)'] = (timePatterns['Night (10PM-6AM)'] ?? 0) + 1;
        }
        
        // Count by medicine
        final medName = log['medicine_name'] as String? ?? 'Unknown';
        medicinePatterns[medName] = (medicinePatterns[medName] ?? 0) + 1;
      } catch (_) {}
    }
    
    // Find most problematic time
    String? mostMissedTime;
    int maxMissed = 0;
    timePatterns.forEach((time, count) {
      if (count > maxMissed) {
        maxMissed = count;
        mostMissedTime = time;
      }
    });
    
    // Find most missed medicine
    String? mostMissedMedicine;
    int maxMedMissed = 0;
    medicinePatterns.forEach((med, count) {
      if (count > maxMedMissed) {
        maxMedMissed = count;
        mostMissedMedicine = med;
      }
    });
    
    return {
      'hasPatterns': true,
      'totalMissed': missedLogs.length,
      'mostMissedTime': mostMissedTime,
      'mostMissedTimeCount': maxMissed,
      'mostMissedMedicine': mostMissedMedicine,
      'mostMissedMedicineCount': maxMedMissed,
      'timePatterns': timePatterns,
    };
  }

  Widget _buildPatternDetectionCard(ThemeProvider tp, Map<String, dynamic> patterns) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.deepOrange.withValues(alpha: tp.isDark ? 0.15 : 0.08),
                Colors.orange.withValues(alpha: tp.isDark ? 0.15 : 0.08),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Colors.deepOrange.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Colors.deepOrange, Colors.orange],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.deepOrange.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.analytics_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pattern Detection',
                          style: TextStyle(
                            fontSize: tp.fs(16),
                            fontWeight: FontWeight.bold,
                            color: tp.textPrimary,
                          ),
                        ),
                        Text(
                          'Last 30 days analysis',
                          style: TextStyle(
                            fontSize: tp.fs(11),
                            color: tp.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.deepOrange.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.deepOrange.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      '${patterns['totalMissed']} missed',
                      style: TextStyle(
                        fontSize: tp.fs(11),
                        color: Colors.deepOrange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 16),
              
              // Insights
              if (patterns['mostMissedTime'] != null) ...[
                _buildInsightRow(
                  tp,
                  Icons.access_time_rounded,
                  'Most missed time',
                  '${patterns['mostMissedTime']} (${patterns['mostMissedTimeCount']}x)',
                  Colors.deepOrange,
                ),
                const SizedBox(height: 10),
              ],
              
              if (patterns['mostMissedMedicine'] != null) ...[
                _buildInsightRow(
                  tp,
                  Icons.medication_rounded,
                  'Most missed medicine',
                  '${patterns['mostMissedMedicine']} (${patterns['mostMissedMedicineCount']}x)',
                  Colors.orange,
                ),
                const SizedBox(height: 10),
              ],
              
              // Time breakdown
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tp.glassColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: tp.glassBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Missed doses by time of day:',
                      style: TextStyle(
                        fontSize: tp.fs(12),
                        fontWeight: FontWeight.w600,
                        color: tp.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...(patterns['timePatterns'] as Map<String, int>).entries.where((e) => e.value > 0).map((entry) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: Colors.deepOrange,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                entry.key,
                                style: TextStyle(
                                  fontSize: tp.fs(11),
                                  color: tp.textSecondary,
                                ),
                              ),
                            ),
                            Text(
                              '${entry.value}',
                              style: TextStyle(
                                fontSize: tp.fs(11),
                                fontWeight: FontWeight.bold,
                                color: Colors.deepOrange,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInsightRow(ThemeProvider tp, IconData icon, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: tp.fs(11),
                    color: tp.textSecondary,
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: tp.fs(13),
                    fontWeight: FontWeight.bold,
                    color: tp.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_logs.isEmpty) return Center(child: Padding(padding: const EdgeInsets.all(32), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.history_toggle_off_rounded, size: 56, color: tp.textSecondary.withValues(alpha: 0.35)), const SizedBox(height: 16), Text('No activity in the last 30 days', style: TextStyle(fontSize: tp.fs(15), fontWeight: FontWeight.w600, color: tp.textPrimary)), const SizedBox(height: 8), Text('Medicine logs will appear here once the patient starts taking their doses.', textAlign: TextAlign.center, style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary))])));
    
    // Analyze patterns
    final patterns = _analyzePatterns();
    
    // Group logs by month
    final Map<String, List<Map<String, dynamic>>> groupedByMonth = {};
    for (final log in _logs) {
      try {
        final takenAt = DateTime.parse(log['taken_at'] as String).toLocal();
        final monthKey = DateFormat('MMMM yyyy').format(takenAt);
        groupedByMonth.putIfAbsent(monthKey, () => []);
        groupedByMonth[monthKey]!.add(log);
      } catch (_) {
        // If parsing fails, use a default group
        groupedByMonth.putIfAbsent('Unknown', () => []);
        groupedByMonth['Unknown']!.add(log);
      }
    }
    
    // Sort months (most recent first)
    final sortedMonths = groupedByMonth.keys.toList()..sort((a, b) {
      try {
        if (a == 'Unknown' || b == 'Unknown') return a == 'Unknown' ? 1 : -1;
        final dateA = DateFormat('MMMM yyyy').parse(a);
        final dateB = DateFormat('MMMM yyyy').parse(b);
        return dateB.compareTo(dateA);
      } catch (_) {
        return 0;
      }
    });
    
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: sortedMonths.length + (patterns['hasPatterns'] == true ? 1 : 0),
        itemBuilder: (_, index) {
          // Show pattern detection card first
          if (patterns['hasPatterns'] == true && index == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _buildPatternDetectionCard(tp, patterns),
            );
          }
          
          final monthIndex = patterns['hasPatterns'] == true ? index - 1 : index;
          final monthKey = sortedMonths[monthIndex];
          final monthLogs = groupedByMonth[monthKey]!;
          
          // Sort logs within month by date (most recent first)
          monthLogs.sort((a, b) {
            try {
              final dateA = DateTime.parse(a['taken_at'] as String);
              final dateB = DateTime.parse(b['taken_at'] as String);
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
                                  '${monthLogs.length} ${monthLogs.length == 1 ? 'entry' : 'entries'}',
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
                              '${monthLogs.length}',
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
              // Logs for this month
              ...monthLogs.asMap().entries.map((entry) {
                final i = entry.key;
                final log = entry.value;
                final isTaken = (log['status'] as String? ?? '') == 'taken';
                final c = isTaken ? const Color(0xFF1B5E20) : const Color(0xFFB71C1C);
                String timeLabel = '';
                String dateLabel = '';
                try {
                  final takenAt = DateTime.parse(log['taken_at'] as String).toLocal();
                  timeLabel = DateFormat('h:mm a').format(takenAt);
                  dateLabel = DateFormat('MMM d, yyyy').format(takenAt);
                } catch (_) {
                  timeLabel = log['date'] as String? ?? '';
                  dateLabel = log['date'] as String? ?? '';
                }
                
                return Padding(
                  padding: EdgeInsets.only(bottom: i == monthLogs.length - 1 ? 0 : 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: c.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: c.withValues(alpha: 0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    log['medicine_name'] as String? ?? '',
                                    style: TextStyle(
                                      fontSize: tp.fs(13),
                                      fontWeight: FontWeight.w600,
                                      color: tp.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    log['dosage'] ?? '',
                                    style: TextStyle(
                                      fontSize: tp.fs(11),
                                      color: tp.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: c.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                isTaken ? 'Taken' : 'Missed',
                                style: TextStyle(
                                  fontSize: tp.fs(10),
                                  color: c,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.calendar_today_rounded, size: 11, color: c.withValues(alpha: 0.7)),
                            const SizedBox(width: 4),
                            Text(
                              dateLabel,
                              style: TextStyle(
                                fontSize: tp.fs(10),
                                color: c.withValues(alpha: 0.8),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Icon(Icons.access_time_rounded, size: 11, color: c.withValues(alpha: 0.7)),
                            const SizedBox(width: 4),
                            Text(
                              timeLabel,
                              style: TextStyle(
                                fontSize: tp.fs(10),
                                color: c.withValues(alpha: 0.8),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}

class _PatientAlertsTab extends StatefulWidget {
  final String patientEmail;
  final String patientName;
  const _PatientAlertsTab({required this.patientEmail, required this.patientName});
  @override
  State<_PatientAlertsTab> createState() => _PatientAlertsTabState();
}

class _PatientAlertsTabState extends State<_PatientAlertsTab> {
  List<_GuardianAlert> _alerts = [];
  List<Map<String, dynamic>> _activityFeed = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final meds = await _loadPatientMeds(widget.patientEmail);
    final logs = await _loadPatientLogs(widget.patientEmail, days: 1);
    final now = DateTime.now();
    final nowMins = now.hour * 60 + now.minute;
    final since24h = now.subtract(const Duration(hours: 24)).toIso8601String();
    final List<_GuardianAlert> alerts = [];
    List<Map<String, dynamic>> activity = [];

    // Fetch activity feed for this patient
    try {
      final rows = await supabase
          .from('patient_alarm_actions')
          .select()
          .eq('patient_email', widget.patientEmail.toLowerCase())
          .gte('acted_at', since24h)
          .order('acted_at', ascending: false);
      activity = List<Map<String, dynamic>>.from(rows as List);
    } catch (_) {}

    // Build set of snoozed medicine names (not yet taken today)
    final snoozedMedNames = <String>{};
    for (final row in activity) {
      final action = row['action'] as String? ?? '';
      final medName = row['medicine_name'] as String? ?? '';
      if (action.startsWith('snoozed_')) snoozedMedNames.add(medName);
    }

    int missedToday = 0;
    for (final med in meds) {
      if (med['is_active'] != true) continue;
      final timeStr = med['time'] as String? ?? '';
      final medName = med['name'] as String? ?? '';
      final medMins = _GuardianDashboardScreenState._toMins(timeStr);
      final logged = logs.any((l) => l['medicine_name'] == medName && l['status'] == 'taken');
      final isSnoozed = snoozedMedNames.contains(medName);

      if (!logged && medMins < nowMins && (medMins - nowMins + 1440) % 1440 > 60) {
        if (isSnoozed) {
          alerts.add(_GuardianAlert(
            patientName: widget.patientName,
            message: '"$medName" snoozed, pending',
            severity: _AlertSeverity.medium,
            time: now,
          ));
        } else {
          missedToday++;
          final overdue = nowMins - medMins;
          if (overdue >= 30) alerts.add(_GuardianAlert(patientName: widget.patientName, message: '"$medName" not taken after ${overdue}min', severity: _AlertSeverity.high, time: now));
        }
      }
      final pillCount = med['pill_count'] as int? ?? 0;
      if (pillCount > 0 && pillCount <= 5) alerts.add(_GuardianAlert(patientName: widget.patientName, message: 'Low supply: "$medName" ($pillCount pills left)', severity: _AlertSeverity.medium, time: now));
    }
    if (missedToday >= 2) alerts.insert(0, _GuardianAlert(patientName: widget.patientName, message: 'Missed $missedToday dose${missedToday > 1 ? 's' : ''} today', severity: _AlertSeverity.high, time: now));
    if (mounted) setState(() { _alerts = alerts; _activityFeed = activity; _loading = false; });
  }

  Widget _buildActivityCard(ThemeProvider tp, Map<String, dynamic> item) {
    final action = item['action'] as String? ?? '';
    final medName = item['medicine_name'] as String? ?? '';
    final patientName = item['patient_name'] as String? ?? widget.patientName;
    final actedAt = DateTime.tryParse(item['acted_at'] as String? ?? '') ?? DateTime.now();
    final isTaken = action == 'taken';
    final isSnoozed = action.startsWith('snoozed_');

    String snoozeMinutes = '';
    if (isSnoozed) {
      final match = RegExp(r'snoozed_(\d+)m').firstMatch(action);
      snoozeMinutes = match?.group(1) ?? '';
    }

    String message;
    if (isTaken) {
      message = '$patientName has taken $medName.';
    } else if (isSnoozed && snoozeMinutes.isNotEmpty) {
      message = '$patientName snoozed $medName for $snoozeMinutes minute${snoozeMinutes == '1' ? '' : 's'}.';
    } else {
      message = item['detail'] as String? ?? '$patientName performed action on $medName.';
    }

    final color = isTaken ? const Color(0xFF1B5E20) : const Color(0xFFF57F17);
    final icon = isTaken ? Icons.check_circle_rounded : Icons.snooze_rounded;

    final diff = DateTime.now().difference(actedAt);
    String timeLabel;
    if (diff.inMinutes < 1) {
      timeLabel = 'Just now';
    } else if (diff.inMinutes < 60) {
      timeLabel = '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      timeLabel = '${diff.inHours}h ago';
    } else {
      timeLabel = DateFormat('MMM d, h:mm a').format(actedAt);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(children: [
        Container(
          width: 38, height: 38,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(message, style: TextStyle(fontSize: tp.fs(13.0), fontWeight: FontWeight.w600, color: tp.textPrimary, height: 1.4)),
          const SizedBox(height: 3),
          Row(children: [
            Icon(isTaken ? Icons.task_alt_rounded : Icons.pending_rounded, size: 11.0, color: color),
            const SizedBox(width: 4),
            Text(
              isTaken ? 'Completed  ·  $timeLabel' : 'Pending  ·  $timeLabel',
              style: TextStyle(fontSize: tp.fs(11.0), color: color, fontWeight: FontWeight.w500),
            ),
          ]),
        ])),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_alerts.isEmpty && _activityFeed.isEmpty) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.check_circle_outline_rounded, size: 48, color: const Color(0xFF1B5E20).withValues(alpha: 0.5)),
        const SizedBox(height: 10),
        Text('No alerts', style: TextStyle(color: tp.textSecondary)),
      ]));
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // -- Alerts section --
        if (_alerts.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              const Icon(Icons.warning_amber_rounded, size: 14, color: Color(0xFFB71C1C)),
              const SizedBox(width: 6),
              Text('ALERTS', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: const Color(0xFFB71C1C), letterSpacing: 0.8)),
            ]),
          ),
          ..._alerts.map((a) {
            final c = a.severity == _AlertSeverity.high ? const Color(0xFFB71C1C) : const Color(0xFFF57F17);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: c.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(16), border: Border.all(color: c.withValues(alpha: 0.3))),
              child: Row(children: [
                Container(width: 38, height: 38, decoration: BoxDecoration(color: c.withValues(alpha: 0.12), shape: BoxShape.circle), child: Icon(a.severity == _AlertSeverity.high ? Icons.error_rounded : Icons.warning_amber_rounded, color: c, size: 18)),
                const SizedBox(width: 12),
                Expanded(child: Text(a.message, style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w600, color: tp.textPrimary, height: 1.4))),
              ]),
            );
          }),
        ],
        // -- Activity feed section --
        if (_activityFeed.isNotEmpty) ...[
          if (_alerts.isNotEmpty) const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              const Icon(Icons.history_rounded, size: 14, color: Color(0xFF0288D1)),
              const SizedBox(width: 6),
              Text('RECENT ACTIVITY', style: TextStyle(fontSize: tp.fs(11), fontWeight: FontWeight.w700, color: const Color(0xFF0288D1), letterSpacing: 0.8)),
            ]),
          ),
          ..._activityFeed.map((item) => _buildActivityCard(tp, item)),
        ],
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// PATIENT PROFILE SHEET  -  shown when guardian taps "Details" on dashboard
// -----------------------------------------------------------------------------
class _PatientProfileSheet extends StatefulWidget {
  final String patientEmail;
  final String patientName;
  const _PatientProfileSheet({required this.patientEmail, required this.patientName});
  @override
  State<_PatientProfileSheet> createState() => _PatientProfileSheetState();
}

class _PatientProfileSheetState extends State<_PatientProfileSheet> {
  Map<String, dynamic>? _userData;
  bool _loading = true;
  Uint8List? _photoBytes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await supabase
          .from('users')
          .select()
          .eq('email', widget.patientEmail.toLowerCase())
          .limit(1);
      if (mounted) {
        setState(() {
        _userData = (rows as List).isNotEmpty ? Map<String, dynamic>.from(rows[0] as Map) : null;
        _loading = false;
      });
      }
      // Load profile photo
      final photoUrl = _userData?['photo_url'] as String? ?? '';
      if (photoUrl.isNotEmpty && mounted) {
        try {
          final folder = widget.patientEmail.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
          final bytes = await supabase.storage.from('avatars').download('$folder/avatar.jpg');
          if (mounted) setState(() => _photoBytes = bytes);
        } catch (_) {}
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tp = themeProvider;
    final u = _userData;
    final initials = widget.patientName.trim().split(' ')
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '').take(2).join();

    return Container(
      decoration: BoxDecoration(
        color: tp.isDark ? const Color(0xFF0A1628) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // Handle
        Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: tp.textSecondary.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 20),
        // Avatar + name
        Container(
          width: 72, height: 72,
          decoration: BoxDecoration(
            gradient: _photoBytes == null
                ? const LinearGradient(colors: [Color(0xFF0288D1), Color(0xFF00BCD4)])
                : null,
            shape: BoxShape.circle,
          ),
          child: ClipOval(
            child: _photoBytes != null
                ? Image.memory(_photoBytes!, fit: BoxFit.cover)
                : Center(child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 26))),
          ),
        ),
        const SizedBox(height: 10),
        Text(widget.patientName, style: TextStyle(fontSize: tp.fs(18), fontWeight: FontWeight.bold, color: tp.textPrimary)),
        Text(widget.patientEmail, style: TextStyle(fontSize: tp.fs(12), color: tp.textSecondary)),
        const SizedBox(height: 20),
        if (_loading)
          const Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())
        else if (u == null)
          Text('Could not load patient info.', style: TextStyle(color: tp.textSecondary))
        else
          Flexible(
            child: SingleChildScrollView(
              child: Column(children: [
                // Personal info
                _sheetInfoRow(tp, Icons.cake_outlined, 'DATE OF BIRTH', u['dob'] ?? ''),
                _sheetInfoRow(tp, Icons.wc_outlined, 'GENDER', u['gender'] ?? ''),
                _sheetInfoRow(tp, Icons.phone_outlined, 'PHONE', u['phone'] ?? ''),
                Divider(color: tp.glassBorder, height: 20),
                // Health info
                Row(children: [
                  Text('Health Information', style: TextStyle(fontSize: tp.fs(12), fontWeight: FontWeight.w700, color: tp.sectionLabel)),
                ]),
                const SizedBox(height: 8),
                _sheetInfoRow(tp, Icons.monitor_weight_outlined, 'WEIGHT', u['weight'] ?? ''),
                _sheetInfoRow(tp, Icons.height_rounded, 'HEIGHT', u['height'] ?? ''),
                _sheetInfoRow(tp, Icons.bloodtype_outlined, 'BLOOD TYPE', u['blood_type'] ?? ''),
                _sheetInfoRow(tp, Icons.warning_amber_rounded, 'ALLERGIES', u['allergies'] ?? ''),
                Divider(color: tp.glassBorder, height: 20),
                // Emergency contact
                Row(children: [
                  Text('Emergency Contact', style: TextStyle(fontSize: tp.fs(12), fontWeight: FontWeight.w700, color: tp.sectionLabel)),
                ]),
                const SizedBox(height: 8),
                _sheetInfoRow(tp, Icons.person_pin_rounded, 'CONTACT', u['emergency_name'] ?? ''),
                _sheetInfoRow(tp, Icons.people_alt_outlined, 'RELATIONSHIP', u['emergency_relationship'] ?? ''),
                _sheetInfoRow(tp, Icons.phone_outlined, 'PHONE', u['emergency_phone'] ?? ''),
              ]),
            ),
          ),
      ]),
    );
  }

  Widget _sheetInfoRow(ThemeProvider tp, IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Icon(icon, size: 16, color: tp.iconColor),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(fontSize: tp.fs(10), color: tp.textSecondary, fontWeight: FontWeight.w500, letterSpacing: 0.4)),
          Text(value.isNotEmpty ? value : ' - ', style: TextStyle(fontSize: tp.fs(13), color: tp.textPrimary, fontWeight: FontWeight.w600)),
        ])),
      ]),
    );
  }
}

// -----------------------------------------------------------------------------
// GUARDIAN PATIENTS CARD  -  used in ProfileScreen for Guardian/Family role
// -----------------------------------------------------------------------------
class _GuardianPatientsCard extends StatefulWidget {
  final ThemeProvider tp;
  const _GuardianPatientsCard({required this.tp});
  @override
  State<_GuardianPatientsCard> createState() => _GuardianPatientsCardState();
}

class _GuardianPatientsCardState extends State<_GuardianPatientsCard> {
  List<Map<String, dynamic>> _patients = [];
  Map<String, String?> _patientPhotos = {}; // email -> photo_url
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final p = await _loadGuardianPatients();
    // Load photos for all patients
    final photos = <String, String?>{};
    for (final patient in p) {
      final email = patient['patient_email'] as String;
      photos[email] = await _loadPatientPhoto(email);
    }
    if (mounted) setState(() { _patients = p; _patientPhotos = photos; _loading = false; });
  }

  Future<String?> _loadPatientPhoto(String email) async {
    try {
      final rows = await supabase.from('users').select('photo_url').eq('email', email.toLowerCase()).limit(1);
      if (rows.isNotEmpty) {
        return rows[0]['photo_url'] as String?;
      }
    } catch (_) {}
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final tp = widget.tp;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: tp.glassColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: tp.glassBorder, width: tp.glassBorderWidth),
          ),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 32, height: 32, decoration: BoxDecoration(color: Colors.teal.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(9)), child: const Icon(Icons.people_rounded, color: Colors.teal, size: 16)),
              const SizedBox(width: 10),
              Text('List of Patients', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.bold, color: tp.sectionLabel)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: Colors.teal.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(10)),
                child: Text('${_patients.length}', style: TextStyle(fontSize: tp.fs(11), color: Colors.teal, fontWeight: FontWeight.w700)),
              ),
            ]),
            if (_loading)
              const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Center(child: CircularProgressIndicator()))
            else if (_patients.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text('No patients connected yet.\nAsk a patient to share their link or QR code.', textAlign: TextAlign.center, style: TextStyle(fontSize: tp.fs(13), color: tp.textSecondary)),
              )
            else
              ...List.generate(_patients.length, (i) {
                final p = _patients[i];
                final name = p['patient_name'] as String? ?? p['patient_email'] as String? ?? '';
                final email = p['patient_email'] as String? ?? '';
                final photoUrl = _patientPhotos[email];
                final initials = name.trim().split(' ').map((w) => w.isNotEmpty ? w[0].toUpperCase() : '').take(2).join();
                final isLast = i == _patients.length - 1;
                return Column(children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(children: [
                      GestureDetector(
                        onTap: () {
                          if (photoUrl != null && photoUrl.isNotEmpty) {
                            _openImageViewer(context, url: photoUrl);
                          }
                        },
                        child: Container(
                          width: 38, height: 38,
                          decoration: BoxDecoration(
                            gradient: photoUrl == null || photoUrl.isEmpty
                                ? const LinearGradient(colors: [Color(0xFF0288D1), Color(0xFF00BCD4)])
                                : null,
                            shape: BoxShape.circle,
                          ),
                          child: ClipOval(
                            child: photoUrl != null && photoUrl.isNotEmpty
                                ? Image.network(
                                    photoUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Container(
                                      decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF0288D1), Color(0xFF00BCD4)])),
                                      child: Center(child: Text(initials.isNotEmpty ? initials : 'P', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14))),
                                    ),
                                  )
                                : Center(child: Text(initials.isNotEmpty ? initials : 'P', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14))),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(name, style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.w600, color: tp.textPrimary)),
                        Text(email, style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary), overflow: TextOverflow.ellipsis),
                      ])),
                      GestureDetector(
                        onTap: () => showModalBottomSheet(
                          context: context,
                          backgroundColor: Colors.transparent,
                          isScrollControlled: true,
                          builder: (_) => _PatientProfileSheet(patientEmail: email, patientName: name),
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: Colors.teal.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(8)),
                          child: Text('View', style: TextStyle(fontSize: tp.fs(11), color: Colors.teal, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ]),
                  ),
                  if (!isLast) Divider(height: 1, thickness: 0.5, color: tp.textSecondary.withValues(alpha: 0.12)),
                ]);
              }),
          ]),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// PROFILE CARD WIDGETS  -  extracted for reuse in ProfileScreen
// -----------------------------------------------------------------------------
class _ProfileHealthInfoCard extends StatelessWidget {
  final ThemeProvider tp;
  final UserAccount user;
  const _ProfileHealthInfoCard({required this.tp, required this.user});

  @override
  Widget build(BuildContext context) {
    // Delegate to the existing _HealthInfoSheet trigger via a card UI
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: tp.glassColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: tp.glassBorder, width: tp.glassBorderWidth),
          ),
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 14, 0, 10),
              child: Row(children: [
                Container(width: 32, height: 32, decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(9)), child: const Icon(Icons.favorite_rounded, color: Colors.redAccent, size: 16)),
                const SizedBox(width: 10),
                Text('Health Information', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.bold, color: tp.sectionLabel)),
                const Spacer(),
                GestureDetector(
                  onTap: () => showModalBottomSheet(context: context, backgroundColor: Colors.transparent, isScrollControlled: true, builder: (_) => _HealthInfoSheet(user: user, onSaved: () {})),
                  child: Container(width: 30, height: 30, decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(8)), child: Icon(Icons.edit_rounded, color: Colors.redAccent, size: 15)),
                ),
              ]),
            ),
            Divider(height: 1, thickness: 0.5, color: tp.textSecondary.withValues(alpha: 0.15)),
            _row(tp, Icons.monitor_weight_outlined, 'WEIGHT', user.weight),
            _row(tp, Icons.height_rounded, 'HEIGHT', user.height),
            _row(tp, Icons.bloodtype_outlined, 'BLOOD TYPE', user.bloodType),
            _row(tp, Icons.warning_amber_rounded, 'ALLERGIES', user.allergies, isLast: true),
          ]),
        ),
      ),
    );
  }

  Widget _row(ThemeProvider tp, IconData icon, String label, String value, {bool isLast = false}) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(children: [
          Container(width: 38, height: 38, decoration: BoxDecoration(color: Colors.blueAccent.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(11)), child: Icon(icon, color: tp.accentText, size: 18)),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary, fontWeight: FontWeight.w500, letterSpacing: 0.5)),
            const SizedBox(height: 2),
            Text(value.isNotEmpty ? value : ' - ', style: TextStyle(fontSize: tp.fs(15), color: tp.textPrimary, fontWeight: FontWeight.w600)),
          ])),
        ]),
      ),
      if (!isLast) Divider(height: 1, thickness: 0.5, color: tp.textSecondary.withValues(alpha: 0.15)),
    ]);
  }
}

class _ProfileEmergencyContactCard extends StatelessWidget {
  final ThemeProvider tp;
  final UserAccount user;
  final VoidCallback onEdit;
  const _ProfileEmergencyContactCard({required this.tp, required this.user, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: tp.glassColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: tp.glassBorder, width: tp.glassBorderWidth),
          ),
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 14, 0, 10),
              child: Row(children: [
                Container(width: 32, height: 32, decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(9)), child: const Icon(Icons.emergency_rounded, color: Colors.orange, size: 16)),
                const SizedBox(width: 10),
                Text('Emergency Contact', style: TextStyle(fontSize: tp.fs(13), fontWeight: FontWeight.bold, color: tp.sectionLabel)),
                const Spacer(),
                GestureDetector(onTap: onEdit, child: Container(width: 30, height: 30, decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(8)), child: Icon(Icons.edit_rounded, color: Colors.orange, size: 15))),
              ]),
            ),
            Divider(height: 1, thickness: 0.5, color: tp.textSecondary.withValues(alpha: 0.15)),
            _row(tp, Icons.person_pin_rounded, 'CONTACT PERSON', user.emergencyName),
            _row(tp, Icons.people_alt_outlined, 'RELATIONSHIP', user.emergencyRelationship),
            _row(tp, Icons.phone_outlined, 'PHONE NUMBER', user.emergencyPhone, isLast: true),
          ]),
        ),
      ),
    );
  }

  Widget _row(ThemeProvider tp, IconData icon, String label, String value, {bool isLast = false}) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(children: [
          Container(width: 38, height: 38, decoration: BoxDecoration(color: Colors.blueAccent.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(11)), child: Icon(icon, color: tp.accentText, size: 18)),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(fontSize: tp.fs(11), color: tp.textSecondary, fontWeight: FontWeight.w500, letterSpacing: 0.5)),
            const SizedBox(height: 2),
            Text(value.isNotEmpty ? value : ' - ', style: TextStyle(fontSize: tp.fs(15), color: tp.textPrimary, fontWeight: FontWeight.w600)),
          ])),
        ]),
      ),
      if (!isLast) Divider(height: 1, thickness: 0.5, color: tp.textSecondary.withValues(alpha: 0.15)),
    ]);
  }
}

// -----------------------------------------------------------------------------
// GUARDIAN ADD MEDICINE SCREEN  -  wraps MedicineFormScreen for a patient
// -----------------------------------------------------------------------------
class _GuardianAddMedScreen extends StatelessWidget {
  final String patientEmail;
  final String patientName;
  const _GuardianAddMedScreen({required this.patientEmail, required this.patientName});

  @override
  Widget build(BuildContext context) {
    // We use MedicineFormScreen but override the save to use patientEmail
    return _GuardianMedFormWrapper(patientEmail: patientEmail, patientName: patientName);
  }
}

class _GuardianMedFormWrapper extends StatefulWidget {
  final String patientEmail;
  final String patientName;
  const _GuardianMedFormWrapper({required this.patientEmail, required this.patientName});
  @override
  State<_GuardianMedFormWrapper> createState() => _GuardianMedFormWrapperState();
}

class _GuardianMedFormWrapperState extends State<_GuardianMedFormWrapper> {
  // We create a temporary Medicine and use MedicineFormScreen
  // After save, we update user_email to the patient's email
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
        title: Text('Add for ${widget.patientName.split(' ').first}',
            style: TextStyle(color: tp.textPrimary, fontWeight: FontWeight.bold, fontSize: tp.fs(17))),
      ),
      body: Stack(children: [
        Positioned.fill(child: _buildBackground()),
        // Temporarily set currentUser email context so MedicineFormScreen saves to patient
        _PatchedMedicineForm(patientEmail: widget.patientEmail),
      ]),
    );
  }
}

// Wraps MedicineFormScreen and patches the saved medicine's user_email to the patient
class _PatchedMedicineForm extends StatelessWidget {
  final String patientEmail;
  const _PatchedMedicineForm({required this.patientEmail});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: MedicineFormScreen(
        patientEmailOverride: patientEmail,
      ),
    );
  }
}
