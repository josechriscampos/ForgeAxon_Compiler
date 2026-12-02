# Demostración técnica de PGO — Intérprete en C

Christian José Martínez · IS-581

Compara la compilación **normal** contra la compilación con **Optimización Guiada
por Perfil (PGO)** usando un pequeño intérprete de bytecode escrito en C.

## Requisitos

- Python 3 (para generar el intérprete)
- GCC (incluye `gcc`, y se usan `size` y `objdump`)

## Cómo correrlo

```bash
bash run_benchmark.sh
```

El script hace las tres fases de PGO y muestra los resultados:

1. **Fase 0** — compila de forma normal (`gcc -O2`), como referencia.
2. **Fase 1** — compila con sensores (`-fprofile-generate`).
3. **Fase 2** — ejecuta el binario instrumentado para generar el perfil (`.gcda`).
4. **Fase 3** — recompila usando el perfil (`-fprofile-use`).

Luego mide el tiempo de ambas versiones (mínimo de varias corridas), verifica
que producen la **misma salida**, y muestra la evidencia de que PGO actuó.

## Archivos

- `gen_vm.py` — genera `vm.c`, el intérprete (con muchas operaciones para que el
  tamaño del código importe).
- `run_benchmark.sh` — ejecuta las tres fases y la comparación.
- `vm.c` — el intérprete ya generado (el script lo regenera).
- `transcripcion_benchmark.txt` — salida real de una corrida (evidencia).

## Comandos de PGO por separado (referencia)

```bash
# GCC
gcc -O2 -fprofile-generate -c vm.c -o vm.o
gcc -O2 -fprofile-generate vm.o -o vm_instr
./vm_instr 10000
gcc -O2 -fprofile-use -fprofile-correction -c vm.c -o vm.o
gcc -O2 vm.o -o vm_pgo
```
