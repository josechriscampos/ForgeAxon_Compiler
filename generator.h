#ifndef GENERATOR_H
#define GENERATOR_H

#include "ast.h"

/* NUEVO: generator.
   Recorre el AST (statements a nivel global) y escribe la "receta" en
   formato JSON que espera la pagina web del robot, en output_path.
   La resolucion de behaviors (inlining de su body cuando se los llama)
   se hace sobre el propio AST; la existencia del behavior se valida
   contra la tabla de simbolos global (symtab_lookup). */
void generate_json(ASTNode *ast, const char *output_path);

#endif
