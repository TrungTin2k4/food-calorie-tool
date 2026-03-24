const Ingredient = require('../models/Ingredient');
const Meal = require('../models/Meal');
const MealHistory = require('../models/MealHistory');
const HttpError = require('../utils/httpError');
const { buildListMeta, parseListQuery } = require('../utils/listQuery');
const {
  buildIngredientLookupList,
  findIngredientMatchForEntry,
  normalizeDatabaseUnit,
  normalizeIngredientEntries,
  normalizeIngredientEntry,
  normalizeName,
  parseLegacyIngredientString,
  serializeIngredientItems,
  serializeIngredientLabels,
  serializeMealForClient,
} = require('../utils/ingredientEntries');

const VALID_DAYS = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];
const DAY_LABELS = {
  monday: 'Thứ 2',
  tuesday: 'Thứ 3',
  wednesday: 'Thứ 4',
  thursday: 'Thứ 5',
  friday: 'Thứ 6',
  saturday: 'Thứ 7',
  sunday: 'Chủ nhật',
};

function coerceNullableNumber(value) {
  if (value === undefined) {
    return undefined;
  }

  if (value === null || value === '') {
    return null;
  }

  const parsed = Number(value);
  return Number.isNaN(parsed) ? undefined : parsed;
}

function serializeIngredientForClient(ingredient) {
  return {
    ...ingredient,
    aliases: Array.isArray(ingredient.aliases) ? ingredient.aliases : [],
  };
}

function buildMealMutation(payload = {}, currentMeal = null) {
  const base = currentMeal ? currentMeal.toObject() : {};
  const normalizedIngredients = normalizeIngredientEntries(
    payload.ingredientItems ?? payload.ingredients ?? base.ingredients ?? []
  );

  return {
    name: typeof payload.name === 'string' ? payload.name.trim() : base.name,
    calories: coerceNullableNumber(payload.calories) ?? base.calories ?? 0,
    protein: coerceNullableNumber(payload.protein) ?? base.protein ?? 0,
    fat: coerceNullableNumber(payload.fat) ?? base.fat ?? 0,
    carbs: coerceNullableNumber(payload.carbs) ?? base.carbs ?? 0,
    group: typeof payload.group === 'string' ? payload.group.trim() : base.group,
    ingredients: normalizedIngredients,
    ingredientSchemaVersion: 2,
    instructions:
      typeof payload.instructions === 'string'
        ? payload.instructions.trim()
        : base.instructions,
    image_url:
      payload.image_url === null
        ? null
        : typeof payload.image_url === 'string'
          ? payload.image_url.trim()
          : base.image_url,
  };
}

function buildIngredientMutation(payload = {}, currentIngredient = null) {
  const base = currentIngredient ? currentIngredient.toObject() : {};

  return {
    name: typeof payload.name === 'string' ? payload.name.toLowerCase().trim() : base.name,
    price: coerceNullableNumber(payload.price) ?? base.price ?? 0,
    unit: typeof payload.unit === 'string' ? payload.unit.trim() : base.unit || 'kg',
    aliases: Array.isArray(payload.aliases) ? payload.aliases : base.aliases || [],
    image_url:
      payload.image_url === null
        ? null
        : typeof payload.image_url === 'string'
          ? payload.image_url.trim()
          : base.image_url,
    category:
      payload.category === null
        ? null
        : typeof payload.category === 'string'
          ? payload.category.trim()
          : base.category,
  };
}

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

function computePortionPrice(ingredient, quantity, unit) {
  if (!ingredient) return 0;

  const price = ingredient.price || 0;
  const dbUnit = normalizeDatabaseUnit(ingredient.unit || '');
  const normalizedQuantity = quantity || 0;
  const normalizedUnit = normalizeDatabaseUnit(unit || '');

  if (!normalizedQuantity && !normalizedUnit) {
    return price;
  }

  if (dbUnit === 'kg') {
    if (normalizedUnit === 'g') return price * (normalizedQuantity / 1000);
    if (normalizedUnit === 'kg') return price * normalizedQuantity;
  }

  if (dbUnit === '100g') {
    if (normalizedUnit === 'g') return price * (normalizedQuantity / 100);
    if (normalizedUnit === '100g') return price * normalizedQuantity;
  }

  if (dbUnit === 'l') {
    if (normalizedUnit === 'ml') return price * (normalizedQuantity / 1000);
    if (normalizedUnit === 'l') return price * normalizedQuantity;
  }

  if (dbUnit === 'tray10') {
    if (normalizedUnit === 'piece' || normalizedUnit === 'egg') {
      return price * (normalizedQuantity / 10);
    }

    if (normalizedUnit === 'tray10') {
      return price * normalizedQuantity;
    }
  }

  if (dbUnit === 'bunch' && (!normalizedUnit || normalizedUnit === 'bunch')) {
    return price * (normalizedQuantity || 1);
  }

  if (dbUnit === 'box' && (!normalizedUnit || normalizedUnit === 'box')) {
    return price * (normalizedQuantity || 1);
  }

  if (dbUnit === 'jar' && (!normalizedUnit || normalizedUnit === 'jar')) {
    return price * (normalizedQuantity || 1);
  }

  if (dbUnit === 'piece' && (!normalizedUnit || normalizedUnit === 'piece' || normalizedUnit === 'egg')) {
    return price * (normalizedQuantity || 1);
  }

  if (dbUnit === 'pack' && (!normalizedUnit || normalizedUnit === 'pack')) {
    return price * (normalizedQuantity || 1);
  }

  return price;
}

