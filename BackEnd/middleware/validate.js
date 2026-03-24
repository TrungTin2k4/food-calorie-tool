const HttpError = require('../utils/httpError');

function validate(validator) {
  return (req, res, next) => {
    const errors = validator(req);

    if (Array.isArray(errors) && errors.length > 0) {
      return next(new HttpError(400, errors[0], { errors }));
    }

    return next();
  };
}

module.exports = validate;
