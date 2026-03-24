process.env.NODE_ENV = 'test';
process.env.JWT_SECRET = 'test-secret';

const assert = require('node:assert/strict');
const { after, afterEach, before, test } = require('node:test');
const mongoose = require('mongoose');
const request = require('supertest');
const { MongoMemoryServer } = require('mongodb-memory-server');

const app = require('../app');
const connectDB = require('../db');
const { disconnectDB } = require('../db');
const Ingredient = require('../models/Ingredient');
const Meal = require('../models/Meal');
const MealHistory = require('../models/MealHistory');
const User = require('../models/User');

let mongoServer;

async function clearDatabase() {
  await Promise.all(
    Object.values(mongoose.connection.collections).map(collection =>
      collection.deleteMany({})
    )
  );
}

async function registerUser(overrides = {}) {
  const payload = {
    name: 'Test User',
    email: 'tester@example.com',
    password: 'password123',
    ...overrides,
  };

  const response = await request(app).post('/register').send(payload);

  assert.equal(response.statusCode, 201);
  assert.ok(response.body.token);
  assert.ok(response.body.refreshToken);

  return response.body;
}

async function loginUserSession({ email = 'tester@example.com', password = 'password123' } = {}) {
  const response = await request(app).post('/login').send({ email, password });

  assert.equal(response.statusCode, 200);
  assert.ok(response.body.token);
  assert.ok(response.body.refreshToken);

  return response.body;
}

async function createAdminSession(overrides = {}) {
  const registration = await registerUser(overrides);
  await User.findByIdAndUpdate(registration.user.userId, { role: 'admin' });

  return loginUserSession({
    email: overrides.email || 'tester@example.com',
    password: overrides.password || 'password123',
  });
}

async function seedSuggestionMeals() {
  return Meal.insertMany([
    {
      name: 'Pho ga test',
      calories: 320,
      protein: 20,
      fat: 8,
      carbs: 35,
      group: 'phở',
      ingredients: ['100g pho', '100g chicken'],
      instructions: 'Test meal',
      image_url: '/images/pho-ga-test.jpg',
    },
    {
      name: 'Yen mach test',
      calories: 220,
      protein: 8,
      fat: 5,
      carbs: 32,
      group: 'yến mạch',
      ingredients: ['50g oats', '200ml milk'],
      instructions: 'Test meal',
      image_url: '/images/yen-mach-test.jpg',
    },
    {
      name: 'Ga nuong test',
      calories: 310,
      protein: 28,
      fat: 10,
      carbs: 6,
      group: 'gà',
      ingredients: ['100g chicken', '20g garlic'],
      instructions: 'Test meal',
      image_url: '/images/ga-nuong-test.jpg',
    },
    {
      name: 'Bo xao test',
      calories: 340,
      protein: 30,
      fat: 12,
      carbs: 8,
      group: 'thịt bò',
      ingredients: ['100g beef', '50g mushroom'],
      instructions: 'Test meal',
      image_url: '/images/bo-xao-test.jpg',
    },
    {
      name: 'Ca hap test',
      calories: 260,
      protein: 24,
      fat: 7,
      carbs: 4,
      group: 'cá',
      ingredients: ['100g fish', '10g ginger'],
      instructions: 'Test meal',
      image_url: '/images/ca-hap-test.jpg',
    },
    {
      name: 'Bun bo test',
      calories: 360,
      protein: 22,
      fat: 9,
      carbs: 38,
      group: 'bún',
      ingredients: ['100g noodles', '100g beef'],
      instructions: 'Test meal',
      image_url: '/images/bun-bo-test.jpg',
    },
  ]);
}

