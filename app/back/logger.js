const { createLogger, format, transports } = require('winston');

// Filtre qui garde uniquement les niveaux donnés dans `levels`
const includeLevels = (levels) => {
  return format((info) => {
    if (levels.includes(info.level)) {
      return info;
    }
    return false; // rejette le log
  })();
};

// Niveau de log paramétrable par variable d'environnement
const logLevel = process.env.LOG_LEVEL || 'info';

const logger = createLogger({
  level: logLevel,
  format: format.combine(
    format.timestamp({ format: 'DD-MM-YYYY HH:mm:ss.SSS' }),
    format.printf(({ timestamp, level, message, ...meta }) => {
      const metaString = Object.entries(meta)
        .map(([key, val]) => `${key}=${val}`)
        .join(' ');
      return `${timestamp} [${level}] ${message} ${metaString}`;
    })
  ),
  transports: [
    // Log général pour info et warn uniquement (app.log)
    new transports.File({
      filename: 'logs/app.log',
      level: 'info',
      format: includeLevels(['info', 'warn']),
    }),
    // Log d'erreurs uniquement (error.log)
    new transports.File({
      filename: 'logs/error.log',
      level: 'error',
    }),
  ],
});

module.exports = logger;
