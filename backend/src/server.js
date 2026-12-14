'use strict';

const app = require('./app');
const config = require('./config');
const { getPool, pool } = require('./db');

async function start() {
  const db = await getPool();
  const { recordset: [identity] } = await db.request().query(
    "SELECT ORIGINAL_LOGIN() AS login, USER_NAME() AS usuario, IS_SRVROLEMEMBER('sysadmin') AS sysadmin, IS_ROLEMEMBER('db_owner') AS owner, IS_ROLEMEMBER('rt_api') AS operativo"
  );
  if (identity.sysadmin !== 0 || identity.owner !== 0 || identity.operativo !== 1)
    throw Object.assign(new Error('Configure la identidad del perfil rt_api.'), { code: 'PERFIL_SQL_INVALIDO' });
  if (process.env.DB_EXPECT_LOGIN && (identity.login !== process.env.DB_EXPECT_LOGIN || identity.usuario !== process.env.DB_EXPECT_LOGIN))
    throw Object.assign(new Error('Identidad SQL inesperada.'), { code: 'IDENTIDAD_SQL_INVALIDA' });
  const server = app.listen(config.port, () => {
    console.log('RentaTica API escuchando en http://localhost:' + config.port);
  });

  const shutdown = async () => {
    server.close(async () => {
      await pool.close();
      process.exit(0);
    });
  };
  process.once('SIGINT', shutdown);
  process.once('SIGTERM', shutdown);
}

start().catch((error) => {
  console.error('No se pudo iniciar la API. Revise .env, SQL Server y los procedimientos instalados.');
  console.error(error.code || error.name || 'Error de inicio');
  process.exit(1);
});