"""Genera un QR por mesa. Uso: python generar_qr.py https://tu-dominio.com 12"""
import sys
import qrcode

base = sys.argv[1].rstrip("/") if len(sys.argv) > 1 else "https://tu-dominio.com"
mesas = int(sys.argv[2]) if len(sys.argv) > 2 else 10
for n in range(1, mesas + 1):
    qrcode.make(f"{base}/?mesa={n}").save(f"qr_mesa_{n}.png")
    print(f"qr_mesa_{n}.png -> {base}/?mesa={n}")