function aggregateMealHistoryIngredients(mealHistoryMeals, ingredientList) {
  const groupedIngredients = new Map();

  mealHistoryMeals.forEach(meal => {
    const normalizedIngredients = normalizeIngredientEntries(meal.ingredients);

    normalizedIngredients.forEach(entry => {
      const matchedIngredient = findIngredientMatchForEntry(entry, ingredientList);
      const key = matchedIngredient?.id
        ? `id:${matchedIngredient.id}:${entry.unit}`
        : `name:${normalizeName(entry.name)}:${entry.unit}`;

      const existing = groupedIngredients.get(key);
      const nextQuantity = (existing?.quantity || 0) + (entry.quantity || 0);

      groupedIngredients.set(key, {
        baseEntry: {
          ...entry,
          ingredientId: matchedIngredient?._id || entry.ingredientId || null,
          quantity: nextQuantity || entry.quantity,
        },
        ingredient: matchedIngredient,
        mealNames: [...new Set([...(existing?.mealNames || []), meal.mealName])],
        mealTypes: [...new Set([...(existing?.mealTypes || []), meal.mealType])],
      });
    });
  });

  return [...groupedIngredients.values()].map(item => {
    const quantity = item.baseEntry.quantity;
    const price = computePortionPrice(item.ingredient, quantity, item.baseEntry.unit);

    return {
      ingredientId: item.ingredient?._id?.toString() || item.baseEntry.ingredientId?.toString() || null,
      name: item.baseEntry.displayText,
      ingredientItem: serializeIngredientItems([item.baseEntry])[0],
      quantity,
      unit: item.baseEntry.unit || null,
      price,
      image_url: item.ingredient ? item.ingredient.image_url : null,
      category: item.ingredient ? item.ingredient.category : null,
      mealNames: item.mealNames,
      mealTypes: item.mealTypes,
    };
  });
}

async function listMeals(query = {}) {
  const hasQuery = Object.keys(query).length > 0;

  if (!hasQuery) {
    const items = await Meal.find().sort({ name: 1 }).lean();

    return {
      items: items.map(serializeMealForClient),
      meta: buildListMeta({
        total: items.length,
        page: 1,
        limit: items.length || 1,
        sortBy: 'name',
        sortOrder: 1,
      }),
    };
  }

  const queryOptions = parseListQuery(query, { defaultLimit: 20, defaultSortBy: 'name' });
  const mongoQuery = {};

  if (queryOptions.search) {
    const searchRegex = new RegExp(queryOptions.search, 'i');
    mongoQuery.$or = [{ name: searchRegex }, { group: searchRegex }];
  }

  if (query.group) {
    mongoQuery.group = new RegExp(`^${String(query.group).trim()}$`, 'i');
  }

  const [items, total] = await Promise.all([
    Meal.find(mongoQuery)
      .sort({ [queryOptions.sortBy]: queryOptions.sortOrder, name: 1 })
      .skip(queryOptions.skip)
      .limit(queryOptions.limit)
      .lean(),
    Meal.countDocuments(mongoQuery),
  ]);

  return {
    items: items.map(serializeMealForClient),
    meta: buildListMeta({
      total,
      page: queryOptions.page,
      limit: queryOptions.limit,
      sortBy: queryOptions.sortBy,
      sortOrder: queryOptions.sortOrder,
    }),
  };
}

async function getMealById(mealId) {
  const meal = await Meal.findById(mealId).lean();

  if (!meal) {
    throw new HttpError(404, 'Meal not found');
  }

  return serializeMealForClient(meal);
}

async function createMeal(payload) {
  if (!payload?.name || typeof payload.name !== 'string') {
    throw new HttpError(400, 'Meal name is required');
  }

  const existingMeal = await Meal.findOne({ name: payload.name.trim() });
  if (existingMeal) {
    throw new HttpError(400, 'Meal already exists');
  }

  const meal = await Meal.create(buildMealMutation(payload));
  return serializeMealForClient(meal.toObject());
}

