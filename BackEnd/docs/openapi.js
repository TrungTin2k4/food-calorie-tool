const port = process.env.PORT || 3000;

const bearerSecurity = [{ bearerAuth: [] }];

module.exports = {
  openapi: '3.0.3',
  info: {
    title: 'Food Calorie Tool API',
    version: '1.0.0',
    description:
      'API for authentication, profile/preferences, meal planning, grocery aggregation, family budget generation, and management of meals and ingredients.',
  },
  servers: [
    {
      url: `http://localhost:${port}`,
      description: 'Local development server',
    },
  ],
  tags: [
    { name: 'Health' },
    { name: 'Auth' },
    { name: 'Profile' },
    { name: 'Preferences' },
    { name: 'Meal History' },
    { name: 'Meals' },
    { name: 'Ingredients' },
    { name: 'Family Budget' },
    { name: 'Suggestions' },
  ],
  components: {
    securitySchemes: {
      bearerAuth: {
        type: 'http',
        scheme: 'bearer',
        bearerFormat: 'JWT',
      },
    },
    schemas: {
      Error: {
        type: 'object',
        properties: {
          error: { type: 'string' },
          details: { type: 'object', additionalProperties: true },
        },
      },
      AuthUser: {
        type: 'object',
        properties: {
          userId: { type: 'string' },
          email: { type: 'string', format: 'email' },
          name: { type: 'string' },
          role: { type: 'string', enum: ['user', 'admin'] },
        },
      },
      IngredientItem: {
        type: 'object',
        properties: {
          ingredientId: { type: 'string', nullable: true },
          name: { type: 'string' },
          quantity: { type: 'number', nullable: true },
          unit: { type: 'string' },
          note: { type: 'string' },
          displayText: { type: 'string' },
        },
      },
      Meal: {
        type: 'object',
        properties: {
          _id: { type: 'string' },
          name: { type: 'string' },
          calories: { type: 'number' },
          protein: { type: 'number' },
          fat: { type: 'number' },
          carbs: { type: 'number' },
          group: { type: 'string' },
          ingredients: {
            type: 'array',
            items: { type: 'string' },
          },
          ingredientItems: {
            type: 'array',
            items: { $ref: '#/components/schemas/IngredientItem' },
          },
          instructions: { type: 'string' },
          image_url: { type: 'string', nullable: true },
        },
      },
      Ingredient: {
        type: 'object',
        properties: {
          _id: { type: 'string' },
          name: { type: 'string' },
          price: { type: 'number' },
          unit: { type: 'string' },
          aliases: {
            type: 'array',
            items: { type: 'string' },
          },
          image_url: { type: 'string', nullable: true },
          category: { type: 'string', nullable: true },
        },
      },
      Dislikes: {
        type: 'object',
        properties: {
          dislikedMeals: { type: 'array', items: { type: 'string' } },
          dislikedGroups: { type: 'array', items: { type: 'string' } },
          dislikedIngredients: { type: 'array', items: { type: 'string' } },
          dislikedBreakfastGroups: { type: 'array', items: { type: 'string' } },
          dislikedLunchGroups: { type: 'array', items: { type: 'string' } },
          dislikedDinnerGroups: { type: 'array', items: { type: 'string' } },
        },
      },
      Profile: {
        type: 'object',
        properties: {
          name: { type: 'string' },
          disease: { type: 'string' },
          age: { type: 'number', nullable: true },
          gender: { type: 'string', nullable: true },
          weight: { type: 'number', nullable: true },
          height: { type: 'number', nullable: true },
          goal: { type: 'string' },
          activityLevel: { type: 'string' },
          freeTime: { type: 'string' },
          familySize: { type: 'number', nullable: true },
          weeklyBudget: { type: 'number', nullable: true },
          reminders: {
            type: 'object',
            properties: {
              breakfastEnabled: { type: 'boolean' },
              breakfastTime: { type: 'string' },
              lunchEnabled: { type: 'boolean' },
              lunchTime: { type: 'string' },
              dinnerEnabled: { type: 'boolean' },
              dinnerTime: { type: 'string' },
              workoutEnabled: { type: 'boolean' },
              workoutTime: { type: 'string' },
              waterEnabled: { type: 'boolean' },
              waterIntervalMinutes: { type: 'number' },
              waterStartHour: { type: 'number' },
              waterEndHour: { type: 'number' },
            },
          },
          surveyCompleted: { type: 'boolean' },
          startDate: { type: 'string', format: 'date-time', nullable: true },
          dislikes: { $ref: '#/components/schemas/Dislikes' },
        },
      },
      MealHistoryEntry: {
        type: 'object',
        properties: {
          mealId: { type: 'string' },
          mealName: { type: 'string' },
          mealType: { type: 'string', enum: ['breakfast', 'lunch', 'dinner'] },
          ingredients: { type: 'array', items: { type: 'string' } },
          ingredientItems: {
            type: 'array',
            items: { $ref: '#/components/schemas/IngredientItem' },
          },
          calories: { type: 'number' },
          protein: { type: 'number' },
          fat: { type: 'number' },
          carbs: { type: 'number' },
          image_url: { type: 'string', nullable: true },
        },
      },
      GroceryAggregateItem: {
        type: 'object',
        properties: {
          ingredientId: { type: 'string', nullable: true },
          name: { type: 'string' },
          ingredientItem: { $ref: '#/components/schemas/IngredientItem' },
          quantity: { type: 'number' },
          unit: { type: 'string', nullable: true },
          price: { type: 'number' },
          image_url: { type: 'string', nullable: true },
          category: { type: 'string', nullable: true },
          dayLabels: { type: 'array', items: { type: 'string' } },
          dayKeys: { type: 'array', items: { type: 'string' } },
          mealNames: { type: 'array', items: { type: 'string' } },
          mealTypes: { type: 'array', items: { type: 'string' } },
        },
      },
    },
  },
  paths: {
    '/health': {
      get: {
        tags: ['Health'],
        summary: 'Health check',
        responses: {
          200: {
            description: 'Service status',
          },
        },
      },
    },
    '/register': {
      post: {
        tags: ['Auth'],
        summary: 'Register a new user',
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['email', 'password'],
                properties: {
                  name: { type: 'string' },
                  email: { type: 'string', format: 'email' },
                  password: { type: 'string' },
                },
              },
            },
          },
        },
        responses: {
          201: {
            description: 'Registration successful',
          },
          400: { description: 'Validation error', content: { 'application/json': { schema: { $ref: '#/components/schemas/Error' } } } },
        },
      },
    },
    '/login': {
      post: {
        tags: ['Auth'],
        summary: 'Login and obtain access/refresh tokens',
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['email', 'password'],
                properties: {
                  email: { type: 'string', format: 'email' },
                  password: { type: 'string' },
                },
              },
            },
          },
        },
        responses: {
          200: { description: 'Login successful' },
        },
      },
    },
    '/auth/refresh': {
      post: {
        tags: ['Auth'],
        summary: 'Refresh access token',
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['refreshToken'],
                properties: {
                  refreshToken: { type: 'string' },
                },
              },
            },
          },
        },
        responses: {
          200: { description: 'Token refreshed successfully' },
          401: { description: 'Invalid refresh token' },
        },
      },
    },
    '/auth/logout': {
      post: {
        tags: ['Auth'],
        summary: 'Logout and invalidate refresh token',
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['refreshToken'],
                properties: {
                  refreshToken: { type: 'string' },
                },
              },
            },
          },
        },
        responses: {
          200: { description: 'Logout successful' },
        },
      },
    },
    '/auth/me': {
      get: {
        tags: ['Auth'],
        summary: 'Get authenticated user',
        security: bearerSecurity,
        responses: {
          200: {
            description: 'Current user',
            content: {
              'application/json': {
                schema: {
                  type: 'object',
                  properties: {
                    user: { $ref: '#/components/schemas/AuthUser' },
                  },
                },
              },
            },
          },
        },
      },
    },
    '/profile/me': {
      get: {
        tags: ['Profile'],
        summary: 'Get profile',
        security: bearerSecurity,
        responses: {
          200: {
            description: 'Profile payload',
            content: {
              'application/json': {
                schema: {
                  type: 'object',
                  properties: {
                    user: { $ref: '#/components/schemas/AuthUser' },
                    profile: { $ref: '#/components/schemas/Profile' },
                  },
                },
              },
            },
          },
        },
      },
      put: {
        tags: ['Profile'],
        summary: 'Update profile',
        security: bearerSecurity,
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: { $ref: '#/components/schemas/Profile' },
            },
          },
        },
        responses: {
          200: { description: 'Profile updated successfully' },
        },
      },
    },
    '/preferences/me': {
      get: {
        tags: ['Preferences'],
        summary: 'Get household and recommendation preferences',
        security: bearerSecurity,
        responses: {
          200: { description: 'Preferences payload' },
        },
      },
      put: {
        tags: ['Preferences'],
        summary: 'Update household and recommendation preferences',
        security: bearerSecurity,
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                properties: {
                  goal: { type: 'string' },
                  activityLevel: { type: 'string' },
                  freeTime: { type: 'string' },
                  familySize: { type: 'number' },
                  weeklyBudget: { type: 'number' },
                  disease: { type: 'string' },
                  dislikes: { $ref: '#/components/schemas/Dislikes' },
                },
              },
            },
          },
        },
        responses: {
          200: { description: 'Preferences updated successfully' },
        },
      },
    },
    '/dashboard/me': {
      get: {
        tags: ['Profile'],
        summary: 'Get dashboard insights for the authenticated user',
        security: bearerSecurity,
        responses: {
          200: { description: 'Dashboard summary and favorite meals' },
        },
      },
    },
    '/meal-history': {
      post: {
        tags: ['Meal History'],
        summary: 'Save meal history for the authenticated user',
        security: bearerSecurity,
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['day', 'meals'],
                properties: {
                  day: { type: 'string' },
                  meals: {
                    type: 'array',
                    items: { $ref: '#/components/schemas/MealHistoryEntry' },
                  },
                },
              },
            },
          },
        },
        responses: {
          200: { description: 'Meal history saved successfully' },
        },
      },
    },
    '/meal-history/me': {
      get: {
        tags: ['Meal History'],
        summary: 'List meal history for the authenticated user',
        security: bearerSecurity,
        responses: {
          200: { description: 'Meal history list' },
        },
      },
    },
    '/meal-history/me/{day}': {
      get: {
        tags: ['Meal History'],
        summary: 'Get meal history for a specific day',
        security: bearerSecurity,
        parameters: [
          {
            name: 'day',
            in: 'path',
            required: true,
            schema: { type: 'string' },
          },
        ],
        responses: {
          200: { description: 'Meal history for the requested day' },
        },
      },
      delete: {
        tags: ['Meal History'],
        summary: 'Delete meal history for a day',
        security: bearerSecurity,
        parameters: [
          {
            name: 'day',
            in: 'path',
            required: true,
            schema: { type: 'string' },
          },
        ],
        responses: {
          200: { description: 'Meal history deleted successfully' },
        },
      },
    },
    '/meals': {
      get: {
        tags: ['Meals'],
        summary: 'List meals',
        parameters: [
          { name: 'page', in: 'query', schema: { type: 'integer' } },
          { name: 'limit', in: 'query', schema: { type: 'integer' } },
          { name: 'search', in: 'query', schema: { type: 'string' } },
          { name: 'group', in: 'query', schema: { type: 'string' } },
          { name: 'sortBy', in: 'query', schema: { type: 'string' } },
          { name: 'sortOrder', in: 'query', schema: { type: 'string', enum: ['asc', 'desc'] } },
        ],
        responses: {
          200: { description: 'Meal list' },
        },
      },
      post: {
        tags: ['Meals'],
        summary: 'Create meal',
        security: bearerSecurity,
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: { $ref: '#/components/schemas/Meal' },
            },
          },
        },
        responses: {
          201: { description: 'Meal created successfully' },
        },
      },
    },
    '/meals/favorites/me': {
      get: {
        tags: ['Meals'],
        summary: 'List favorite meals of the authenticated user',
        security: bearerSecurity,
        responses: {
          200: { description: 'Favorite meal list' },
        },
      },
    },
    '/meals/interactions/me': {
      get: {
        tags: ['Meals'],
        summary: 'Get current user favorite ids and feedback map',
        security: bearerSecurity,
        responses: {
          200: { description: 'Meal interaction state' },
        },
      },
    },
    '/meals/{mealId}': {
      get: {
        tags: ['Meals'],
        summary: 'Get meal by id',
        parameters: [
          { name: 'mealId', in: 'path', required: true, schema: { type: 'string' } },
        ],
        responses: {
          200: { description: 'Meal detail' },
        },
      },
      put: {
        tags: ['Meals'],
        summary: 'Update meal',
        security: bearerSecurity,
        parameters: [
          { name: 'mealId', in: 'path', required: true, schema: { type: 'string' } },
        ],
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: { $ref: '#/components/schemas/Meal' },
            },
          },
        },
        responses: {
          200: { description: 'Meal updated successfully' },
        },
      },
      delete: {
        tags: ['Meals'],
        summary: 'Delete meal',
        security: bearerSecurity,
        parameters: [
          { name: 'mealId', in: 'path', required: true, schema: { type: 'string' } },
        ],
        responses: {
          200: { description: 'Meal deleted successfully' },
        },
      },
    },
    '/meals/{mealId}/favorite': {
      post: {
        tags: ['Meals'],
        summary: 'Toggle or set favorite state for a meal',
        security: bearerSecurity,
        parameters: [
          { name: 'mealId', in: 'path', required: true, schema: { type: 'string' } },
        ],
        requestBody: {
          required: false,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                properties: {
                  isFavorite: { type: 'boolean' },
                },
              },
            },
          },
        },
        responses: {
          200: { description: 'Favorite state updated' },
        },
      },
    },
    '/meals/{mealId}/feedback': {
      put: {
        tags: ['Meals'],
        summary: 'Set like/dislike feedback for a meal',
        security: bearerSecurity,
        parameters: [
          { name: 'mealId', in: 'path', required: true, schema: { type: 'string' } },
        ],
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                properties: {
                  sentiment: { type: 'string', enum: ['like', 'dislike', ''] },
                  note: { type: 'string' },
                },
              },
            },
          },
        },
        responses: {
          200: { description: 'Feedback updated' },
        },
      },
    },
    '/meals/{mealId}/ingredient-costs': {
      get: {
        tags: ['Meals'],
        summary: 'Get ingredient costs for a meal',
        parameters: [
          { name: 'mealId', in: 'path', required: true, schema: { type: 'string' } },
        ],
        responses: {
          200: { description: 'Ingredient cost breakdown' },
        },
      },
    },
    '/ingredients': {
      get: {
        tags: ['Ingredients'],
        summary: 'List ingredients',
        parameters: [
          { name: 'page', in: 'query', schema: { type: 'integer' } },
          { name: 'limit', in: 'query', schema: { type: 'integer' } },
          { name: 'search', in: 'query', schema: { type: 'string' } },
          { name: 'category', in: 'query', schema: { type: 'string' } },
          { name: 'sortBy', in: 'query', schema: { type: 'string' } },
          { name: 'sortOrder', in: 'query', schema: { type: 'string', enum: ['asc', 'desc'] } },
        ],
        responses: {
          200: { description: 'Ingredient list' },
        },
      },
      post: {
        tags: ['Ingredients'],
        summary: 'Create ingredient',
        security: bearerSecurity,
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: { $ref: '#/components/schemas/Ingredient' },
            },
          },
        },
        responses: {
          200: { description: 'Ingredient saved successfully' },
        },
      },
    },
    '/ingredients/{ingredientId}': {
      get: {
        tags: ['Ingredients'],
        summary: 'Get ingredient by id',
        parameters: [
          { name: 'ingredientId', in: 'path', required: true, schema: { type: 'string' } },
        ],
        responses: {
          200: { description: 'Ingredient detail' },
        },
      },
      put: {
        tags: ['Ingredients'],
        summary: 'Update ingredient',
        security: bearerSecurity,
        parameters: [
          { name: 'ingredientId', in: 'path', required: true, schema: { type: 'string' } },
        ],
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: { $ref: '#/components/schemas/Ingredient' },
            },
          },
        },
        responses: {
          200: { description: 'Ingredient updated successfully' },
        },
      },
      delete: {
        tags: ['Ingredients'],
        summary: 'Delete ingredient',
        security: bearerSecurity,
        parameters: [
          { name: 'ingredientId', in: 'path', required: true, schema: { type: 'string' } },
        ],
        responses: {
          200: { description: 'Ingredient deleted successfully' },
        },
      },
    },
    '/ingredients/me/week': {
      get: {
        tags: ['Ingredients'],
        summary: 'Get weekly grocery list for the authenticated user',
        security: bearerSecurity,
        responses: {
          200: {
            description: 'Weekly grocery aggregation',
            content: {
              'application/json': {
                schema: {
                  type: 'object',
                  properties: {
                    days: {
                      type: 'array',
                      items: {
                        type: 'object',
                        properties: {
                          day: { type: 'string' },
                          dayLabel: { type: 'string' },
                          totalPrice: { type: 'number' },
                        },
                      },
                    },
                    ingredients: {
                      type: 'array',
                      items: { $ref: '#/components/schemas/GroceryAggregateItem' },
                    },
                    totalPrice: { type: 'number' },
                    totalItems: { type: 'integer' },
                  },
                },
              },
            },
          },
        },
      },
    },
    '/ingredients/me/{day}': {
      get: {
        tags: ['Ingredients'],
        summary: 'Get grocery ingredients for one day',
        security: bearerSecurity,
        parameters: [
          { name: 'day', in: 'path', required: true, schema: { type: 'string' } },
        ],
        responses: {
          200: { description: 'Day grocery aggregation' },
        },
      },
    },
    '/family/min-cost': {
      get: {
        tags: ['Family Budget'],
        summary: 'Estimate the minimum weekly family budget',
        responses: {
          200: { description: 'Minimum cost estimate' },
        },
      },
    },
    '/family/menu': {
      post: {
        tags: ['Family Budget'],
        summary: 'Generate family menu within budget',
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['familySize', 'weeklyBudget'],
                properties: {
                  familySize: { type: 'number' },
                  weeklyBudget: { type: 'number' },
                },
              },
            },
          },
        },
        responses: {
          200: { description: 'Generated family menu' },
        },
      },
    },
    '/family/generate-menu': {
      post: {
        tags: ['Family Budget'],
        summary: 'Alias of family menu generation endpoint',
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['familySize', 'weeklyBudget'],
                properties: {
                  familySize: { type: 'number' },
                  weeklyBudget: { type: 'number' },
                },
              },
            },
          },
        },
        responses: {
          200: { description: 'Generated family menu' },
        },
      },
    },
    '/suggest-meals': {
      post: {
        tags: ['Suggestions'],
        summary: 'Generate meal suggestion plan',
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['weight', 'height'],
                properties: {
                  weight: { type: 'number' },
                  height: { type: 'number' },
                  age: { type: 'number' },
                  gender: { type: 'string' },
                  activity_level: { type: 'string' },
                  overrideTargetCalories: { type: 'number' },
                  dislikes: { $ref: '#/components/schemas/Dislikes' },
                },
              },
            },
          },
        },
        responses: {
          200: { description: 'Meal suggestion generated' },
        },
      },
    },
  },
};
