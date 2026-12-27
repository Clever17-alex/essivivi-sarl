import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/api_service.dart';
import '../services/offline_db.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_widgets.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<dynamic> _depots = [];
  List<Map<String, dynamic>> _pending = [];
  bool _loading = true;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final depots = await ApiService.getDepots();
      final pend = await OfflineDb.getPendingDepots();
      setState(() {
        _depots = depots;
        _pending = pend;
      });
    } catch (_) {
      final pend = await OfflineDb.getPendingDepots();
      setState(() => _pending = pend);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _syncNow() async {
    if (_pending.isEmpty) return;
    setState(() => _syncing = true);
    try {
      final parsed = _pending
          .map((r) => Map<String, dynamic>.from(jsonDecode(r['payload_json'] as String)))
          .toList();
      final res = await ApiService.syncDepots(parsed);
      final results = res['resultats'] as List<dynamic>;
      for (final r in results) {
        if (r['status'] == 'ok') {
          await OfflineDb.deleteByUuid(r['uuid_mobile'].toString());
        }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: AppColors.emeraldAccent, content: Text('${results.length} dépôt(s) synchronisé(s) !')),
      );
      await _load();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: AppColors.amberWarning, content: Text('Toujours hors-ligne : réessayez plus tard.')),
      );
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Historique & Sync', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _pending.isEmpty ? AppColors.secondaryContainer : AppColors.tertiaryContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _pending.isEmpty ? 'Tout est sync' : '${_pending.length} en attente',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _pending.isEmpty ? AppColors.onSecondaryContainer : AppColors.onTertiaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                PressableScale(
                  onTap: _syncing || _pending.isEmpty ? null : _syncNow,
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.indigoDeep,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: _syncing
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.sync_rounded, color: Colors.white, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                _pending.isEmpty ? 'Tout est synchronisé' : 'Synchroniser maintenant (${_pending.length})',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.indigoDeep))
                : RefreshIndicator(
                    onRefresh: _load,
                    color: AppColors.indigoDeep,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        ..._pending.asMap().entries.map((entry) {
                          final i = entry.key;
                          final p = entry.value;
                          final payload = jsonDecode(p['payload_json'] as String) as Map<String, dynamic>;
                          final lignes = payload['lignes'] as List<dynamic>? ?? [];
                          final montant = lignes.fold<double>(0, (s, l) => s + ((l['quantite'] as num?)?.toDouble() ?? 0));
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: AppTheme.cardDecoration(borderColor: AppColors.amberWarning),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('DEP-LOCAL-${p['id']}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12, color: AppColors.indigoDeep)),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(color: AppColors.tertiaryContainer, borderRadius: BorderRadius.circular(999)),
                                      child: const Text('En attente de sync', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.onTertiaryContainer)),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text('Client #${payload['client_id']} · Point #${payload['point_vente_id']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                                const SizedBox(height: 6),
                                Text('${lignes.length} ligne(s) de boissons', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                              ],
                            ),
                          ).animate().fadeIn(delay: (i * 80).ms).slideX(begin: 0.06);
                        }),
                        ..._depots.asMap().entries.map((entry) {
                          final i = entry.key;
                          final d = entry.value as Map<String, dynamic>;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: AppTheme.cardDecoration(),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('DEP-2026-${d['id'].toString().padLeft(3, '0')}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12, color: AppColors.outline)),
                                          const SizedBox(height: 2),
                                          Text(d['point_vente'] ?? d['client'] ?? 'Dépôt', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                          Text('${d['quantite_totale']} unités', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text('${d['montant_total']} FCFA', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                          decoration: BoxDecoration(color: AppColors.secondaryContainer, borderRadius: BorderRadius.circular(999)),
                                          child: const Text('Synchronisé', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.onSecondaryContainer)),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ).animate().fadeIn(delay: (i * 70).ms).slideY(begin: 0.06);
                        }),
                        if (_pending.isEmpty && _depots.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(32),
                            child: Center(child: Text('Aucun dépôt pour le moment.', style: TextStyle(color: AppColors.onSurfaceVariant))),
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
