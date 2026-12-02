/* NUEVO: generator.
   Convierte el AST en un archivo JSON (receta de pasos) para la web del robot.
   Formato:
     {
       "nombre": "<basename sin extension>",
       "pasos": [
         { "accion": "hablar", "texto": "..." },
         { "accion": "animar", "clip": "...", "duracion": 2500 }
       ]
     }
*/
#include "generator.h"
#include "ast.h"
#include "symbol_table.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* Duracion por defecto de un clip de animacion, en milisegundos. */
#define PLAY_DURATION_MS 2500

/* Escribe un string escapado para JSON. Escapa comillas dobles, backslash
   y los caracteres de control mas comunes. */
static void json_escape(FILE *out, const char *s) {
  if (s == NULL) return;
  for (const char *p = s; *p != '\0'; p++) {
    switch (*p) {
      case '\"': fputs("\\\"", out); break;
      case '\\': fputs("\\\\", out); break;
      case '\n': fputs("\\n", out);  break;
      case '\r': fputs("\\r", out);  break;
      case '\t': fputs("\\t", out);  break;
      default:   fputc(*p, out);     break;
    }
  }
}

/* Busca en la lista de statements globales la declaracion de behavior
   con el nombre dado y devuelve su body (lista de statements). NULL si
   no existe o si el body esta vacio. */
static ASTNode *find_behavior_body(ASTNode *root, const char *name) {
  for (ASTNode *n = root; n != NULL; n = n->next) {
    if (n->type == FUNCTION_DECL &&
        strcmp(n->functionDeclaration.identifier, name) == 0) {
      return n->functionDeclaration.body;
    }
  }
  return NULL;
}

/* Abre un nuevo paso en el array "pasos": pone la coma separadora si ya
   se emitio alguno y un salto de linea, de modo que el JSON quede
   pretty-printed con cada paso indentado a 4 espacios. */
static void begin_step(FILE *out, int *emitted) {
  if (*emitted > 0) {
    fputs(",", out);
  }
  fputs("\n", out);
  (*emitted)++;
}

/* Recorre una lista de statements y emite los pasos ejecutables.
   root se usa para resolver los behaviors llamados (inlining). */
static void emit_steps(FILE *out, ASTNode *root, ASTNode *stmts, int *emitted) {
  for (ASTNode *stmt = stmts; stmt != NULL; stmt = stmt->next) {
    switch (stmt->type) {
      case SAY_STMT:
        begin_step(out, emitted);
        fputs("    { \"accion\": \"hablar\", \"texto\": \"", out);
        json_escape(out, stmt->sayStatement.text);
        fputs("\" }", out);
        break;

      case PLAY_STMT:
        begin_step(out, emitted);
        fputs("    { \"accion\": \"animar\", \"clip\": \"", out);
        json_escape(out, stmt->playStatement.clip);
        fprintf(out, "\", \"duracion\": %d }", PLAY_DURATION_MS);
        break;

      case FUNCTION_CALL: {
        /* Solo inlinear si el behavior esta declarado (tabla de simbolos). */
        if (symtab_lookup(stmt->functionCall.identifier) != NULL) {
          ASTNode *body = find_behavior_body(root, stmt->functionCall.identifier);
          emit_steps(out, root, body, emitted);
        }
        break;
      }

      case IF_STMT: {
        /* Si la condicion es un literal booleano, se evalua estaticamente.
           En cualquier otro caso (identifier, etc.) se toma el Then. */
        ASTNode *cond = stmt->ifStatement.condition;
        ASTNode *branch = stmt->ifStatement.thenBody;
        if (cond != NULL && cond->type == BOOL_LITERAL &&
            cond->boolLit.boolValue == 0) {
          branch = stmt->ifStatement.elseBody;
        }
        emit_steps(out, root, branch, emitted);
        break;
      }

      /* No ejecutables en el flujo de la receta: se ignoran. */
      case VAR_DECL:
      case CONST_DECL:
      case FUNCTION_DECL:
      case GIVE_STMT:
      default:
        break;
    }
  }
}

/* Deriva el "nombre" de la receta: basename de output_path sin la
   extension. Ej: "demo/bienvenida.json" -> "bienvenida". Devuelve un
   string nuevo que el llamador debe liberar. */
static char *basename_no_ext(const char *path) {
  const char *base = path;
  for (const char *p = path; *p != '\0'; p++) {
    if (*p == '/') base = p + 1;
  }
  const char *dot = strrchr(base, '.');
  size_t len = (dot != NULL) ? (size_t)(dot - base) : strlen(base);
  char *name = (char *)malloc(len + 1);
  if (name == NULL) {
    fprintf(stderr, "Out of memory\n");
    exit(EXIT_FAILURE);
  }
  memcpy(name, base, len);
  name[len] = '\0';
  return name;
}

void generate_json(ASTNode *ast, const char *output_path) {
  FILE *out = fopen(output_path, "w");
  if (out == NULL) {
    fprintf(stderr, "Error: could not open '%s' for writing\n", output_path);
    return;
  }

  char *nombre = basename_no_ext(output_path);

  fputs("{\n", out);
  fputs("  \"nombre\": \"", out);
  json_escape(out, nombre);
  fputs("\",\n", out);
  fputs("  \"pasos\": [", out);

  int emitted = 0;
  emit_steps(out, ast, ast, &emitted);

  if (emitted > 0) {
    fputs("\n  ]\n", out);
  } else {
    fputs("]\n", out);
  }
  fputs("}\n", out);

  free(nombre);
  fclose(out);
}
