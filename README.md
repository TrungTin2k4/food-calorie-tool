# Food Calorie Tool

Full-stack nutrition and meal planning project with:

- `BackEnd`: Node.js + Express + MongoDB API
- `FrontEnd`: Flutter client application

## Main Capabilities

- Access token + refresh token authentication
- Profile, preferences, and guarded routing
- Meal suggestion and weekly schedule
- Structured ingredients, grocery list, and family budget planning
- Meal management and ingredient management
- Favorites, feedback, and dashboard insights
- Swagger docs, tests, and CI workflows

## Quick Start

### Local development

Backend:

```bash
cd BackEnd
npm install
npm start
```

Frontend:

```bash
cd FrontEnd
flutter pub get
flutter run
```

### Docker stack

Run MongoDB + backend with Docker Compose from the repository root:

```bash
docker compose up --build
```

Services:

- API: `http://localhost:3000`
- Swagger docs: `http://localhost:3000/docs`
- OpenAPI JSON: `http://localhost:3000/openapi.json`
- MongoDB: `mongodb://localhost:27017/foodDB`

Stop the stack:

```bash
docker compose down
```

Remove Mongo volume too:

```bash
docker compose down -v
```

## CI / Build Pipelines

- Backend tests: `.github/workflows/backend-tests.yml`
- Frontend checks + integration tests: `.github/workflows/frontend-checks.yml`
- Container/build pipeline: `.github/workflows/release-builds.yml`

## Project Docs

- Backend setup/API docs: `BackEnd/README.md`
- Frontend setup/run docs: `FrontEnd/README.md`
