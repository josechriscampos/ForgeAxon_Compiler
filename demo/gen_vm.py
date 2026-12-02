#!/usr/bin/env python3
# Genera vm.c: un interprete con MUCHOS handlers (funciones) para que
# el tamano del codigo supere el cache L1 de instrucciones. Asi el
# layout del binario importa y PGO puede demostrar su ganancia
# agrupando el codigo caliente y separando el frio.
import sys

N = int(sys.argv[2]) if len(sys.argv) > 2 else 200    # cantidad de handlers
HOT = int(sys.argv[3]) if len(sys.argv) > 3 else 6    # cuantos son calientes
BODY = int(sys.argv[4]) if len(sys.argv) > 4 else 10  # statements por handler

out = []
w = out.append

w('/* ARCHIVO GENERADO por gen_vm.py - interprete de %d opcodes.' % N)
w(' * Codigo grande a proposito: el layout del binario importa y PGO')
w(' * agrupa lo caliente y separa lo frio. Autor: Christian Jose Martinez */')
w('#include <stdio.h>')
w('#include <stdlib.h>')
w('#include <stdint.h>')
w('')
w('#define PROG_SIZE 4096')
w('#define STACK_SIZE 256')
w('#define OP_COUNT %d' % N)
w('#define OP_HALT %d' % (N - 1))
w('')
w('static uint16_t code[PROG_SIZE];')
w('static uint64_t operand[PROG_SIZE];')
w('typedef struct { uint64_t stack[STACK_SIZE]; int sp; uint64_t acc; } VM;')
w('typedef void (*handler_fn)(VM *, uint64_t);')
w('')

# genera N-1 handlers (el ultimo opcode es HALT, sin handler)
for i in range(N - 1):
    w('static void h_%d(VM *v, uint64_t a){' % i)
    w('  uint64_t x = v->acc ^ (a + %d);' % (i * 2654435761 & 0xffffffff))
    for j in range(BODY):
        c = (i * 97 + j * 31 + 1) & 0xffff
        w('  x = x * %dULL + %d;' % (c | 1, (c ^ 0x5a) & 0xff))
    w('  v->acc += x;')
    w('  if (v->sp < STACK_SIZE) v->stack[v->sp++] = x; else if (v->sp > 0) v->sp--;')
    w('}')
w('')

w('static handler_fn table[OP_COUNT];')
w('static void init_table(void){')
for i in range(N - 1):
    w('  table[%d]=h_%d;' % (i, i))
w('  table[OP_HALT]=0;')
w('}')
w('')

# distribucion SESGADA: HOT opcodes dominan (~92%), el resto es raro.
w('static void generate_program(void){')
w('  uint64_t seed = 0x9e3779b97f4a7c15ULL;')
w('  for (int i=0;i<PROG_SIZE-1;i++){')
w('    seed = seed*6364136223846793005ULL + 1442695040888963407ULL;')
w('    uint32_t r = (uint32_t)(seed>>33)%100;')
w('    if (r < 92) code[i] = (uint16_t)((seed>>20) %% %d);          /* caliente */' % HOT)
w('    else        code[i] = (uint16_t)((seed>>20) % (OP_COUNT-1)); /* frio: cualquiera */')
w('    operand[i] = (seed>>40)&0xff;')
w('  }')
w('  code[PROG_SIZE-1]=OP_HALT;')
w('}')
w('')

w('static uint64_t run_vm(uint64_t seed){')
w('  VM v; v.sp=0; v.acc=seed; v.stack[v.sp++]=seed;')
w('  for (int ip=0;;ip++){')
w('    uint16_t op=code[ip];')
w('    v.acc = v.acc*1000003ULL + op;')
w('    if (op==OP_HALT) break;')
w('    table[op](&v, operand[ip]);')
w('  }')
w('  return v.acc + (v.sp>0 ? v.stack[v.sp-1] : 0);')
w('}')
w('')

w('int main(int argc, char **argv){')
w('  long iters = (argc>1)?atol(argv[1]):30000L;')
w('  init_table(); generate_program();')
w('  uint64_t checksum = 0x1234;')
w('  for (long k=0;k<iters;k++)')
w('    checksum = checksum ^ (run_vm(checksum ^ (uint64_t)k) + (uint64_t)k);')
w('  printf("iteraciones=%ld checksum=%llu\\n", iters, (unsigned long long)checksum);')
w('  return 0;')
w('}')

open(sys.argv[1] if len(sys.argv) > 1 else 'vm.c', 'w').write('\n'.join(out) + '\n')
print('Generado con %d opcodes, %d calientes.' % (N, HOT))
