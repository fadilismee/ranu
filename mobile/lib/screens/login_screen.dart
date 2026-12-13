import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import '../data/curriculum_bank.dart';
import '../services/api_service.dart';
import '../theme/smart_learn_theme.dart';
import '../widgets/social_brand_logos.dart';
import 'safe_space_screen.dart';

class LoginScreen extends StatefulWidget {
  final void Function({int initialTab, bool needsOnboarding}) onAuthenticated;

  const LoginScreen({super.key, required this.onAuthenticated});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String _authErrorMessage(Object error) {
    if (error is http.ClientException || error is TimeoutException) {
      return 'Tidak dapat terhubung ke server Ranu. Periksa koneksi atau coba lagi sebentar.';
    }
    return error.toString().replaceFirst('Exception: ', '');
  }

  bool _isRegister = false;
  bool _obscurePassword = true;
  bool _loading = false;
  String? _error;
  Map<String, bool> _socialProviders = const {'google': false, 'discord': false, 'github': false};

  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    OpenSipilApi.socialProviders().then((providers) {
      if (mounted) setState(() => _socialProviders = providers);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final username = _usernameCtrl.text.trim();
    final password = _passwordCtrl.text;
    if (username.length < 3 || password.length < 6) {
      setState(() => _error = 'Username min. 3 karakter dan kata sandi min. 6 karakter.');
      return;
    }
    if (_isRegister && _nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Nama lengkap wajib diisi.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      Map<String, dynamic> res;
      if (_isRegister) {
        final region = CurriculumBank.indonesiaRegions.first;
        res = await OpenSipilApi.register(
          username: username,
          password: password,
          displayName: _nameCtrl.text.trim(),
          educationLevel: 'SMP',
          majorTrack: 'Umum',
          city: region.city,
          nearestBem: region.bem,
        );
      } else {
        res = await OpenSipilApi.login(username: username, password: password);
      }
      if (mounted) {
        widget.onAuthenticated(
          initialTab: 0,
          needsOnboarding: res['needsOnboarding'] == true || _isRegister,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = _authErrorMessage(e));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _socialLogin(String provider) async {
    setState(() { _loading = true; _error = null; });
    try {
      final result = await OpenSipilApi.loginWithSocial(provider);
      if (mounted) widget.onAuthenticated(needsOnboarding: result['needsOnboarding'] == true);
    } catch (error) {
      if (mounted) setState(() => _error = _authErrorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openServerConfigDialog() {
    final urlCtrl = TextEditingController(text: OpenSipilApi.baseUrl);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Pengaturan Server API',
          style: TextStyle(color: SLColors.navy, fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: TextField(
          controller: urlCtrl,
          keyboardType: TextInputType.url,
          decoration: SLInput.soft(label: 'Alamat Server API', hint: OpenSipilApi.productionBaseUrl),
        ),
        actions: [
          TextButton(
            onPressed: () {
              OpenSipilApi.setCustomBaseUrl(null);
              Navigator.pop(ctx);
            },
            child: const Text('Reset Default'),
          ),
          ElevatedButton(
            onPressed: () {
              OpenSipilApi.setCustomBaseUrl(urlCtrl.text);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: SLColors.navy, foregroundColor: Colors.white),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SmartLearnStage(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          28 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Official RANU Brand Bar (long press opens QA server config)
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onLongPress: _openServerConfigDialog,
                    child: const Row(
                      children: [
                        RanuLogoMark(size: 36),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Ranu',
                                style: TextStyle(
                                  color: SLColors.navy,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 18,
                                  height: 1.0,
                                ),
                              ),
                              Text(
                                'Belajar · Berteman · Aman Bersama',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: SLColors.textMuted,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 10.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // RANU Characters Hero Banner
            Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 10, 14),
              decoration: BoxDecoration(
                color: SLColors.iceBlue,
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Mulai Tumbuh\nBersama Ranu',
                          style: TextStyle(
                            color: SLColors.navy,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            height: 1.15,
                            letterSpacing: -0.4,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Materi SD–Kuliah, AI Vision, Mind Map PDF, komunitas belajar, dan ruang aman.',
                          style: TextStyle(
                            color: SLColors.textMuted,
                            fontSize: 12,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 6),
                  CharacterArt(assetPath: 'assets/images/ranu.png', size: 104),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Masuk / Daftar Toggle
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: SLColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _isRegister = false;
                        _error = null;
                      }),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: !_isRegister ? SLColors.skyBlueDeep : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Masuk Akun',
                          style: TextStyle(
                            color: !_isRegister ? Colors.white : SLColors.textMuted,
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _isRegister = true;
                        _error = null;
                      }),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: _isRegister ? SLColors.skyBlueDeep : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Daftar Baru',
                          style: TextStyle(
                            color: _isRegister ? Colors.white : SLColors.textMuted,
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Auth Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: SLColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_isRegister) ...[
                    TextField(
                      controller: _nameCtrl,
                      textInputAction: TextInputAction.next,
                      decoration: SLInput.soft(
                        label: 'Nama Lengkap',
                        hint: 'Misal: Nadia Putri',
                        icon: Icons.badge_rounded,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _usernameCtrl,
                    textInputAction: TextInputAction.next,
                    decoration: SLInput.soft(
                      label: 'Email atau Username',
                      hint: 'Misal: nadia@gmail.com',
                      icon: Icons.person_outline_rounded,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passwordCtrl,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    decoration: SLInput.soft(
                      label: 'Kata Sandi',
                      hint: 'Minimal 6 karakter',
                      icon: Icons.lock_outline_rounded,
                      suffix: IconButton(
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        tooltip: _obscurePassword ? 'Tampilkan kata sandi' : 'Sembunyikan kata sandi',
                        icon: Icon(
                          _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          color: SLColors.textMuted,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: SLColors.blush, borderRadius: BorderRadius.circular(12)),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded, color: SLColors.danger, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _error!,
                              style: const TextStyle(color: SLColors.danger, fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SLColors.skyBlueDeep,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: _loading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                            )
                          : Text(
                              _isRegister ? 'Lanjut Pilih Kelas & Belajar' : 'Masuk Sekarang',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                            ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: const [
                Expanded(child: Divider(color: SLColors.border, height: 1)),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    'atau masuk cepat',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: SLColors.textMuted,
                    ),
                  ),
                ),
                Expanded(child: Divider(color: SLColors.border, height: 1)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final item in const [
                  ('google', 'Google', 'Masuk dengan Google'),
                  ('discord', 'Discord', 'Masuk dengan Discord'),
                  ('github', 'GitHub', 'Masuk dengan GitHub'),
                ]) ...[
                  if (item.$1 != 'google') const SizedBox(width: 8),
                  Expanded(
                    child: Tooltip(
                      message: _socialProviders[item.$1] == true
                          ? item.$3
                          : '${item.$3} (belum diatur di server)',
                      child: SizedBox(
                        height: 46,
                        child: OutlinedButton(
                          onPressed: _loading || _socialProviders[item.$1] != true
                              ? null
                              : () => _socialLogin(item.$1),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: SLColors.navy,
                            disabledForegroundColor: SLColors.textMuted,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            side: const BorderSide(color: SLColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Opacity(
                            opacity: _socialProviders[item.$1] == true ? 1.0 : 0.45,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SocialBrandLogo(provider: item.$1, size: 17),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    item.$2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            if (!_socialProviders.values.any((enabled) => enabled))
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'Login Google, Discord, dan GitHub aktif setelah OAuth diatur di server.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: SLColors.textMuted),
                ),
              ),

            // Emergency Safe Space link (Garda & Safa)
            InkWell(
              onTap: _loading
                  ? null
                  : () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (routeContext) => Scaffold(
                            body: SafeArea(
                              child: SafeSpaceScreen(
                                profile: null,
                                onQuickExitToStudy: () => Navigator.of(routeContext).pop(),
                              ),
                            ),
                          ),
                        ),
                      ),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: SLColors.cream,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: SLColors.border),
                ),
                child: const Row(
                  children: [
                    CharacterArt(assetPath: 'assets/images/garda.png', size: 42),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Butuh Bantuan Darurat / Lapor?',
                            style: TextStyle(color: SLColors.navy, fontWeight: FontWeight.w800, fontSize: 13),
                          ),
                          Text(
                            'Buka Ruang Aman Ranu bersama Garda & Safa',
                            style: TextStyle(color: SLColors.textMuted, fontWeight: FontWeight.w600, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.arrow_forward_ios_rounded, size: 15, color: SLColors.skyBlueDeep),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
