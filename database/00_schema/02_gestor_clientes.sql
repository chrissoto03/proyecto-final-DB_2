USE RentaTicaDB;
GO
-- Actualización idempotente. Los clientes históricos conservan su gestor NULL.
IF COL_LENGTH('renta.Usuario','negocio_gestor_id') IS NULL
    ALTER TABLE renta.Usuario ADD negocio_gestor_id INT NULL
        CONSTRAINT FK_Usuario_Gestor REFERENCES renta.Negocio(negocio_id);
GO
IF OBJECT_ID('renta.CK_Usuario_Gestor') IS NULL
    ALTER TABLE renta.Usuario ADD CONSTRAINT CK_Usuario_Gestor CHECK (negocio_gestor_id IS NULL OR negocio_id IS NULL);
GO
