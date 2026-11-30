from datetime import datetime
from typing import Literal
from pydantic import BaseModel, Field, model_validator

ESTADOS = ("recibido", "preparando", "listo", "entregado", "cancelado")


class PrecioOut(BaseModel):
    tamano: str
    porciones: int | None
    precio: int
    model_config = {"from_attributes": True}


class ProductoOut(BaseModel):
    id: int
    nombre: str
    descripcion: str
    categoria: str
    precios: list[PrecioOut]
    model_config = {"from_attributes": True}


class ItemIn(BaseModel):
    producto_id: int
    tamano: str
    cantidad: int = Field(ge=1, le=20)
    notas: str = Field(default="", max_length=255)


class PedidoIn(BaseModel):
    tipo: Literal["local", "domicilio"]
    mesa: int | None = Field(default=None, ge=1, le=99)
    nombre_cliente: str = Field(default="", max_length=100)
    telefono: str = Field(default="", max_length=30)
    direccion: str = Field(default="", max_length=255)
    referencia: str = Field(default="", max_length=255)
    notas: str = Field(default="", max_length=500)
    metodo_pago: Literal["efectivo", "nequi", "transferencia", "datafono"] = "efectivo"
    items: list[ItemIn] = Field(min_length=1, max_length=40)

    @model_validator(mode="after")
    def validar_segun_tipo(self):
        if self.tipo == "local" and self.mesa is None:
            raise ValueError("Para pedidos en el local debes indicar la mesa")
        if self.tipo == "domicilio":
            if not (self.nombre_cliente.strip() and self.telefono.strip() and self.direccion.strip()):
                raise ValueError("Para domicilio se requiere nombre, teléfono y dirección")
        return self


class DetalleOut(BaseModel):
    nombre_producto: str
    tamano: str
    cantidad: int
    precio_unitario: int
    notas: str
    model_config = {"from_attributes": True}


class PedidoOut(BaseModel):
    id: int
    tipo: str
    mesa: int | None
    nombre_cliente: str
    telefono: str
    direccion: str
    referencia: str
    notas: str
    metodo_pago: str
    estado: str
    costo_domicilio: int
    total: int
    creado_en: datetime
    detalles: list[DetalleOut]
    model_config = {"from_attributes": True}


class EstadoIn(BaseModel):
    estado: Literal["recibido", "preparando", "listo", "entregado", "cancelado"]