async function seedFamilyMenuFixtures() {
  await Ingredient.insertMany([
    {
      name: 'chicken',
      price: 120000,
      unit: 'kg',
      image_url: '/images/chicken.jpg',
      category: 'protein',
    },
    {
      name: 'fish',
      price: 150000,
      unit: 'kg',
      image_url: '/images/fish.jpg',
      category: 'protein',
    },
    {
      name: 'beef',
      price: 250000,
      unit: 'kg',
      image_url: '/images/beef.jpg',
      category: 'protein',
    },
    {
      name: 'banana',
      price: 5000,
      unit: 'quả',
      image_url: '/images/banana.jpg',
      category: 'fruit',
    },
  ]);

  await Meal.insertMany([
    {
      name: 'Ga nuong budget',
      calories: 310,
      protein: 28,
      fat: 10,
      carbs: 3,
      group: 'gà',
      ingredients: ['100g chicken'],
      instructions: 'Budget meal',
      image_url: '/images/ga-nuong-budget.jpg',
    },
    {
      name: 'Ca hap budget',
      calories: 280,
      protein: 24,
      fat: 8,
      carbs: 2,
      group: 'cá',
      ingredients: ['100g fish'],
      instructions: 'Budget meal',
      image_url: '/images/ca-hap-budget.jpg',
    },
    {
      name: 'Bo xao budget',
      calories: 340,
      protein: 30,
      fat: 12,
      carbs: 4,
      group: 'thịt bò',
      ingredients: ['100g beef'],
      instructions: 'Budget meal',
      image_url: '/images/bo-xao-budget.jpg',
    },
    {
      name: 'Chuoi budget',
      calories: 90,
      protein: 1,
      fat: 0,
      carbs: 20,
      group: 'trái cây',
      ingredients: ['1 quả banana'],
      instructions: 'Budget fruit',
      image_url: '/images/chuoi-budget.jpg',
    },
  ]);
}

before(async () => {
  mongoServer = await MongoMemoryServer.create();
  process.env.MONGO_URI = mongoServer.getUri();
  await connectDB(process.env.MONGO_URI);
});

test('serves health and OpenAPI docs endpoints', async () => {
  const healthResponse = await request(app).get('/health');
  assert.equal(healthResponse.statusCode, 200);
  assert.equal(healthResponse.body.status, 'ok');

  const docsResponse = await request(app).get('/openapi.json');
  assert.equal(docsResponse.statusCode, 200);
  assert.equal(docsResponse.body.openapi, '3.0.3');
  assert.equal(docsResponse.body.info.title, 'Food Calorie Tool API');
});

afterEach(async () => {
  await clearDatabase();
});

after(async () => {
  await disconnectDB();
  if (mongoServer) {
    await mongoServer.stop();
  }
});

test('registers, logs in, and fetches current user', async () => {
  const registration = await registerUser();

  assert.equal(registration.user.email, 'tester@example.com');
  assert.ok(registration.user.userId);
  assert.equal(registration.user.role, 'user');

  const loginResponse = await request(app).post('/login').send({
    email: 'tester@example.com',
    password: 'password123',
  });

  assert.equal(loginResponse.statusCode, 200);
  assert.ok(loginResponse.body.token);
  assert.ok(loginResponse.body.refreshToken);

  const meResponse = await request(app)
    .get('/auth/me')
    .set('Authorization', `Bearer ${loginResponse.body.token}`);

  assert.equal(meResponse.statusCode, 200);
  assert.equal(meResponse.body.user.email, 'tester@example.com');
});

test('refreshes access tokens and invalidates refresh token on logout', async () => {
  const registration = await registerUser();

  const refreshResponse = await request(app)
    .post('/auth/refresh')
    .send({ refreshToken: registration.refreshToken });

  assert.equal(refreshResponse.statusCode, 200);
  assert.ok(refreshResponse.body.token);
  assert.ok(refreshResponse.body.refreshToken);
  assert.notEqual(refreshResponse.body.refreshToken, registration.refreshToken);

  const meResponse = await request(app)
    .get('/auth/me')
    .set('Authorization', `Bearer ${refreshResponse.body.token}`);

  assert.equal(meResponse.statusCode, 200);
  assert.equal(meResponse.body.user.email, 'tester@example.com');

  const logoutResponse = await request(app)
    .post('/auth/logout')
    .send({ refreshToken: refreshResponse.body.refreshToken });

  assert.equal(logoutResponse.statusCode, 200);

  const refreshAfterLogoutResponse = await request(app)
    .post('/auth/refresh')
    .send({ refreshToken: refreshResponse.body.refreshToken });

  assert.equal(refreshAfterLogoutResponse.statusCode, 401);
});

