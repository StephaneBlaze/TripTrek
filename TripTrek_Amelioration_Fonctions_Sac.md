# Plan — Mise en avant du Sac dans TripTrek

## Context

Le sac est le **vrai differenciateur** de TripTrek (aucune autre app ne fait d'optimisation post-trek avec copie automatique). Mais actuellement il est mal mis en valeur :
- Sur la home, seule une petite icone "Materiel" dans l'AppBar amene a la bibliotheque d'equipement globale (pas le sac)
- Les trek cards ne montrent pas le poids du sac
- Le header du trek detail ne montre pas le poids du sac
- Le tab "Sac" n'a aucun badge/indicateur de poids
- Le workflow d'optimisation post-trek est un simple AlertDialog + liste plate
- La nourriture (food_items) a un champ `is_packed` et un `weight` mais n'est PAS comptee dans le poids du sac

L'objectif est de rendre le sac central a tous les niveaux de l'app.

---

## Phase 1 : Fondation donnees (prerequis pour tout le reste)

### 1A. Ajouter le poids du sac dans TrekModel + _fillStats

**Fichier : `lib/features/treks/data/models/trek_model.dart`**
- Ajouter 2 champs mutables (meme pattern que totalDistance, etc.) :
  - `int packGearWeight = 0` (grammes)
  - `int packFoodWeight = 0` (grammes)
- Ajouter un getter : `int get totalPackWeight => packGearWeight + packFoodWeight;`
- Mettre a jour `copyWith()` pour les preserver

**Fichier : `lib/features/treks/data/repositories/trek_repository.dart`**
- Dans `_fillStats()`, ajouter 2 requetes apres les existantes :
```sql
SELECT COALESCE(SUM(p.quantity * g.weight), 0) as gear_weight
FROM pack_items p LEFT JOIN gear_items g ON p.gear_item_id = g.id
WHERE p.trek_id = ?
```
```sql
SELECT COALESCE(SUM(weight), 0) as food_weight
FROM food_items WHERE trek_id = ? AND is_packed = 1
```
- Assigner `trek.packGearWeight` et `trek.packFoodWeight`

### 1B. Provider de poids total du sac (backpack summary)

**Nouveau fichier : `lib/features/pack/presentation/providers/backpack_weight_provider.dart`**
```dart
class BackpackSummary {
  final int gearWeight;
  final int foodWeight;
  final int gearItemCount;
  final int foodItemCount;
  int get totalWeight => gearWeight + foodWeight;
  int get totalItemCount => gearItemCount + foodItemCount;
}

final backpackSummaryProvider = FutureProvider.family<BackpackSummary, String>((ref, trekId) async {
  final packItems = await ref.watch(packProvider(trekId).future);
  final foodRepo = ref.read(foodRepositoryProvider);
  final packedFood = await foodRepo.getPackedByTrekId(trekId);
  return BackpackSummary(
    gearWeight: packItems.fold(0, (s, p) => s + p.totalWeight),
    foodWeight: packedFood.fold(0, (s, f) => s + f.weight),
    gearItemCount: packItems.length,
    foodItemCount: packedFood.length,
  );
});
```

---

## Phase 2 : Visibilite du poids du sac partout

### 2A. Trek cards — ajouter le poids du sac

**Fichier : `lib/features/treks/presentation/widgets/trek_card.dart`**
- Dans la rangee de stats (actuellement : jours, cout, D+), ajouter un chip sac **en premier** :
  - Icone : `Icons.backpack_rounded`
  - Valeur : `trek.totalPackWeight.toKg()` 
  - Condition : afficher seulement si `trek.totalPackWeight > 0`
- Ajouter une extension `.toKg()` pour int dans `extensions.dart` (elle n'existe que pour double actuellement)

### 2B. Trek detail header — ajouter stat "Sac"

**Fichier : `lib/features/treks/presentation/screens/trek_detail_screen.dart`**
- Dans le `statsBar` (widget Row avec _StatItem), ajouter un item **avant D+** :
```dart
_StatItem(
  label: 'Sac',
  value: trek.totalPackWeight.toKg(),
  icon: Icons.backpack_rounded,
  onImage: onImage,
),
_divider(dividerColor),
```

### 2C. Badge poids sur l'onglet "Sac" dans la bottom nav

**Fichier : `lib/features/treks/presentation/screens/trek_detail_screen.dart`**
- Le `NavigationDestination` du Sac est actuellement `const`. Le rendre dynamique :
```dart
NavigationDestination(
  icon: Badge(
    label: Text(trek.totalPackWeight > 0 ? trek.totalPackWeight.toKg() : ''),
    isLabelVisible: trek.totalPackWeight > 0,
    child: const Icon(Icons.backpack_outlined),
  ),
  selectedIcon: const Icon(Icons.backpack_rounded),
  label: 'Sac',
),
```
- Necessite de sortir `destinations` du `const` (le rendre dynamique avec les donnees du trek)

### 2D. Home screen global stats — ajouter poids moyen

**Fichier : `lib/features/treks/presentation/screens/treks_list_screen.dart`**
- Dans `_GlobalStatsCard`, ajouter un 5eme stat : "Poids sac moyen"
- Calculer : moyenne de `totalPackWeight` des treks non-zero
- Icone : `Icons.backpack_rounded`

---

## Phase 3 : Redesign de l'ecran Pack

### 3A. Stats card enrichi avec gear + nourriture

**Fichier : `lib/features/pack/presentation/screens/pack_screen.dart`**
- Remplacer le stats card actuel (items, poids, valeur) par un nouveau plus riche :
  - Poids equipement : X kg
  - Poids nourriture : X kg (items food avec is_packed=true)  
  - **Poids total sac : X kg** (somme, affiche en gros, en gras)
  - Nombre d'items total (gear + food)
- Utiliser une barre segmentee horizontale coloree (vert=gear, orange=food) pour visualiser la repartition
- Watcher `foodProvider(trekId)` pour les items packed

### 3B. Section "Nourriture emportee" dans l'onglet Composition

**Fichier : `lib/features/pack/presentation/screens/pack_screen.dart`**
- En bas de la liste des gear items, ajouter une section separee :
  - Header : "Nourriture emportee" avec icone restaurant + poids total food
  - Liste read-only des food items ou `isPacked == true` (nom, poids, categorie)
  - Lien "Gerer dans l'onglet Nourriture →" qui switch vers `_tabIndex = 3`
- Cela donne une vue unique "tout ce qui est dans mon sac" en un seul endroit

### 3C. Baniere "Importer le sac optimise" quand le sac est vide

**Fichier : `lib/features/pack/presentation/screens/pack_screen.dart`**
- Quand `packItems.isEmpty`, afficher une carte d'invitation prominente :
  - Si un trek precedent a des items optimises : "Votre dernier trek a un sac optimise de X items (Y kg). Importer ?"
  - Bouton "Importer le sac" qui appelle `copyOptimizedPack()`
  - Preview des items a importer (noms + poids)
- Utiliser `PackRepository.getLastCompletedTrekIdWithOptimizedItems()` (existe deja)

---

## Phase 4 : Wizard d'optimisation guide (style hybride : liste + resume)

### 4A. Wizard hybride en 4 etapes

**Nouveau fichier : `lib/features/pack/presentation/screens/optimization_wizard_screen.dart`**

Un ecran full-page (pousse via GoRouter) avec 4 etapes, chacune affichant une **liste scrollable avec boutons inline** (rapide a remplir) + une barre de progression globale en haut.

**Etape 1 — "Utilise ?"** (tous les items)
- Header : "Qu'avez-vous utilise ?" + barre de progression (0/18)
- Liste scrollable de tous les pack items, chacun avec :
  - Nom + poids a gauche
  - 2 boutons inline a droite : "Oui" (vert) / "Non" (rouge)
  - Le bouton selectionne reste colore, l'autre devient gris
  - La barre de progression avance a chaque reponse
- Bouton "Suivant" en bas (actif quand tous les items sont repondus)
- Resultat : `is_used` set pour chaque item

**Etape 2 — "Utile quand meme ?"** (seulement items non utilises)
- Header : "Ces items n'ont pas ete utilises. Etaient-ils utiles quand meme ? (securite, meteo...)"
- Meme format liste avec boutons Oui/Non
- Si aucun item non utilise → skip automatique vers etape 3
- Resultat : `is_useful` set

**Etape 3 — "Garder ou retirer ?"** (items non utilises ET non utiles)
- Header : "Ces items etaient inutiles. Les garder pour le prochain trek ?"
- Liste avec boutons "Garder" / "Retirer" + champ notes optionnel par item
- Si aucun item inutile → skip vers resume
- Resultat : `keep_for_next` set

**Etape 4 — Resume avant/apres** (ecran impactant)
- Grande carte avec animation :
  - Poids initial du sac (en haut, barre)
  - Poids optimise (en bas, barre plus courte et verte)
  - Difference en gros : "-X kg economises !"
  - Nombre d'items retires
- Liste des items retires avec leur poids
- Bouton "Enregistrer" qui persiste toutes les decisions via batch update
- Bouton secondaire "Modifier" pour revenir aux etapes

**Provider : `lib/features/pack/presentation/providers/optimization_wizard_provider.dart`**
- StateNotifier qui maintient l'etat du wizard :
  - `currentStep` (0-3)
  - `Map<String, bool?> usedAnswers`
  - `Map<String, bool?> usefulAnswers`  
  - `Map<String, bool?> keepAnswers`
  - `Map<String, String> notes`
- Methodes : `answerUsed(itemId, bool)`, `answerUseful(itemId, bool)`, `answerKeep(itemId, bool)`, `setNote(itemId, String)`, `saveAll()`, `canAdvance()` (tous items repondus?)

### 4B. Ameliorer le flow de completion du trek

**Fichier : `lib/features/treks/presentation/screens/trek_detail_screen.dart`**
- Remplacer le simple AlertDialog (lignes 199-221) par un `showModalBottomSheet` plus visuel :
  - En-tete : "Trek termine !" avec confetti/icone
  - Resume du trek : X jours, Y km, Z euros
  - **Poids du sac : W kg** (en gros)
  - Texte : "Optimisez votre sac pour economiser du poids sur votre prochain trek"
  - Grand bouton "Commencer l'optimisation" → navigate vers le wizard
  - Lien "Plus tard" en dessous
- Route : `context.push('/treks/${trek.id}/optimize')` vers le wizard

### 4C. Indicateur "optimisation en attente"

**Fichier : `lib/features/treks/presentation/widgets/trek_card.dart`**
- Pour les treks completed dont les pack items ont `is_used == null` :
  - Afficher un petit chip orange "Sac a optimiser" sur la trek card
- Calcul : ajouter un champ `bool packOptimizationPending` dans TrekModel, rempli par `_fillStats()` :
```sql
SELECT COUNT(*) FROM pack_items WHERE trek_id = ? AND is_used IS NULL
```

---

## Phase 5 : Route et navigation

### 5A. Ajouter la route du wizard

**Fichier : `lib/core/router/app_router.dart`**
- Ajouter : `GoRoute(path: '/treks/:trekId/optimize', builder: (_, state) => OptimizationWizardScreen(trekId: state.pathParameters['trekId']!))`

---

## Phase 6 : Extensions utilitaires

**Fichier : `lib/core/utils/extensions.dart`**
- Ajouter `String toKg()` sur `int` (en plus du double existant) : `(this / 1000).toStringAsFixed(1) + ' kg'`
- Ou convertir les usages pour passer par double

---

## Fichiers a creer (4)

| # | Fichier | Description |
|---|---|---|
| 1 | `lib/features/pack/presentation/providers/backpack_weight_provider.dart` | Provider BackpackSummary (gear+food) |
| 2 | `lib/features/pack/presentation/screens/optimization_wizard_screen.dart` | Wizard hybride 4 etapes (liste + resume) |
| 3 | `lib/features/pack/presentation/providers/optimization_wizard_provider.dart` | StateNotifier du wizard (step, reponses, progression) |
| 4 | `lib/features/pack/presentation/widgets/optimization_summary_card.dart` | Carte resume avant/apres avec barres comparatives |

## Fichiers a modifier (9)

| # | Fichier | Changements |
|---|---|---|
| 1 | `lib/core/utils/extensions.dart` | +toKg() sur int |
| 2 | `lib/features/treks/data/models/trek_model.dart` | +packGearWeight, +packFoodWeight, +totalPackWeight, +packOptimizationPending |
| 3 | `lib/features/treks/data/repositories/trek_repository.dart` | +3 requetes SQL dans _fillStats() (gear weight, food weight, optimization pending) |
| 4 | `lib/features/treks/presentation/widgets/trek_card.dart` | +chip poids sac, +chip "sac a optimiser" |
| 5 | `lib/features/treks/presentation/screens/treks_list_screen.dart` | +stat poids moyen dans GlobalStatsCard |
| 6 | `lib/features/treks/presentation/screens/trek_detail_screen.dart` | +stat Sac dans header, +badge nav, +BottomSheet completion |
| 7 | `lib/features/pack/presentation/screens/pack_screen.dart` | +stats gear+food, +section nourriture emportee, +baniere import sac optimise |
| 8 | `lib/features/pack/presentation/screens/pack_optimization_screen.dart` | +bouton "Mode guide" vers wizard |
| 9 | `lib/core/router/app_router.dart` | +route /treks/:trekId/optimize |

**Hors scope (iteration suivante) :** categories de gear (migration DB, enum, groupement)

## Ordre d'implementation

1. **Phase 1** (fondation) — extensions.dart + TrekModel + _fillStats → prerequis pour tout
2. **Phase 6** (utils) — backpack_weight_provider.dart
3. **Phase 2** (visibilite) — trek card + header + badge nav + home stats → impact immediat
4. **Phase 3** (pack screen) — stats enrichi + section nourriture + baniere import
5. **Phase 5** (route) — route /optimize
6. **Phase 4** (wizard) — wizard provider + wizard screen + optimization_summary_card + completion flow BottomSheet + indicateur pending

## Verification

1. `flutter analyze` → pas d'erreurs
2. Creer un trek → verifier que le poids sac = 0 s'affiche pas sur la card
3. Ajouter des gear items au sac → verifier le poids dans header + card + badge nav
4. Marquer des food items comme packed → verifier qu'ils apparaissent dans la section nourriture du pack et que le poids total augmente
5. Marquer le trek termine → verifier que le BottomSheet s'affiche → lancer le wizard
6. Parcourir les 4 etapes du wizard → verifier le resume avant/apres
7. Creer un nouveau trek → verifier la baniere "importer sac optimise" dans le pack vide
8. Sur la home → verifier le chip poids sur les trek cards et le poids moyen dans les stats globales

## Question sur la nourriture dans le sac

**Recommandation : OUI, integrer la nourriture packee dans le poids total du sac.** C'est physiquement ce que le randonneur porte. Mais la garder en section separee (gear vs food) pour que l'utilisateur comprenne la repartition. L'optimisation post-trek reste uniquement sur le gear (la nourriture a son propre onglet d'optimisation deja).
