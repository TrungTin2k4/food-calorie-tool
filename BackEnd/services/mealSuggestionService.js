const Meal = require('../models/Meal');
const HttpError = require('../utils/httpError');
const {
  normalizeIngredientEntries,
  serializeMealForClient,
} = require('../utils/ingredientEntries');

function normalizeStringArray(values) {
  if (!Array.isArray(values)) {
    return [];
  }

  return values
    .filter(value => typeof value === 'string')
    .map(value => value.trim().toLowerCase())
    .filter(Boolean);
}

function calculateTargetCalories({
  weight,
  height,
  age,
  gender,
  activity_level,
  overrideTargetCalories,
}) {
  let goal = 'maintain';

  const heightInMeters = height / 100;
  const bmi = weight / (heightInMeters * heightInMeters);
  if (bmi >= 25) goal = 'lose';
  else if (bmi < 18.5) goal = 'gain';

  let targetCaloriesPerDay;

  if (overrideTargetCalories) {
    targetCaloriesPerDay = Number(overrideTargetCalories);
  } else {
    const userAge = age || 30;
    const genderConstant = gender === 'female' ? -161 : 5;
    const bmr = 10 * weight + 6.25 * height - 5 * userAge + genderConstant;
    const activityFactor = activity_level === 'frequent' ? 1.55 : 1.2;

    targetCaloriesPerDay = bmr * activityFactor;

    if (goal === 'lose') targetCaloriesPerDay *= 0.8;
    else if (goal === 'gain') targetCaloriesPerDay *= 1.3;
  }

  return {
    goal,
    bmi,
    targetCaloriesPerDay: Math.round(targetCaloriesPerDay),
  };
}

function filterMealsByDislikes(allMeals, dislikes = {}) {
  const dislikedMeals = new Set(normalizeStringArray(dislikes.dislikedMeals));
  const dislikedGroups = new Set(normalizeStringArray(dislikes.dislikedGroups));
  const dislikedIngredients = normalizeStringArray(dislikes.dislikedIngredients);

  return allMeals.filter(meal => {
    const mealName = String(meal.name || '').toLowerCase();
    const mealGroup = String(meal.group || '').toLowerCase();
    const mealIngredients = normalizeIngredientEntries(meal.ingredients)
      .map(ingredient => ingredient.name || '')
      .filter(Boolean);

    if (dislikedMeals.has(mealName)) return false;
    if (dislikedGroups.has(mealGroup)) return false;
    if (mealIngredients.some(ingredient => dislikedIngredients.some(disliked => ingredient.includes(disliked)))) {
      return false;
    }

    return true;
  });
}

