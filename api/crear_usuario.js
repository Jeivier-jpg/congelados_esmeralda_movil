const { pool, hashContrasena } = require('./server');

async function main() {
  const [correo, contrasena, nombre = 'Administrador', rol = 'admin'] = process.argv.slice(2);
  if (!correo || !contrasena || !['admin', 'operador', 'cliente'].includes(rol)) {
    console.log('Uso: node crear_usuario.js correo contraseña "Nombre" [admin|operador|cliente]');
    process.exit(1);
  }
  if (contrasena.length < 6) {
    console.log('La contraseña debe tener al menos 6 caracteres');
    process.exit(1);
  }
  const hash = await hashContrasena(contrasena);
  await pool.query(
    `INSERT INTO usuarios (nombre, correo, contrasena_hash, rol) VALUES (?, ?, ?, ?)
     ON DUPLICATE KEY UPDATE nombre = VALUES(nombre), contrasena_hash = VALUES(contrasena_hash),
                             rol = VALUES(rol), activo = 1, intentos_fallidos = 0, bloqueado_hasta = NULL`,
    [nombre, correo.toLowerCase(), hash, rol],
  );
  console.log(`Listo: ${correo.toLowerCase()} (${rol})`);
  await pool.end();
}

main().catch((err) => {
  console.error(err.message);
  process.exit(1);
});
