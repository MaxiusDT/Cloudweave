const logger = require('./logger');

function requestLogger(req, res, next) {
  const start = Date.now();

  res.on('finish', () => {
    const durationMs = Date.now() - start;

    const { method, originalUrl } = req;
    const { statusCode } = res;
    const userAgent = req.headers['user-agent'] || '';

    // Choix du niveau selon le code HTTP
    let level = 'info';
    if (statusCode >= 500) {
      level = 'error';
    } else if (statusCode >= 400) {
      level = 'warn';
    }

    logger.log({
      level,
      message: 'HTTP request completed',
      method,
      url: originalUrl,
      statusCode,
      durationMs,
      userAgent,
    });
  });

  next();
}

module.exports = requestLogger;
