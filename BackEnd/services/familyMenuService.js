const FamilyMenuResult = require('../models/FamilyMenuResult');
const Ingredient = require('../models/Ingredient');
const Meal = require('../models/Meal');
const HttpError = require('../utils/httpError');
const { buildIngredientLookupList, calcMealCost } = require('./ingredientService');

async function buildMealCosts() {
  const meals = await Meal.find().lean();
  const ingredients = await Ingredient.find().lean();

  if (!meals.length || !ingredients.length) {
    throw new HttpError(400, 'Thiếu dữ liệu món ăn hoặc nguyên liệu.');
  }

  const ingredientList = buildIngredientLookupList(ingredients);
  const mealCosts = [];

  for (const meal of meals) {
    const cost = await calcMealCost(meal, ingredientList);
    if (cost > 0) {
      mealCosts.push({ meal, cost });
    }
  }

  return mealCosts;
}

async function getFamilyMinimumCost() {
  const mealCosts = await buildMealCosts();

  if (mealCosts.length < 3) {
    throw new HttpError(400, 'Không đủ món có thể tính được giá.');
  }

  mealCosts.sort((a, b) => a.cost - b.cost);
  const cheapest3 = mealCosts.slice(0, 3);

  const dailyCostPerPerson = cheapest3.reduce((sum, item) => sum + (item.cost || 0), 0);
  const baseWeeklyCostPerPerson = dailyCostPerPerson * 7;
  const buffer = 50000;
  const weeklyCostPerPerson = baseWeeklyCostPerPerson + buffer;

  return {
    minCostPerPerson: Math.round(weeklyCostPerPerson),
    baseWeeklyCostPerPerson: Math.round(baseWeeklyCostPerPerson),
    buffer,
    dailyCostPerPerson: Math.round(dailyCostPerPerson),
    cheapestMeals: cheapest3.map(item => ({
      name: item.meal.name,
      cost: Math.round(item.cost || 0),
    })),
    note:
      'Ước tính 3 bữa/ngày x 7 ngày, chọn 3 món rẻ nhất từ danh sách Meal, dựa trên giá nguyên liệu. Cộng thêm 50.000đ buffer để linh động đổi món.',
  };
}

function pickMealsForOneDay(costList, cheapestMeals, maxPerPersonDay) {
  if (costList.length < 3) {
    return cheapestMeals;
  }

  const maxTries = 100;
  let bestCombo = cheapestMeals;
  let bestCost = cheapestMeals.reduce((sum, item) => sum + (item.cost || 0), 0);

  for (let attempt = 0; attempt < maxTries; attempt++) {
    const idx1 = Math.floor(Math.random() * costList.length);
    let idx2 = Math.floor(Math.random() * costList.length);
    let idx3 = Math.floor(Math.random() * costList.length);

    if (idx2 === idx1) idx2 = (idx2 + 1) % costList.length;
    if (idx3 === idx1 || idx3 === idx2) idx3 = (idx3 + 2) % costList.length;

    const combo = [costList[idx1], costList[idx2], costList[idx3]];
    const total = combo.reduce((sum, item) => sum + (item.cost || 0), 0);

    if (total <= maxPerPersonDay && total >= bestCost) {
      bestCombo = combo;
      bestCost = total;
    }
  }

  return bestCombo;
}

function pickOneFruit(fruitList) {
  if (!fruitList || fruitList.length === 0) return null;

  const sorted = [...fruitList].sort((a, b) => a.cost - b.cost);
  const limit = Math.min(5, sorted.length);
  return sorted[Math.floor(Math.random() * limit)];
}

