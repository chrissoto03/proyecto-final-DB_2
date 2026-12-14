'use strict';
// Ejecutar contra una base de pruebas exclusiva. CLIENT_URL apunta al Razor cuya API usa TEST_API_PORT.
const assert = require('node:assert/strict');
const { randomUUID } = require('node:crypto');
const { chromium } = require('playwright');
const { getPool, pool } = require('../src/db');
const config = require('../src/config');
const app = require('../src/app');

async function main() {
  assert.match(config.dbName, /^RentaTica_PruebaCRUD_[a-z0-9]+$/i);
  const db = await getPool();
  assert.equal((await db.request().query('SELECT DB_NAME() nombre')).recordset[0].nombre, config.dbName);
  const tag = randomUUID().slice(0, 8);
  const password = randomUUID();
  const email = name => name + '-' + tag + '@prueba.test';
  const setup = db.request().input('operador', email('operador')).input('admin', email('admin'))
    .input('otro', email('otro')).input('historico', email('hist')).input('clave', password);
  let fixture, server, browser;
  try {
    fixture = (await setup.query(`
      SET XACT_ABORT ON; BEGIN TRAN;
      DECLARE @n int,@otroN int,@u int,@h int;
      EXEC renta.usp_Negocio_Crear @nombre='Prueba CRUD',@email_contacto=@operador,@negocio_id=@n OUTPUT;
      EXEC renta.usp_Negocio_Crear @nombre='Segundo negocio',@email_contacto=@otro,@negocio_id=@otroN OUTPUT;
      EXEC renta.usp_Usuario_CrearEmpleado @nombre_completo='Personal',@email=@operador,@password=@clave,@rol_nombre='Operador',@negocio_id=@n,@usuario_id=@u OUTPUT;
      EXEC renta.usp_Usuario_CrearEmpleado @nombre_completo='Gerencia',@email=@admin,@password=@clave,@rol_nombre='Administrador',@negocio_id=@n,@usuario_id=@u OUTPUT;
      EXEC renta.usp_Usuario_CrearEmpleado @nombre_completo='Personal B',@email=@otro,@password=@clave,@rol_nombre='Operador',@negocio_id=@otroN,@usuario_id=@u OUTPUT;
      EXEC renta.usp_Usuario_Registrar @nombre_completo='Histórico',@email=@historico,@password=@clave,@usuario_id=@h OUTPUT;
      INSERT renta.Reserva(negocio_id,cliente_id,tipo_reserva,fecha_inicio,fecha_fin,estado,monto_final)
        VALUES(@n,@h,'Anticipada',GETDATE(),DATEADD(hour,1,GETDATE()),'Cancelada',0);
      COMMIT; SELECT @n negocio,@otroN otro,@h historico;`)).recordset[0];
    server = await new Promise((resolve, reject) => {
      const s = app.listen(Number(process.env.TEST_API_PORT || 3001), '127.0.0.1', () => resolve(s));
      s.once('error', reject);
    });
    const api = 'http://127.0.0.1:' + server.address().port;
    browser = await chromium.launch({ channel: process.env.BROWSER_CHANNEL || 'msedge' });
    const docs = await browser.newPage();
    await docs.goto(api + '/docs/');
    const contract = await (await fetch(api + '/openapi.yaml')).text();
    assert.ok(contract.includes('usp_Reserva_Cancelar'));

    async function execute(method, template, { id, body, status = 200 } = {}) {
      const block = docs.locator('.opblock-' + method.toLowerCase()).filter({
        has: docs.locator('.opblock-summary-path[data-path="/api/' + template + '"]')
      });
      await block.locator('.opblock-summary-control').click();
      await block.getByRole('button', { name: 'Try it out' }).click();
      if (id != null) await block.locator('tr[data-param-in="path"] input').fill(String(id));
      if (body) await block.locator('textarea.body-param__text').fill(JSON.stringify(body));
      const path = '/api/' + template.replace(/\{[^}]+\}/, String(id));
      const pending = docs.waitForResponse(r => new URL(r.url()).pathname === path && r.request().method() === method);
      await block.getByRole('button', { name: 'Execute', exact: true }).click();
      const response = await pending;
      const data = await response.json();
      assert.equal(response.status(), status, method + ' ' + path + ' ' + (data.error || ''));
      console.log(method, path, response.status());
      await block.getByRole('button', { name: 'Cancel', exact: true }).click();
      await block.locator('.opblock-summary-control').click();
      return data;
    }
    async function login(name) {
      const result = await execute('POST', 'auth/login', { body: { email: email(name), password } });
      await docs.evaluate(token => window.ui.preauthorizeApiKey('bearerAuth', token), result.token);
    }
    await execute('GET','categorias',{status:401});
    await login('admin');
    const category = { nombre: 'Categoría de prueba', tarifa_hora: 10, tarifa_dia: 40, monto_deposito: 5 };
    const cat = (await execute('POST', 'categorias', { body: category, status: 201 })).categoria_id;
    await execute('PUT', 'categorias/{id}', { id: cat, body: { ...category, descripcion: 'Actualizada' } });
    assert.equal((await execute('GET', 'categorias/{id}', { id: cat })).descripcion, 'Actualizada');
    const disposableCat = (await execute('POST','categorias',{ body:{...category,nombre:'Sin uso'},status:201 })).categoria_id;
    await execute('DELETE','categorias/{id}',{id:disposableCat});
    await login('operador');
    const client = { nombre_completo: 'Cliente de prueba', email: email('cliente') };
    const cid = (await execute('POST', 'clientes', { body: { ...client, password }, status: 201 })).usuario_id;
    await execute('PUT', 'clientes/{id}', { id: cid, body: { ...client, telefono: '5550100' } });
    assert.equal((await execute('GET','clientes/{id}',{id:cid})).telefono,'5550100');
    const list = (await execute('GET','clientes')).datos;
    assert.ok(list.some(c => c.usuario_id === fixture.historico && c.editable === false));
    await execute('PUT','clientes/{id}',{ id:fixture.historico,body:client,status:409 });
    await execute('DELETE','clientes/{id}',{id:fixture.historico,status:409});
    const equipment = { categoria_id: cat, codigo_interno: 'EQ-' + tag };
    const eid = (await execute('POST','equipos',{body:equipment,status:201})).equipo_id;
    await execute('PUT','equipos/{id}',{id:eid,body:{...equipment,notas:'Dato actualizado',fecha_adquisicion:'2020-03-01'}});
    assert.equal((await execute('GET','equipos/{id}/ficha',{id:eid})).equipo.notas,'Dato actualizado');
    const blankEquipment = (await execute('POST','equipos',{body:{...equipment,codigo_interno:'DEL-'+tag},status:201})).equipo_id;
    await execute('DELETE','equipos/{id}',{id:blankEquipment});
    const blankClient = (await execute('POST','clientes',{body:{...client,email:email('baja'),password},status:201})).usuario_id;
    await execute('DELETE','clientes/{id}',{id:blankClient});
    const dates = (await db.request().query(`SELECT CONVERT(varchar(19),DATEADD(day,2,GETDATE()),126) inicio,
      CONVERT(varchar(19),DATEADD(day,3,GETDATE()),126) fin,CONVERT(varchar(19),DATEADD(day,4,GETDATE()),126) siguiente`)).recordset[0];
    const rental = { cliente_id:cid, equipo_ids:[eid], tipo_reserva:'Anticipada', fecha_inicio:dates.inicio, fecha_fin:dates.fin };
    const rid = (await execute('POST','reservas',{body:rental,status:201})).reserva_id;
    const revision = await execute('POST','reservas/{id}/modificacion/revisar',{id:rid,body:{cliente_id:fixture.historico,equipo_ids:[eid],fecha_inicio:dates.inicio,fecha_fin:dates.fin}});
    assert.equal(revision.resumen.precio_recalculado,false);
    await execute('PUT','reservas/{reserva_id}',{id:rid,body:{confirmacion:revision.confirmacion}});
    assert.equal((await execute('GET','reservas/{reserva_id}',{id:rid})).reserva.cliente_id,fixture.historico);
    const nextId = (await execute('POST','reservas',{body:{...rental,fecha_inicio:dates.fin,fecha_fin:dates.siguiente},status:201})).reserva_id;
    await execute('DELETE','reservas/{reserva_id}',{id:rid,status:403});
    await execute('DELETE','clientes/{id}',{id:cid,status:409});
    await execute('DELETE','equipos/{id}',{id:eid,status:409});
    await execute('POST','reservas/{reserva_id}/cancelacion',{id:rid});
    assert.equal((await execute('GET','equipos/{id}/ficha',{id:eid})).equipo.estado,'Reservado');
    await execute('DELETE','reservas/{reserva_id}',{id:rid});
    await login('otro');
    for (const [path,id] of [['clientes/{id}',cid],['equipos/{id}/ficha',eid],['reservas/{reserva_id}',nextId]]) {
      await execute('GET',path,{id,status:404});
    }
    await execute('PUT','clientes/{id}',{id:cid,body:client,status:404});
    await execute('DELETE','equipos/{id}',{id:eid,status:404});
    await execute('POST','reservas/{reserva_id}/cancelacion',{id:nextId,status:404});
    assert.equal((await execute('GET','clientes')).datos.length,0);
    await login('cliente');
    await execute('GET','clientes',{status:403});
    await login('operador');
    await execute('POST','categorias',{body:category,status:403});
    await execute('PUT','categorias/{id}',{id:cat,body:category,status:403});
    await execute('DELETE','categorias/{id}',{id:cat,status:403});
    console.log('PASS Swagger UI CRUD, revisiones firmadas, historial compartido, dos negocios y roles');

    const ui = await browser.newPage();
    const base = process.env.CLIENT_URL || 'http://localhost:5182';
    await ui.goto(base);
    await ui.getByLabel('Correo electrónico').fill(email('operador'));
    await ui.getByLabel('Contraseña').fill(password);
    await ui.getByRole('button',{name:'Entrar al sistema'}).click();
    const [year,month] = dates.fin.split('-');
    await ui.goto(base+'/calendario?anio='+year+'&mes='+month);
    const link = ui.locator('details a[href="/reservas/'+nextId+'"]');
    assert.equal(await link.count(),1);
    const day = link.locator('..');
    await day.locator('summary').click();
    await day.getByRole('link',{name:'Crear reserva'}).click();
    assert.equal((await ui.locator('#Reserva_FechaInicio').inputValue()).slice(0,10),dates.fin.slice(0,10));
    await ui.goto(base+'/reservas');
    await ui.getByLabel('Filtrar por estado').selectOption('Completada');
    await ui.waitForURL(/Estado=Completada/i);
    await ui.getByRole('link',{name:'Clientes',exact:true}).click();
    await ui.getByLabel('Nombre completo').fill('Alta Razor');
    await ui.getByLabel('Correo electrónico').fill(email('razor'));
    await ui.getByLabel('Contraseña inicial').fill(password);
    await ui.getByRole('button',{name:'Guardar cliente'}).click();
    await ui.getByRole('heading',{name:'Editar cliente'}).waitFor();
    const razorClient = Number(new URL(ui.url()).pathname.split('/').pop());
    await ui.getByLabel('Teléfono').fill('5550200');
    await ui.getByRole('button',{name:'Guardar cliente'}).click();
    assert.equal((await execute('GET','clientes/{id}',{id:razorClient})).telefono,'5550200');
    await ui.getByRole('button',{name:'Eliminar cliente sin historial'}).click();
    await execute('GET','clientes/{id}',{id:razorClient,status:404});
    await ui.goto(base+'/inventario?estado=Todo');
    await ui.getByRole('link',{name:'Agregar equipo'}).click();
    await ui.getByLabel('Categoría').selectOption(String(cat));
    await ui.getByLabel('Código interno').fill('UI-'+tag);
    await ui.getByRole('button',{name:'Guardar equipo'}).click();
    await ui.getByRole('link',{name:'Editar equipo'}).click();
    await ui.getByLabel('Notas').fill('Edición Razor');
    await ui.getByRole('button',{name:'Guardar equipo'}).click();
    await ui.getByRole('heading',{name:'Ficha de equipo'}).waitFor();
    const razorEquipment = Number(new URL(ui.url()).pathname.split('/').pop());
    assert.equal((await execute('GET','equipos/{id}/ficha',{id:razorEquipment})).equipo.notas,'Edición Razor');
    await ui.getByRole('button',{name:'Eliminar equipo sin historial'}).click();
    await execute('GET','equipos/{id}/ficha',{id:razorEquipment,status:404});
    await ui.goto(base+'/equipos/'+eid);
    await ui.getByRole('button',{name:'Eliminar equipo sin historial'}).click();
    assert.match(await ui.getByRole('alert').innerText(),/historial/i);
    await ui.goto(base+'/clientes/'+cid);
    await ui.getByRole('button',{name:'Eliminar cliente sin historial'}).click();
    assert.match(await ui.getByRole('alert').innerText(),/historial/i);
    await ui.goto(base+'/reservas/'+nextId);
    await ui.getByRole('button',{name:'Cancelar esta reserva'}).click();
    assert.equal((await execute('GET','equipos/{id}/ficha',{id:eid})).equipo.estado,'Disponible');
    await ui.getByRole('button',{name:'Eliminar definitivamente la reserva cancelada'}).click();
    await execute('GET','reservas/{reserva_id}',{id:nextId,status:404});
    console.log('PASS Razor CRUD, ficha, mensajes de bloqueo y verificación cruzada con Swagger');

    const walk = (await execute('POST','reservas',{body:{...rental,tipo_reserva:'Walk-in'},status:201})).reserva_id;
    const walkFicha = () => execute('GET','reservas/{reserva_id}',{id:walk});
    const before = await walkFicha();
    const paymentMethod = (await execute('GET','metodos-pago')).datos[0].metodo_pago_id;
    await execute('POST','reservas/{reserva_id}/pagos',{id:walk,body:{metodo_pago_id:paymentMethod,monto:1},status:201});
    const original = {fecha_inicio:before.reserva.fecha_inicio,fecha_fin:before.reserva.fecha_fin,equipo_ids:[eid]};
    await db.request().input('id',walk).query("UPDATE renta.Reserva SET fecha_inicio=DATEADD(hour,-2,GETDATE()),fecha_fin=DATEADD(hour,-1,GETDATE()) WHERE reserva_id=@id");
    await execute('POST','reservas',{body:{...rental,tipo_reserva:'Walk-in'},status:403});
    await db.request().input('id',walk).input('inicio',original.fecha_inicio).input('fin',original.fecha_fin)
      .query('UPDATE renta.Reserva SET fecha_inicio=CONVERT(datetime2,@inicio,127),fecha_fin=CONVERT(datetime2,@fin,127) WHERE reserva_id=@id');
    await execute('POST','reservas/{id}/modificacion/revisar',{id:walk,body:{...original,cliente_id:2147483647},status:404});
    const replacement = (await execute('POST','equipos',{body:{...equipment,codigo_interno:'REP-'+tag},status:201})).equipo_id;
    await execute('POST','reservas/{id}/modificacion/revisar',{id:walk,body:{...original,equipo_ids:[replacement]},status:403});
    const conflict = (await execute('POST','reservas',{body:{...rental,fecha_inicio:dates.fin,fecha_fin:dates.siguiente},status:201})).reserva_id;
    await execute('POST','reservas/{id}/modificacion/revisar',{id:walk,body:{...original,fecha_fin:dates.siguiente},status:403});
    await execute('POST','reservas/{reserva_id}/cancelacion',{id:conflict});
    await ui.goto(base+'/reservas/'+walk);
    assert.equal(await ui.getByRole('heading',{name:'Depósito de garantía'}).count(),0);
    await ui.getByRole('link',{name:'Revisar corrección'}).click();
    await ui.getByLabel('Cliente',{exact:true}).selectOption(String(fixture.historico));
    await ui.locator('#Fin_date').fill(dates.siguiente.slice(0,10));
    await ui.getByRole('button',{name:'Revisar cambios y precio'}).click();
    await ui.getByRole('button',{name:'Confirmar modificación'}).click();
    await ui.waitForURL(base+'/reservas/'+walk+'?**');
    const after = await walkFicha();
    assert.equal(after.reserva.cliente_id,fixture.historico);
    assert.equal(after.reserva.estado,'En curso');
    assert.equal(after.reserva.fecha_fin.slice(0,10),dates.siguiente.slice(0,10));
    assert.equal(after.pagos.length,1);
    assert.equal(after.pagos[0].monto,1);
    assert.equal(after.detalles[0].fecha_hora_entrega,before.detalles[0].fecha_hora_entrega);
    assert.equal(after.detalles[0].detalle_id,before.detalles[0].detalle_id);
    await execute('POST','devoluciones/{detalle_id}',{id:after.detalles[0].detalle_id,body:{estado_devolucion:'Bueno'}});
    await ui.goto(base+'/reservas?Estado=Completada');
    const returnedRow = ui.locator('article').filter({has:ui.locator('a[href="/reservas/'+walk+'"]')});
    assert.equal(await returnedRow.locator('.status-badge').innerText(),'Completada');
    await ui.goto(base+'/reservas/'+walk);
    assert.equal(await ui.getByText('Cobro pendiente',{exact:true}).isVisible(),true);
    assert.equal(Number(await ui.getByLabel('Monto recibido').inputValue()),after.reserva.saldo);
    await ui.getByLabel('Método de pago').selectOption(String(paymentMethod));
    await ui.getByRole('button',{name:'Registrar pago',exact:true}).click();
    await ui.getByText('Al día',{exact:true}).waitFor();
    assert.equal((await walkFicha()).reserva.saldo,0);
    console.log('PASS devolución con saldo: Completada en lista, cobro visible y saldo liquidado en Razor');
    await ui.getByText('Opciones de reemplazo',{exact:true}).click();
    await ui.getByRole('link',{name:'Crear Walk-in de reemplazo'}).click();
    assert.equal(await ui.getByLabel('Cliente',{exact:true}).inputValue(),String(fixture.historico));
    await ui.getByLabel('Equipo disponible').selectOption(String(replacement));
    await ui.getByRole('button',{name:'Crear reserva',exact:true}).click();
    await ui.waitForURL(/\/reservas\/\d+$/);
    const exchanged = Number(new URL(ui.url()).pathname.split('/').pop());
    assert.equal((await walkFicha()).reserva.estado,'Completada');
    assert.equal((await execute('GET','reservas/{reserva_id}',{id:exchanged})).detalles[0].equipo_id,replacement);
    console.log('PASS calendario, filtro, cliente de anticipada, corrección en curso y sustitución con historial');

    const paid = (await execute('POST','reservas',{body:rental,status:201})).reserva_id;
    const method = (await execute('GET','metodos-pago')).datos[0].metodo_pago_id;
    await execute('POST','reservas/{reserva_id}/pagos',{id:paid,body:{metodo_pago_id:method,monto:1},status:201});
    await execute('POST','reservas/{reserva_id}/cancelacion',{id:paid,status:409});
    // Simula dos expedientes históricos ya cancelados para probar el borrado con cada tipo de movimiento.
    await db.request().input('r',paid).input('n',fixture.negocio).query("UPDATE renta.Reserva SET estado='Cancelada' WHERE reserva_id=@r AND negocio_id=@n");
    await execute('DELETE','reservas/{reserva_id}',{id:paid,status:409});
    const guarantee = await db.request().input('n',fixture.negocio).input('c',cid).query(`
      INSERT renta.Reserva(negocio_id,cliente_id,tipo_reserva,fecha_inicio,fecha_fin,estado,monto_final)
      VALUES(@n,@c,'Anticipada',GETDATE(),DATEADD(hour,1,GETDATE()),'Pendiente',0);
      DECLARE @r int=SCOPE_IDENTITY(); INSERT renta.Deposito(reserva_id,monto_cobrado) VALUES(@r,5); SELECT @r id;`);
    const gid = guarantee.recordset[0].id;
    await execute('POST','reservas/{reserva_id}/cancelacion',{id:gid,status:409});
    await db.request().input('r',gid).input('n',fixture.negocio).query("UPDATE renta.Reserva SET estado='Cancelada' WHERE reserva_id=@r AND negocio_id=@n");
    await execute('DELETE','reservas/{reserva_id}',{id:gid,status:409});
    await execute('GET','reservas/{reserva_id}/deposito',{id:gid});
    console.log('PASS pagos y depósitos bloquean cancelación y eliminación por separado');
  } finally {
    if (browser) await browser.close();
    if (server) await new Promise(resolve => server.close(resolve));
    if (fixture) await db.request().input('n',fixture.negocio).input('b',fixture.otro).input('h',fixture.historico).query(`
      SET XACT_ABORT ON; BEGIN TRAN;
      DELETE p FROM renta.Pago p JOIN renta.Reserva r ON r.reserva_id=p.reserva_id WHERE r.negocio_id=@n;
      DELETE p FROM renta.Deposito p JOIN renta.Reserva r ON r.reserva_id=p.reserva_id WHERE r.negocio_id=@n;
      DELETE d FROM renta.DetalleReserva d JOIN renta.Reserva r ON r.reserva_id=d.reserva_id WHERE r.negocio_id=@n;
      DELETE renta.Reserva WHERE negocio_id=@n;
      DELETE a FROM renta.AuditoriaEquipo a JOIN renta.Equipo e ON e.equipo_id=a.equipo_id JOIN renta.CategoriaEquipo c ON c.categoria_id=e.categoria_id WHERE c.negocio_id=@n;
      DELETE e FROM renta.Equipo e JOIN renta.CategoriaEquipo c ON c.categoria_id=e.categoria_id WHERE c.negocio_id=@n;
      DELETE renta.CategoriaEquipo WHERE negocio_id=@n;
      DELETE renta.Usuario WHERE negocio_id IN (@n,@b) OR negocio_gestor_id=@n OR usuario_id=@h;
      DELETE renta.Negocio WHERE negocio_id IN (@n,@b); COMMIT;`);
  }
}
main().catch(error => { console.error(error); process.exitCode=1; }).finally(() => pool.close());
