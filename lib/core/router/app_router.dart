import 'package:go_router/go_router.dart';
import 'package:triptrek/features/entries/presentation/screens/entry_detail_screen.dart';
import 'package:triptrek/features/entries/presentation/screens/entry_form_screen.dart';
import 'package:triptrek/features/gear/presentation/screens/gear_form_screen.dart';
import 'package:triptrek/features/gear/presentation/screens/gear_list_screen.dart';
import 'package:triptrek/features/treks/presentation/screens/trek_detail_screen.dart';
import 'package:triptrek/features/treks/presentation/screens/trek_form_screen.dart';
import 'package:triptrek/features/treks/presentation/screens/treks_list_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (_, __) => const TreksListScreen(),
    ),
    GoRoute(
      path: '/treks/new',
      builder: (_, __) => const TrekFormScreen(),
    ),
    GoRoute(
      path: '/treks/:trekId',
      builder: (_, state) =>
          TrekDetailScreen(trekId: state.pathParameters['trekId']!),
    ),
    GoRoute(
      path: '/treks/:trekId/edit',
      builder: (_, state) =>
          TrekFormScreen(trekId: state.pathParameters['trekId']),
    ),
    GoRoute(
      path: '/treks/:trekId/entries/new',
      builder: (_, state) =>
          EntryFormScreen(trekId: state.pathParameters['trekId']!),
    ),
    GoRoute(
      path: '/treks/:trekId/entries/:entryId',
      builder: (_, state) => EntryDetailScreen(
        trekId: state.pathParameters['trekId']!,
        entryId: state.pathParameters['entryId']!,
      ),
    ),
    GoRoute(
      path: '/treks/:trekId/entries/:entryId/edit',
      builder: (_, state) => EntryFormScreen(
        trekId: state.pathParameters['trekId']!,
        entryId: state.pathParameters['entryId'],
      ),
    ),
    GoRoute(
      path: '/gear',
      builder: (_, __) => const GearListScreen(),
    ),
    GoRoute(
      path: '/gear/new',
      builder: (_, __) => const GearFormScreen(),
    ),
    GoRoute(
      path: '/gear/:gearId/edit',
      builder: (_, state) =>
          GearFormScreen(gearId: state.pathParameters['gearId']),
    ),
  ],
);