async function generateFamilyMenu({ familySize, weeklyBudget }) {
  const parsedFamilySize = Number(familySize);
  const parsedWeeklyBudget = Number(weeklyBudget);

  if (!parsedFamilySize || !parsedWeeklyBudget || parsedFamilySize <= 0 || parsedWeeklyBudget <= 0) {
    throw new HttpError(400, 'Thiếu familySize hoặc weeklyBudget.');
  }

  const mealCosts = await buildMealCosts();

  if (mealCosts.length < 3) {
    throw new HttpError(500, 'Không đủ món ăn để tạo menu.');
  }

  const mainMealCosts = mealCosts.filter(
    item => item.meal.group !== 'rau củ ' && item.meal.group !== 'trái cây'
  );

  if (mainMealCosts.length < 3) {
    throw new HttpError(500, 'Không đủ món chính (không tính rau củ) để tạo menu.');
  }

  mainMealCosts.sort((a, b) => a.cost - b.cost);
  const cheapestMeals = mainMealCosts.slice(0, 3);

  const minCostPerPersonPerDay = cheapestMeals.reduce(
    (sum, item) => sum + (item.cost || 0),
    0
  );
  const minCostPerFamilyPerDay = minCostPerPersonPerDay * parsedFamilySize;
  const baseWeekCostMin = minCostPerFamilyPerDay * 7;
  const buffer = 50000;
  const minTotalWeekCost = baseWeekCostMin + buffer;
  const fruitMealCosts = mealCosts.filter(item => item.meal.group === 'trái cây');

  if (parsedWeeklyBudget < minTotalWeekCost) {
    throw new HttpError(
      400,
      `Ngân sách không đủ. Tối thiểu khoảng ${Math.round(minTotalWeekCost)}đ / tuần cho ${parsedFamilySize} người (đã cộng buffer 50.000đ).`,
      { minBudget: Math.round(minTotalWeekCost) }
    );
  }

  const weekdays = ['Thứ 2', 'Thứ 3', 'Thứ 4', 'Thứ 5', 'Thứ 6', 'Thứ 7', 'Chủ nhật'];
  const maxBudgetPerFamilyPerDay = (parsedWeeklyBudget - buffer) / 7;
  const maxBudgetPerPersonPerDay = maxBudgetPerFamilyPerDay / parsedFamilySize;

  const days = weekdays.map(dayVi => {
    const [bCost, lCost, dCost] = pickMealsForOneDay(
      mainMealCosts,
      cheapestMeals,
      maxBudgetPerPersonPerDay
    );
    const fruit = pickOneFruit(fruitMealCosts);
    const fruitMealType = Math.random() > 0.5 ? 'Bữa trưa' : 'Bữa tối';

    const costPerPersonPerDay =
      (bCost.cost || 0) +
      (lCost.cost || 0) +
      (dCost.cost || 0) +
      (fruit?.cost || 0);

    const costPerFamilyPerDay = costPerPersonPerDay * parsedFamilySize;
    const ingredientCount =
      (bCost.meal.ingredients?.length || 0) +
      (lCost.meal.ingredients?.length || 0) +
      (dCost.meal.ingredients?.length || 0) +
      (fruit?.meal.ingredients?.length || 0);

    const meals = [
      {
        mealTypeVi: 'Bữa sáng',
        dish: {
          mealId: bCost.meal._id,
          name: bCost.meal.name,
          calories: bCost.meal.calories || 0,
          pricePerPerson: Math.round(bCost.cost || 0),
        },
      },
      {
        mealTypeVi: 'Bữa trưa',
        dish: {
          mealId: lCost.meal._id,
          name: lCost.meal.name,
          calories: lCost.meal.calories || 0,
          pricePerPerson: Math.round(lCost.cost || 0),
        },
      },
      {
        mealTypeVi: 'Bữa tối',
        dish: {
          mealId: dCost.meal._id,
          name: dCost.meal.name,
          calories: dCost.meal.calories || 0,
          pricePerPerson: Math.round(dCost.cost || 0),
        },
      },
    ];

    if (fruit) {
      meals.push({
        mealTypeVi: fruitMealType,
        dish: {
          mealId: fruit.meal._id,
          name: fruit.meal.name,
          calories: fruit.meal.calories || 0,
          pricePerPerson: Math.round(fruit.cost || 0),
          isFruit: true,
        },
      });
    }

    return {
      dayKeyVi: dayVi,
      ingredientCount,
      totalCost: Math.round(costPerFamilyPerDay),
      meals,
    };
  });

  const totalWeekCost = days.reduce((sum, day) => sum + (day.totalCost || 0), 0) + buffer;
  const baseWeekCost = totalWeekCost - buffer;
  const minBudgetPerPerson = Math.round(minTotalWeekCost / parsedFamilySize);
  const minBudgetForFamily = Math.round(minTotalWeekCost);

  const saved = await FamilyMenuResult.create({
    familySize: parsedFamilySize,
    weeklyBudget: parsedWeeklyBudget,
    minBudgetPerPerson,
    minBudgetForFamily,
    isBudgetEnough: true,
    baseWeekCost: Math.round(baseWeekCost),
    buffer,
    totalWeekCost: Math.round(totalWeekCost),
    days,
  });

  return {
    isBudgetEnough: true,
    totalWeekCost: Math.round(totalWeekCost),
    baseWeekCost: Math.round(baseWeekCost),
    buffer,
    familySize: parsedFamilySize,
    days,
    minBudgetPerPerson,
    minBudgetForFamily,
    savedId: saved._id,
  };
}

module.exports = {
  generateFamilyMenu,
  getFamilyMinimumCost,
};
