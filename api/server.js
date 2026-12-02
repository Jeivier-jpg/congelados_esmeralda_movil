const path = require('path');
const fs = require('fs');
const crypto = require('crypto');
const { promisify } = require('util');
require('dotenv').config({ path: path.join(__dirname, '.env') });
const express = require('express');
const cors = require('cors');
const mysql = require('mysql2/promise');

const scrypt = promisify(crypto.scrypt);

const app = express();
app.use(cors());
app.use(express.json());

app.use('/uploads', express.static(path.join(__dirname, 'uploads')));

const pool = mysql.createPool({
  host: process.env.DB_HOST || 'localhost',
  port: Number(process.env.DB_PORT || 3306),
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME || 'congelados_esmeralda',
  decimalNumbers: true,
});

const TOKEN_SECRETO = process.env.TOKEN_SECRETO || crypto.randomBytes(32).toString('hex');
const DIAS_SESION = 30;
const MAX_INTENTOS = 5;
const MINUTOS_BLOQUEO = 15;

function explicarError(err, accion = 'No se pudo completar la operación') {
  const causas = {
    ECONNREFUSED: 'MySQL no está encendido o el puerto (DB_PORT) es incorrecto',
    ER_ACCESS_DENIED_ERROR: 'Usuario o contraseña de MySQL incorrectos (revisa DB_USER y DB_PASSWORD en .env)',
    ER_BAD_DB_ERROR: 'No existe la base de datos (revisa DB_NAME en .env o corre tu script SQL)',
    ER_NO_SUCH_TABLE: 'Falta una tabla en la base de datos (corre tu script SQL)',
    ER_BAD_FIELD_ERROR: 'A una tabla le falta una columna (corre el script SQL más reciente)',
    WARN_DATA_TRUNCATED: 'La tabla usuarios no acepta el rol cliente (corre migracion_usuarios.sql)',
    ER_TRUNCATED_WRONG_VALUE_FOR_FIELD: 'La tabla usuarios no acepta el rol cliente (corre migracion_usuarios.sql)',
    ENOTFOUND: 'No se encuentra el servidor de MySQL (revisa DB_HOST en .env)',
  };
  return {
    error: accion,
    causa: causas[err.code] || 'Error desconocido, revisa la terminal',
    codigo: err.code,
    detalle: err.message,
  };
}

class ErrorPeticion extends Error {
  constructor(status, cuerpo) {
    super(cuerpo.error);
    this.status = status;
    this.cuerpo = cuerpo;
  }
}

function manejar(accion, fn) {
  return async (req, res) => {
    try {
      await fn(req, res);
    } catch (err) {
      if (err instanceof ErrorPeticion) {
        return res.status(err.status).json(err.cuerpo);
      }
      console.error(err);
      res.status(500).json(explicarError(err, accion));
    }
  };
}

function texto(v, max) {
  const t = (v ?? '').toString().trim();
  return t.length === 0 ? null : t.slice(0, max);
}

const FORMATO_CORREO = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;

async function hashContrasena(contrasena) {
  const sal = crypto.randomBytes(16);
  const hash = await scrypt(contrasena, sal, 64);
  return `scrypt$${sal.toString('hex')}$${hash.toString('hex')}`;
}

async function verificarContrasena(contrasena, guardado) {
  const partes = (guardado || '').split('$');
  if (partes.length !== 3 || partes[0] !== 'scrypt') return false;
  const esperado = Buffer.from(partes[2], 'hex');
  const hash = await scrypt(contrasena, Buffer.from(partes[1], 'hex'), esperado.length);
  return crypto.timingSafeEqual(hash, esperado);
}

function firmar(datos) {
  return crypto.createHmac('sha256', TOKEN_SECRETO).update(datos).digest('base64url');
}

function crearToken(usuario) {
  const datos = Buffer.from(
    JSON.stringify({
      id: usuario.id,
      rol: usuario.rol,
      exp: Date.now() + DIAS_SESION * 24 * 60 * 60 * 1000,
    }),
  ).toString('base64url');
  return `${datos}.${firmar(datos)}`;
}

