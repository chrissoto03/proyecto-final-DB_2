-- SQLCMD desde la raíz de proyecto-final-DB_2-n. Solo para la instalación existente.
:ON ERROR EXIT
USE RentaTicaDB;
GO
SET XACT_ABORT ON;
BEGIN TRANSACTION;
GO
:r database/00_schema/02_gestor_clientes.sql
:r database/02_functions/Usuario/fn_ClientesDelNegocio.sql
:r database/03_procedures/Usuario/procedures/usp_Usuario_Crear.sql
:r database/03_procedures/Usuario/procedures/usp_Usuario_Registrar.sql
:r database/03_procedures/Usuario/procedures/usp_Usuario_Listar.sql
:r database/03_procedures/Usuario/procedures/usp_Usuario_ObtenerPorId.sql
:r database/03_procedures/Usuario/procedures/usp_Usuario_Modificar.sql
:r database/03_procedures/Usuario/procedures/usp_Usuario_Eliminar.sql
:r database/03_procedures/Negocio/procedures/usp_Negocio_Eliminar.sql
:r database/03_procedures/Reserva/transactions/usp_Reserva_Crear.sql
:r database/03_procedures/Reserva/transactions/usp_Reserva_Eliminar.sql
:r database/03_procedures/Reserva/transactions/usp_Reserva_Cancelar.sql
COMMIT;
GO
