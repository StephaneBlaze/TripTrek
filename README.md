# Prompt — Refonte TripTrek en Flutter

---

## Contexte

TripTrek est une app React Native (Expo) de carnet de randonnée/trek, entièrement offline, sans backend. L'objectif est de la reconstruire from scratch en Flutter avec une architecture propre, un design moderne, une navigation fluide et une logique métier solide.

---

## Prompt à utiliser pour démarrer le projet Flutter

---

```
Tu vas créer une application Flutter complète appelée **TripTrek** — un carnet de trek numérique pour planifier, documenter et optimiser des expéditions de randonnée. L'app est 100% offline (pas de backend, pas de compte utilisateur). Toutes les données sont stockées localement.

---

## Stack technique

- Flutter (null safety, Dart 3+)
- Architecture : **Feature-first + Clean Architecture** (data / domain / presentation par feature)
- State management : **Riverpod** (ou Bloc si préféré)
- Navigation : **GoRouter** avec nested routing et bottom navigation persistante
- Persistence locale : **Isar** (ou Drift) — base de données locale typée, bien plus robuste qu'AsyncStorage
- Gestion des images : **image_picker** + stockage local dans le répertoire app
- Cartes : **flutter_map** (OpenStreetMap, pas de clé API) + **gpx** pour parser les fichiers GPX
- UI : Material 3 avec thème personnalisé sombre/clair, composants réutilisables

---

## Fonctionnalités à implémenter

### 1. Gestion des Treks

- Liste de tous les treks avec carte image, titre, dates, statut (Actif / Terminé / Archivé), durée
- Statistiques globales : nombre de treks, distance totale, coût total, D+ cumulé
- Création / édition / suppression d'un trek avec :
  - Titre, région/pays, dates (début + fin), durée estimée
  - Niveau de difficulté (Facile / Modéré / Difficile / Extrême)
  - Photo de couverture (galerie ou caméra)
  - Description
- Marquage d'un trek comme "Terminé" (avec date de complétion)
- Tri et filtrage de la liste (par date, statut, difficulté)

### 2. Dashboard du Trek (écran central)

- En-tête avec image, titre, dates, région, difficulté, statut
- Bloc de statistiques du trek :
  - Coût total (€)
  - Nombre de jours
  - Distance totale (km)
  - Poids du sac (kg)
  - D+ et D- cumulés (m)
- Liste des journées (entries) triées par date, cliquables
- Bottom navigation bar persistante avec accès à :
  - Journées | Sac | Achats | Recettes | Carte | Nourriture

### 3. Journées (Daily Entries)

- Création / édition / suppression d'une journée avec :
  - Date
  - Lieu de départ + lieu d'arrivée
  - Distance (km) — auto-calculée depuis GPX si disponible
  - Coût journalier (€)
  - Météo
  - Villages traversés
  - Points d'eau (oui/non + description)
  - Ravitaillement (oui/non + description)
  - Hébergement : Camping (lieu + prix) | Bivouac (description) | Refuge (nom + prix + formule)
  - Notes libres
  - Photos multiples (galerie/caméra) avec légendes
- **Import GPX** :
  - Parser le fichier GPX pour extraire : distance, D+, D-, altitude min/max
  - Visualisation du tracé sur carte flutter_map
  - Graphique du profil altimétrique (fl_chart)
- Vue détail d'une journée (lecture seule) avec galerie photos

### 4. Bibliothèque de Matériel (Gear Library)

- CRUD complet sur les équipements :
  - Nom (requis), poids (g), prix (€), marque, modèle, notes, lien affilié
- Recherche et filtre par nom/marque
- Statistiques : total items, poids total, valeur totale
- Partagée entre tous les treks (bibliothèque globale)

### 5. Gestion du Sac (Pack Management)

**Mode Composition :**
- Sélection des équipements depuis la bibliothèque (checkbox)
- Contrôle de quantité par item (+/-)
- Statistiques en temps réel : items, poids total, valeur totale
- Sauvegarde par trek

**Mode Optimisation (post-trek) :**
- Évaluation de chaque item :
  - Utilisé ? (Oui/Non)
  - Utile ? (Utile/Inutile)
  - À garder pour le prochain trek ? (Garder/Laisser)
  - Notes
- Tableau de bord : items non utilisés, poids économisable, recommandations
- Export d'un rapport d'optimisation (PDF ou texte partageable)

### 6. Liste de Courses (Shopping)

- Ajout d'items avec nom + prix estimé
- Checkbox pour marquer comme acheté
- Calcul automatique : total dépensé / total restant
- Suppression des items achetés en masse
- Tri : non achetés en premier

### 7. Inventaire Alimentaire (Food Inventory)

- CRUD sur les aliments avec : nom, quantité, unité, poids (g), prix (€), catégorie
- 8 catégories : Féculents, Protéines, Légumes, Légumineuses, Condiments, Boissons, Snacks, Petit-déjeuner
- Toggle "dans le sac" (packé / non packé)
- Statistiques par catégorie (poids, prix, nb items)
- Suivi quantité : totale vs restante vs utilisée

**Mode Optimisation (post-trek) :**
- Évaluation : Utile / Inutile, Fini / Reste
- Calcul du gaspillage (poids, prix)
- Recommandations quantités pour prochains treks

### 8. Recettes

- CRUD recettes : nom, temps de cuisson (min), instructions, photo (optionnelle)
- Sélection des ingrédients depuis l'inventaire alimentaire packé
- Saisie des quantités par ingrédient
- **Gestion des cartouches de gaz** :
  - Types : 100ml (39min), 230ml (1.5h), 450ml (2.9h)
  - Suivi de consommation avec barre de progression
  - Alerte niveau bas
  - Changement de cartouche en cours de trek
- Historique des recettes préparées (avec gaz consommé, jour du trek)
- Décrémentation automatique de l'inventaire alimentaire à la préparation

### 9. Carte (Map View)

- flutter_map + OpenStreetMap (offline tiles si possible)
- Affichage des tracés GPX importés de toutes les journées du trek
- Marqueurs début (vert) et fin (rouge) par journée
- Vue d'ensemble de tout le trek (tous les tracés superposés)
- Zoom sur une journée spécifique

---

## Améliorations par rapport à la version React Native

### Design & UX
- Material 3 avec thème cohérent sombre/clair switchable
- Animations de transitions entre écrans (Hero animations, slide, fade)
- Composants de carte (CardWidget) élaborés avec dégradés et ombres
- Swipe-to-delete avec confirmation sur les listes
- Pull-to-refresh sur les listes
- Skeleton loading states
- Onboarding screens (premier lancement)
- Bottom sheets modaux pour les formulaires courts (au lieu de nouvelles pages)
- Galerie photos avec zoom/swipe (photo_view)

### Navigation
- GoRouter avec deep linking
- Bottom navigation persistante sur le dashboard (ne recrée pas les widgets)
- Breadcrumb / back navigation claire
- Transitions personnalisées par type d'action (push, modal, etc.)

### Architecture & Logique Métier
- Clean Architecture : séparation claire Repository / UseCase / ViewModel
- Riverpod pour la gestion d'état réactive (pas de prop drilling)
- Isar DB pour des requêtes performantes et typées (fini les Map<String, dynamic>)
- Modèles de données immutables avec Freezed
- Calculs de stats centralisés dans des UseCase dédiés
- Gestion d'erreurs explicite (Result type / Either)
- Tests unitaires sur les UseCases

### Fonctionnalités supplémentaires à ajouter
- **Export PDF** d'un résumé de trek (stats + journées + photos)
- **Backup / Restore** des données (export JSON + import)
- **Thème de difficulté** avec couleur dynamique selon le niveau
- **Statistiques globales** cross-treks (tableau de bord accueil)
- **Mode hors-ligne complet** (tiles OSM en cache, pas de CDN)
- **Recherche globale** dans les notes, lieux, journées
- **Partage** d'une journée ou d'un résumé trek (image générée)

---

## Structure de projet recommandée

```
lib/
  core/
    theme/
    router/
    utils/
    widgets/        ← composants réutilisables
  features/
    treks/
      data/         ← repositories, models Isar
      domain/       ← entities, use cases
      presentation/ ← screens, widgets, providers
    entries/
    gear/
    pack/
    shopping/
    food/
    recipes/
    map/
```

---

## Contraintes

- 100% offline, aucun backend requis
- Compatible Android et iOS
- Pas de clé API nécessaire (OpenStreetMap gratuit)
- Les images sont stockées dans le répertoire de l'app (path_provider)
- Les GPX sont parsés côté client

---

Commence par scaffolder l'architecture complète du projet, le système de thème Material 3, la navigation GoRouter avec les routes principales, et les modèles de données Isar pour Trek, Entry, GearItem, PackItem, FoodItem et Recipe. Assure-toi que chaque feature est isolée et que les dépendances entre features passent par des interfaces.
```