function leerToken(token) {
  const [datos, firma] = (token || '').split('.');
  if (!datos || !firma) return null;
  const esperada = Buffer.from(firmar(datos));
  const recibida = Buffer.from(firma);
  if (esperada.length !== recibida.length || !crypto.timingSafeEqual(esperada, recibida)) {
    return null;
  }
  try {
    const carga = JSON.parse(Buffer.from(datos, 'base64url').toString());
    return carga.exp > Date.now() ? carga : null;
  } catch {
    return null;
  }
}

async function obtenerUsuario(db, id) {
  const [filas] = await db.query(
    `SELECT u.id, u.nombre, u.correo, u.rol, u.activo, u.creado_at,
            c.id AS cliente_id, c.telefono, c.direccion
       FROM usuarios u
       LEFT JOIN clientes c ON c.contacto = u.correo
      WHERE u.id = ?
      ORDER BY c.id
      LIMIT 1`,
    [id],
  );
  return filas[0] || null;
}

function usuarioPublico(u) {
  return {
    id: u.id,
    nombre: u.nombre,
    correo: u.correo,
    rol: u.rol,
    telefono: u.telefono ?? null,
    direccion: u.direccion ?? null,
    creado_at: u.creado_at,
  };
}

async function requiereSesion(req, res, next) {
  const encabezado = req.headers.authorization || '';
  const carga = leerToken(encabezado.startsWith('Bearer ') ? encabezado.slice(7) : '');
  if (!carga) {
    return res.status(401).json({ error: 'Tu sesión expiró, vuelve a iniciar sesión' });
  }
  try {
    const usuario = await obtenerUsuario(pool, carga.id);
    if (!usuario || usuario.activo !== 1) {
      return res.status(401).json({ error: 'Tu cuenta ya no está activa' });
    }
    req.usuario = usuario;
    next();
  } catch (err) {
    console.error(err);
    res.status(500).json(explicarError(err, 'No se pudo validar la sesión'));
  }
}

const esPersonal = (u) => u.rol === 'admin' || u.rol === 'operador';

async function asegurarCliente(db, { nombre, correo, telefono, direccion }) {
  const [clientes] = await db.query(
    'SELECT id FROM clientes WHERE contacto = ? ORDER BY id LIMIT 1 FOR UPDATE',
    [correo],
  );
  if (clientes.length > 0) {
    await db.query(
      `UPDATE clientes
          SET nombre = ?, direccion = COALESCE(?, direccion), telefono = COALESCE(?, telefono)
        WHERE id = ?`,
      [nombre, direccion, telefono, clientes[0].id],
    );
    return clientes[0].id;
  }
  const [r] = await db.query(
    'INSERT INTO clientes (nombre, contacto, telefono, direccion) VALUES (?, ?, ?, ?)',
    [nombre, correo, telefono, direccion],
  );
  return r.insertId;
}

async function enTransaccion(fn) {
  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    const resultado = await fn(conn);
    await conn.commit();
    return resultado;
  } catch (err) {
    await conn.rollback().catch(() => {});
    throw err;
  } finally {
    conn.release();
  }
}

app.get('/api/salud', async (req, res) => {
  try {
    const [[fila]] = await pool.query(
      'SELECT DATABASE() AS base, (SELECT COUNT(*) FROM productos) AS productos',
    );
    res.json({ ok: true, ...fila });
  } catch (err) {
    console.error(err);
    res.status(500).json({ ok: false, ...explicarError(err) });
  }
});

