import os
from datetime import datetime, date, timedelta

from fastapi import FastAPI, Depends, HTTPException, Header, Query
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import func
from sqlalchemy.orm import Session

from . import models, schemas
from .database import Base, engine, get_db
from .seed import cargar_menu

# Cambia esta clave (idealmente con una variable de entorno) antes de publicar.
ADMIN_KEY = os.getenv("ADMIN_KEY", "cambiar-esta-clave")
COSTO_DOMICILIO = int(os.getenv("COSTO_DOMICILIO", "3000"))  # valor de ejemplo, ajústalo

app = FastAPI(title="Pizzería y Juguería Break - API")

# Flutter Web corre en otro dominio/puerto: hay que permitirlo.
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # en producción: pon solo el dominio de tu web
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.on_event("startup")
def iniciar():
    Base.metadata.create_all(engine)
    cargar_menu()


def solo_admin(x_admin_key: str = Header(default="")):
    if x_admin_key != ADMIN_KEY:
        raise HTTPException(status_code=401, detail="No autorizado")


# ---------- Cliente ----------

@app.get("/menu", response_model=list[schemas.ProductoOut])
def ver_menu(db: Session = Depends(get_db)):
    return db.query(models.Producto).filter(models.Producto.activo == True).order_by(models.Producto.id).all()  # noqa: E712


@app.post("/pedidos", response_model=schemas.PedidoOut, status_code=201)
def crear_pedido(datos: schemas.PedidoIn, db: Session = Depends(get_db)):
    pedido = models.Pedido(
        tipo=datos.tipo,
        mesa=datos.mesa if datos.tipo == "local" else None,
        nombre_cliente=datos.nombre_cliente.strip(),
        telefono=datos.telefono.strip(),
        direccion=datos.direccion.strip() if datos.tipo == "domicilio" else "",
        referencia=datos.referencia.strip(),
        notas=datos.notas.strip(),
        metodo_pago=datos.metodo_pago,
    )
    total = 0
    for item in datos.items:
        producto = db.get(models.Producto, item.producto_id)
        if not producto or not producto.activo:
            raise HTTPException(400, f"Producto {item.producto_id} no disponible")
        precio = next((p for p in producto.precios if p.tamano == item.tamano), None)
        if not precio:
            raise HTTPException(400, f"{producto.nombre} no tiene el tamaño '{item.tamano}'")
        # El precio SIEMPRE lo toma el servidor, nunca el celular del cliente.
        total += precio.precio * item.cantidad
        pedido.detalles.append(models.DetallePedido(
            producto_id=producto.id,
            nombre_producto=producto.nombre,
            tamano=item.tamano,
            cantidad=item.cantidad,
            precio_unitario=precio.precio,
            notas=item.notas,
        ))
    if datos.tipo == "domicilio":
        pedido.costo_domicilio = COSTO_DOMICILIO
        total += COSTO_DOMICILIO
    pedido.total = total
    db.add(pedido)
    db.commit()
    db.refresh(pedido)
    return pedido


@app.get("/pedidos/{pedido_id}", response_model=schemas.PedidoOut)
def ver_pedido(pedido_id: int, db: Session = Depends(get_db)):
    """El cliente puede consultar el estado de su pedido."""
    pedido = db.get(models.Pedido, pedido_id)
    if not pedido:
        raise HTTPException(404, "Pedido no encontrado")
    return pedido


# ---------- Administrador / cocina ----------

@app.get("/admin/pedidos", response_model=list[schemas.PedidoOut], dependencies=[Depends(solo_admin)])
def listar_pedidos(estado: str | None = None, db: Session = Depends(get_db)):
    q = db.query(models.Pedido)
    if estado:
        q = q.filter(models.Pedido.estado == estado)
    return q.order_by(models.Pedido.creado_en.desc()).limit(200).all()


@app.patch("/admin/pedidos/{pedido_id}/estado", response_model=schemas.PedidoOut, dependencies=[Depends(solo_admin)])
def cambiar_estado(pedido_id: int, datos: schemas.EstadoIn, db: Session = Depends(get_db)):
    pedido = db.get(models.Pedido, pedido_id)
    if not pedido:
        raise HTTPException(404, "Pedido no encontrado")
    pedido.estado = datos.estado
    db.commit()
    db.refresh(pedido)
    return pedido


@app.get("/admin/ingresos", dependencies=[Depends(solo_admin)])
def ingresos(desde: date | None = None, hasta: date | None = None, db: Session = Depends(get_db)):
    """Resumen de ventas (no cuenta pedidos cancelados). Por defecto: últimos 30 días."""
    hasta = hasta or date.today()
    desde = desde or (hasta - timedelta(days=30))
    ini = datetime.combine(desde, datetime.min.time())
    fin = datetime.combine(hasta + timedelta(days=1), datetime.min.time())
    base = [models.Pedido.creado_en >= ini, models.Pedido.creado_en < fin, models.Pedido.estado != "cancelado"]

    total, cantidad = db.query(func.coalesce(func.sum(models.Pedido.total), 0), func.count(models.Pedido.id)).filter(*base).one()
    por_tipo = db.query(models.Pedido.tipo, func.sum(models.Pedido.total), func.count(models.Pedido.id)).filter(*base).group_by(models.Pedido.tipo).all()
    por_dia = db.query(func.date(models.Pedido.creado_en), func.sum(models.Pedido.total)).filter(*base).group_by(func.date(models.Pedido.creado_en)).order_by(func.date(models.Pedido.creado_en)).all()
    top = (
        db.query(models.DetallePedido.nombre_producto, models.DetallePedido.tamano, func.sum(models.DetallePedido.cantidad).label("c"))
        .join(models.Pedido).filter(*base)
        .group_by(models.DetallePedido.nombre_producto, models.DetallePedido.tamano)
        .order_by(func.sum(models.DetallePedido.cantidad).desc()).limit(10).all()
    )
    return {
        "desde": str(desde), "hasta": str(hasta),
        "total_ingresos": int(total), "total_pedidos": cantidad,
        "por_tipo": [{"tipo": t, "ingresos": int(s or 0), "pedidos": c} for t, s, c in por_tipo],
        "por_dia": [{"fecha": str(f), "ingresos": int(s or 0)} for f, s in por_dia],
        "mas_vendidos": [{"producto": n, "tamano": t, "unidades": int(c)} for n, t, c in top],
    }
