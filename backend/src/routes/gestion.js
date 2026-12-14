'use strict';

const { Router } = require('express');
const { sql, getPool } = require('../db');
const { authenticate, requireRoles } = require('../middleware/auth');

const router = Router();
const admin = requireRoles('Administrador');
router.use(authenticate, requireRoles('Administrador', 'Operador'));
router.use((req, res, next) => {
  if (!Number.isInteger(req.auth.negocio_id) || req.auth.negocio_id < 1)
    return res.status(403).json({ error: 'Se requiere personal de un negocio.' });
  next();
});

function invalid(message) { throw Object.assign(new Error(message), { status: 400 }); }
function id(value) {
  const n = Number(value);
  if (!Number.isInteger(n) || n < 1 || n > 2147483647) invalid('Identificador inválido.');
  return n;
}

const varchar = (length, optional = false) => ({ type: sql.VarChar(length), length, optional });
const client = {
  nombre_completo: varchar(100), email: varchar(100), telefono: varchar(20, true),
  documento_identidad: varchar(30, true)
};
const money = { type: sql.Decimal(10, 2), money: true };
const equipment = {
  categoria_id: { type: sql.Int }, codigo_interno: varchar(20), descripcion: varchar(200, true),
  notas: varchar(300, true), fecha_adquisicion: { type: sql.Date, optional: true }
};
const category = {
  nombre: varchar(80), descripcion: varchar(300, true), tarifa_hora: money,
  tarifa_dia: money, monto_deposito: money
};

function bodyValue(name, field, value) {
  if (value == null && field.optional) return null;
  if (field.length) {
    if (typeof value !== 'string' || value.length > field.length || (!field.optional && !value.trim()))
      invalid('Revisa el campo ' + name + ' (máximo ' + field.length + ' caracteres).');
    return value;
  }
  if (field.type === sql.Date) {
    if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) invalid('Fecha inválida.');
    const date = new Date(value + 'T00:00:00Z');
    if (!Number.isFinite(date.getTime()) || date.toISOString().slice(0, 10) !== value) invalid('Fecha inválida.');
    return date;
  }
  if (field.money) {
    if (typeof value !== 'number' || !Number.isFinite(value) || value < 0 || value > 99999999.99 ||
        Math.abs(value * 100 - Math.round(value * 100)) > 0.000001) invalid('Monto inválido en ' + name + '.');
    return value;
  }
  if (typeof value !== 'number') invalid('Se requiere un entero en ' + name + '.');
  return id(value);
}

// Cada ruta fija el SP, la procedencia de sus parámetros y la forma de respuesta.
function operation(procedure, { scope = 'negocio_id', key, fields, output, list, single, actor } = {}) {
  return async (req, res) => {
    const request = (await getPool()).request();
    if (scope) request.input(scope, sql.Int, req.auth.negocio_id);
    if (actor) request.input('usuario_id', sql.Int, id(req.auth.sub));
    if (key) request.input(key, sql.Int, id(req.params.id));
    if (req.body != null && (typeof req.body !== 'object' || Array.isArray(req.body) ||
        Object.keys(req.body).some(name => !Object.hasOwn(fields || {}, name))))
      invalid('La solicitud contiene campos no admitidos.');
    for (const [name, field] of Object.entries(fields || {}))
      request.input(name, field.type, bodyValue(name, field, req.body?.[name]));
    if (output) request.output(output, sql.Int);
    const result = await request.execute('renta.usp_' + procedure);
    if (output) return res.status(201).json({ [output]: result.output[output] });
    if (list) return res.json({ datos: result.recordset });
    if (single) {
      const row = result.recordset[0];
      return row ? res.json(row) : res.status(404).json({ error: 'No se encontró el registro solicitado.' });
    }
    return res.json({ mensaje: 'Operación completada.' });
  };
}