app.post('/api/auth/registro', manejar('No se pudo crear la cuenta', async (req, res) => {
  const nombre = texto(req.body?.nombre, 100);
  const correo = texto(req.body?.correo, 150)?.toLowerCase() ?? '';
  const contrasena = (req.body?.contrasena ?? '').toString();

  if (!nombre) throw new ErrorPeticion(400, { error: 'Ingresa tu nombre' });
  if (!FORMATO_CORREO.test(correo)) throw new ErrorPeticion(400, { error: 'Ingresa un correo válido' });
  if (contrasena.length < 6) {
    throw new ErrorPeticion(400, { error: 'La contraseña debe tener al menos 6 caracteres' });
  }

  const hash = await hashContrasena(contrasena);
  const id = await enTransaccion(async (conn) => {
    const [existe] = await conn.query('SELECT id FROM usuarios WHERE correo = ?', [correo]);
    if (existe.length > 0) {
      throw new ErrorPeticion(409, { error: 'Ya existe una cuenta con ese correo' });
    }
    const [r] = await conn.query(
      "INSERT INTO usuarios (nombre, correo, contrasena_hash, rol) VALUES (?, ?, ?, 'cliente')",
      [nombre, correo, hash],
    );
    await asegurarCliente(conn, { nombre, correo, telefono: null, direccion: null });
    return r.insertId;
  });

  const usuario = await obtenerUsuario(pool, id);
  console.log(`Cuenta creada: ${correo}`);
  res.status(201).json({ token: crearToken(usuario), usuario: usuarioPublico(usuario) });
}));

app.post('/api/auth/login', manejar('No se pudo iniciar sesión', async (req, res) => {
  const correo = texto(req.body?.correo, 150)?.toLowerCase() ?? '';
  const contrasena = (req.body?.contrasena ?? '').toString();
  if (!FORMATO_CORREO.test(correo)) throw new ErrorPeticion(400, { error: 'Ingresa un correo válido' });
  if (!contrasena) throw new ErrorPeticion(400, { error: 'Ingresa tu contraseña' });

  const [filas] = await pool.query(
    `SELECT id, contrasena_hash, activo, intentos_fallidos, bloqueado_hasta,
            bloqueado_hasta > NOW() AS bloqueado,
            CEIL(TIMESTAMPDIFF(SECOND, NOW(), bloqueado_hasta) / 60) AS minutos
       FROM usuarios WHERE correo = ?`,
    [correo],
  );
  const u = filas[0];
  const incorrecto = { error: 'Correo o contraseña incorrectos' };
  if (!u) throw new ErrorPeticion(401, incorrecto);
  if (u.activo !== 1) throw new ErrorPeticion(403, { error: 'Tu cuenta está desactivada' });
  if (u.bloqueado === 1) {
    throw new ErrorPeticion(423, {
      error: `Demasiados intentos. Intenta de nuevo en ${u.minutos} min`,
    });
  }

  if (!(await verificarContrasena(contrasena, u.contrasena_hash))) {
    const intentos = u.intentos_fallidos + 1;
    if (intentos >= MAX_INTENTOS) {
      await pool.query(
        'UPDATE usuarios SET intentos_fallidos = 0, bloqueado_hasta = NOW() + INTERVAL ? MINUTE WHERE id = ?',
        [MINUTOS_BLOQUEO, u.id],
      );
      throw new ErrorPeticion(423, {
        error: `Demasiados intentos. Tu cuenta se bloqueó ${MINUTOS_BLOQUEO} min`,
      });
    }
    await pool.query('UPDATE usuarios SET intentos_fallidos = ? WHERE id = ?', [intentos, u.id]);
    throw new ErrorPeticion(401, {
      error: `Correo o contraseña incorrectos (te quedan ${MAX_INTENTOS - intentos} intentos)`,
    });
  }

  await pool.query(
    'UPDATE usuarios SET intentos_fallidos = 0, bloqueado_hasta = NULL WHERE id = ?',
    [u.id],
  );
  const usuario = await obtenerUsuario(pool, u.id);
  res.json({ token: crearToken(usuario), usuario: usuarioPublico(usuario) });
}));

app.get('/api/auth/yo', requiereSesion, (req, res) => {
  res.json(usuarioPublico(req.usuario));
});

