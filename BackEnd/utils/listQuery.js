function parsePositiveInt(value, fallback) {
  const parsed = Number.parseInt(value, 10);

  if (Number.isNaN(parsed) || parsed <= 0) {
    return fallback;
  }

  return parsed;
}

function parseListQuery(query = {}, options = {}) {
  const defaultPage = options.defaultPage || 1;
  const defaultLimit = options.defaultLimit || 20;
  const maxLimit = options.maxLimit || 100;
  const page = parsePositiveInt(query.page, defaultPage);
  const requestedLimit = parsePositiveInt(query.limit, defaultLimit);
  const limit = Math.min(requestedLimit, maxLimit);
  const sortOrder = String(query.sortOrder || 'asc').toLowerCase() === 'desc' ? -1 : 1;
  const sortBy = query.sortBy || options.defaultSortBy || 'name';

  return {
    page,
    limit,
    skip: (page - 1) * limit,
    sortBy,
    sortOrder,
    search: String(query.search || '').trim(),
    rawQuery: query,
  };
}

function shouldReturnMeta(query = {}) {
  const keys = ['page', 'limit', 'search', 'sortBy', 'sortOrder', 'group', 'category', 'includeMeta'];
  return keys.some(key => Object.prototype.hasOwnProperty.call(query, key));
}

function buildListMeta({ total, page, limit, sortBy, sortOrder }) {
  const totalPages = total === 0 ? 0 : Math.ceil(total / limit);

  return {
    total,
    page,
    limit,
    totalPages,
    hasNextPage: page < totalPages,
    hasPreviousPage: page > 1 && totalPages > 0,
    sortBy,
    sortOrder: sortOrder === -1 ? 'desc' : 'asc',
  };
}

module.exports = {
  buildListMeta,
  parseListQuery,
  shouldReturnMeta,
};
