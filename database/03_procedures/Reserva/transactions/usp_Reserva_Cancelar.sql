USE RentaTicaDB;
GO
/* usp_Reserva_Cancelar. Cancela una anticipada sin entregar ni cobrar.
   Entradas: reserva_id, negocio_id, usuario_id de la sesión. Autor: RentaTica, 2026-12-07. */
CREATE OR ALTER PROCEDURE renta.usp_Reserva_Cancelar
    @reserva_id INT, @negocio_id INT, @usuario_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE @estado VARCHAR(20), @tipo VARCHAR(20);
        SELECT @estado=estado, @tipo=tipo_reserva FROM renta.Reserva WITH (UPDLOCK,HOLDLOCK)
        WHERE reserva_id=@reserva_id AND negocio_id=@negocio_id;
        IF @estado IS NULL THROW 50001, 'La reserva no existe en este negocio.', 1;
        IF NOT EXISTS (SELECT 1 FROM renta.Usuario u JOIN renta.Rol r ON r.rol_id=u.rol_id
            WHERE u.usuario_id=@usuario_id AND u.negocio_id=@negocio_id AND r.nombre IN ('Administrador','Operador'))
            THROW 50004, 'Se requiere personal del negocio.', 1;
        IF @tipo <> 'Anticipada' OR @estado NOT IN ('Pendiente','Confirmada') OR EXISTS
            (SELECT 1 FROM renta.DetalleReserva WHERE reserva_id=@reserva_id AND fecha_hora_entrega IS NOT NULL)
            THROW 50002, 'Solo puede cancelarse una anticipada pendiente de entrega.', 1;
        IF EXISTS (SELECT 1 FROM renta.Pago WITH (HOLDLOCK) WHERE reserva_id=@reserva_id)
            OR EXISTS (SELECT 1 FROM renta.Deposito WITH (HOLDLOCK) WHERE reserva_id=@reserva_id)
            THROW 50002, 'Hay pagos o depósito. Se requiere resolver la devolución del dinero antes de cancelar.', 1;

        UPDATE renta.Reserva SET estado='Cancelada' WHERE reserva_id=@reserva_id;
        EXEC sys.sp_set_session_context @key=N'usuario_actual',@value=@usuario_id;
        UPDATE e SET estado='Disponible'
        FROM renta.Equipo e
        WHERE e.estado='Reservado'
          AND EXISTS (SELECT 1 FROM renta.DetalleReserva d WHERE d.reserva_id=@reserva_id AND d.equipo_id=e.equipo_id)
          AND NOT EXISTS (SELECT 1 FROM renta.DetalleReserva d WITH (HOLDLOCK)
              JOIN renta.Reserva r ON r.reserva_id=d.reserva_id
              WHERE d.equipo_id=e.equipo_id AND d.fecha_hora_devolucion IS NULL
                AND r.estado IN ('Pendiente','Confirmada','En curso'));
        EXEC sys.sp_set_session_context @key=N'usuario_actual',@value=NULL;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        EXEC sys.sp_set_session_context @key=N'usuario_actual',@value=NULL;
        THROW;
    END CATCH
END
GO
