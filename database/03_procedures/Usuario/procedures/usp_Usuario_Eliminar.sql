USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Usuario_Eliminar
    @usuario_id INT,
    @gestor_id INT = NULL
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Usuario_Eliminar
   Descripcion: Elimina un usuario que no tenga reservas, mantenimientos ni
                auditoria asociados.
   Parametros:  @usuario_id
   Errores:     50001 no existe; 50002 tiene historial asociado
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @gestor_id IS NOT NULL
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM renta.fn_ClientesDelNegocio(@gestor_id) WHERE usuario_id=@usuario_id)
                THROW 50001, 'El cliente no existe en este negocio.', 1;
            IF NOT EXISTS (SELECT 1 FROM renta.fn_ClientesDelNegocio(@gestor_id) WHERE usuario_id=@usuario_id AND editable=1)
                THROW 50002, 'El cliente histórico compartido es de solo lectura.', 1;
        END
        IF NOT EXISTS (SELECT 1 FROM renta.Usuario WHERE usuario_id = @usuario_id)
            THROW 50001, 'El usuario no existe.', 1;

        IF EXISTS (SELECT 1 FROM renta.Reserva WHERE cliente_id = @usuario_id OR operador_id = @usuario_id)
           OR EXISTS (SELECT 1 FROM renta.Mantenimiento  WHERE operador_id = @usuario_id)
           OR EXISTS (SELECT 1 FROM renta.AuditoriaEquipo WHERE usuario_id  = @usuario_id)
            THROW 50002, 'El usuario tiene historial asociado y no se puede eliminar.', 1;

        DELETE FROM renta.Usuario WHERE usuario_id = @usuario_id AND (@gestor_id IS NULL OR
              usuario_id IN (SELECT usuario_id FROM renta.fn_ClientesDelNegocio(@gestor_id) WHERE editable=1));
        IF @@ROWCOUNT=0 THROW 50001, 'El cliente ya no está disponible.', 1;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
