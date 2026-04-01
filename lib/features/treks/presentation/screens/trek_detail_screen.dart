import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';
import 'package:triptrek/core/database/database_helper.dart';
import 'package:triptrek/core/providers/premium_provider.dart';
import 'package:triptrek/core/services/pdf_export_service.dart';
import 'package:triptrek/core/theme/app_theme.dart';
import 'package:triptrek/core/utils/extensions.dart';
import 'package:triptrek/core/widgets/confirm_dialog.dart';
import 'package:triptrek/features/entries/data/repositories/entry_repository.dart';
import 'package:triptrek/features/pack/data/repositories/pack_repository.dart';
import 'package:triptrek/features/treks/data/models/trek_model.dart';
import 'package:triptrek/features/treks/presentation/providers/treks_provider.dart';
import 'package:triptrek/features/treks/presentation/screens/premium_screen.dart';
import 'package:triptrek/features/entries/presentation/screens/entries_list_screen.dart';
import 'package:triptrek/features/pack/presentation/screens/pack_screen.dart';
import 'package:triptrek/features/shopping/presentation/screens/shopping_screen.dart';
import 'package:triptrek/features/food/presentation/screens/food_list_screen.dart';
import 'package:triptrek/features/recipes/presentation/screens/recipes_list_screen.dart';

class TrekDetailScreen extends ConsumerStatefulWidget {
  final String trekId;
  const TrekDetailScreen({super.key, required this.trekId});

  @override
  ConsumerState<TrekDetailScreen> createState() => _TrekDetailScreenState();
}

class _TrekDetailScreenState extends ConsumerState<TrekDetailScreen> {
  int _tabIndex = 0;
  final _nestedScrollKey = GlobalKey<NestedScrollViewState>();

  @override
  Widget build(BuildContext context) {
    final trekAsync = ref.watch(trekByIdProvider(widget.trekId));

    return trekAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) =>
          Scaffold(body: Center(child: Text('Erreur: $e'))),
      data: (trek) {
        if (trek == null) {
          return const Scaffold(
              body: Center(child: Text('Trek introuvable')));
        }
        return _buildScaffold(trek);
      },
    );
  }

  Widget _buildScaffold(TrekModel trek) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: NestedScrollView(
        key: _nestedScrollKey,
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            pinned: true,
            floating: false,
            backgroundColor: cs.surface,
            foregroundColor: cs.onSurface,
            title: Text(trek.title, style: const TextStyle(fontSize: 18)),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_rounded),
                onPressed: () => context.push('/treks/${trek.id}/edit'),
              ),
              PopupMenuButton<String>(
                onSelected: (v) => _handleMenu(v, trek),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'export_pdf',
                    child: ListTile(
                      leading: Icon(Icons.picture_as_pdf_rounded),
                      title: Text('Exporter en PDF'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'complete',
                    enabled: trek.status != TrekStatus.completed,
                    child: const ListTile(
                      leading: Icon(Icons.check_circle_rounded),
                      title: Text('Marquer terminé'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: Icon(Icons.delete_rounded, color: Colors.red),
                      title: Text('Supprimer',
                          style: TextStyle(color: Colors.red)),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: _TrekHeaderInfo(trek: trek),
          ),
        ],
        body: [
          EntriesListScreen(trekId: widget.trekId),
          PackScreen(trekId: widget.trekId),
          ShoppingScreen(trekId: widget.trekId),
          FoodListScreen(trekId: widget.trekId),
          RecipesListScreen(trekId: widget.trekId),
        ][_tabIndex],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) {
          setState(() => _tabIndex = i);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _nestedScrollKey.currentState?.outerController.jumpTo(0);
          });
        },
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.calendar_today_outlined),
              selectedIcon: Icon(Icons.calendar_today_rounded),
              label: 'Journées'),
          NavigationDestination(
              icon: Icon(Icons.backpack_outlined),
              selectedIcon: Icon(Icons.backpack_rounded),
              label: 'Sac'),
          NavigationDestination(
              icon: Icon(Icons.shopping_cart_outlined),
              selectedIcon: Icon(Icons.shopping_cart_rounded),
              label: 'Achats'),
          NavigationDestination(
              icon: Icon(Icons.restaurant_outlined),
              selectedIcon: Icon(Icons.restaurant_rounded),
              label: 'Nourriture'),
          NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book_rounded),
              label: 'Recettes'),
        ],
      ),
    );
  }

  Future<void> _exportPdf(TrekModel trek) async {
    final isPremium =
        await ref.read(premiumProvider.future);

    if (!mounted) return;

    if (!isPremium) {
      final unlocked = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const PremiumScreen()),
      );
      if (unlocked != true) return;
    }

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);

    messenger.showSnackBar(
      const SnackBar(content: Text('Génération du PDF...')),
    );

    try {
      final db = DatabaseHelper.instance;
      final service = PdfExportService(
        entryRepo: EntryRepository(db),
        packRepo: PackRepository(db),
      );
      final bytes = await service.generate(trek);
      await Printing.sharePdf(
        bytes: bytes,
        filename: '${trek.title.replaceAll(' ', '_')}.pdf',
      );
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Erreur lors de la génération : $e')),
        );
      }
    }
  }

  Future<void> _handleMenu(String action, TrekModel trek) async {
    if (action == 'export_pdf') {
      await _exportPdf(trek);
    } else if (action == 'complete') {
      await ref.read(treksProvider.notifier).markCompleted(trek.id);
      ref.invalidate(trekByIdProvider(trek.id));
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Trek terminé !'),
            content: const Text(
                'Pensez à optimiser votre sac dans l\'onglet "Sac" :\n\n'
                '• Marquez les équipements utilisés ou inutiles\n'
                '• Cochez "À garder" pour les conserver lors du prochain trek'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Plus tard'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  setState(() => _tabIndex = 1); // onglet Sac
                },
                child: const Text('Optimiser le sac'),
              ),
            ],
          ),
        );
      }
    } else if (action == 'delete') {
      final confirm = await showConfirmDialog(
        context,
        title: 'Supprimer "${trek.title}" ?',
        content: 'Toutes les données associées seront supprimées.',
      );
      if (confirm && mounted) {
        final router = GoRouter.of(context);
        await ref.read(treksProvider.notifier).delete(trek.id);
        router.go('/');
      }
    }
  }
}

