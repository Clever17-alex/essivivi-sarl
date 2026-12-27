import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../services/api_service.dart';
import '../services/location_service.dart';
import '../services/offline_db.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_widgets.dart';

class NewDepotScreen extends StatefulWidget {
  const NewDepotScreen({super.key});

  @override
  State<NewDepotScreen> createState() => _NewDepotScreenState();
}

class _NewDepotScreenState extends State<NewDepotScreen> {
  List<dynamic> _clients = [];
  List<dynamic> _produits = [];
  bool _loading = true;
  bool _submitting = false;
  bool _offlineMode = false;
  bool _gpsLoading = false;
  String? _error;

  int? _selectedClientId;
  int? _selectedPointId;
  String _selectedType = 'bar';
  double? _lat;
  double? _lng;

  final List<Map<String, dynamic>> _lignes = [];
  int? _selectedProduitId;
  final _qteCtrl = TextEditingController(text: '10');
  final String _modePaiement = 'especes';
  TimeOfDay _heureDepot = TimeOfDay.now();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final clients = await ApiService.getClients();
      final produits = await ApiService.getProduits();
      setState(() {
        _clients = clients;
        _produits = produits;
        if (clients.isNotEmpty && _selectedClientId == null) {
          final c = clients.first as Map<String, dynamic>;
          _selectedClientId = c['id'] as int;
          final pdvs = c['points_vente'] as List<dynamic>? ?? [];
          if (pdvs.isNotEmpty) {
            _selectedPointId = pdvs.first['id'] as int;
            _selectedType = (pdvs.first['type_point'] ?? 'bar').toString();
          }
        }
        if (produits.isNotEmpty && _selectedProduitId == null) {
          _selectedProduitId = produits.first['id'] as int;
        }
      });
      await _captureGps();
    } catch (e) {
      setState(() {
        _offlineMode = true;
        _error =
            'Impossible de charger depuis le serveur. Cache local utilisé si disponible.';
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _captureGps() async {
    setState(() => _gpsLoading = true);
    final pos = await LocationService.getCurrentPosition();
    if (mounted) {
      setState(() {
        _gpsLoading = false;
        if (pos != null) {
          _lat = pos.latitude;
          _lng = pos.longitude;
        }
      });
    }
  }

  void _addLigne() {
    if (_selectedProduitId == null || _produits.isEmpty) return;
    final qte = int.tryParse(_qteCtrl.text) ?? 0;
    if (qte <= 0) return;
    final prod = _produits.firstWhere((p) => p['id'] == _selectedProduitId);
    final prix = (prod['prix_unitaire'] as num).toDouble();
    setState(() {
      _lignes.add({
        'produit_id': prod['id'],
        'produit_nom': prod['nom'],
        'quantite': qte,
        'prix_unitaire': prix,
        'sous_total': prix * qte,
      });
    });
  }

  double get _total =>
      _lignes.fold(0.0, (s, l) => s + (l['sous_total'] as double));
  int get _qteTotale => _lignes.fold(0, (s, l) => s + (l['quantite'] as int));

  String _uuid() {
    final r = Random();
    return '${DateTime.now().millisecondsSinceEpoch}-${r.nextInt(999999)}';
  }

  Future<void> _submit() async {
    if (_selectedClientId == null ||
        _selectedPointId == null ||
        _lignes.isEmpty) {
      setState(() => _error =
          'Sélectionnez un client, un point de dépôt et au moins une boisson.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    final payload = {
      'client_id': _selectedClientId,
      'point_vente_id': _selectedPointId,
      'latitude': _lat,
      'longitude': _lng,
      'mode_paiement': _modePaiement,
      'reference': null,
      'uuid_mobile': _uuid(),
      'lignes': _lignes
          .map(
              (l) => {'produit_id': l['produit_id'], 'quantite': l['quantite']})
          .toList(),
    };

    if (_offlineMode) {
      await OfflineDb.addPendingDepot(payload);
      if (!mounted) return;
      setState(() => _submitting = false);
      Navigator.pop(context, true);
      return;
    }

    try {
      await ApiService.createDepot(payload);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            backgroundColor: AppColors.emeraldAccent,
            content: Text('Dépôt enregistré et synchronisé !')),
      );
      Navigator.pop(context, true);
    } catch (_) {
      await OfflineDb.addPendingDepot(payload);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            backgroundColor: AppColors.amberWarning,
            content: Text('Hors-ligne : dépôt enregistré localement.')),
      );
      Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Nouveau Dépôt'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: PressableScale(
              onTap: () => setState(() => _offlineMode = !_offlineMode),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _offlineMode
                      ? AppColors.amberWarning
                      : AppColors.tertiaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _offlineMode ? 'Hors-ligne actif' : 'Mode hors-ligne',
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onTertiaryContainer),
                ),
              ),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.indigoDeep))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  padding: EdgeInsets.zero,
                  height: _offlineMode ? null : 0,
                  child: _offlineMode
                      ? Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.tertiaryContainer,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.amberWarning),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.cloud_off_rounded,
                                  color: AppColors.onTertiaryContainer),
                              SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Mode hors-ligne actif',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                            color:
                                                AppColors.onTertiaryContainer)),
                                    Text(
                                        'Sera synchronisé plus tard dès retour du réseau.',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color:
                                                AppColors.onTertiaryContainer)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        )
                      : const SizedBox.shrink(),
                ),

                if (_error != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: AppColors.tertiaryContainer,
                        borderRadius: BorderRadius.circular(12)),
                    child: Text(_error!,
                        style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.onTertiaryContainer)),
                  ),

                // Client + type
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppTheme.cardDecoration(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Client / Établissement',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<int>(
                        initialValue: _selectedClientId,
                        isExpanded: true,
                        items: _clients.map((c) {
                          final m = c as Map<String, dynamic>;
                          return DropdownMenuItem<int>(
                            value: m['id'] as int,
                            child: Text('${m['nom']} · ${m['telephone']}',
                                overflow: TextOverflow.ellipsis),
                          );
                        }).toList(),
                        onChanged: (v) {
                          final c = _clients.firstWhere((e) => e['id'] == v)
                              as Map<String, dynamic>;
                          final pdvs =
                              c['points_vente'] as List<dynamic>? ?? [];
                          setState(() {
                            _selectedClientId = v;
                            if (pdvs.isNotEmpty) {
                              _selectedPointId = pdvs.first['id'] as int;
                              _selectedType =
                                  (pdvs.first['type_point'] ?? 'bar')
                                      .toString();
                            } else {
                              _selectedPointId = null;
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 14),
                      const Text('Type de point de dépôt',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Row(
                        children: ['bar', 'restaurant', 'cafette'].map((t) {
                          final active = _selectedType == t;
                          return Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 3),
                              child: PressableScale(
                                onTap: () => setState(() => _selectedType = t),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  height: 42,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: active
                                        ? AppColors.indigoDeep
                                        : AppColors.surfaceLow,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: active
                                            ? AppColors.indigoDeep
                                            : AppColors.outlineVariant),
                                  ),
                                  child: Text(
                                    t[0].toUpperCase() + t.substring(1),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: active
                                          ? Colors.white
                                          : AppColors.onSurface,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ).animate().fadeIn(duration: 350.ms).slideY(begin: 0.1),

                const SizedBox(height: 12),

                // GPS card animée
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: AppTheme.cardDecoration(),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                            color: AppColors.secondaryContainer,
                            borderRadius: BorderRadius.circular(12)),
                        child: _gpsLoading
                            ? const Padding(
                                padding: EdgeInsets.all(10),
                                child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.emeraldAccent),
                              )
                            : const Icon(Icons.my_location_rounded,
                                color: AppColors.onSecondaryContainer),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                PulseDot(
                                    color: AppColors.emeraldAccent, size: 6),
                                SizedBox(width: 6),
                                Text('Position capturée',
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF006C49))),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _lat != null && _lng != null
                                  ? '${_lat!.toStringAsFixed(4)}° N, ${_lng!.toStringAsFixed(4)}° E'
                                  : 'En attente du GPS...',
                              style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _captureGps,
                        icon: const Icon(Icons.refresh_rounded,
                            color: AppColors.indigoDeep),
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 120.ms).slideY(begin: 0.1),

                const SizedBox(height: 12),

                // Lignes de boissons
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppTheme.cardDecoration(),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Lignes de boissons',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 15)),
                          TextButton.icon(
                            onPressed: _addLigne,
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Ajouter'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            flex: 5,
                            child: DropdownButtonFormField<int>(
                              initialValue: _selectedProduitId,
                              isExpanded: true,
                              items: _produits.map((p) {
                                final m = p as Map<String, dynamic>;
                                return DropdownMenuItem<int>(
                                  value: m['id'] as int,
                                  child: Text(
                                      '${m['nom']} (${m['prix_unitaire']} F)',
                                      overflow: TextOverflow.ellipsis),
                                );
                              }).toList(),
                              onChanged: (v) =>
                                  setState(() => _selectedProduitId = v),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 70,
                            child: TextField(
                              controller: _qteCtrl,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              decoration:
                                  const InputDecoration(labelText: 'Qté'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_lignes.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Text('Aucune boisson ajoutée pour ce dépôt.',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.onSurfaceVariant)),
                        )
                      else
                        ..._lignes.asMap().entries.map((entry) {
                          final i = entry.key;
                          final l = entry.value;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceLow,
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: AppColors.outlineVariant),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                      '${l['quantite']} × ${l['produit_nom']}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13)),
                                ),
                                Text(
                                    '${(l['sous_total'] as double).toStringAsFixed(0)} F',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                                IconButton(
                                  icon: const Icon(Icons.close_rounded,
                                      size: 18, color: AppColors.errorRed),
                                  onPressed: () =>
                                      setState(() => _lignes.removeAt(i)),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1),

                const SizedBox(height: 12),

                // Total & heure
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppTheme.cardDecoration(),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Heure du dépôt',
                              style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.onSurfaceVariant)),
                          TextButton(
                            onPressed: () async {
                              final picked = await showTimePicker(
                                  context: context, initialTime: _heureDepot);
                              if (picked != null)
                                setState(() => _heureDepot = picked);
                            },
                            child: Text(_heureDepot.format(context),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total encaissé',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 15)),
                          AnimatedCounter(
                            value: _total,
                            suffix: ' FCFA',
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 20,
                                color: AppColors.indigoDeep),
                          ),
                        ],
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 260.ms),

                const SizedBox(height: 16),

                PressableScale(
                  onTap: _submitting ? null : _submit,
                  child: Container(
                    height: 54,
                    decoration: BoxDecoration(
                      color: AppColors.indigoDeep,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                            color: AppColors.indigoDeep.withValues(alpha: 0.25),
                            blurRadius: 14,
                            offset: const Offset(0, 6)),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: _submitting
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.save_outlined, color: Colors.white),
                              SizedBox(width: 8),
                              Text('Enregistrer le dépôt',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15)),
                            ],
                          ),
                  ),
                ),
              ],
            ),
    );
  }
}