async function updateMeal(mealId, payload) {
  const meal = await Meal.findById(mealId);

  if (!meal) {
    throw new HttpError(404, 'Meal not found');
  }

  const mutation = buildMealMutation(payload, meal);
  Object.assign(meal, mutation);
  await meal.save();

  return serializeMealForClient(meal.toObject());
}

async function deleteMeal(mealId) {
  const meal = await Meal.findByIdAndDelete(mealId);

  if (!meal) {
    throw new HttpError(404, 'Meal not found');
  }

  return serializeMealForClient(meal.toObject());
}

async function listIngredients(query = {}) {
  const hasQuery = Object.keys(query).length > 0;

  if (!hasQuery) {
    const items = await Ingredient.find().sort({ name: 1 }).lean();

    return {
      items: items.map(serializeIngredientForClient),
      meta: buildListMeta({
        total: items.length,
        page: 1,
        limit: items.length || 1,
        sortBy: 'name',
        sortOrder: 1,
      }),
    };
  }

  const queryOptions = parseListQuery(query, { defaultLimit: 20, defaultSortBy: 'name' });
  const mongoQuery = {};

  if (queryOptions.search) {
    const searchRegex = new RegExp(queryOptions.search, 'i');
    mongoQuery.$or = [{ name: searchRegex }, { aliases: searchRegex }, { category: searchRegex }];
  }

  if (query.category) {
    mongoQuery.category = new RegExp(`^${String(query.category).trim()}$`, 'i');
  }

  const [items, total] = await Promise.all([
    Ingredient.find(mongoQuery)
      .sort({ [queryOptions.sortBy]: queryOptions.sortOrder, name: 1 })
      .skip(queryOptions.skip)
      .limit(queryOptions.limit)
      .lean(),
    Ingredient.countDocuments(mongoQuery),
  ]);

  return {
    items: items.map(serializeIngredientForClient),
    meta: buildListMeta({
      total,
      page: queryOptions.page,
      limit: queryOptions.limit,
      sortBy: queryOptions.sortBy,
      sortOrder: queryOptions.sortOrder,
    }),
  };
}

async function getIngredientById(ingredientId) {
  const ingredient = await Ingredient.findById(ingredientId).lean();

  if (!ingredient) {
    throw new HttpError(404, 'Ingredient not found');
  }

  return serializeIngredientForClient(ingredient);
}

async function saveIngredient(payload) {
  const { name, price, unit, image_url, category, aliases = [] } = payload || {};

  if (!name || typeof name !== 'string') {
    throw new HttpError(400, 'Ingredient name is required');
  }

  const ingredient = await Ingredient.findOneAndUpdate(
    { name: name.toLowerCase() },
    buildIngredientMutation({ name, price, unit, aliases, image_url, category }),
    { upsert: true, new: true }
  );

  return serializeIngredientForClient(ingredient.toObject());
}

async function updateIngredient(ingredientId, payload) {
  const ingredient = await Ingredient.findById(ingredientId);

  if (!ingredient) {
    throw new HttpError(404, 'Ingredient not found');
  }

  const mutation = buildIngredientMutation(payload, ingredient);
  Object.assign(ingredient, mutation);
  await ingredient.save();

  return serializeIngredientForClient(ingredient.toObject());
}

async function deleteIngredient(ingredientId) {
  const ingredient = await Ingredient.findByIdAndDelete(ingredientId);

  if (!ingredient) {
    throw new HttpError(404, 'Ingredient not found');
  }

  return serializeIngredientForClient(ingredient.toObject());
}

async function getIngredientsByUserDay(userId, day) {
  const normalizedDay = normalizeDay(day);
  const mealHistory = await MealHistory.findOne({ userId, day: normalizedDay }).lean();

  if (!mealHistory || !mealHistory.meals || mealHistory.meals.length === 0) {
    throw new HttpError(404, 'No meals found for this day');
  }

  const ingredientList = buildIngredientLookupList(await Ingredient.find().lean());
  const ingredients = aggregateMealHistoryIngredients(mealHistory.meals, ingredientList);
  const totalPrice = ingredients.reduce((sum, item) => sum + (item.price || 0), 0);

  return {
    day: normalizedDay,
    dayLabel: DAY_LABELS[normalizedDay],
    ingredients,
    totalPrice,
  };
}

