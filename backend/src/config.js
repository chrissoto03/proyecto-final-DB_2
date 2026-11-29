'use strict';

const path = require('node:path');
require('dotenv').config({ path: path.resolve(__dirname, '..', '.env') });

function required(name, fallback) {
  const value = process.env[name] || fallback;
  if (!value) throw new Error('Falta configurar ' + name + '. Copie .env.example a .env.');
  return value;
}

const jwtSecret = required('JWT_SECRET');
if (Buffer.byteLength(jwtSecret, 'utf8') < 32 || jwtSecret.startsWith('REEMPLAZAR_')) {
  throw new Error('JWT_SECRET debe ser aleatorio y tener al menos 32 bytes.');
}

// DB_SERVER admite tres formas:
//   localhost            -> servidor con puerto DB_PORT (por defecto 1433)
//   localhost,1436       -> servidor y puerto juntos
//   CCC\MSSQLSERVER01    -> instancia con nombre (requiere SQL Server Browser)
function parseServer(value) {
  const instance = value.split('\\');
  if (instance.length === 2) return { host: instance[0], instance: instance[1], port: undefined };
  const hostPort = value.split(',');
  if (hostPort.length === 2) return { host: hostPort[0].trim(), instance: undefined, port: Number(hostPort[1]) };
  return { host: value, instance: undefined, port: Number(process.env.DB_PORT || 1433) };
}

const server = parseServer(required('DB_SERVER'));
if (server.port !== undefined && !Number.isInteger(server.port)) {
  throw new Error('El puerto de DB_SERVER / DB_PORT no es un numero valido.');
}

module.exports = Object.freeze({
  port: Number(process.env.PORT || 3000),
  dbHost: server.host,
  dbPort: server.port,
  dbInstance: server.instance,
  dbName: required('DB_NAME', 'RentaTicaDB'),
  dbUser: required('DB_USER'),
  dbPassword: required('DB_PASSWORD'),
  trustServerCertificate: process.env.DB_TRUST_CERTIFICATE === 'true',
  jwtSecret,
  jwtIssuer: 'rentatica-api',
  jwtAudience: 'rentatica-client'
});