app.put('/api/perfil', requiereSesion, manejar('No se pudo guardar tu perfil', async (req, res) => {
  const nombre = texto(req.body?.nombre, 100);
  if (!nombre) throw new ErrorPeticion(400, { error: 'Ingresa tu nombre' });
  const telefono = texto(req.body?.telefono, 20);
  const direccion = texto(req.body?.direccion, 255);

  await enTransaccion(async (conn) => {
    await conn.query('UPDATE usuarios SET nombre = ? WHERE id = ?', [nombre, req.usuario.id]);
    const clienteId = await asegurarCliente(conn, {
      nombre,
      correo: req.usuario.correo,
      telefono: null,
      direccion: null,
    });
    await conn.query(
      'UPDATE clientes SET telefono = ?, direccion = ? WHERE id = ?',
      [telefono, direccion, clienteId],
    );
  });

  res.json(usuarioPublico(await obtenerUsuario(pool, req.usuario.id)));
}));

app.put('/api/perfil/contrasena', requiereSesion, manejar('No se pudo cambiar la contraseña', async (req, res) => {
  const actual = (req.body?.actual ?? '').toString();
  const nueva = (req.body?.nueva ?? '').toString();
  if (nueva.length < 6) {
    throw new ErrorPeticion(400, { error: 'La contraseña nueva debe tener al menos 6 caracteres' });
  }
  const [[fila]] = await pool.query('SELECT contrasena_hash FROM usuarios WHERE id = ?', [req.usuario.id]);
  if (!(await verificarContrasena(actual, fila.contrasena_hash))) {
    throw new ErrorPeticion(400, { error: 'Tu contraseña actual no es correcta' });
  }
  await pool.query('UPDATE usuarios SET contrasena_hash = ? WHERE id = ?', [
    await hashContrasena(nueva),
    req.usuario.id,
  ]);
  res.json({ ok: true });
}));

const COLUMNAS =
  'id, nombre, categoria, precio, stock, stock_minimo, imagen, creado_at';

app.get('/api/productos', manejar('No se pudieron leer los productos', async (req, res) => {
  let sql = `SELECT ${COLUMNAS} FROM productos`;
  const params = [];
  if (req.query.categoria) {
    sql += ' WHERE categoria = ?';
    params.push(req.query.categoria);
  }
  sql += ' ORDER BY nombre';
  const [filas] = await pool.query(sql, params);
  res.json(filas);
}));

app.get('/api/productos/:id', manejar('No se pudo leer el producto', async (req, res) => {
  const [filas] = await pool.query(
    `SELECT ${COLUMNAS} FROM productos WHERE id = ?`,
    [req.params.id],
  );
  if (filas.length === 0) throw new ErrorPeticion(404, { error: 'Producto no encontrado' });
  res.json(filas[0]);
}));

const METODOS_PAGO = ['efectivo', 'transferencia', 'tarjeta'];

let soporteSnapshotCache = null;

async function obtenerSoporteSnapshot(db = pool) {
  if (soporteSnapshotCache) return soporteSnapshotCache;
  try {
    const [cols] = await db.query(
      `SELECT TABLE_NAME, COLUMN_NAME
         FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE()
          AND ((TABLE_NAME = 'pedidos' AND COLUMN_NAME IN ('direccion_entrega', 'telefono_entrega'))
            OR (TABLE_NAME = 'pedido_productos' AND COLUMN_NAME = 'nombre_producto'))`,
    );
    const set = new Set(cols.map((c) => `${c.TABLE_NAME}.${c.COLUMN_NAME}`));
    soporteSnapshotCache = {
      pedidosSnapshot:
        set.has('pedidos.direccion_entrega') && set.has('pedidos.telefono_entrega'),
      nombreProductoSnapshot: set.has('pedido_productos.nombre_producto'),
    };
    return soporteSnapshotCache;
  } catch (err) {
    console.warn('No se pudo inspeccionar el esquema de snapshot en pedidos:', err.message);
    return { pedidosSnapshot: false, nombreProductoSnapshot: false };
  }
}

