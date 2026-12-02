#!/usr/bin/env bash
set -e
cd "$(dirname "$0")"

OPCODES=800 ; HOT=6 ; BODY=16
ITERS=${1:-25000}
TRAIN=${2:-10000}
RUNS=${3:-9}
BUILD=build ; mkdir -p "$BUILD"
OBJ="$BUILD/vm_pgo.o"

echo "=== Generando interprete: $OPCODES opcodes ($HOT calientes) ==="
python3 gen_vm.py vm.c "$OPCODES" "$HOT" "$BODY"

bench () {
  local bin=$1 best=""
  for i in $(seq 1 "$RUNS"); do
    local s e d
    s=$(date +%s.%N); "./$bin" "$ITERS" >/dev/null; e=$(date +%s.%N)
    d=$(awk -v a="$s" -v b="$e" 'BEGIN{print b-a}')
    if [ -z "$best" ] || awk -v d="$d" -v b="$best" 'BEGIN{exit !(d<b)}'; then best=$d; fi
  done
  echo "$best"
}

gcc -O2 -o "$BUILD/vm_normal" vm.c
gcc -O2 -fprofile-generate -c vm.c -o "$OBJ"
gcc -O2 -fprofile-generate "$OBJ" -o "$BUILD/vm_instr"
"./$BUILD/vm_instr" "$TRAIN" >/dev/null
gcc -O2 -fprofile-use -fprofile-correction -c vm.c -o "$OBJ"
gcc -O2 "$OBJ" -o "$BUILD/vm_pgo"

OUT_N=$("./$BUILD/vm_normal" "$ITERS"); OUT_P=$("./$BUILD/vm_pgo" "$ITERS")
echo; echo "Salida normal: $OUT_N"; echo "Salida PGO   : $OUT_P"
[ "$OUT_N" = "$OUT_P" ] && echo "OK: PGO NO cambio el resultado, solo la velocidad." || echo "ADVERTENCIA: difieren."

N=$(bench "$BUILD/vm_normal"); P=$(bench "$BUILD/vm_pgo")
echo; echo "================ RESULTADOS (segundos, menor es mejor) ================"
printf "%-14s | %-12s | %-12s | %-10s\n" "Programa" "Normal -O2" "Con PGO" "Mejora"
printf "%-14s-+-%-12s-+-%-12s-+-%-10s\n" "--------------" "------------" "------------" "----------"
awk -v n="$N" -v p="$P" 'BEGIN{printf "%-14s | %-12.3f | %-12.3f | %-9.1f%%\n","mini-VM",n,p,(n-p)/n*100}'
echo; echo "Perfil: $BUILD/vm_pgo.gcda"; size "$BUILD/vm_normal" "$BUILD/vm_pgo"