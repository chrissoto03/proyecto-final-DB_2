'use strict';

// Conexion a SQL Server con login SQL (usuario y clave en .env).
// Usa el driver puro-JavaScript de "mssql" (tedious): funciona igual en
// Windows, Mac y Linux. No se usa el usuario sa ni cuentas dbo.
const sql = require('mssql');
const config = require('./config');

const pool = new sql.ConnectionPool({
  server: config.dbHost,
  ...(config.dbPort ? { port: config.dbPort } : {}),
  database: config.dbName,
  user: config.dbUser,
  password: config.dbPassword,
  options: {
    encrypt: true,
    trustServerCertificate: config.trustServerCertificate,
    ...(config.dbInstance ? { instanceName: config.dbInstance } : {})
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
