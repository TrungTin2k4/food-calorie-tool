const {
  deleteIngredient,
  getIngredientsByUserDay,
  getWeeklyIngredientsForUser,
  getIngredientById,
  listIngredients,
  saveIngredient,
  updateIngredient,
} = require('../services/ingredientService');
const { shouldReturnMeta } = require('../utils/listQuery');

async function getMyIngredientsByDay(req, res) {
  const data = await getIngredientsByUserDay(req.auth.userId, req.params.day);
  res.status(200).json(data);
}

async function getMyWeeklyIngredients(req, res) {
  const data = await getWeeklyIngredientsForUser(req.auth.userId);
  res.status(200).json(data);
}

async function getUserIngredientsByDay(req, res) {
  const data = await getIngredientsByUserDay(req.params.userId, req.params.day);
  res.status(200).json(data);
}

async function createOrUpdateIngredient(req, res) {
  const ingredient = await saveIngredient(req.body || {});
  res.status(200).json({ message: 'Ingredient saved successfully', ingredient });
}

async function getIngredients(req, res) {
  const result = await listIngredients(req.query || {});

  if (shouldReturnMeta(req.query || {})) {
    return res.status(200).json({ data: result.items, meta: result.meta });
  }

  return res.status(200).json(result.items);
}

async function getIngredient(req, res) {
  const ingredient = await getIngredientById(req.params.ingredientId);
  res.status(200).json(ingredient);
}

async function updateIngredientRecord(req, res) {
  const ingredient = await updateIngredient(req.params.ingredientId, req.body || {});
  res.status(200).json({ message: 'Ingredient updated successfully', ingredient });
}

async function deleteIngredientRecord(req, res) {
  const ingredient = await deleteIngredient(req.params.ingredientId);
  res.status(200).json({ message: 'Ingredient deleted successfully', ingredient });
}

module.exports = {
  createOrUpdateIngredient,
  deleteIngredientRecord,
  getIngredient,
  getIngredients,
  getMyIngredientsByDay,
  getMyWeeklyIngredients,
  getUserIngredientsByDay,
  updateIngredientRecord,
};