test('updates and reads the authenticated profile', async () => {
  const registration = await registerUser();
  const token = registration.token;

  const initialProfileResponse = await request(app)
    .get('/profile/me')
    .set('Authorization', `Bearer ${token}`);

  assert.equal(initialProfileResponse.statusCode, 200);
  assert.equal(initialProfileResponse.body.profile.surveyCompleted, false);

  const updateResponse = await request(app)
    .put('/profile/me')
    .set('Authorization', `Bearer ${token}`)
    .send({
      age: 29,
      gender: 'male',
      weight: 72,
      height: 178,
      goal: 'maintain',
      activityLevel: 'frequent',
      freeTime: 'evening',
      surveyCompleted: true,
      dislikes: {
        dislikedMeals: ['Pho ga test'],
        dislikedIngredients: ['garlic'],
      },
    });

  assert.equal(updateResponse.statusCode, 200);
  assert.equal(updateResponse.body.profile.age, 29);
  assert.equal(updateResponse.body.profile.gender, 'male');
  assert.deepEqual(updateResponse.body.profile.dislikes.dislikedIngredients, ['garlic']);

  const profileResponse = await request(app)
    .get('/profile/me')
    .set('Authorization', `Bearer ${token}`);

  assert.equal(profileResponse.statusCode, 200);
  assert.equal(profileResponse.body.profile.activityLevel, 'frequent');
  assert.equal(profileResponse.body.profile.freeTime, 'evening');
  assert.deepEqual(profileResponse.body.profile.dislikes.dislikedMeals, ['pho ga test']);
});

test('creates, reads, and deletes meal history for the authenticated user', async () => {
  const registration = await registerUser();
  const token = registration.token;
  const [meal] = await Meal.create([
    {
      name: 'Ga hap test',
      calories: 280,
      protein: 26,
      fat: 9,
      carbs: 4,
      group: 'gà',
      ingredients: ['100g chicken', '10g ginger'],
      instructions: 'Test meal',
      image_url: '/images/ga-hap-test.jpg',
    },
  ]);

  const saveResponse = await request(app)
    .post('/meal-history')
    .set('Authorization', `Bearer ${token}`)
    .send({
      day: 'monday',
      meals: [
        {
          mealId: meal._id.toString(),
          mealName: meal.name,
          mealType: 'lunch',
          ingredients: meal.ingredients,
          calories: meal.calories,
          protein: meal.protein,
          fat: meal.fat,
          carbs: meal.carbs,
          image_url: meal.image_url,
        },
      ],
    });

  assert.equal(saveResponse.statusCode, 200);
  assert.equal(saveResponse.body.mealHistory.day, 'monday');
  assert.deepEqual(saveResponse.body.mealHistory.meals[0].ingredients, ['100g chicken', '10g ginger']);
  assert.equal(saveResponse.body.mealHistory.meals[0].ingredientItems.length, 2);
  assert.equal(saveResponse.body.mealHistory.meals[0].ingredientItems[0].quantity, 100);

  const savedHistory = await MealHistory.findOne({ userId: registration.user.userId }).lean();

  assert.equal(typeof savedHistory.meals[0].ingredients[0], 'object');
  assert.equal(savedHistory.meals[0].ingredients[0].name, 'chicken');
  assert.equal(savedHistory.meals[0].ingredients[0].quantity, 100);

  const listResponse = await request(app)
    .get('/meal-history/me')
    .set('Authorization', `Bearer ${token}`);

  assert.equal(listResponse.statusCode, 200);
  assert.equal(listResponse.body.length, 1);
  assert.equal(listResponse.body[0].meals[0].mealName, 'Ga hap test');

  const dayResponse = await request(app)
    .get('/meal-history/me/monday')
    .set('Authorization', `Bearer ${token}`);

  assert.equal(dayResponse.statusCode, 200);
  assert.equal(dayResponse.body.meals[0].mealType, 'lunch');

  const deleteResponse = await request(app)
    .delete('/meal-history/me/monday')
    .set('Authorization', `Bearer ${token}`);

  assert.equal(deleteResponse.statusCode, 200);

  const emptyResponse = await request(app)
    .get('/meal-history/me')
    .set('Authorization', `Bearer ${token}`);

  assert.equal(emptyResponse.statusCode, 200);
  assert.equal(emptyResponse.body.length, 0);
});

