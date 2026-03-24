function normalizeText(value) {
  return String(value || '')
    .trim()
    .replace(/\s+/g, ' ');
}

function normalizeName(value) {
  return normalizeText(value).toLowerCase();
}

function parseQuantity(value) {
  if (value === null || value === undefined || value === '') {
    return null;
  }

  const parsed = Number(String(value).replace(',', '.'));
  return Number.isNaN(parsed) ? null : parsed;
}

function normalizeUnit(unit) {
  const normalized = normalizeName(unit);

  const aliases = {
    g: 'g',
    gr: 'g',
    gram: 'g',
    kg: 'kg',
    ml: 'ml',
    l: 'l',
    lit: 'l',
    'lít': 'l',
    quả: 'piece',
    trái: 'piece',
    piece: 'piece',
    pcs: 'piece',
    trứng: 'egg',
    egg: 'egg',
    bó: 'bunch',
    bunch: 'bunch',
    gói: 'pack',
    pack: 'pack',
    hộp: 'box',
    box: 'box',
    lọ: 'jar',
    jar: 'jar',
    lá: 'leaf',
    leaf: 'leaf',
    thìa: 'tbsp',
    muỗng: 'tbsp',
    tablespoon: 'tbsp',
    tbsp: 'tbsp',
  };

  return aliases[normalized] || normalized;
}

function normalizeDatabaseUnit(unit) {
  const normalized = normalizeName(unit);

  if (normalized === '100g') return '100g';
  if (normalized === 'vỉ 10') return 'tray10';

  return normalizeUnit(normalized);
}

function parseLegacyIngredientString(ingredientText) {
  const displayText = normalizeText(ingredientText);

  if (!displayText) {
    return null;
  }

  const match = displayText.match(/^(\d+(?:[.,]\d+)?)\s*([^\d\s]+)?\s*(.+)?$/u);

  if (!match) {
    return {
      ingredientId: null,
      name: normalizeName(displayText),
      quantity: null,
      unit: '',
      displayText,
    };
  }

  const quantity = parseQuantity(match[1]);
  const rawUnit = match[2] || '';
  const rawName = match[3] || displayText;
  const normalizedName = normalizeName(rawName || rawUnit || displayText);

  return {
    ingredientId: null,
    name: normalizedName,
    quantity,
    unit: normalizeUnit(rawUnit),
    displayText,
  };
}

function buildIngredientDisplayText({ quantity, unit, name, displayText }) {
  if (displayText) {
    return normalizeText(displayText);
  }

  const safeName = normalizeText(name);
  if (!safeName) {
    return '';
  }

  const safeQuantity = quantity ?? '';
  const safeUnit = normalizeText(unit);

  return normalizeText(`${safeQuantity}${safeUnit ? ` ${safeUnit}` : ''} ${safeName}`);
}

function normalizeIngredientEntry(entry) {
  if (!entry) {
    return null;
  }

  if (typeof entry === 'string') {
    return parseLegacyIngredientString(entry);
  }

  if (typeof entry !== 'object') {
    return null;
  }

  const base = parseLegacyIngredientString(entry.displayText || entry.original || entry.label || '');
  const name = normalizeName(entry.name || base?.name || '');
  const quantity = parseQuantity(entry.quantity ?? entry.amount ?? base?.quantity);
  const unit = normalizeUnit(entry.unit || entry.amountUnit || base?.unit || '');
  const ingredientId = entry.ingredientId || entry.id || null;
  const note = normalizeText(entry.note || '');
  const displayText = buildIngredientDisplayText({
    quantity,
    unit,
    name: entry.displayName || name,
    displayText: entry.displayText || base?.displayText,
  });

  if (!name && !displayText) {
    return null;
  }

  return {
    ingredientId,
    name,
    quantity,
    unit,
    note,
    displayText,
  };
}

function normalizeIngredientEntries(entries) {
  if (!Array.isArray(entries)) {
    return [];
  }

  return entries
    .map(normalizeIngredientEntry)
    .filter(Boolean);
}

function serializeIngredientItem(entry) {
  const normalized = normalizeIngredientEntry(entry);

  if (!normalized) {
    return null;
  }

  return {
    ingredientId: normalized.ingredientId ? normalized.ingredientId.toString() : null,
    name: normalized.name,
    quantity: normalized.quantity,
    unit: normalized.unit,
    note: normalized.note || '',
    displayText: buildIngredientDisplayText(normalized),
  };
}

function serializeIngredientItems(entries) {
  return normalizeIngredientEntries(entries)
    .map(serializeIngredientItem)
    .filter(Boolean);
}

function serializeIngredientLabels(entries) {
  return serializeIngredientItems(entries).map(entry => entry.displayText);
}

function buildIngredientLookupList(ingredients) {
  return ingredients.map(ingredient => ({
    ...ingredient,
    _id: ingredient._id,
    id: ingredient._id ? ingredient._id.toString() : null,
    name: normalizeName(ingredient.name),
    aliases: Array.isArray(ingredient.aliases)
      ? ingredient.aliases.map(alias => normalizeName(alias)).filter(Boolean)
      : [],
  }));
}

function findIngredientMatchForEntry(entry, ingredientList) {
  const normalized = normalizeIngredientEntry(entry);

  if (!normalized) {
    return null;
  }

  if (normalized.ingredientId) {
    const ingredientId = normalized.ingredientId.toString();
    const matchedById = ingredientList.find(ingredient => ingredient.id === ingredientId);
    if (matchedById) {
      return matchedById;
    }
  }

  const searchName = normalizeName(normalized.name);
  if (!searchName) {
    return null;
  }

  return (
    ingredientList.find(ingredient => searchName.includes(ingredient.name)) ||
    ingredientList.find(ingredient => ingredient.name.includes(searchName)) ||
    ingredientList.find(ingredient => ingredient.aliases.some(alias => searchName.includes(alias))) ||
    ingredientList.find(ingredient => ingredient.aliases.some(alias => alias.includes(searchName))) ||
    null
  );
}

function serializeMealForClient(meal) {
  const ingredientItems = serializeIngredientItems(meal.ingredients);

  return {
    ...meal,
    ingredients: ingredientItems.map(item => item.displayText),
    ingredientItems,
  };
}

module.exports = {
  buildIngredientLookupList,
  findIngredientMatchForEntry,
  normalizeDatabaseUnit,
  normalizeIngredientEntries,
  normalizeIngredientEntry,
  normalizeName,
  normalizeUnit,
  parseLegacyIngredientString,
  serializeIngredientItems,
  serializeIngredientLabels,
  serializeMealForClient,
};
