:ON ERROR EXIT
USE RentaTicaDB;
GO
SET XACT_ABORT ON;
BEGIN TRANSACTION;
GO
:r database/03_procedures/Reserva/transactions/usp_Reserva_Crear.sql
:r database/03_procedures/Reserva/transactions/usp_Reserva_Modificar.sql
COMMIT;
GO
