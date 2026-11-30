# Pizzería y Juguería Break - Backend (Fase 1)

## Instalar y correr
```bash
python -m venv venv
venv\Scripts\activate        # Windows  (Linux/Mac: source venv/bin/activate)
pip install -r requirements.txt
uvicorn app.main:app --reload
```
- Documentación interactiva (para probar): http://127.0.0.1:8000/docs
- Al iniciar se crea `pizzeria_break.db` y se carga el menú automáticamente.

## Endpoints
| Método | Ruta | Quién | Qué hace |
|---|---|---|---|
| GET | /menu | Cliente | Menú con precios por tamaño |
| POST | /pedidos | Cliente | Crea pedido (local con mesa, o domicilio con dirección) |
| GET | /pedidos/{id} | Cliente | Estado del pedido |
| GET | /admin/pedidos | Admin | Lista de pedidos (header `X-Admin-Key`) |
| PATCH | /admin/pedidos/{id}/estado | Admin | recibido, preparando, listo, entregado, cancelado |
| GET | /admin/ingresos | Admin | Ingresos por día, tipo y más vendidos |

## Ejemplo de pedido en el local
```json
{"tipo":"local","mesa":5,"items":[{"producto_id":1,"tamano":"mediana","cantidad":1},{"producto_id":11,"tamano":"unico","cantidad":2}]}
```
## Ejemplo de pedido a domicilio
```json
{"tipo":"domicilio","nombre_cliente":"Luis","telefono":"3001234567","direccion":"Calle 10 #5-20","referencia":"Casa azul","metodo_pago":"nequi","items":[{"producto_id":2,"tamano":"familiar","cantidad":1}]}
```
## QR de mesas
`python generar_qr.py https://tu-dominio.com 12`

## Antes de publicar
- Cambia `ADMIN_KEY` (variable de entorno) y `COSTO_DOMICILIO`.
- En CORS pon solo el dominio de tu web.