async function getWeeklyIngredientsForUser(userId) {
  const ingredientList = buildIngredientLookupList(await Ingredient.find().lean());
  const mealHistories = await MealHistory.find({ userId }).sort({ day: 1 }).lean();

  if (!mealHistories.length) {
    return {
      days: [],
      ingredients: [],
      totalPrice: 0,
      totalItems: 0,
    };
  }

  const days = [];
  const weeklyGrouped = new Map();

  for (const history of mealHistories) {
    const dayIngredients = aggregateMealHistoryIngredients(history.meals || [], ingredientList);
    const dayTotalPrice = dayIngredients.reduce((sum, item) => sum + (item.price || 0), 0);
    const dayLabel = DAY_LABELS[history.day] || history.day;

    days.push({
      day: history.day,
      dayLabel,
      ingredients: dayIngredients,
      totalPrice: dayTotalPrice,
    });

    for (const ingredient of dayIngredients) {
      const key = ingredient.ingredientId != null
        ? `id:${ingredient.ingredientId}:${ingredient.unit}`
        : `name:${normalizeName(ingredient.ingredientItem?.name || ingredient.name)}:${ingredient.unit}`;

      const existing = weeklyGrouped.get(key);

      if (existing) {
        existing.quantity += ingredient.quantity || 0;
        existing.price += ingredient.price || 0;
        existing.dayLabels = [...new Set([...existing.dayLabels, dayLabel])];
        existing.dayKeys = [...new Set([...existing.dayKeys, history.day])];
        existing.mealNames = [...new Set([...existing.mealNames, ...(ingredient.mealNames || [])])];
        existing.mealTypes = [...new Set([...existing.mealTypes, ...(ingredient.mealTypes || [])])];
      } else {
        weeklyGrouped.set(key, {
          ingredientId: ingredient.ingredientId,
          name: ingredient.name,
          ingredientItem: ingredient.ingredientItem,
          quantity: ingredient.quantity || 0,
          unit: ingredient.unit,
          price: ingredient.price || 0,
          image_url: ingredient.image_url,
          category: ingredient.category,
          dayLabels: [dayLabel],
          dayKeys: [history.day],
          mealNames: ingredient.mealNames || [],
          mealTypes: ingredient.mealTypes || [],
        });
      }
    }
  }

  const ingredients = [...weeklyGrouped.values()].sort((a, b) => {
    const categoryA = (a.category || '').toString();
    const categoryB = (b.category || '').toString();
    if (categoryA != categoryB) {
      return categoryA.localeCompare(categoryB);
    }

    return a.name.toString().localeCompare(b.name.toString());
  });

  return {
    days,
    ingredients,
    totalPrice: ingredients.reduce((sum, item) => sum + (item.price || 0), 0),
    totalItems: ingredients.length,
  };
}

async function calcMealCost(meal, ingredientList) {
  const normalizedIngredients = normalizeIngredientEntries(meal.ingredients);

  return normalizedIngredients.reduce((sum, entry) => {
    const ingredient = findIngredientMatchForEntry(entry, ingredientList);
    return sum + computePortionPrice(ingredient, entry.quantity, entry.unit);
  }, 0);
}

async function getMealIngredientCosts(mealId) {
  const meal = await Meal.findById(mealId).lean();

  if (!meal) {
    throw new HttpError(404, 'Meal not found');
  }

  const ingredientList = buildIngredientLookupList(await Ingredient.find().lean());
  const normalizedIngredients = normalizeIngredientEntries(meal.ingredients);
  let totalCost = 0;

  const detail = normalizedIngredients.map(entry => {
    const ingredient = findIngredientMatchForEntry(entry, ingredientList);
    const price = computePortionPrice(ingredient, entry.quantity, entry.unit);
    totalCost += price;

    return {
      original: entry.displayText,
      ingredientId: ingredient?._id?.toString() || entry.ingredientId?.toString() || null,
      ingredientItem: serializeIngredientItems([entry])[0],
      amount: entry.quantity,
      amountUnit: entry.unit,
      matchedIngredient: ingredient ? ingredient.name : null,
      unit: ingredient ? ingredient.unit : null,
      price,
    };
  });

  return {
    mealId: meal._id,
    name: meal.name,
    calories: meal.calories || 0,
    group: meal.group,
    ingredients: detail,
    ingredientItems: serializeIngredientItems(meal.ingredients),
    ingredientLabels: serializeIngredientLabels(meal.ingredients),
    totalCostPerPerson: Math.round(totalCost),
  };
}

module.exports = {
  aggregateMealHistoryIngredients,
  buildIngredientLookupList,
  calcMealCost,
  createMeal,
  computePortionPrice,
  deleteIngredient,
  deleteMeal,
  findIngredientMatchForEntry,
  getIngredientsByUserDay,
  getWeeklyIngredientsForUser,
  getIngredientById,
  getMealIngredientCosts,
  getMealById,
  listIngredients,
  listMeals,
  normalizeDay,
  normalizeIngredientEntries,
  normalizeIngredientEntry,
  parseIngredientString: parseLegacyIngredientString,
  saveIngredient,
  serializeIngredientItems,
  serializeIngredientLabels,
  serializeMealForClient,
  updateIngredient,
  updateMeal,
};