test('blocks non-admin users from writing meal and ingredient management data', async () => {
  const registration = await registerUser({ email: 'member@example.com' });
  const token = registration.token;

  const ingredientResponse = await request(app)
    .post('/ingredients')
    .set('Authorization', `Bearer ${token}`)
    .send({
      name: 'blocked ingredient',
      price: 1000,
      unit: 'kg',
    });

  assert.equal(ingredientResponse.statusCode, 403);

  const mealResponse = await request(app)
    .post('/meals')
    .set('Authorization', `Bearer ${token}`)
    .send({
      name: 'Blocked meal',
      calories: 100,
      ingredientItems: [],
    });

  assert.equal(mealResponse.statusCode, 403);
});

test('returns a suggested meal plan based on profile inputs', async () => {
  await seedSuggestionMeals();

  const response = await request(app).post('/suggest-meals').send({
    weight: 68,
    height: 172,
    age: 28,
    gender: 'male',
    activity_level: 'frequent',
    overrideTargetCalories: 1500,
    dislikes: {},
  });

  assert.equal(response.statusCode, 200);
  assert.equal(response.body.targetCaloriesPerDay, 1500);
  assert.ok(Number(response.body.bmi) > 0);
  assert.ok(response.body.selectedCalories <= response.body.targetCaloriesPerDay);
  assert.equal(response.body.meals.length, 3);
  assert.ok(response.body.meals.every(mealGroup => Array.isArray(mealGroup.details) && mealGroup.details.length > 0));
  assert.ok(response.body.meals.every(mealGroup => Array.isArray(mealGroup.details[0].ingredients)));
  assert.ok(response.body.meals.every(mealGroup => Array.isArray(mealGroup.details[0].ingredientItems)));
});

test('rejects duplicate registration and unauthenticated protected access', async () => {
  await registerUser();

  const duplicateResponse = await request(app).post('/register').send({
    name: 'Another User',
    email: 'tester@example.com',
    password: 'password123',
  });

  assert.equal(duplicateResponse.statusCode, 400);
  assert.equal(duplicateResponse.body.error, 'User already exists');

  const unauthenticatedProfileResponse = await request(app).get('/profile/me');

  assert.equal(unauthenticatedProfileResponse.statusCode, 401);
  assert.equal(unauthenticatedProfileResponse.body.error, 'Authentication token is required');
});

test('validates bad profile and suggestion payloads', async () => {
  const registration = await registerUser();

  const invalidProfileResponse = await request(app)
    .put('/profile/me')
    .set('Authorization', `Bearer ${registration.token}`)
    .send({ gender: 'invalid-gender' });

  assert.equal(invalidProfileResponse.statusCode, 400);
  assert.equal(invalidProfileResponse.body.error, 'gender must be one of: male, female, other');

  const invalidSuggestionResponse = await request(app).post('/suggest-meals').send({
    weight: 70,
  });

  assert.equal(invalidSuggestionResponse.statusCode, 400);
  assert.equal(invalidSuggestionResponse.body.error, 'height is required');
});