async function obtenerPedidos(db, where, params) {
  const { pedidosSnapshot, nombreProductoSnapshot } = await obtenerSoporteSnapshot(db);
  const camposContacto = pedidosSnapshot
    ? 'COALESCE(p.direccion_entrega, c.direccion) AS direccion, COALESCE(p.telefono_entrega, c.telefono) AS telefono'
    : 'c.direccion, c.telefono';

  const [pedidos] = await db.query(
    `SELECT p.id, p.cliente_id, p.total, p.metodo_pago, p.pagado, p.estado,
            p.hora_entrega, p.creado_at, p.entregado_at, p.cancelado_at,
            p.motivo_cancelacion, c.nombre AS cliente, c.contacto AS correo,
            ${camposContacto}, r.nombre AS repartidor, r.unidad
       FROM pedidos p
       JOIN clientes c ON c.id = p.cliente_id
       LEFT JOIN repartidores r ON r.id = p.repartidor_id
      WHERE ${where}
      ORDER BY p.creado_at DESC, p.id DESC`,
    params,
  );
  if (pedidos.length === 0) return [];

  const campoNombre = nombreProductoSnapshot
    ? 'COALESCE(pp.nombre_producto, pr.nombre) AS nombre'
    : 'pr.nombre';
  const [renglones] = await db.query(
    `SELECT pp.pedido_id, pp.producto_id, pp.cantidad, pp.precio_unitario,
            ${campoNombre}, pr.imagen
       FROM pedido_productos pp
       LEFT JOIN productos pr ON pr.id = pp.producto_id
      WHERE pp.pedido_id IN (?)
      ORDER BY pp.id`,
    [pedidos.map((p) => p.id)],
  );

  return pedidos.map((p) => ({
    ...p,
    folio: `CE-${p.id}`,
    pagado: p.pagado === 1,
    productos: renglones.filter((r) => r.pedido_id === p.id),
  }));
}

async function pedidoVisible(usuario, id) {
  const [pedido] = await obtenerPedidos(pool, 'p.id = ?', [id]);
  if (!pedido || (!esPersonal(usuario) && pedido.correo !== usuario.correo)) {
    throw new ErrorPeticion(404, { error: 'Pedido no encontrado' });
  }
  return pedido;
}

app.get('/api/pedidos', requiereSesion, manejar('No se pudieron leer los pedidos', async (req, res) => {
  const filtroCorreo = esPersonal(req.usuario)
    ? texto(req.query.correo, 150)?.toLowerCase()
    : req.usuario.correo;
  const pedidos = filtroCorreo
    ? await obtenerPedidos(pool, 'c.contacto = ?', [filtroCorreo])
    : await obtenerPedidos(pool, '1 = 1', []);
  res.json(pedidos);
}));

app.get('/api/pedidos/:id', requiereSesion, manejar('No se pudo leer el pedido', async (req, res) => {
  res.json(await pedidoVisible(req.usuario, req.params.id));
}));

