#!/usr/bin/env python3
"""Genera los scripts maestros de instalacion de RentaTica a partir de los
archivos individuales de database/ (que siguen siendo la fuente de verdad).

Uso (desde la raiz del repositorio):   python tools/generar_instalador.py

Crea:
  database/00_instalar_todo.sql       Base NUEVA: BD, esquema, tablas, datos,
                                      funciones, SP, transacciones, triggers y
                                      verificacion de inventario.
  database/00_actualizar_objetos.sql  Base EXISTENTE: solo funciones, SP y
                                      triggers (CREATE OR ALTER, se puede correr
                                      las veces que haga falta) + verificacion.
Vuelva a ejecutarlo cada vez que cambie un archivo SQL de database/.
"""
import sys
from pathlib import Path

DB = Path(__file__).resolve().parent.parent / "database"

FUNCIONES_PRIMERO = ["fn_HashPassword", "fn_VerificarPassword", "fn_RolRequiereNegocio",
                     "fn_CalcularMontoAlquiler", "fn_EquipoEstaDisponible", "fn_EquiposDisponibles"]
ENTIDADES_SP = ["Rol", "MetodoPago", "Negocio", "Usuario", "CategoriaEquipo", "Equipo", "Mantenimiento",
                "Reserva", "DetalleReserva", "Pago", "Deposito", "AuditoriaEquipo", "Reportes"]
ENTIDADES_TX = ["Mantenimiento", "Reserva", "Pago", "Equipo"]
ENTIDADES_TRG = ["Usuario", "Equipo"]


def ordenar(nombres, prioridad):
    """Primero los de 'prioridad' (en ese orden), luego el resto alfabetico."""
    resto = sorted(n for n in nombres if n not in prioridad)
    return [n for n in prioridad if n in nombres] + resto


def archivos_por_entidad(base, subcarpeta, prioridad):
    entidades = [d.name for d in base.iterdir() if d.is_dir()]
    salida = []
    for ent in ordenar(entidades, prioridad):
        carpeta = base / ent / subcarpeta if subcarpeta else base / ent
        if carpeta.is_dir():
            salida += sorted(carpeta.glob("*.sql"))
    return salida


def funciones():
    todas = sorted(p for d in (DB / "02_functions").iterdir() if d.is_dir() for p in d.glob("*.sql"))
    por_nombre = {p.stem: p for p in todas}
    return [por_nombre[n] for n in ordenar(list(por_nombre), FUNCIONES_PRIMERO)]


def objetos():
    return (funciones()
            + archivos_por_entidad(DB / "03_procedures", "procedures", ENTIDADES_SP)
            + archivos_por_entidad(DB / "03_procedures", "transactions", ENTIDADES_TX)
            + archivos_por_entidad(DB / "04_triggers", None, ENTIDADES_TRG))


def armar(titulo, descripcion, archivos):
    partes = [f"/* ============================================================================\n"
              f"   {titulo}  -  RentaTica\n   {descripcion}\n"
              f"   ARCHIVO GENERADO por tools/generar_instalador.py: no editar a mano.\n"
              f"   ============================================================================ */\nGO\n"]
    for archivo in archivos:
        texto = archivo.read_text(encoding="utf-8-sig").rstrip() + "\n"
        partes.append(f"\n/* >>>>> {archivo.relative_to(DB).as_posix()} */\n{texto}GO\n")
    return "".join(partes)


def main():
    validacion = DB / "06_validation" / "01_verificar_inventario_objetos.sql"
    objs = objetos()
    esquema = [DB / "00_schema" / "00_base_datos_y_esquema.sql"] \
        + sorted((DB / "00_schema" / "01_tablas").glob("*.sql")) \
        + sorted((DB / "01_seed").glob("*.sql"))

    nuevo = armar("00_instalar_todo.sql",
                  "Instala TODO en una base de datos NUEVA (tablas incluidas). No ejecutar sobre\n"
                  "   una base que ya tiene las tablas: para eso use 00_actualizar_objetos.sql.",
                  esquema + objs + [validacion])
    actualizar = armar("00_actualizar_objetos.sql",
                       "Reinstala funciones, procedimientos y triggers en una base EXISTENTE\n"
                       "   (CREATE OR ALTER: no toca tablas ni datos). Se puede ejecutar varias veces.",
                       objs + [validacion])  # cada archivo ya incluye USE RentaTicaDB
    (DB / "00_instalar_todo.sql").write_text(nuevo, encoding="utf-8", newline="\n")
    (DB / "00_actualizar_objetos.sql").write_text(actualizar, encoding="utf-8", newline="\n")
    sp = sum(1 for a in objs if "03_procedures" in a.parts)
    print(f"Generados: {len(esquema)} archivos de esquema/datos + {len(objs)} objetos "
          f"({sp} SP, {len(funciones())} funciones, {len(objs) - sp - len(funciones())} triggers).")


if __name__ == "__main__":
    sys.exit(main())
