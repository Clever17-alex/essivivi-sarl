import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../services/api_service.dart';
import '../services/offline_db.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_widgets.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _me;
  int _pending = 0;
  bool _loading = true;
  bool _gpsAuto = true;
  bool _syncAuto = true;
  bool _show2faSetup = false;
  String? _qrBase64;
  final _codeCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final me = await ApiService.getAgentMe();
      final p = await OfflineDb.pendingCount();
      setState(() {
        _me = me;
        _pending = p;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _start2FA() async {
    try {
      final res = await ApiService.setup2FA();
      setState(() {
        _qrBase64 = res['qr_code_base64']?.toString();
        _show2faSetup = true;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Erreur 2FA : $e')));
    }
  }

  Future<void> _confirm2FA() async {
    try {
      await ApiService.verifySetup2FA(_codeCtrl.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          backgroundColor: AppColors.emeraldAccent,
          content: Text('2FA activée !')));
      setState(() {
        _show2faSetup = false;
        _qrBase64 = null;
      });
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: const Text('Code invalide')));
    }
  }

  Future<void> _logout() async {
    await ApiService.clearToken();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final nom = _me?['nom'] ?? 'Agent';
    final matricule = _me?['matricule'] ?? 'AG-000';
    final zone = _me?['zone_affectee'] ?? 'Tokoin';
    final twofa = _me?['twofa_enabled'] == true;
    final initials =
        nom.split(' ').take(2).map((e) => e[0]).join().toUpperCase();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.indigoDeep))
          : ListView(
              padding: EdgeInsets.zero,
              children: [
                Container(
                  color: AppColors.surface,
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppColors.indigoDeep,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.center,
                        child: Text(initials,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 18)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(nom,
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.w800)),
                            Text(matricule,
                                style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 12,
                                    color: AppColors.indigoDeep)),
                            Text('Zone affectée : $zone',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.onSurfaceVariant)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn(duration: 350.ms),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      // 2FA card
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: AppTheme.cardDecoration(),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                  color: AppColors.secondaryContainer,
                                  borderRadius: BorderRadius.circular(12)),
                              child: const Icon(Icons.verified_user_outlined,
                                  color: AppColors.onSecondaryContainer),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Double authentification',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14)),
                                  Text('Google Authenticator',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.onSurfaceVariant)),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: twofa ? null : _start2FA,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: twofa
                                      ? AppColors.secondaryContainer
                                      : AppColors.tertiaryContainer,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  twofa ? '2FA Actif' : 'Activer 2FA',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: twofa
                                        ? AppColors.onSecondaryContainer
                                        : AppColors.onTertiaryContainer,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.08),

                      if (_show2faSetup && _qrBase64 != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: AppTheme.cardDecoration(),
                          child: Column(
                            children: [
                              Image.memory(
                                  base64Decode(_qrBase64!.split(',').last),
                                  height: 160),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _codeCtrl,
                                keyboardType: TextInputType.number,
                                maxLength: 6,
                                textAlign: TextAlign.center,
                                decoration: const InputDecoration(
                                    hintText: 'Code 6 chiffres'),
                              ),
                              const SizedBox(height: 8),
                              ElevatedButton(
                                onPressed: _confirm2FA,
                                child: const Text('Activer'),
                              ),
                            ],
                          ),
                        ).animate().fadeIn().scale(),
                      ],

                      const SizedBox(height: 12),

                      // Sync summary
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: AppTheme.cardDecoration(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Résumé de synchronisation',
                                style: TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 15)),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceLow,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                          color: AppColors.outlineVariant),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('$_pending',
                                            style: const TextStyle(
                                                fontSize: 20,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.amberWarning)),
                                        const Text('En attente d’envoi',
                                            style: TextStyle(
                                                fontSize: 12,
                                                color: AppColors
                                                    .onSurfaceVariant)),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceLow,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                          color: AppColors.outlineVariant),
                                    ),
                                    child: const Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('OK',
                                            style: TextStyle(
                                                fontSize: 20,
                                                fontWeight: FontWeight.w800,
                                                color:
                                                    AppColors.emeraldAccent)),
                                        Text('Synchronisés',
                                            style: TextStyle(
                                                fontSize: 12,
                                                color: AppColors
                                                    .onSurfaceVariant)),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ).animate().fadeIn(delay: 180.ms).slideY(begin: 0.08),

                      const SizedBox(height: 12),

                      // Paramètres
                      Container(
                        decoration: AppTheme.cardDecoration(),
                        child: Column(
                          children: [
                            SwitchListTile(
                              title: const Text('Capture GPS automatique',
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600)),
                              subtitle: const Text(
                                  'Enregistrer la position à chaque dépôt',
                                  style: TextStyle(fontSize: 12)),
                              value: _gpsAuto,
                              activeThumbColor: AppColors.emeraldAccent,
                              onChanged: (v) => setState(() => _gpsAuto = v),
                            ),
                            const Divider(height: 1),
                            SwitchListTile(
                              title: const Text('Sync auto réseau',
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600)),
                              subtitle: const Text(
                                  'Envoyer dès que le réseau revient',
                                  style: TextStyle(fontSize: 12)),
                              value: _syncAuto,
                              activeThumbColor: AppColors.emeraldAccent,
                              onChanged: (v) => setState(() => _syncAuto = v),
                            ),
                          ],
                        ),
                      ).animate().fadeIn(delay: 240.ms).slideY(begin: 0.08),

                      const SizedBox(height: 16),

                      PressableScale(
                        onTap: _logout,
                        child: Container(
                          height: 50,
                          decoration: BoxDecoration(
                            color: AppColors.errorContainer,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          alignment: Alignment.center,
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.logout_rounded,
                                  color: AppColors.onErrorContainer),
                              SizedBox(width: 8),
                              Text('Déconnexion',
                                  style: TextStyle(
                                      color: AppColors.onErrorContainer,
                                      fontWeight: FontWeight.w700)),
                            ],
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
