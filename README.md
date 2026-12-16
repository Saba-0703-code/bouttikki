# Boutiki (version Flutter)

Gestion des stocks, des ventes et des dettes pour les boutiques de Lomé.
Application mobile Flutter (hors connexion), API Laravel 11, base PostgreSQL, version web PWA.

> Le nom du projet reste à confirmer ; le nom technique `boutiki` est provisoire.

## Structure

| Dossier | Contenu |
|---|---|
| `api/` | API Laravel 11 (logique métier, PostgreSQL, Sanctum) |
| `app/` | Application Flutter (Android d'abord) |
| `docker/` | Image Docker de l'API |
| `docs/` | Cahier des charges (Word) et diagrammes UML D1 à D7 |
| `.github/workflows/` | Intégration continue (tests, analyse) |

## Prérequis (poste Windows)

Git, Docker Desktop, Flutter SDK, Android Studio (émulateur Android).

## Démarrage

### 1. Créer l'API Laravel (une seule fois)

```powershell
Remove-Item api\.gitkeep
docker run --rm -v "${PWD}:/app" -w /app composer create-project laravel/laravel api "^11.0"
```

Dans `api/.env`, remplacer le bloc base de données par :

```
DB_CONNECTION=pgsql
DB_HOST=db
DB_PORT=5432
DB_DATABASE=boutiki
DB_USERNAME=boutiki
DB_PASSWORD=boutiki_dev
```

Puis :

```powershell
docker compose up -d --build
docker compose exec api php artisan install:api   # installe Sanctum
docker compose exec api php artisan migrate
```

L'API répond sur http://localhost:8000.

### 2. Créer l'application Flutter (une seule fois)

```powershell
Remove-Item app\.gitkeep
flutter create --org tg.boutiki --project-name boutiki --platforms android app
cd app
flutter pub add flutter_riverpod go_router dio drift sqlite3_flutter_libs path_provider path uuid flutter_secure_storage pdf printing share_plus
flutter pub add --dev drift_dev build_runner
```

Firebase (`firebase_core`, `firebase_messaging`) s'ajoute au moment des notifications push.

### 3. Branches Git

- `main` : version stable.
- `dev` : intégration.
- `feature/<nom>` : une branche par fonctionnalité, fusionnée dans `dev` après recette.

## Documentation

Voir `docs/` : cahier des charges et diagrammes UML.
