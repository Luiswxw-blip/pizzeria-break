# Pizzería y Juguería Break

Pedidos por QR en las mesas y a domicilio.

- `backend/`  → API en Python (FastAPI) + base de datos
- `frontend/` → App web en Flutter (la que ve el cliente al escanear el QR)

## Correr el backend
```bash
cd backend
python -m venv venv
venv\Scripts\activate
pip install -r requirements.txt
uvicorn app.main:app --reload
```

## Correr el frontend
```bash
cd frontend
flutter pub get
flutter run -d chrome
# Con otra URL de API:
flutter run -d chrome --dart-define=API_URL=http://127.0.0.1:8000
```
Para simular el QR de una mesa abre: `http://localhost:PUERTO/?mesa=5`

## Flujo de trabajo (ramas)
- `main`: código estable (lo que se publica). Nadie trabaja directo aquí.
- `develop`: integración; aquí se juntan las funciones terminadas.
- `feature/<nombre>`: una rama por tarea (ej. `feature/carrito`, `feature/panel-cocina`).
- `fix/<nombre>`: correcciones.

Se trabaja en una rama feature → Pull Request hacia `develop` → revisión → merge.