function runGeneticAlgorithmSplit(meals, targetCalories, dislikes = {}) {
  const heavyBreakfastGroups = ['phở', 'bún', 'xôi', 'cơm', 'cháo'];
  const lightBreakfastGroups = [
    'sữa chua',
    'trái cây',
    'yến mạch',
    'bánh mì',
    'sữa bò',
    'sữa hạt',
    'sữa yến mạch',
    'hạt',
  ];
  const heavyMealGroups = [
    'gà',
    'cá',
    'thịt heo',
    'thịt bò',
    'hải sản',
    'cơm',
    'cháo',
    'phở',
    'bún',
  ];

  const populationSize = 100;
  const generations = 50;
  const mutationRate = 0.1;

  const dislikedBreakfastGroups = normalizeStringArray(dislikes.dislikedBreakfastGroups);
  const dislikedLunchGroups = normalizeStringArray(dislikes.dislikedLunchGroups);
  const dislikedDinnerGroups = normalizeStringArray(dislikes.dislikedDinnerGroups);

  const breakfastHeavyPool = meals.filter(meal =>
    heavyBreakfastGroups.some(group => String(meal.name || '').toLowerCase().includes(group)) &&
    !dislikedBreakfastGroups.includes(String(meal.group || '').toLowerCase())
  );

  const breakfastLightPool = meals.filter(meal =>
    lightBreakfastGroups.includes(String(meal.group || '').toLowerCase()) &&
    !dislikedBreakfastGroups.includes(String(meal.group || '').toLowerCase())
  );

  const lunchPool = meals.filter(meal =>
    heavyMealGroups.includes(String(meal.group || '').toLowerCase()) &&
    !dislikedLunchGroups.includes(String(meal.group || '').toLowerCase())
  );

  const dinnerPool = meals.filter(meal =>
    heavyMealGroups.includes(String(meal.group || '').toLowerCase()) &&
    !dislikedDinnerGroups.includes(String(meal.group || '').toLowerCase())
  );

  if ((breakfastHeavyPool.length + breakfastLightPool.length) < 1 || lunchPool.length < 2 || dinnerPool.length < 1) {
    return { breakfast: [], lunch: [], dinner: [] };
  }

  function getUniqueMeals(count, usedIds, pool) {
    const selected = [];
    let attempts = 0;

    while (selected.length < count && attempts < 50) {
      const meal = pool[Math.floor(Math.random() * pool.length)];
      if (meal && !usedIds.has(meal._id.toString())) {
        selected.push(meal);
        usedIds.add(meal._id.toString());
      }
      attempts++;
    }

    return selected;
  }

  function pickBreakfast(usedIds) {
    if (Math.random() < 0.3 && breakfastHeavyPool.length > 0) {
      return getUniqueMeals(1, usedIds, breakfastHeavyPool);
    }

    const count = Math.random() < 0.5 ? 2 : 3;
    return getUniqueMeals(count, usedIds, breakfastLightPool);
  }

  function createIndividual() {
    const used = new Set();
    const individual = {
      breakfast: pickBreakfast(used),
      lunch: getUniqueMeals(2, used, lunchPool),
      dinner: getUniqueMeals(1, used, dinnerPool),
    };

    if (individual.breakfast.length < 1 || individual.lunch.length < 2 || individual.dinner.length < 1) {
      return createIndividual();
    }

    return individual;
  }

  function totalCalories(individual) {
    return [...individual.breakfast, ...individual.lunch, ...individual.dinner].reduce(
      (sum, meal) => sum + (meal.calories || 0),
      0
    );
  }

  function fitness(individual) {
    const total = totalCalories(individual);
    return total > targetCalories ? -Infinity : total;
  }

  function isValid(individual) {
    const allMeals = [...individual.breakfast, ...individual.lunch, ...individual.dinner];
    if (allMeals.length < 4) return false;

    const allIds = allMeals.map(meal => meal._id.toString());
    return new Set(allIds).size === allIds.length;
  }

  function selection(population) {
    return population
      .filter(individual => fitness(individual) !== -Infinity && isValid(individual))
      .sort((a, b) => fitness(b) - fitness(a))
      .slice(0, populationSize / 2);
  }

  function crossover(parentOne, parentTwo) {
    const child = {
      breakfast: [...parentOne.breakfast.slice(0, 1), ...parentTwo.breakfast.slice(1, 2)],
      lunch: [...parentTwo.lunch.slice(0, 1), ...parentOne.lunch.slice(1, 2)],
      dinner: [Math.random() > 0.5 ? parentOne.dinner[0] : parentTwo.dinner[0]],
    };

    const ids = new Set();
    const allMeals = [...child.breakfast, ...child.lunch, ...child.dinner];
    for (const meal of allMeals) {
      if (ids.has(meal._id.toString())) {
        return createIndividual();
      }
      ids.add(meal._id.toString());
    }

    return child;
  }

  function mutate(individual) {
    const allUsed = new Set(
      [...individual.breakfast, ...individual.lunch, ...individual.dinner].map(meal => meal._id.toString())
    );

    const mutateMeal = (pool, excludedIds) => {
      let meal;
      let attempts = 0;
      do {
        meal = pool[Math.floor(Math.random() * pool.length)];
        attempts++;
      } while (meal && excludedIds.has(meal._id.toString()) && attempts < 50);

      return meal || pool[0];
    };

    if (Math.random() < mutationRate) {
      individual.breakfast.forEach(meal => allUsed.delete(meal._id.toString()));
      individual.breakfast = pickBreakfast(allUsed);
      individual.breakfast.forEach(meal => allUsed.add(meal._id.toString()));
    }

    if (Math.random() < mutationRate) {
      const index = Math.floor(Math.random() * 2);
      allUsed.delete(individual.lunch[index]._id.toString());
      individual.lunch[index] = mutateMeal(lunchPool, allUsed);
      allUsed.add(individual.lunch[index]._id.toString());
    }

    if (Math.random() < mutationRate) {
      allUsed.delete(individual.dinner[0]._id.toString());
      individual.dinner[0] = mutateMeal(dinnerPool, allUsed);
      allUsed.add(individual.dinner[0]._id.toString());
    }

    if (!isValid(individual)) {
      return createIndividual();
    }

    return individual;
  }

  let population = Array.from({ length: populationSize }, createIndividual);

  for (let generation = 0; generation < generations; generation++) {
    const selected = selection(population);

    if (selected.length === 0) {
      const lastValidPopulation = population.filter(individual => fitness(individual) !== -Infinity && isValid(individual));
      if (lastValidPopulation.length > 0) {
        return lastValidPopulation.sort((a, b) => fitness(b) - fitness(a))[0];
      }

      return { breakfast: [], lunch: [], dinner: [] };
    }

    const newPopulation = [];
    while (newPopulation.length < populationSize) {
      const parentOne = selected[Math.floor(Math.random() * selected.length)];
      const parentTwo = selected[Math.floor(Math.random() * selected.length)];
      let child = crossover(parentOne, parentTwo);
      child = mutate(child);
      newPopulation.push(child);
    }

    population = newPopulation;
  }

  const finalSelection = selection(population);
  return finalSelection.length > 0 ? finalSelection[0] : { breakfast: [], lunch: [], dinner: [] };
}