router.get('/clientes', operation('Usuario_Listar', { scope: 'gestor_id', list: true }));
router.get('/clientes/:id', operation('Usuario_ObtenerPorId', { scope: 'gestor_id', key: 'usuario_id', single: true }));
router.post('/clientes', operation('Usuario_Registrar', { scope: 'negocio_gestor_id',
  fields: { ...client, password: { type: sql.NVarChar(100), length: 100 } }, output: 'usuario_id' }));
router.put('/clientes/:id', operation('Usuario_Modificar', { scope: 'gestor_id', key: 'usuario_id', fields: client }));
router.delete('/clientes/:id', operation('Usuario_Eliminar', { scope: 'gestor_id', key: 'usuario_id' }));

router.post('/equipos', operation('Equipo_Crear', { fields: equipment, output: 'equipo_id' }));
router.put('/equipos/:id', operation('Equipo_Modificar', { key: 'equipo_id', fields: equipment }));
router.delete('/equipos/:id', operation('Equipo_Eliminar', { key: 'equipo_id' }));

router.post('/reservas/:id/cancelacion', operation('Reserva_Cancelar', { key: 'reserva_id', actor: true }));
router.delete('/reservas/:id', operation('Reserva_Eliminar', { key: 'reserva_id' }));

router.get('/categorias', operation('CategoriaEquipo_Listar', { list: true }));
router.get('/categorias/:id', operation('CategoriaEquipo_ObtenerPorId', { key: 'categoria_id', single: true }));
router.post('/categorias', admin, operation('CategoriaEquipo_Crear', { fields: category, output: 'categoria_id' }));
router.put('/categorias/:id', admin, operation('CategoriaEquipo_Modificar', { key: 'categoria_id', fields: category }));
router.delete('/categorias/:id', admin, operation('CategoriaEquipo_Eliminar', { key: 'categoria_id' }));

router.get('/negocio', operation('Negocio_ObtenerPorId', { single: true }));
router.put('/negocio', admin, operation('Negocio_Modificar', { fields: {
  nombre: varchar(100), direccion: varchar(200, true), telefono: varchar(20, true), email_contacto: varchar(100)
} }));
router.get('/roles', operation('Rol_Listar', { scope: null, list: true }));
router.get('/roles/:id', operation('Rol_ObtenerPorId', { scope: null, key: 'rol_id', single: true }));
router.get('/metodos-pago/:id', operation('MetodoPago_ObtenerPorId', { scope: null, key: 'metodo_pago_id', single: true }));

router.get('/mantenimientos', operation('Mantenimiento_Listar', { list: true }));
router.get('/mantenimientos/:id', operation('Mantenimiento_ObtenerPorId', { key: 'mantenimiento_id', single: true }));
router.put('/mantenimientos/:id', admin, operation('Mantenimiento_Modificar', {
  key: 'mantenimiento_id', fields: { tipo: varchar(20), descripcion: varchar(300, true), costo: money }
}));
router.delete('/mantenimientos/:id', admin, operation('Mantenimiento_Eliminar', { key: 'mantenimiento_id' }));

router.get('/reservas/:id/detalles', operation('DetalleReserva_ListarPorReserva', { key: 'reserva_id', list: true }));
router.get('/detalles/:id', operation('DetalleReserva_ObtenerPorId', { key: 'detalle_id', single: true }));
router.get('/pagos', operation('Pago_Listar', { list: true }));
router.get('/pagos/:id', operation('Pago_ObtenerPorId', { key: 'pago_id', single: true }));
router.get('/depositos', operation('Deposito_Listar', { list: true }));
router.get('/reservas/:id/deposito', operation('Deposito_ObtenerPorReserva', { key: 'reserva_id', single: true }));
router.get('/auditoria', operation('AuditoriaEquipo_Listar', { list: true }));
router.get('/equipos/:id/auditoria', operation('AuditoriaEquipo_ListarPorEquipo', { key: 'equipo_id', list: true }));

module.exports = router;