app.post('/api/pedidos', requiereSesion, manejar('No se pudo guardar el pedido', async (req, res) => {
  const cuerpo = req.body || {};
  const cliente = cuerpo.cliente || {};
  const telefono = texto(cliente.telefono, 20);
  const direccion = texto(cliente.direccion, 255);
  const metodoPago = METODOS_PAGO.includes(cuerpo.metodo_pago) ? cuerpo.metodo_pago : 'efectivo';

  if (!direccion) throw new ErrorPeticion(400, { error: 'Falta la dirección de entrega' });

  const cantidades = new Map();
  for (const item of Array.isArray(cuerpo.productos) ? cuerpo.productos : []) {
    const id = Number(item.producto_id);
    const cantidad = Number(item.cantidad);
    if (!Number.isInteger(id) || !Number.isInteger(cantidad) || cantidad < 1) {
      throw new ErrorPeticion(400, { error: 'Hay un producto con cantidad inválida' });
    }
    cantidades.set(id, (cantidades.get(id) || 0) + cantidad);
  }
  if (cantidades.size === 0) throw new ErrorPeticion(400, { error: 'El pedido no tiene productos' });

  const ids = [...cantidades.keys()];
  const { pedidoId, total } = await enTransaccion(async (conn) => {
    const [productos] = await conn.query(
      'SELECT id, nombre, precio, stock FROM productos WHERE id IN (?) FOR UPDATE',
      [ids],
    );
    const porId = new Map(productos.map((p) => [p.id, p]));

    const faltantes = [];
    for (const [id, cantidad] of cantidades) {
      const p = porId.get(id);
      if (!p) {
        faltantes.push({ producto_id: id, nombre: null, pedido: cantidad, disponible: 0 });
      } else if (Number(p.precio) <= 0) {
        throw new ErrorPeticion(409, {
          error: `El producto ${p.nombre} no tiene precio disponible`,
        });
      } else if (p.stock < cantidad) {
        faltantes.push({ producto_id: id, nombre: p.nombre, pedido: cantidad, disponible: p.stock });
      }
    }
    if (faltantes.length > 0) {
      const lista = faltantes
        .map((f) => (f.nombre ? `${f.nombre} (quedan ${f.disponible})` : `producto ${f.producto_id} (no existe)`))
        .join(', ');
      throw new ErrorPeticion(409, { error: `No hay suficiente inventario: ${lista}`, faltantes });
    }

    const clienteId = await asegurarCliente(conn, {
      nombre: req.usuario.nombre,
      correo: req.usuario.correo,
      telefono,
      direccion,
    });

    let suma = 0;
    for (const [id, cantidad] of cantidades) suma += Number(porId.get(id).precio) * cantidad;
    suma = Math.round(suma * 100) / 100;

    const { pedidosSnapshot, nombreProductoSnapshot } = await obtenerSoporteSnapshot(conn);
    const [rPedido] = pedidosSnapshot
      ? await conn.query(
          'INSERT INTO pedidos (cliente_id, total, metodo_pago, direccion_entrega, telefono_entrega) VALUES (?, ?, ?, ?, ?)',
          [clienteId, suma, metodoPago, direccion, telefono],
        )
      : await conn.query(
          'INSERT INTO pedidos (cliente_id, total, metodo_pago) VALUES (?, ?, ?)',
          [clienteId, suma, metodoPago],
        );

    for (const [id, cantidad] of cantidades) {
      const producto = porId.get(id);
      if (nombreProductoSnapshot) {
        await conn.query(
          `INSERT INTO pedido_productos (pedido_id, producto_id, nombre_producto, cantidad, precio_unitario)
           VALUES (?, ?, ?, ?, ?)`,
          [rPedido.insertId, id, producto.nombre, cantidad, producto.precio],
        );
      } else {
        await conn.query(
          `INSERT INTO pedido_productos (pedido_id, producto_id, cantidad, precio_unitario)
           VALUES (?, ?, ?, ?)`,
          [rPedido.insertId, id, cantidad, producto.precio],
        );
      }
      await conn.query('UPDATE productos SET stock = stock - ? WHERE id = ?', [cantidad, id]);
    }
    return { pedidoId: rPedido.insertId, total: suma };
  });

  const [pedido] = await obtenerPedidos(pool, 'p.id = ?', [pedidoId]);
  const [stockNuevo] = await pool.query('SELECT id, stock FROM productos WHERE id IN (?)', [ids]);
  console.log(`Pedido CE-${pedidoId} creado por ${req.usuario.correo}, total $${total}`);
  res.status(201).json({ ...pedido, stock_actualizado: stockNuevo });
}));

app.patch('/api/pedidos/:id/cancelar', requiereSesion, manejar('No se pudo cancelar el pedido', async (req, res) => {
  await pedidoVisible(req.usuario, req.params.id);
  const motivo = texto(req.body?.motivo, 150);

  await enTransaccion(async (conn) => {
    const [[pedido]] = await conn.query(
      'SELECT id, estado FROM pedidos WHERE id = ? FOR UPDATE',
      [req.params.id],
    );
    const permitido = pedido.estado === 'pendiente' ||
      (esPersonal(req.usuario) && pedido.estado === 'en_camino');
    if (!permitido) {
      throw new ErrorPeticion(409, {
        error: `No se puede cancelar un pedido ${pedido.estado.replace('_', ' ')}`,
      });
    }
    const [renglones] = await conn.query(
      'SELECT producto_id, cantidad FROM pedido_productos WHERE pedido_id = ?',
      [req.params.id],
    );
    for (const r of renglones) {
      await conn.query('UPDATE productos SET stock = stock + ? WHERE id = ?', [r.cantidad, r.producto_id]);
    }
    await conn.query(
      `UPDATE pedidos
          SET estado = 'cancelado', cancelado_at = NOW(), motivo_cancelacion = ?
        WHERE id = ?`,
      [motivo, req.params.id],
    );
  });

  res.json(await pedidoVisible(req.usuario, req.params.id));
}));

