"""Carga el menú de Pizzería y Juguería Break (según la carta física)."""
from .database import SessionLocal, Base, engine
from .models import Producto, Precio

PORCIONES = {"personal": 4, "mediana": 6, "familiar": 8}

# nombre, ingredientes, (personal, mediana, familiar)
PIZZAS = [
    ("Pizza Campesina", "Carne desmechada, maíz tierno, tocineta", (18000, 23000, 32000)),
    ("Pizza Hawaiana", "", (16000, 21000, 30000)),
    ("Pizza Mexicana", "Carne, maíz, pico de gallo, picante", (17000, 22000, 32000)),
    ("Pizza Quesuda", "Queso mozzarella, queso campesino", (17000, 22000, 32000)),
    ("Pizza Vegetariana", "Tomate cherry, champiñones, pico de gallo, berenjenas asadas", (16000, 22000, 28000)),
    ("Pizza de Pollo, Jamón y Queso", "", (17000, 23000, 32000)),
    ("Pizza de Casa", "Queso mozzarella, plátano maduro, queso parmesano, tocineta", (17000, 22000, 32000)),
    ("Pizza de Pepperoni", "Queso mozzarella, pepperoni, orégano", (17000, 22000, 32000)),
    ("Pizza Break", "Queso mozzarella, plátano maduro, queso parmesano, tocineta", (17000, 22000, 32000)),
    ("Pizza de Pollo y Champiñones", "", (17000, 22000, 32000)),
]

BEBIDAS = [
    ("Coke 250ml", 3000), ("Cuatro 250ml", 2500), ("Kola Román 250ml", 2500),
    ("Coke 400ml", 4000), ("Cuatro 400ml", 3500), ("Sprite 400ml", 3500),
    # En la carta aparece una segunda "Coke 400ml" a $3.500: revisar cuál es en realidad.
    ("Agua 600ml", 2000), ("Coke 1L", 6000),
    ("Coke 1.5L", 8000), ("Cuatro 1.5L", 7000), ("Sprite 1.5L", 7000), ("Kola Román 1.5L", 7000),
    ("Soda", 4000),
]


def cargar_menu():
    Base.metadata.create_all(engine)
    db = SessionLocal()
    try:
        if db.query(Producto).count() > 0:
            print("El menú ya está cargado.")
            return
        for nombre, ingredientes, precios in PIZZAS:
            p = Producto(nombre=nombre, descripcion=ingredientes, categoria="pizza")
            for tamano, valor in zip(("personal", "mediana", "familiar"), precios):
                p.precios.append(Precio(tamano=tamano, porciones=PORCIONES[tamano], precio=valor))
            db.add(p)
        for nombre, valor in BEBIDAS:
            p = Producto(nombre=nombre, descripcion="", categoria="bebida")
            p.precios.append(Precio(tamano="unico", porciones=None, precio=valor))
            db.add(p)
        db.commit()
        print("Menú cargado.")
    finally:
        db.close()


if __name__ == "__main__":
    cargar_menu()
