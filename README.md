# Congelados Esmeralda (app móvil)

Aplicación móvil en Flutter para que los clientes de una distribuidora de
productos congelados consulten el catálogo, armen su carrito, hagan pedidos y
les den seguimiento. Los datos viven en una API propia (Node.js + Express)
conectada a una base de datos MySQL.

```
App Flutter  ──HTTP/JSON──▶  API Node.js (Express)  ──SQL──▶  MySQL
 lib/                         api/server.js                    congelados_esmeralda
```

## Funciones

- Registro e inicio de sesión (contraseñas con `scrypt`, sesión con token firmado).
- Catálogo con búsqueda tolerante a tildes/errores y sugerencia "¿Quisiste buscar...?", filtros por categoría, detalle de producto y fotos.
- Carrito con límite por stock/pedido y persistencia local automática entre reinicios.
- Creación de pedidos con respaldo local de historial, seguimiento por estados y cancelación.
- Eliminación de pedidos cancelados, rechazados o entregados del historial.
- Perfil: editar nombre, teléfono, dirección y cambiar contraseña.

## Requisitos

| Herramienta | Versión probada |
|---|---|
| [Flutter](https://docs.flutter.dev/get-started/install) | 3.x (Dart `^3.13.4`) |
| [Node.js](https://nodejs.org/) | 18 o superior |
| [MySQL](https://dev.mysql.com/downloads/) | 8.x |
| Emulador de Android, dispositivo físico o Chrome | — |

## Instalación paso a paso

### 1. Clonar el repositorio

```bash
git clone https://github.com/Jeivier-jpg/congelados_esmeralda_movil.git
cd congelados_esmeralda_movil
```

### 2. Crear la base de datos

Con MySQL corriendo, importa el script. **Borra y vuelve a crear las tablas**,
así que úsalo solo la primera vez:

```bash
mysql -u root -p < api/base_de_datos.sql
```

Después carga las fotos, precios y existencias iniciales de los productos:

```bash
mysql -u root -p < api/actualizar_productos.sql
```

> Si ya tenías una base de datos creada con una versión anterior de
> `api/base_de_datos.sql`, ejecuta la migración incremental para agregar las
> columnas de respaldo histórico en pedidos (`direccion_entrega`,
> `telefono_entrega` y `nombre_producto`) y ampliar `clientes.contacto`:
>
> ```bash
> mysql -u root -p < api/migracion_pedidos_snapshot.sql
> ```

### 3. Configurar y levantar la API

```bash
cd api
cp .env.example .env     # en PowerShell: Copy-Item .env.example .env
```

Abre `api/.env` y cambia `DB_PASSWORD` por la contraseña de tu MySQL y
`TOKEN_SECRETO` por un texto largo y propio. El archivo `.env` está en
`.gitignore`, no se sube al repositorio.

```bash
npm install
npm start
```

Debe aparecer `API lista en http://localhost:3000/api/productos`.
Para comprobarlo abre <http://localhost:3000/api/salud> en el navegador.

### 4. (Opcional) Crear un usuario administrador u operador

Los clientes se registran desde la app. Para el personal que cambia estados de pedidos:

```bash
npm run crear-usuario -- admin@correo.com MiContraseña "Nombre" admin
```

Roles disponibles: `admin`, `operador` y `cliente`.

### 5. Correr la app

Desde la raíz del proyecto, con la API ya encendida:

```bash
flutter pub get
flutter run
```

La app decide a qué dirección conectarse en
[`lib/services/api_config.dart`](lib/services/api_config.dart):

| Dónde corre la app | Dirección que usa |
|---|---|
| Emulador de Android | `http://10.0.2.2:3000` (automática) |
| Chrome, Windows, iOS Simulator | `http://localhost:3000` (automática) |
| Celular físico | Escribe la IP de tu PC en `ipManual`, por ejemplo `'http://192.168.1.50:3000'`. El celular y la PC deben estar en la misma red. |

## Pruebas y análisis

```bash
flutter analyze
flutter test
```

## Estructura del proyecto

```
api/                  Servidor Node.js, scripts SQL y fotos (uploads/productos)
lib/
  main.dart           Punto de entrada
  theme/              Tema único de la app (colores y estilos)
  models/             Modelos con fromJson / toJson (Producto, Pedido, Usuario...)
  repositories/       Repositorios locales de carrito e historial de pedidos
  services/           Acceso a la API, sesión, persistencia local versionada, carrito
  screens/            Pantallas
  widgets/            Componentes reutilizables
  utils/              Validadores de formularios y búsqueda difusa (Levenshtein)
test/                 Pruebas de carrito, persistencia, historial, búsqueda y precios
```

## Endpoints principales de la API

| Método | Ruta | Descripción |
|---|---|---|
| POST | `/api/auth/registro` · `/api/auth/login` | Crear cuenta e iniciar sesión |
| GET | `/api/auth/yo` | Usuario de la sesión |
| PUT | `/api/perfil` · `/api/perfil/contrasena` | Editar perfil y cambiar contraseña |
| GET | `/api/productos` · `/api/productos/:id` | Catálogo |
| GET · POST | `/api/pedidos` | Listar y crear pedidos |
| GET | `/api/pedidos/:id` | Detalle de un pedido |
| PATCH | `/api/pedidos/:id/cancelar` | Cancelar un pedido pendiente |
| PATCH | `/api/pedidos/:id/estado` | Cambiar estado (solo personal) |
| DELETE | `/api/pedidos/:id` | Eliminar un pedido cancelado o entregado |

## Solución de problemas

- **"No hay conexión con el servidor"**: la API no está encendida o la app apunta a
  otra dirección. Revisa el paso 3 y la tabla de direcciones.
- **La API no conecta a MySQL**: revisa usuario y contraseña en `api/.env`.
- **No se pueden agregar productos al carrito**: el producto tiene `stock = 0`. Ver paso 2.
- **Las sesiones se cierran al reiniciar la API**: falta `TOKEN_SECRETO` en `api/.env`.