app.delete('/api/pedidos/:id', requiereSesion, manejar('No se pudo eliminar el pedido', async (req, res) => {
  await enTransaccion(async (conn) => {
    const [filas] = await conn.query(
      `SELECT p.id, p.estado, c.contacto AS correo
         FROM pedidos p
         JOIN clientes c ON c.id = p.cliente_id
        WHERE p.id = ?
        FOR UPDATE`,
      [req.params.id],
    );
    const pedido = filas[0];
    if (!pedido || (!esPersonal(req.usuario) && pedido.correo !== req.usuario.correo)) {
      throw new ErrorPeticion(404, { error: 'Pedido no encontrado' });
    }
    if (!['cancelado', 'entregado'].includes(pedido.estado)) {
      throw new ErrorPeticion(409, {
        error: 'Solo puedes eliminar pedidos cancelados o entregados',
      });
    }
    // pedido_productos se borra solo por ON DELETE CASCADE.
    await conn.query('DELETE FROM pedidos WHERE id = ?', [req.params.id]);
  });
  console.log(`Pedido CE-${req.params.id} eliminado por ${req.usuario.correo}`);
  res.json({ ok: true });
}));

app.patch('/api/pedidos/:id/estado', requiereSesion, manejar('No se pudo cambiar el estado', async (req, res) => {
  if (!esPersonal(req.usuario)) {
    throw new ErrorPeticion(403, { error: 'Solo el personal puede cambiar el estado' });
  }
  const estado = req.body?.estado;
  if (!['en_camino', 'entregado'].includes(estado)) {
    throw new ErrorPeticion(400, { error: 'Estado inválido (usa en_camino o entregado; para cancelar usa /cancelar)' });
  }
  const repartidorId = req.body?.repartidor_id ?? null;
  await enTransaccion(async (conn) => {
    const [filas] = await conn.query(
      'SELECT id, estado FROM pedidos WHERE id = ? FOR UPDATE',
      [req.params.id],
    );
    const pedido = filas[0];
    if (!pedido) {
      throw new ErrorPeticion(404, { error: 'Pedido no encontrado' });
    }
    const siguiente = { pendiente: ['en_camino', 'entregado'], en_camino: ['entregado'] };
    if (!(siguiente[pedido.estado] || []).includes(estado)) {
      throw new ErrorPeticion(409, { error: `Un pedido ${pedido.estado} no puede pasar a ${estado}` });
    }
    await conn.query(
      `UPDATE pedidos
          SET estado = ?,
              repartidor_id = COALESCE(?, repartidor_id),
              entregado_at = IF(? = 'entregado', NOW(), entregado_at)
        WHERE id = ?`,
      [estado, repartidorId, estado, req.params.id],
    );
  });
  res.json(await pedidoVisible(req.usuario, req.params.id));
}));

const PORT = Number(process.env.PORT || 3000);
if (require.main === module || process.env.ARRANCAR_API === '1') {
  app.listen(PORT, '0.0.0.0', () => {
    console.log(`API lista en http://localhost:${PORT}/api/productos`);
    console.log(
      `Conectando a MySQL: ${process.env.DB_USER || 'root'}@${process.env.DB_HOST || 'localhost'}:${process.env.DB_PORT || 3306} / ${process.env.DB_NAME || 'congelados_esmeralda'}`,
    );
    if (!fs.existsSync(path.join(__dirname, '.env'))) {
      console.warn('OJO: no existe el archivo .env, se usan los valores por defecto (root sin contraseña)');
    }
    if (!process.env.TOKEN_SECRETO) {
      console.warn('OJO: falta TOKEN_SECRETO en .env; las sesiones se cierran cada vez que reinicias la API');
    }
  });
}

module.exports = { app, pool, hashContrasena };
