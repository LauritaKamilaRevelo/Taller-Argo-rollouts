const http = require('http');
const fs = require('fs');
const path = require('path');

const VERSIONES = {
  v1: { color: '#1e88e5', nombre: 'Azul', novedad: 'Catálogo de productos', errores: 0 },
  v2: { color: '#43a047', nombre: 'Verde', novedad: 'Nuevo: envío gratis en todos los productos', errores: 0 },
  v3: { color: '#fb8c00', nombre: 'Naranja', novedad: 'Nuevo carrito de compras', errores: 0.5 }
};

const VERSION = process.env.VERSION || 'v1';
const config = VERSIONES[VERSION] || VERSIONES.v1;
const pagina = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8');

const productos = [
  { nombre: 'Laptop', precio: 850 },
  { nombre: 'Audífonos', precio: 45 },
  { nombre: 'Mouse', precio: 18 }
];

function json(res, estado, datos) {
  res.writeHead(estado, { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' });
  res.end(JSON.stringify(datos));
}

http.createServer((req, res) => {
  if (req.url.endsWith('/api/version')) {
    if (Math.random() < config.errores) {
      return json(res, 500, { version: VERSION, error: 'Error interno en el carrito' });
    }
    return json(res, 200, { version: VERSION, color: config.color, nombre: config.nombre, novedad: config.novedad, pod: process.env.HOSTNAME });
  }
  if (req.url.endsWith('/api/productos')) {
    return json(res, 200, productos);
  }
  res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
  res.end(pagina);
}).listen(8080, () => console.log(`Tienda ${VERSION} escuchando en el puerto 8080`));