async function suggestMeals(payload = {}) {
  const weight = Number(payload.weight);
  const height = Number(payload.height);
  const age = payload.age !== undefined && payload.age !== null && payload.age !== ''
    ? Number(payload.age)
    : undefined;

  const { goal, bmi, targetCaloriesPerDay } = calculateTargetCalories({
    ...payload,
    weight,
    height,
    age,
  });

  const allMeals = await Meal.find().lean();
  const filteredMeals = filterMealsByDislikes(allMeals, payload.dislikes || {});

  if (filteredMeals.length < 5) {
    throw new HttpError(500, 'Không đủ món ăn để gợi ý sau khi đã lọc theo sở thích của bạn.');
  }

  const bestMeal = runGeneticAlgorithmSplit(filteredMeals, targetCaloriesPerDay, payload.dislikes || {});

  if (!bestMeal || !bestMeal.breakfast || bestMeal.breakfast.length === 0) {
    throw new HttpError(500, 'Không thể tìm thấy thực đơn phù hợp với các điều kiện lọc. Vui lòng thử nới lỏng các yêu cầu.');
  }

  const selectedCalories = [...bestMeal.breakfast, ...bestMeal.lunch, ...bestMeal.dinner].reduce(
    (sum, meal) => sum + (meal.calories || 0),
    0
  );

  const serializeMealGroup = meals => meals.map(serializeMealForClient);

  return {
    targetCaloriesPerDay,
    selectedCalories: Math.round(selectedCalories),
    goal,
    bmi: bmi.toFixed(2),
    meals: [
      {
        meal: 'Bữa sáng',
        targetCalories: null,
        details: serializeMealGroup(bestMeal.breakfast),
      },
      {
        meal: 'Bữa chiều',
        targetCalories: null,
        details: serializeMealGroup(bestMeal.lunch),
      },
      {
        meal: 'Bữa tối',
        targetCalories: null,
        details: serializeMealGroup(bestMeal.dinner),
      },
    ],
  };
}

module.exports = {
  suggestMeals,
};
