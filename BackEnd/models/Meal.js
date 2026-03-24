const mongoose = require('mongoose');
const { normalizeIngredientEntries } = require('../utils/ingredientEntries');

const MealSchema = new mongoose.Schema({
    name: String,
    calories: Number,
    protein: Number,
    fat: Number,
    carbs: Number,
    group: String,
    ingredients: {
        type: [mongoose.Schema.Types.Mixed],
        default: [],
        set: normalizeIngredientEntries,
    },
    ingredientSchemaVersion: {
        type: Number,
        default: 2,
    },
    instructions: String,
    image_url: { type: String }

});
module.exports = mongoose.model('Meal', MealSchema);
