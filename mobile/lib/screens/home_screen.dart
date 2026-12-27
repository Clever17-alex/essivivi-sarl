import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

import '../services/api_service.dart';
import '../services/offline_db.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_widgets.dart';
import 'clients_screen.dart';
import 'history_screen.dart';
import 'new_depot_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _agent;
  int _pendingCount = 0;
  int _tabIndex = 0;
  bool _loading = true;
  bool _isOnline = true;
  bool _syncing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final me = await ApiService.getAgentMe();
      final pending = await OfflineDb.pendingCount();
      setState(() {
        _agent = me;
        _pendingCount = pending;
        _isOnline = true;
      });
    } catch (e) {
      final pending = await OfflineDb.pendingCount();
      setState(() {
        _pendingCount = pending;
        _isOnline = false;
        if (_agent == null)
          _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _syncPending() async {
    setState(() => _syncing = true);
    try {
      final rows = await OfflineDb.getPendingDepots();
      if (rows.isEmpty) {
        if (mounted) setState(() => _syncing = false);
        return;
      }
      final parsed = rows
          .map((r) => Map<String, dynamic>.from(
              jsonDecode(r['payload_json'] as String)))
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
        SnackBar(
          backgroundColor: AppColors.emeraldAccent,
          content: Text('${results.length} dépôt(s) synchronisé(s) !'),
        ),
      );
      await _loadAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.amberWarning,
          content: const Text(
              'Sync impossible pour l’instant : mode hors-ligne conservé.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _HomeTab(
        agent: _agent,
        pendingCount: _pendingCount,
        isOnline: _isOnline,
        syncing: _syncing,
        loading: _loading,
        error: _error,
        onRefresh: _loadAll,
        onSync: _syncPending,
        onNewDepot: () async {
          await Navigator.push(context,
              MaterialPageRoute(builder: (_) => const NewDepotScreen()));
          _loadAll();
        },
        onOpenHistory: () => setState(() => _tabIndex = 2),
        onOpenClients: () => setState(() => _tabIndex = 1),
        onToggleStatus: () => setState(() => _isOnline = !_isOnline),
      ),
      const ClientsScreen(),
      const HistoryScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        child: KeyedSubtree(key: ValueKey(_tabIndex), child: pages[_tabIndex]),
      ),
      bottomNavigationBar: AnimatedBottomNav(
        currentIndex: _tabIndex,
        onTap: (i) {
          setState(() => _tabIndex = i);
          if (i == 0) _loadAll();
        },
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  final Map<String, dynamic>? agent;
  final int pendingCount;
  final bool isOnline;
  final bool syncing;
  final bool loading;
  final String? error;
  final VoidCallback onRefresh;
  final VoidCallback onSync;
  final VoidCallback onNewDepot;
  final VoidCallback onOpenHistory;
  final VoidCallback onOpenClients;
  final VoidCallback onToggleStatus;

  const _HomeTab({
    required this.agent,
    required this.pendingCount,
    required this.isOnline,
    required this.syncing,
    required this.loading,
    required this.error,
    required this.onRefresh,
    required this.onSync,
    required this.onNewDepot,
    required this.onOpenHistory,
    required this.onOpenClients,
    required this.onToggleStatus,
  });

  @override
  Widget build(BuildContext context) {
    final today = DateFormat('EEEE d MMMM', 'fr_FR').format(DateTime.now());
    final nom = agent?['nom'] ?? 'Agent';
    final zone = agent?['zone_affectee'] ?? 'Tokoin';
    final stats = agent?['stats'] as Map<String, dynamic>? ?? {};
    final ca = (stats['chiffre_affaires'] as num?)?.toDouble() ?? 0;
    final depots = stats['total_depots'] ?? 0;
    final qte = stats['quantite_totale'] ?? 0;

    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      color: AppColors.indigoDeep,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Header
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${today.toUpperCase()} · Zone $zone',
                            style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.onSurfaceVariant),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Bonjour, ${nom.split(' ').first}',
                            style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppColors.onSurface),
                          ),
                        ],
                      ),
                    ),
                    PressableScale(
                      onTap: onToggleStatus,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: isOnline
                              ? AppColors.secondaryContainer
                              : AppColors.tertiaryContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PulseDot(
                                color: isOnline
                                    ? AppColors.emeraldAccent
                                    : AppColors.amberWarning,
                                size: 7),
                            const SizedBox(width: 4),
                            Text(
                              isOnline ? 'En ligne' : 'Hors-ligne',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isOnline
                                    ? AppColors.onSecondaryContainer
                                    : AppColors.onTertiaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1),
                const SizedBox(height: 16),
                PressableScale(
                  onTap: onNewDepot,
                  child: Container(
                    height: 54,
                    decoration: BoxDecoration(
                      color: AppColors.indigoDeep,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.indigoDeep.withValues(alpha: 0.25),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_circle_outline_rounded,
                            color: Colors.white, size: 22),
                        SizedBox(width: 8),
                        Text('+ Nouveau Dépôt',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 15)),
                      ],
                    ),
                  ),
                ).animate().fadeIn(delay: 120.ms).slideY(begin: 0.15),
              ],
            ),
          ),

          if (loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                  child:
                      CircularProgressIndicator(color: AppColors.indigoDeep)),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (error != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.tertiaryContainer,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.amberWarning),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.cloud_off_rounded,
                              color: AppColors.onTertiaryContainer),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Text(error!,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.onTertiaryContainer))),
                          TextButton(
                              onPressed: onRefresh,
                              child: const Text('Réessayer')),
                        ],
                      ),
                    ),

                  const Text('Activité du jour',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),

                  // Carte CA
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: AppTheme.cardDecoration(),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Montant perçu',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.onSurfaceVariant)),
                              const SizedBox(height: 4),
                              AnimatedCounter(
                                value: ca,
                                suffix: ' FCFA',
                                style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.onSurface),
                              ),
                              const SizedBox(height: 4),
                              const Text('Total encaissé sur vos dépôts',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.onSurfaceVariant)),
                            ],
                          ),
                        ),
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: AppColors.secondaryContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.payments_outlined,
                              color: AppColors.onSecondaryContainer),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(delay: 180.ms).slideY(begin: 0.12),

                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _miniStatCard(
                          icon: Icons.receipt_long_outlined,
                          value: '$depots',
                          label: 'Dépôts effectués',
                          delay: 240,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _miniStatCard(
                          icon: Icons.inventory_2_outlined,
                          value: '$qte',
                          label: 'Unités déposées',
                          delay: 300,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 22),
                  const Text('Synchronisation & Clients',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),

                  // File de synchronisation
                  PressableScale(
                    onTap: onOpenHistory,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: AppTheme.cardDecoration(
                        borderColor: pendingCount > 0
                            ? AppColors.amberWarning
                            : AppColors.outlineVariant,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.tertiaryContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.cloud_upload_outlined,
                                color: AppColors.onTertiaryContainer),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('File de synchronisation',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14)),
                                Text(
                                  pendingCount > 0
                                      ? '$pendingCount dépôt(s) en attente d’envoi'
                                      : 'Tous les dépôts sont synchronisés',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: pendingCount > 0
                                        ? AppColors.amberWarning
                                        : AppColors.emeraldAccent,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (pendingCount > 0 && syncing)
                            const SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                          else
                            const Icon(Icons.chevron_right_rounded,
                                color: AppColors.outline),
                        ],
                      ),
                    ),
                  ).animate().fadeIn(delay: 360.ms).slideX(begin: 0.06),

                  const SizedBox(height: 10),

                  // Clients
                  PressableScale(
                    onTap: onOpenClients,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: AppTheme.cardDecoration(),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.storefront_outlined,
                                color: AppColors.onPrimaryContainer),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Clients & Points de dépôt',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14)),
                                Text('Consulter les établissements et appeler',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.onSurfaceVariant)),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded,
                              color: AppColors.outline),
                        ],
                      ),
                    ),
                  ).animate().fadeIn(delay: 420.ms).slideX(begin: 0.06),

                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Dernier dépôt',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700)),
                      GestureDetector(
                        onTap: onOpenHistory,
                        child: const Text('Tout voir',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.indigoBright)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _LastDepotPreview(agent: agent),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _miniStatCard(
      {required IconData icon,
      required String value,
      required String label,
      required int delay}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 20, color: AppColors.onPrimaryContainer),
          ),
          const SizedBox(height: 10),
          Text(value,
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.onSurfaceVariant)),
        ],
      ),
    ).animate().fadeIn(delay: delay.ms).slideY(begin: 0.12);
  }
}

class _LastDepotPreview extends StatelessWidget {
  final Map<String, dynamic>? agent;
  const _LastDepotPreview({this.agent});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: ApiService.getDepots(),
      builder: (context, snap) {
        if (!snap.hasData || snap.data!.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: AppTheme.cardDecoration(),
            child: const Text('Aucun dépôt récent.',
                style:
                    TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant)),
          );
        }
        final d = snap.data!.first as Map<String, dynamic>;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: AppTheme.cardDecoration(),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d['point_vente'] ?? d['client'] ?? 'Dépôt',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14)),
                    Text('${d['quantite_totale']} unités',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.onSurfaceVariant)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${d['montant_total']} FCFA',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.secondaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text('Synchronisé',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSecondaryContainer)),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
