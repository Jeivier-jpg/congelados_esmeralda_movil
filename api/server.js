// API de productos para la app Congelados Esmeralda.
// Lee la tabla `productos` de MySQL y sirve las fotos de uploads/productos.
//
//   npm install
//   cp .env.example .env   (y pon tus datos de MySQL)
//   npm start
require('dotenv').config();
const path = require('path');
const express = require('express');
const cors = require('cors');
const mysql = require('mysql2/promise');

const app = express();
app.use(cors());

// Fotos: api/uploads/productos/arrachera.jpg
//   -> http://TU_IP:3000/uploads/productos/arrachera.jpg
app.use('/uploads', express.static(path.join(__dirname, 'uploads')));

const pool = mysql.createPool({
  host: process.env.DB_HOST || 'localhost',
  port: Number(process.env.DB_PORT || 3306),
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME || 'congelados_esmeralda',
  decimalNumbers: true, // DECIMAL(10,2) llega como número, no como texto
});

const COLUMNAS =
  'id, nombre, categoria, precio, stock, stock_minimo, imagen, creado_at';

// GET /api/productos            -> todos
// GET /api/productos?categoria=Papas  (Carnes, Pollo, Papas, Botanas, Lacteos, Frutas)
app.get('/api/productos', async (req, res) => {
  try {
    let sql = `SELECT ${COLUMNAS} FROM productos`;
    const params = [];
    if (req.query.categoria) {
      sql += ' WHERE categoria = ?';
      params.push(req.query.categoria);
    }
    sql += ' ORDER BY nombre';
    const [filas] = await pool.query(sql, params);
    res.json(filas);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'No se pudieron leer los productos' });
  }
});

// GET /api/productos/5
app.get('/api/productos/:id', async (req, res) => {
  try {
    const [filas] = await pool.query(
      `SELECT ${COLUMNAS} FROM productos WHERE id = ?`,
      [req.params.id],
    );
    if (filas.length === 0) {
      return res.status(404).json({ error: 'Producto no encontrado' });
    }
    res.json(filas[0]);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'No se pudo leer el producto' });
  }
});

const PORT = Number(process.env.PORT || 3000);
// 0.0.0.0 para que el celular/emulador pueda entrar por la red
app.listen(PORT, '0.0.0.0', () => {
  console.log(`API lista en http://localhost:${PORT}/api/productos`);
});
