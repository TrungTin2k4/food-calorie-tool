const mongoose = require('mongoose');

const DEFAULT_MONGO_URI = 'mongodb://localhost:27017/foodDB';

const connectDB = async (mongoUri = process.env.MONGO_URI || DEFAULT_MONGO_URI) => {
    if (mongoose.connection.readyState === 1) {
        return mongoose.connection;
    }

    await mongoose.connect(mongoUri);
    console.log('MongoDB connected');
    return mongoose.connection;
};

const disconnectDB = async () => {
    if (mongoose.connection.readyState !== 0) {
        await mongoose.disconnect();
    }
};

module.exports = connectDB;
module.exports.disconnectDB = disconnectDB;