test('creates ingredients, lists them, and calculates ingredient costs for a saved day', async () => {
  const registration = await registerUser();
  const token = registration.token;
  const adminSession = await createAdminSession({ email: 'admin-costs@example.com' });

  const ingredientPayloads = [
    { name: 'chicken', price: 120000, unit: 'kg', category: 'protein' },
    { name: 'rice', price: 18000, unit: 'kg', category: 'grain' },
  ];

  for (const payload of ingredientPayloads) {
    const ingredientResponse = await request(app)
      .post('/ingredients')
      .set('Authorization', `Bearer ${adminSession.token}`)
      .send(payload);
    assert.equal(ingredientResponse.statusCode, 200);
  }

  const listIngredientsResponse = await request(app).get('/ingredients');

  assert.equal(listIngredientsResponse.statusCode, 200);
  assert.equal(listIngredientsResponse.body.length, 2);

  const meal = await Meal.create({
    name: 'Com ga test',
    calories: 420,
    protein: 28,
    fat: 10,
    carbs: 35,
    group: 'gà',
    ingredients: ['100g chicken', '100g rice'],
    instructions: 'Test meal',
    image_url: '/images/com-ga-test.jpg',
  });

  const saveHistoryResponse = await request(app)
    .post('/meal-history')
    .set('Authorization', `Bearer ${token}`)
    .send({
      day: 'monday',
      meals: [
        {
          mealId: meal._id.toString(),
          mealName: meal.name,
          mealType: 'lunch',
          ingredients: meal.ingredients,
          calories: meal.calories,
          protein: meal.protein,
          fat: meal.fat,
          carbs: meal.carbs,
          image_url: meal.image_url,
        },
      ],
    });

  assert.equal(saveHistoryResponse.statusCode, 200);

  const costsResponse = await request(app).get(`/meals/${meal._id}/ingredient-costs`);

  assert.equal(costsResponse.statusCode, 200);
  assert.equal(costsResponse.body.ingredients.length, 2);
  assert.equal(costsResponse.body.ingredientItems.length, 2);
  assert.deepEqual(costsResponse.body.ingredientLabels, ['100g chicken', '100g rice']);
  assert.ok(costsResponse.body.totalCostPerPerson > 0);

  const myIngredientsResponse = await request(app)
    .get('/ingredients/me/monday')
    .set('Authorization', `Bearer ${token}`);

  assert.equal(myIngredientsResponse.statusCode, 200);
  assert.equal(myIngredientsResponse.body.day, 'monday');
  assert.equal(myIngredientsResponse.body.ingredients.length, 2);
  assert.equal(myIngredientsResponse.body.ingredients[0].ingredientItem.quantity, 100);
  assert.ok(myIngredientsResponse.body.totalPrice > 0);
});

test('returns family minimum cost and generates a weekly family menu', async () => {
  await seedFamilyMenuFixtures();

  const minCostResponse = await request(app).get('/family/min-cost');

  assert.equal(minCostResponse.statusCode, 200);
  assert.ok(minCostResponse.body.minCostPerPerson > 0);
  assert.equal(minCostResponse.body.cheapestMeals.length, 3);

  const menuResponse = await request(app).post('/family/menu').send({
    familySize: 2,
    weeklyBudget: 1000000,
  });

  assert.equal(menuResponse.statusCode, 200);
  assert.equal(menuResponse.body.familySize, 2);
  assert.equal(menuResponse.body.days.length, 7);
  assert.ok(menuResponse.body.savedId);
  assert.ok(menuResponse.body.days.every(day => Array.isArray(day.meals) && day.meals.length >= 3));
});

