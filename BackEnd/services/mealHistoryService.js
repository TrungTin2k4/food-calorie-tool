const Meal = require('../models/Meal');
const MealHistory = require('../models/MealHistory');
const HttpError = require('../utils/httpError');
const {
  normalizeIngredientEntries,
  serializeIngredientItems,
  serializeIngredientLabels,
} = require('../utils/ingredientEntries');

const VALID_DAYS = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];
const VALID_MEAL_TYPES = ['breakfast', 'lunch', 'dinner'];

function normalizeDay(day) {
  const normalizedDay = String(day || '').toLowerCase();

  if (!VALID_DAYS.includes(normalizedDay)) {
    throw new HttpError(
      400,
      'Invalid day. Must be one of: monday, tuesday, wednesday, thursday, friday, saturday, sunday'
    );
  }

  return normalizedDay;
}

async function normalizeMealItem(meal, index) {
  if (!meal || typeof meal !== 'object') {
    throw new HttpError(400, `Meal at index ${index} is invalid`);
  }

  if (!meal.mealId || !meal.mealName || !meal.mealType) {
    throw new HttpError(400, `mealId, mealName, and mealType are required for item ${index + 1}`);
  }

  if (!VALID_MEAL_TYPES.includes(String(meal.mealType).toLowerCase())) {
    throw new HttpError(400, `Invalid mealType for item ${index + 1}`);
  }

  let normalizedIngredients = normalizeIngredientEntries(meal.ingredients);
  const linkedMeal = await Meal.findById(meal.mealId).select('ingredients').lean();

  if (linkedMeal?.ingredients?.length) {
    normalizedIngredients = normalizeIngredientEntries(linkedMeal.ingredients);
  }

  return {
    mealId: meal.mealId,
    mealName: meal.mealName,
    mealType: String(meal.mealType).toLowerCase(),
    ingredients: normalizedIngredients,
    ingredientSchemaVersion: 2,
    calories: meal.calories || 0,
    protein: meal.protein || 0,
    fat: meal.fat || 0,
    carbs: meal.carbs || 0,
    image_url: meal.image_url || null,
  };
}

async function normalizeMealHistoryPayload({ day, meals }) {
  if (!Array.isArray(meals) || meals.length === 0) {
    throw new HttpError(400, 'day and meals array are required');
  }

  return {
    day: normalizeDay(day),
    meals: await Promise.all(meals.map(normalizeMealItem)),
  };
}

function serializeMealHistory(mealHistory) {
  const serialized = typeof mealHistory.toObject === 'function'
    ? mealHistory.toObject()
    : JSON.parse(JSON.stringify(mealHistory));

  serialized.meals = (serialized.meals || []).map(meal => ({
    ...meal,
    ingredients: serializeIngredientLabels(meal.ingredients),
    ingredientItems: serializeIngredientItems(meal.ingredients),
  }));

  return serialized;
}

async function saveMealHistoryForUser({ userId, day, meals }) {
  const normalizedPayload = await normalizeMealHistoryPayload({ day, meals });

  let mealHistory = await MealHistory.findOne({
    userId,
    day: normalizedPayload.day,
  });

  if (mealHistory) {
    mealHistory.meals = normalizedPayload.meals;
    mealHistory.dateAdded = new Date();
  } else {
    mealHistory = new MealHistory({
      userId,
      day: normalizedPayload.day,
      meals: normalizedPayload.meals,
    });
  }

  await mealHistory.save();
  return mealHistory;
}

async function getMealHistoryForUserDay(userId, day) {
  const normalizedDay = normalizeDay(day);
  const mealHistory = await MealHistory.findOne({ userId, day: normalizedDay }).populate('meals.mealId');

  if (!mealHistory) {
    throw new HttpError(404, 'No meal history found for this day');
  }

  return mealHistory;
}

async function getMealHistoriesForUser(userId) {
  return MealHistory.find({ userId }).populate('meals.mealId').sort({ day: 1 });
}

async function deleteMealHistoryForUserDay(userId, day) {
  const normalizedDay = normalizeDay(day);
  const deletedHistory = await MealHistory.findOneAndDelete({
    userId,
    day: normalizedDay,
  });

  if (!deletedHistory) {
    throw new HttpError(404, 'No meal history found for this day');
  }
}

module.exports = {
  VALID_DAYS,
  deleteMealHistoryForUserDay,
  getMealHistoriesForUser,
  getMealHistoryForUserDay,
  saveMealHistoryForUser,
  serializeMealHistory,
};
