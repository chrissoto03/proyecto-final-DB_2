'use strict';

const sql = require('mssql/msnodesqlv8');
const config = require('./config');

// ODBC permite delimitar valores entre llaves y duplicar la llave de cierre.
const quote = value => '{' + value.replace(/}/g, '}}') + '}';
const user = process.env.DB_USER;
const password = process.env.DB_PASSWORD;
if (Boolean(user) !== Boolean(password)) throw new Error('Configure DB_USER y DB_PASSWORD juntos.');
const authentication = user
  ? 'UID=' + quote(user) + ';PWD=' + quote(password) + ';'
  : 'Trusted_Connection=Yes;';

const pool = new sql.ConnectionPool({
  connectionString:
    `Driver={ODBC Driver 18 for SQL Server};` +
    `Server=${quote(config.dbServer)};` +
    `Database=${quote(config.dbName)};` +
    authentication +
    `Encrypt=Yes;` +
    `TrustServerCertificate=${config.trustServerCertificate ? 'Yes' : 'No'};`,
  options: {
    trustedConnection: !user,
    trustServerCertificate: config.trustServerCertificate
  },
  pool: { min: 0, max: 10, idleTimeoutMillis: 30000 },
  connectionTimeout: 15000,
  requestTimeout: 30000
});

let connecting;
async function getPool() {
  if (pool.connected) return pool;
  if (!connecting) connecting = pool.connect().finally(() => { connecting = undefined; });
  await connecting;
  return pool;
}

module.exports = { sql, getPool, pool };