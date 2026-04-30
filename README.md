# Hom nay an gi - Mobile

Flutter mobile app with map-based place discovery (food/drink/hotel), JWT auth, viewport loading, and marker clustering.

## Setup

1. Copy environment file if needed:
   - `.env` is used at runtime.
   - `.env.example` is a template.
2. Update `API_BASE_URL` in `.env` for your backend.
3. Install dependencies:
   - `flutter pub get`
4. Run app:
   - `flutter run`

## .env

```env
APP_NAME=Hom nay an gi
API_BASE_URL=http://10.0.2.2:8080
```

## App flow

1. Welcome screen with **Oke** button.
2. Token check screen:
   - token missing/expired -> Login/Register
   - valid token -> Main Map
3. Main map:
   - parent category bottom navigation (`/api/categories/parents`)
   - category filter options by parent (`/api/categories/{parent}`)
   - viewport-based API loading (`/api/locations/search`)
   - filter panel (search/category/price)
   - clustering when zoomed out
   - profile/logout button
   - **my location** button to focus map on current user location

## Project structure (MVC/OOP/SOLID)

```text
lib/
  app.dart
  main.dart
  core/
    config/
    network/
    storage/
    utils/
  features/
    auth/
      controllers/
      models/
      repositories/
      views/
    location/
      controllers/
      models/
      repositories/
      services/
      views/
```
