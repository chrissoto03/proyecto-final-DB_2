-- Parámetros enlazados por SqlClient. La operación completa usa una transacción.
IF SERVERPROPERTY('IsIntegratedSecurityOnly') = 1
    THROW 51000, 'Se necesita autenticación SQL habilitada.', 1;
IF DB_ID() <= 4 OR SCHEMA_ID('renta') IS NULL
    THROW 51001, 'Seleccione la base instalada de RentaTica.', 1;
IF SUSER_ID(@nombre) IS NOT NULL OR DATABASE_PRINCIPAL_ID(@nombre) IS NOT NULL
    THROW 51002, 'El principal ya existe. Revise la instalación antes de continuar.', 1;
DECLARE @ddl nvarchar(max) = N'CREATE LOGIN ' + QUOTENAME(@nombre)
    + N' WITH PASSWORD = ' + QUOTENAME(@clave, '''') + N', CHECK_POLICY = ON;';
EXEC (@ddl);
SET @ddl = N'CREATE USER ' + QUOTENAME(@nombre) + N' FOR LOGIN ' + QUOTENAME(@nombre)
    + N'; ALTER ROLE ' + QUOTENAME(@rol) + N' ADD MEMBER ' + QUOTENAME(@nombre);
EXEC (@ddl);
