from datetime import datetime
from sqlalchemy import String, Integer, Boolean, ForeignKey, DateTime, Text
from sqlalchemy.orm import Mapped, mapped_column, relationship
from .database import Base


class Producto(Base):
    __tablename__ = "productos"

    id: Mapped[int] = mapped_column(primary_key=True)
    nombre: Mapped[str] = mapped_column(String(100))
    descripcion: Mapped[str] = mapped_column(String(255), default="")
    categoria: Mapped[str] = mapped_column(String(30))  # "pizza" | "bebida"
    activo: Mapped[bool] = mapped_column(Boolean, default=True)

    precios: Mapped[list["Precio"]] = relationship(back_populates="producto", cascade="all, delete-orphan")


class Precio(Base):
    """Una pizza tiene 3 precios (personal, mediana, familiar). Una bebida tiene 1 ('unico')."""
    __tablename__ = "precios"

    id: Mapped[int] = mapped_column(primary_key=True)
    producto_id: Mapped[int] = mapped_column(ForeignKey("productos.id"))
    tamano: Mapped[str] = mapped_column(String(20))  # personal | mediana | familiar | unico
    porciones: Mapped[int | None] = mapped_column(Integer, nullable=True)
    precio: Mapped[int] = mapped_column(Integer)  # pesos COP, sin decimales

    producto: Mapped[Producto] = relationship(back_populates="precios")


class Pedido(Base):
    __tablename__ = "pedidos"

    id: Mapped[int] = mapped_column(primary_key=True)
    tipo: Mapped[str] = mapped_column(String(15))  # "local" | "domicilio"
    mesa: Mapped[int | None] = mapped_column(Integer, nullable=True)
    nombre_cliente: Mapped[str] = mapped_column(String(100), default="")
    telefono: Mapped[str] = mapped_column(String(30), default="")
    direccion: Mapped[str] = mapped_column(String(255), default="")
    referencia: Mapped[str] = mapped_column(String(255), default="")
    notas: Mapped[str] = mapped_column(Text, default="")
    metodo_pago: Mapped[str] = mapped_column(String(20), default="efectivo")
    estado: Mapped[str] = mapped_column(String(20), default="recibido")
    costo_domicilio: Mapped[int] = mapped_column(Integer, default=0)
    total: Mapped[int] = mapped_column(Integer, default=0)
    creado_en: Mapped[datetime] = mapped_column(DateTime, default=datetime.now)

    detalles: Mapped[list["DetallePedido"]] = relationship(back_populates="pedido", cascade="all, delete-orphan")


class DetallePedido(Base):
    __tablename__ = "detalle_pedido"

    id: Mapped[int] = mapped_column(primary_key=True)
    pedido_id: Mapped[int] = mapped_column(ForeignKey("pedidos.id"))
    producto_id: Mapped[int] = mapped_column(ForeignKey("productos.id"))
    nombre_producto: Mapped[str] = mapped_column(String(100))  # copia, por si luego cambia el nombre
    tamano: Mapped[str] = mapped_column(String(20))
    cantidad: Mapped[int] = mapped_column(Integer)
    precio_unitario: Mapped[int] = mapped_column(Integer)  # copia del precio al momento de la venta
    notas: Mapped[str] = mapped_column(String(255), default="")

    pedido: Mapped[Pedido] = relationship(back_populates="detalles")
