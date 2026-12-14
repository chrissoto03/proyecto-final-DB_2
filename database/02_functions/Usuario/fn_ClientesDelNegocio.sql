USE RentaTicaDB;
GO
-- Clientes gestionados aquí y cuentas compartidas con una reserva previa en este negocio.
CREATE OR ALTER FUNCTION renta.fn_ClientesDelNegocio(@negocio_id INT)
RETURNS TABLE AS RETURN
(
    SELECT u.usuario_id, u.nombre_completo, u.email, u.telefono, u.documento_identidad,
           r.nombre AS rol, u.negocio_id, u.fecha_creacion,
           CAST(CASE WHEN u.negocio_gestor_id = @negocio_id THEN 1 ELSE 0 END AS bit) AS editable
    FROM renta.Usuario u JOIN renta.Rol r ON r.rol_id = u.rol_id
    WHERE r.nombre = 'Cliente' AND
        (u.negocio_gestor_id = @negocio_id OR
         (u.negocio_gestor_id IS NULL AND EXISTS
            (SELECT 1 FROM renta.Reserva h WHERE h.cliente_id = u.usuario_id AND h.negocio_id = @negocio_id)))
);
GO
