import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_widgets.dart';

class ClientsScreen extends StatefulWidget {
  const ClientsScreen({super.key});

  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String _query = '';
  String _filterType = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final clients = await ApiService.getClients();
      final List<Map<String, dynamic>> flattened = [];
      for (final c in clients) {
        final cm = Map<String, dynamic>.from(c as Map);
        final pdvs = cm['points_vente'] as List<dynamic>? ?? [];
        if (pdvs.isEmpty) {
          flattened.add({
            'client': cm['nom'],
            'telephone': cm['telephone'],
            'adresse': cm['adresse'],
            'point': cm['nom'],
            'type': 'bar',
            'latitude': 6.13,
            'longitude': 1.22,
          });
        } else {
          for (final p in pdvs) {
            final pm = Map<String, dynamic>.from(p as Map);
            flattened.add({
              'client': cm['nom'],
              'telephone': cm['telephone'],
              'adresse': cm['adresse'],
              'point': pm['nom'],
              'type': (pm['type_point'] ?? 'bar').toString().toLowerCase(),
              'latitude': pm['latitude'],
              'longitude': pm['longitude'],
            });
          }
        }
      }
      setState(() => _items = flattened);
    } catch (_) {
      setState(() => _items = []);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _items.where((e) {
      final text = '${e['client']} ${e['point']} ${e['adresse']}'.toLowerCase();
      final okQ = _query.trim().isEmpty || text.contains(_query.toLowerCase());
      final okT = _filterType.isEmpty || e['type'] == _filterType;
      return okQ && okT;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Clients & Points', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: AppColors.primaryContainer, borderRadius: BorderRadius.circular(999)),
                      child: Text('${filtered.length} points', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.onPrimaryContainer)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'Rechercher un client ou quartier...',
                    prefixIcon: Icon(Icons.search_rounded, color: AppColors.outline),
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _pill('Tous', '', Icons.apps_rounded),
                      const SizedBox(width: 8),
                      _pill('Bar', 'bar', Icons.local_bar_outlined),
                      const SizedBox(width: 8),
                      _pill('Restaurant', 'restaurant', Icons.restaurant_outlined),
                      const SizedBox(width: 8),
                      _pill('Cafette', 'cafette', Icons.local_cafe_outlined),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.indigoDeep))
                : filtered.isEmpty
                    ? const Center(child: Text('Aucun client trouvé.', style: TextStyle(color: AppColors.onSurfaceVariant)))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, i) {
                          final item = filtered[i];
                          final type = item['type'] as String;
                          final badgeColor = type == 'bar'
                              ? AppColors.primaryContainer
                              : type == 'restaurant'
                                  ? AppColors.secondaryContainer
                                  : AppColors.tertiaryContainer;
                          final badgeText = type == 'bar'
                              ? AppColors.onPrimaryContainer
                              : type == 'restaurant'
                                  ? AppColors.onSecondaryContainer
                                  : AppColors.onTertiaryContainer;
                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: AppTheme.cardDecoration(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(item['point'], style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                          Text('${item['client']} · ${item['adresse']}', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(color: badgeColor, borderRadius: BorderRadius.circular(999)),
                                      child: Text(
                                        type[0].toUpperCase() + type.substring(1),
                                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: badgeText),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                const Divider(height: 1),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.call_outlined, size: 16, color: AppColors.indigoDeep),
                                        const SizedBox(width: 6),
                                        Text(item['telephone'], style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.indigoDeep)),
                                      ],
                                    ),
                                    Text(
                                      '${(item['latitude'] as num?)?.toStringAsFixed(3)}, ${(item['longitude'] as num?)?.toStringAsFixed(3)}',
                                      style: const TextStyle(fontSize: 11, fontFamily: 'monospace', color: AppColors.onSurfaceVariant),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ).animate().fadeIn(delay: (i * 70).ms, duration: 320.ms).slideY(begin: 0.08);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _pill(String label, String value, IconData icon) {
    final active = _filterType == value;
    return PressableScale(
      onTap: () => setState(() => _filterType = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.indigoDeep : AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? AppColors.indigoDeep : AppColors.outlineVariant),
        ),
        child: Row(
          children: [
            Icon(icon, size: 15, color: active ? Colors.white : AppColors.onSurface),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: active ? Colors.white : AppColors.onSurface)),
          ],
        ),
      ),
    );
  }
}
