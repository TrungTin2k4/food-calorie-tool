# BackEnd

Node.js + Express + MongoDB backend for the nutrition, meal planning, family budget, and grocery workflow.

## Features

- JWT access token + refresh token authentication
- Profile and preferences sync
- Structured ingredients with migration tooling
- Meal, ingredient, meal history, family budget, grocery, and suggestion APIs
- OpenAPI/Swagger docs at `/docs`
- Integration tests with in-memory MongoDB

## Requirements

- Node.js 20+
- MongoDB local or remote connection string

## Setup

1. Create an `.env` file from `.env.example`
2. Install dependencies

```bash
npm install
```

3. Start the API

```bash
npm start
```

Development mode:

```bash
npm run dev
```

## Docker

Build only the backend image:

```bash
docker build -t food-calorie-tool-backend ./BackEnd
```

Run the backend + MongoDB stack from the repository root:

```bash
docker compose up --build
```

Stop the stack:

```bash
docker compose down
```

The compose stack exposes:

- API: `http://localhost:3000`
- MongoDB: `mongodb://localhost:27017/foodDB`

## Environment Variables

See `BackEnd/.env.example`.

Important values:

- `PORT`
- `MONGO_URI`
- `CORS_ORIGIN`
- `JWT_SECRET`
- `JWT_EXPIRES_IN`
- `REFRESH_TOKEN_TTL_DAYS`
- `AUTO_SEED_MEALS`
- `REPLACE_MEALS_ON_SEED`

## Useful Scripts

```bash
npm test
npm run sync:ingredients
npm run migrate:ingredients -- --report-only
npm run migrate:ingredients
npm run promote:admin -- user@example.com
```

## API Docs

When the backend is running:

- Swagger UI: `http://localhost:3000/docs`
- OpenAPI JSON: `http://localhost:3000/openapi.json`
- Health check: `http://localhost:3000/health`

## Main API Groups

- Auth: `/register`, `/login`, `/auth/me`, `/auth/refresh`, `/auth/logout`
- Profile: `/profile/me`, `/preferences/me`
- Meals: `/meals`, `/meals/:mealId`, `/meals/:mealId/ingredient-costs`
- Ingredients: `/ingredients`, `/ingredients/:ingredientId`, `/ingredients/me/:day`, `/ingredients/me/week`
- Meal history: `/meal-history/...`
- Family budget: `/family/min-cost`, `/family/menu`
- Suggestions: `/suggest-meals`
- Dashboard: `/dashboard/me`
- Interactions: `/meals/favorites/me`, `/meals/interactions/me`, `/meals/:mealId/favorite`, `/meals/:mealId/feedback`
- Reminder settings: stored through `/preferences/me` under the `reminders` object

## Testing

Run the backend test suite:

```bash
npm test
```

## Build / Deploy Pipeline

GitHub Actions workflows:

- `.github/workflows/backend-tests.yml` -> backend automated tests
- `.github/workflows/release-builds.yml` -> docker compose validation + backend container build

## Notes

- `AUTO_SEED_MEALS=false` is recommended for normal development.
- Use `sync:ingredients` before `migrate:ingredients` if you updated the seed ingredient catalog.
- Use `npm run promote:admin -- user@example.com` to grant admin CMS access to an existing account.