test('supports meal CRUD with structured ingredient payloads and paginated listing', async () => {
  const adminSession = await createAdminSession({ email: 'admin-meals@example.com' });
  const token = adminSession.token;

  const chickenIngredientResponse = await request(app)
    .post('/ingredients')
    .set('Authorization', `Bearer ${token}`)
    .send({
      name: 'chicken',
      price: 120000,
      unit: 'kg',
      aliases: ['ức gà test'],
      category: 'protein',
    });

  assert.equal(chickenIngredientResponse.statusCode, 200);
  const chickenIngredientId = chickenIngredientResponse.body.ingredient._id;

  const createMealResponse = await request(app)
    .post('/meals')
    .set('Authorization', `Bearer ${token}`)
    .send({
      name: 'Structured Chicken Bowl',
      calories: 430,
      protein: 32,
      fat: 11,
      carbs: 28,
      group: 'gà',
      ingredientItems: [
        {
          ingredientId: chickenIngredientId,
          name: 'chicken',
          quantity: 100,
          unit: 'g',
        },
      ],
      instructions: 'Cook and serve.',
      image_url: '/images/structured-chicken.jpg',
    });

  assert.equal(createMealResponse.statusCode, 201);
  assert.equal(createMealResponse.body.meal.ingredientItems.length, 1);
  assert.equal(createMealResponse.body.meal.ingredients[0], '100 g chicken');

  const createdMealId = createMealResponse.body.meal._id;

  const getMealResponse = await request(app).get(`/meals/${createdMealId}`);
  assert.equal(getMealResponse.statusCode, 200);
  assert.equal(getMealResponse.body.name, 'Structured Chicken Bowl');
  assert.equal(getMealResponse.body.ingredientItems[0].ingredientId, chickenIngredientId);

  const listMealResponse = await request(app).get('/meals?search=Structured&page=1&limit=10&sortBy=calories&sortOrder=desc');
  assert.equal(listMealResponse.statusCode, 200);
  assert.equal(Array.isArray(listMealResponse.body.data), true);
  assert.equal(listMealResponse.body.meta.total, 1);
  assert.equal(listMealResponse.body.data[0].name, 'Structured Chicken Bowl');

  const updateMealResponse = await request(app)
    .put(`/meals/${createdMealId}`)
    .set('Authorization', `Bearer ${token}`)
    .send({
      name: 'Structured Chicken Bowl v2',
      calories: 450,
      protein: 35,
      fat: 12,
      carbs: 30,
      group: 'gà',
      ingredientItems: [
        {
          ingredientId: chickenIngredientId,
          name: 'chicken',
          quantity: 120,
          unit: 'g',
        },
      ],
      instructions: 'Cook and serve better.',
      image_url: '/images/structured-chicken-v2.jpg',
    });

  assert.equal(updateMealResponse.statusCode, 200);
  assert.equal(updateMealResponse.body.meal.name, 'Structured Chicken Bowl v2');
  assert.equal(updateMealResponse.body.meal.ingredientItems[0].quantity, 120);

  const deleteMealResponse = await request(app)
    .delete(`/meals/${createdMealId}`)
    .set('Authorization', `Bearer ${token}`);

  assert.equal(deleteMealResponse.statusCode, 200);

  const missingMealResponse = await request(app).get(`/meals/${createdMealId}`);
  assert.equal(missingMealResponse.statusCode, 404);
});

test('supports ingredient CRUD, filtering, and preference endpoints', async () => {
  const registration = await registerUser();
  const token = registration.token;
  const adminSession = await createAdminSession({ email: 'admin-ingredients@example.com' });

  const createIngredientResponse = await request(app)
    .post('/ingredients')
    .set('Authorization', `Bearer ${adminSession.token}`)
    .send({
      name: 'mint leaf',
      price: 40000,
      unit: 'kg',
      aliases: ['mint'],
      category: 'herb',
    });

  assert.equal(createIngredientResponse.statusCode, 200);
  const ingredientId = createIngredientResponse.body.ingredient._id;

  const ingredientListResponse = await request(app).get('/ingredients?search=mint&page=1&limit=5');
  assert.equal(ingredientListResponse.statusCode, 200);
  assert.equal(ingredientListResponse.body.meta.total, 1);
  assert.equal(ingredientListResponse.body.data[0].name, 'mint leaf');

  const getIngredientResponse = await request(app).get(`/ingredients/${ingredientId}`);
  assert.equal(getIngredientResponse.statusCode, 200);
  assert.deepEqual(getIngredientResponse.body.aliases, ['mint']);

  const updateIngredientResponse = await request(app)
    .put(`/ingredients/${ingredientId}`)
    .set('Authorization', `Bearer ${adminSession.token}`)
    .send({
      name: 'mint leaf',
      price: 45000,
      unit: 'kg',
      aliases: ['mint', 'fresh mint'],
      category: 'herb',
    });

  assert.equal(updateIngredientResponse.statusCode, 200);
  assert.equal(updateIngredientResponse.body.ingredient.price, 45000);
  assert.deepEqual(updateIngredientResponse.body.ingredient.aliases, ['mint', 'fresh mint']);

  const preferencesBeforeResponse = await request(app)
    .get('/preferences/me')
    .set('Authorization', `Bearer ${token}`);
  assert.equal(preferencesBeforeResponse.statusCode, 200);
  assert.equal(preferencesBeforeResponse.body.preferences.familySize, null);

  const updatePreferencesResponse = await request(app)
    .put('/preferences/me')
    .set('Authorization', `Bearer ${token}`)
    .send({
      goal: 'maintain',
      activityLevel: 'frequent',
      freeTime: 'evening',
      familySize: 4,
      weeklyBudget: 1500000,
      reminders: {
        breakfastEnabled: true,
        breakfastTime: '07:30',
        workoutEnabled: true,
        workoutTime: '18:30',
        waterEnabled: true,
        waterIntervalMinutes: 90,
        waterStartHour: 8,
        waterEndHour: 20,
      },
      dislikes: {
        dislikedGroups: ['rau sống'],
      },
    });

  assert.equal(updatePreferencesResponse.statusCode, 200);
  assert.equal(updatePreferencesResponse.body.preferences.familySize, 4);
  assert.equal(updatePreferencesResponse.body.preferences.weeklyBudget, 1500000);
  assert.equal(updatePreferencesResponse.body.preferences.reminders.breakfastTime, '07:30');
  assert.equal(updatePreferencesResponse.body.preferences.reminders.workoutEnabled, true);
  assert.equal(updatePreferencesResponse.body.preferences.reminders.waterIntervalMinutes, 90);
  assert.deepEqual(updatePreferencesResponse.body.preferences.dislikes.dislikedGroups, ['rau sống']);

  const deleteIngredientResponse = await request(app)
    .delete(`/ingredients/${ingredientId}`)
    .set('Authorization', `Bearer ${adminSession.token}`);
  assert.equal(deleteIngredientResponse.statusCode, 200);

  const missingIngredientResponse = await request(app).get(`/ingredients/${ingredientId}`);
  assert.equal(missingIngredientResponse.statusCode, 404);
});

