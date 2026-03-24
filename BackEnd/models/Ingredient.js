// models/Ingredient.js
const mongoose = require('mongoose');

function normalizeAliases(aliases) {
    if (!Array.isArray(aliases)) {
        return [];
    }

    return [...new Set(
        aliases
            .filter(alias => typeof alias === 'string')
            .map(alias => alias.trim().toLowerCase())
            .filter(Boolean)
    )];
}

const IngredientSchema = new mongoose.Schema({
    name: {
        type: String,
        required: true,
        unique: true,
        lowercase: true,
        trim: true
    },
    price: {
        type: Number,
        default: 0
    },
    unit: {
        type: String,
        default: 'kg'
    },
    aliases: {
        type: [String],
        default: [],
        set: normalizeAliases,
    },
    image_url: {
        type: String,
        default: null
    },
    category: {
        type: String,
        default: null
    },
    createdAt: {
        type: Date,
        default: Date.now
    }
});

module.exports = mongoose.model('Ingredient', IngredientSchema);