class _TrekHeaderInfo extends StatelessWidget {
  final TrekModel trek;
  const _TrekHeaderInfo({required this.trek});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final diffColor = AppTheme.difficultyColor(trek.difficulty.name, context);
    final statusColor = AppTheme.statusColor(trek.status.name, context);
    final hasImage = trek.coverImagePath != null;
    final onImage = hasImage;

    final regionColor = onImage
        ? Colors.white.withValues(alpha: 0.9)
        : cs.onSurface.withValues(alpha: 0.6);
    final dateColor = onImage
        ? Colors.white.withValues(alpha: 0.8)
        : cs.onSurface.withValues(alpha: 0.6);
    final statsBarColor = onImage
        ? Colors.black.withValues(alpha: 0.35)
        : cs.surfaceContainerLow;
    final dividerColor = onImage
        ? Colors.white.withValues(alpha: 0.2)
        : Colors.grey.withValues(alpha: 0.2);

    // Ligne de date (réutilisée en haut ou en bas selon contexte)
    Widget dateRow = Row(
      children: [
        Icon(Icons.calendar_today_rounded, size: 13, color: dateColor),
        const SizedBox(width: 4),
        Text(
          trek.startDate.toDisplayDate() +
              (trek.endDate != null
                  ? ' → ${trek.endDate!.toDisplayDate()}'
                  : ''),
          style: TextStyle(fontSize: 12, color: dateColor),
        ),
      ],
    );

    // Badges statut + difficulté
    Widget badges = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: onImage
                ? statusColor.withValues(alpha: 0.5)
                : statusColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(trek.status.label,
              style: TextStyle(
                  color: onImage ? Colors.white : statusColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600)),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: onImage
                ? diffColor.withValues(alpha: 0.5)
                : diffColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(trek.difficulty.label,
              style: TextStyle(
                  color: onImage ? Colors.white : diffColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600)),
        ),
      ],
    );

    Widget statsBar = Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: statsBarColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _StatItem(
              label: 'Journées', value: '${trek.entryCount}',
              icon: Icons.today_rounded, onImage: onImage),
          _divider(dividerColor),
          _StatItem(
              label: 'Distance', value: trek.totalDistance.toKm(),
              icon: Icons.route_rounded, onImage: onImage),
          _divider(dividerColor),
          _StatItem(
              label: 'Coût', value: trek.totalCost.toEuro(),
              icon: Icons.euro_rounded, onImage: onImage),
          _divider(dividerColor),
          _StatItem(
              label: 'D+', value: trek.dPlusCumul.toMeter(),
              icon: Icons.trending_up_rounded, onImage: onImage),
          _divider(dividerColor),
          _StatItem(
              label: 'D-', value: trek.dMinusCumul.toMeter(),
              icon: Icons.trending_down_rounded, onImage: onImage),
        ],
      ),
    );

    Widget body;
    if (hasImage) {
      // Avec image : date en haut, région+badges+stats en bas
      body = Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            dateRow,
            const Spacer(),
            Row(
              children: [
                if (trek.region.isNotEmpty || trek.country.isNotEmpty)
                  Expanded(
                    child: Text(
                      [trek.region, trek.country]
                          .where((s) => s.isNotEmpty)
                          .join(' • '),
                      style: TextStyle(fontSize: 13, color: regionColor),
                    ),
                  ),
                badges,
              ],
            ),
            const SizedBox(height: 8),
            statsBar,
          ],
        ),
      );
    } else {
      // Sans image : layout classique vertical
      body = Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (trek.region.isNotEmpty || trek.country.isNotEmpty)
                  Expanded(
                    child: Text(
                      [trek.region, trek.country]
                          .where((s) => s.isNotEmpty)
                          .join(' • '),
                      style: TextStyle(fontSize: 13, color: regionColor),
                    ),
                  ),
                badges,
              ],
            ),
            const SizedBox(height: 8),
            statsBar,
            const SizedBox(height: 6),
            dateRow,
          ],
        ),
      );
    }

    if (!hasImage) {
      return Container(color: cs.surface, child: body);
    }

    return SizedBox(
      height: 200,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.file(
            File(trek.coverImagePath!),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                Container(color: cs.surfaceContainerLow),
          ),
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xCC000000)],
              ),
            ),
          ),
          body,
        ],
      ),
    );
  }

  Widget _divider(Color color) =>
      Container(width: 1, height: 28, color: color);
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool onImage;
  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
    this.onImage = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final valueColor = onImage ? Colors.white : null;
    final labelColor = onImage
        ? Colors.white.withValues(alpha: 0.7)
        : cs.onSurface.withValues(alpha: 0.5);
    final iconColor = onImage ? Colors.white.withValues(alpha: 0.9) : cs.primary;

    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 15, color: iconColor),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.bold, color: valueColor),
              overflow: TextOverflow.ellipsis),
          Text(label,
              style: TextStyle(fontSize: 10, color: labelColor)),
        ],
      ),
    );
  }
}