test('returns a weekly grocery list aggregated from meal history', async () => {
  const registration = await registerUser();
  const token = registration.token;
  const adminSession = await createAdminSession({ email: 'admin-grocery@example.com' });

  const chickenIngredientResponse = await request(app)
    .post('/ingredients')
    .set('Authorization', `Bearer ${adminSession.token}`)
    .send({
      name: 'chicken',
      price: 120000,
      unit: 'kg',
      category: 'protein',
    });

  const riceIngredientResponse = await request(app)
    .post('/ingredients')
    .set('Authorization', `Bearer ${adminSession.token}`)
    .send({
      name: 'rice',
      price: 20000,
      unit: 'kg',
      category: 'grain',
    });

  assert.equal(chickenIngredientResponse.statusCode, 200);
  assert.equal(riceIngredientResponse.statusCode, 200);

  const meal = await Meal.create({
    name: 'Weekly Chicken Rice',
    calories: 430,
    protein: 30,
    fat: 9,
    carbs: 45,
    group: 'gà',
    ingredients: [
      {
        ingredientId: chickenIngredientResponse.body.ingredient._id,
        name: 'chicken',
        quantity: 100,
        unit: 'g',
      },
      {
        ingredientId: riceIngredientResponse.body.ingredient._id,
        name: 'rice',
        quantity: 100,
        unit: 'g',
      },
    ],
    instructions: 'Meal for weekly grocery test',
    image_url: '/images/weekly-chicken-rice.jpg',
  });

  for (const day of ['monday', 'wednesday']) {
    const saveHistoryResponse = await request(app)
      .post('/meal-history')
      .set('Authorization', `Bearer ${token}`)
      .send({
        day,
        meals: [
          {
            mealId: meal._id.toString(),
            mealName: meal.name,
            mealType: 'lunch',
            ingredients: meal.ingredients,
            calories: meal.calories,
            protein: meal.protein,
            fat: meal.fat,
            carbs: meal.carbs,
            image_url: meal.image_url,
          },
        ],
      });

    assert.equal(saveHistoryResponse.statusCode, 200);
  }

  const weeklyResponse = await request(app)
    .get('/ingredients/me/week')
    .set('Authorization', `Bearer ${token}`);

  assert.equal(weeklyResponse.statusCode, 200);
  assert.equal(weeklyResponse.body.days.length, 2);
  assert.equal(weeklyResponse.body.ingredients.length, 2);
  assert.equal(weeklyResponse.body.totalItems, 2);
  assert.equal(
    weeklyResponse.body.ingredients.find(item => item.ingredientItem.name == 'chicken').quantity,
    200
  );
  assert.deepEqual(
    weeklyResponse.body.ingredients.find(item => item.ingredientItem.name == 'rice').dayKeys,
    ['monday', 'wednesday']
  );
});

