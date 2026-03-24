const express = require('express');
const path = require('path');
const cors = require('cors');
const helmet = require('helmet');
const rateLimit = require('express-rate-limit');
const swaggerUi = require('swagger-ui-express');

const { errorHandler, notFoundHandler } = require('./middleware/errorHandler');
const openApiDocument = require('./docs/openapi');
const authRoutes = require('./routes/authRoutes');
const profileRoutes = require('./routes/profileRoutes');
const mealHistoryRoutes = require('./routes/mealHistoryRoutes');
const mealRoutes = require('./routes/mealRoutes');
const ingredientRoutes = require('./routes/ingredientRoutes');
const familyRoutes = require('./routes/familyRoutes');
const mealSuggestionRoutes = require('./routes/mealSuggestionRoutes');

require('dotenv').config();

const app = express();
const allowedOrigins = (process.env.CORS_ORIGIN || '')
  .split(',')
  .map(origin => origin.trim())
  .filter(Boolean);

const corsOptions = {
  origin(origin, callback) {
    if (!origin || allowedOrigins.length === 0 || allowedOrigins.includes(origin)) {
      return callback(null, true);
    }

    return callback(new Error('Origin not allowed by CORS'));
  },
  credentials: true,
};

app.use(helmet());
app.use(rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 200,
  standardHeaders: true,
  legacyHeaders: false,
}));
app.use(cors(corsOptions));
app.use(express.json());

app.get('/health', (req, res) => {
  res.status(200).json({
    status: 'ok',
    uptime: process.uptime(),
    environment: process.env.NODE_ENV || 'development',
    timestamp: new Date().toISOString(),
  });
});

app.get('/openapi.json', (req, res) => {
  res.status(200).json(openApiDocument);
});

app.use('/docs', swaggerUi.serve, swaggerUi.setup(openApiDocument, {
  customSiteTitle: 'Food Calorie Tool API Docs',
}));

app.use('/images', express.static(path.join(__dirname, 'public/images')));
app.use(authRoutes);
app.use(profileRoutes);
app.use('/meal-history', mealHistoryRoutes);
app.use('/meals', mealRoutes);
app.use('/ingredients', ingredientRoutes);
app.use('/family', familyRoutes);
app.use(mealSuggestionRoutes);

app.use(notFoundHandler);
app.use(errorHandler);

module.exports = app;
