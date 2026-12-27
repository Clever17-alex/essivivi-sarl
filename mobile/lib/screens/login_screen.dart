import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_widgets.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController(text: 'agent@essivivi.com');
  final _pwdCtrl = TextEditingController(text: 'agent123');
  final _codeCtrl = TextEditingController();

  bool _loading = false;
  bool _step2 = false;
  bool _showPwd = false;
  String? _twofaToken;
  String? _error;

  Future<void> _submitStep1() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiService.login(_emailCtrl.text.trim(), _pwdCtrl.text);
      if (res['requires_2fa'] == true) {
        setState(() {
          _twofaToken = res['twofa_token']?.toString();
          _step2 = true;
        });
      } else {
        await ApiService.saveToken(res['access_token'].toString());
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 450),
            pageBuilder: (_, a, __) => FadeTransition(opacity: a, child: const HomeScreen()),
          ),
        );
      }
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitStep2() async {
    final code = _codeCtrl.text.trim();
    if (code.length != 6) {
      setState(() => _error = 'Entrez les 6 chiffres du code TOTP');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiService.verify2FA(_twofaToken!, code);
      await ApiService.saveToken(res['access_token'].toString());
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 450),
          pageBuilder: (_, a, __) => FadeTransition(opacity: a, child: const HomeScreen()),
        ),
      );
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
          child: Column(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: AppColors.indigoDeep,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.indigoDeep.withValues(alpha: 0.25),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(Icons.local_bar_rounded, color: Colors.white, size: 30),
              ).animate().scale(duration: 450.ms, curve: Curves.easeOutBack),
              const SizedBox(height: 14),
              const Text(
                'ESSIVIVI-Sarl',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.indigoDeep),
              ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.2),
              const SizedBox(height: 4),
              const Text(
                'Application Agent Commercial',
                style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
              ).animate().fadeIn(delay: 160.ms),
              const SizedBox(height: 24),

              // Step switcher animé
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                child: Row(
                  children: [
                    _tabBtn('1. Connexion', !_step2, () => setState(() => _step2 = false)),
                    _tabBtn('2. Code 2FA', _step2, () => setState(() => _step2 = true)),
                  ],
                ),
              ).animate().fadeIn(delay: 220.ms).slideY(begin: 0.15),
              const SizedBox(height: 16),

              AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(begin: const Offset(0.06, 0), end: Offset.zero).animate(anim),
                    child: child,
                  ),
                ),
                child: _step2 ? _buildStep2() : _buildStep1(),
              ),

              const SizedBox(height: 24),
              const Text(
                'Mode hors-ligne supporté après authentification',
                style: TextStyle(fontSize: 12, color: AppColors.outline),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabBtn(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: active
                ? [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 6, offset: const Offset(0, 2))]
                : [],
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: active ? AppColors.indigoDeep : AppColors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep1() {
    return Container(
      key: const ValueKey('step1'),
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Espace Agent', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text(
            'Connectez-vous pour démarrer votre tournée.',
            style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 18),
          if (_error != null) _errorBanner(),
          const Text('Email professionnel', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.mail_outline_rounded, color: AppColors.outline),
            ),
          ),
          const SizedBox(height: 14),
          const Text('Mot de passe', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextField(
            controller: _pwdCtrl,
            obscureText: !_showPwd,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.lock_outline_rounded, color: AppColors.outline),
              suffixIcon: IconButton(
                icon: Icon(_showPwd ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: AppColors.outline),
                onPressed: () => setState(() => _showPwd = !_showPwd),
              ),
            ),
          ),
          const SizedBox(height: 20),
          PressableScale(
            onTap: _loading ? null : _submitStep1,
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.indigoDeep,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.indigoDeep.withValues(alpha: 0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: _loading
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Se connecter', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 20),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2() {
    return Container(
      key: const ValueKey('step2'),
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Vérification 2FA', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text(
            'Entrez le code temporaire Google Authenticator.',
            style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.secondaryContainer.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.secondaryContainer),
            ),
            child: const Row(
              children: [
                Icon(Icons.shield_outlined, color: AppColors.onSecondaryContainer),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Google Authenticator', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.onSecondaryContainer)),
                      Text('Saisissez le code TOTP à 6 chiffres', style: TextStyle(fontSize: 12, color: AppColors.onSecondaryContainer)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_error != null) _errorBanner(),
          TextField(
            controller: _codeCtrl,
            keyboardType: TextInputType.number,
            maxLength: 6,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 8),
            decoration: const InputDecoration(counterText: '', hintText: '000000'),
          ),
          const SizedBox(height: 14),
          PressableScale(
            onTap: _loading ? null : _submitStep2,
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.indigoDeep,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: _loading
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text('Vérifier le code', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => setState(() {
              _step2 = false;
              _error = null;
            }),
            child: const Text('Retour à la connexion', style: TextStyle(color: AppColors.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }

  Widget _errorBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.errorContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(_error!, style: const TextStyle(color: AppColors.onErrorContainer, fontSize: 13)),
    ).animate().shake(hz: 3, duration: 350.ms);
  }
}
