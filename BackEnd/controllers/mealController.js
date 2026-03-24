const { shouldReturnMeta } = require('../utils/listQuery');
const {
  createMeal,
  deleteMeal,
  getMealById,
  getMealIngredientCosts,
  listMeals,
  updateMeal,
} = require('../services/ingredientService');
const {
  getFavoriteMealsForUser,
  getMealInteractionsForUser,
  setMealFeedbackForUser,
  toggleFavoriteMealForUser,
} = require('../services/mealInteractionService');

async function getMeals(req, res) {
  const result = await listMeals(req.query || {});

  if (shouldReturnMeta(req.query || {})) {
    return res.status(200).json({ data: result.items, meta: result.meta });
  }

  return res.status(200).json(result.items);
}

async function getMeal(req, res) {
  const meal = await getMealById(req.params.mealId);
  res.status(200).json(meal);
}

async function createMealRecord(req, res) {
  const meal = await createMeal(req.body || {});
  res.status(201).json({ message: 'Meal created successfully', meal });
}

async function updateMealRecord(req, res) {
  const meal = await updateMeal(req.params.mealId, req.body || {});
  res.status(200).json({ message: 'Meal updated successfully', meal });
}

async function deleteMealRecord(req, res) {
  const meal = await deleteMeal(req.params.mealId);
  res.status(200).json({ message: 'Meal deleted successfully', meal });
}

async function getMealCosts(req, res) {
  const data = await getMealIngredientCosts(req.params.mealId);
  res.status(200).json(data);
}

async function getMyFavoriteMeals(req, res) {
  const favorites = await getFavoriteMealsForUser(req.auth.userId);
  res.status(200).json({ data: favorites });
}

async function getMyMealInteractions(req, res) {
  const interactions = await getMealInteractionsForUser(req.auth.userId);
  res.status(200).json(interactions);
}

async function toggleFavoriteForCurrentUser(req, res) {
  const result = await toggleFavoriteMealForUser(
    req.auth.userId,
    req.params.mealId,
    req.body?.isFavorite
  );

  res.status(200).json({
    message: result.isFavorite ? 'Meal added to favorites' : 'Meal removed from favorites',
    ...result,
  });
}

async function setFeedbackForCurrentUser(req, res) {
  const result = await setMealFeedbackForUser(
    req.auth.userId,
    req.params.mealId,
    req.body || {}
  );

  res.status(200).json({
    message: result.sentiment ? 'Meal feedback saved' : 'Meal feedback cleared',
    feedback: result,
  });
}

module.exports = {
  createMealRecord,
  deleteMealRecord,
  getMyFavoriteMeals,
  getMyMealInteractions,
  getMeal,
  getMealCosts,
  getMeals,
  setFeedbackForCurrentUser,
  toggleFavoriteForCurrentUser,
  updateMealRecord,
};