test('supports favorites, feedback, and dashboard summary endpoints', async () => {
  const registration = await registerUser();
  const token = registration.token;

  await request(app)
    .put('/profile/me')
    .set('Authorization', `Bearer ${token}`)
    .send({
      weight: 70,
      height: 175,
      goal: 'maintain',
    });

  const meal = await Meal.create({
    name: 'Dashboard Chicken Bowl',
    calories: 500,
    protein: 32,
    fat: 12,
    carbs: 40,
    group: 'gà',
    ingredients: [
      { name: 'chicken', quantity: 100, unit: 'g' },
    ],
    instructions: 'Meal for dashboard test',
    image_url: '/images/dashboard-chicken-bowl.jpg',
  });

  const favoriteResponse = await request(app)
    .post(`/meals/${meal._id}/favorite`)
    .set('Authorization', `Bearer ${token}`)
    .send({ isFavorite: true });

  assert.equal(favoriteResponse.statusCode, 200);
  assert.equal(favoriteResponse.body.isFavorite, true);

  const feedbackResponse = await request(app)
    .put(`/meals/${meal._id}/feedback`)
    .set('Authorization', `Bearer ${token}`)
    .send({ sentiment: 'like', note: 'Great post-workout meal' });

  assert.equal(feedbackResponse.statusCode, 200);
  assert.equal(feedbackResponse.body.feedback.sentiment, 'like');

  const interactionsResponse = await request(app)
    .get('/meals/interactions/me')
    .set('Authorization', `Bearer ${token}`);

  assert.equal(interactionsResponse.statusCode, 200);
  assert.deepEqual(interactionsResponse.body.favoriteMealIds, [meal._id.toString()]);
  assert.equal(interactionsResponse.body.feedbackByMealId[meal._id.toString()].sentiment, 'like');

  const favoritesResponse = await request(app)
    .get('/meals/favorites/me')
    .set('Authorization', `Bearer ${token}`);

  assert.equal(favoritesResponse.statusCode, 200);
  assert.equal(favoritesResponse.body.data.length, 1);
  assert.equal(favoritesResponse.body.data[0].name, 'Dashboard Chicken Bowl');

  const saveHistoryResponse = await request(app)
    .post('/meal-history')
    .set('Authorization', `Bearer ${token}`)
    .send({
      day: 'friday',
      meals: [
        {
          mealId: meal._id.toString(),
          mealName: meal.name,
          mealType: 'dinner',
          ingredients: meal.ingredients,
          calories: meal.calories,
          protein: meal.protein,
          fat: meal.fat,
          carbs: meal.carbs,
          image_url: meal.image_url,
        },
      ],
    });

  assert.equal(saveHistoryResponse.statusCode, 200);

  const dashboardResponse = await request(app)
    .get('/dashboard/me')
    .set('Authorization', `Bearer ${token}`);

  assert.equal(dashboardResponse.statusCode, 200);
  assert.equal(dashboardResponse.body.dashboard.summary.favoriteMealsCount, 1);
  assert.equal(dashboardResponse.body.dashboard.summary.likedMealsCount, 1);
  assert.equal(dashboardResponse.body.dashboard.summary.totalMealsLogged, 1);
  assert.equal(dashboardResponse.body.dashboard.summary.totalCaloriesThisWeek, 500);
  assert.equal(dashboardResponse.body.dashboard.favoriteMeals.length, 1);
  assert.equal(dashboardResponse.body.dashboard.favoriteMeals[0].name, 'Dashboard Chicken Bowl');
  assert.equal(dashboardResponse.body.dashboard.feedbackByMealId[meal._id.toString()].sentiment, 'like');
});
