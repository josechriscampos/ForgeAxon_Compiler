#include "ast.h"
#include "symbol_table.h"
#include "semantic.h"
#include "generator.h"   /* NUEVO: generator */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

extern FILE *yyin;
extern int yyparse(void);
extern ASTNode *ast_root;

static int read_input(int argc, char **argv) {
  if (argc > 1) {
    FILE *file = fopen(argv[1], "r");
    if (!file) {
      perror("Error opening the file");
      return -1;
    }
    yyin = file;
  } else {
    yyin = stdin;
    printf("Reading from standard input (Ctrl+D to end)...\n");
  }
  return 0;
}

/* NUEVO: generator. Construye el path de salida reemplazando la extension
   del archivo de entrada por ".json" (bienvenida.axon -> bienvenida.json).
   Si no tiene extension, se la agrega. Devuelve un string nuevo a liberar. */
static char *make_output_path(const char *input_path) {
  const char *base = input_path;
  for (const char *p = input_path; *p != '\0'; p++) {
    if (*p == '/') base = p + 1;
  }
  const char *dot = strrchr(base, '.');
  size_t stem_len = (dot != NULL)
                        ? (size_t)(dot - input_path)
                        : strlen(input_path);
  size_t out_len = stem_len + 5; /* ".json" + '\0' */
  char *out_path = (char *)malloc(out_len + 1);
  if (out_path == NULL) {
    fprintf(stderr, "Out of memory\n");
    exit(EXIT_FAILURE);
  }
  memcpy(out_path, input_path, stem_len);
  strcpy(out_path + stem_len, ".json");
  return out_path;
}

static void cleanup_lexer_input(void) {
  if (yyin && yyin != stdin) {
    fclose(yyin);
    yyin = NULL;
  }
}

int main(int argc, char **argv) {
  if (read_input(argc, argv) != 0) {
    return EXIT_FAILURE;
  }

  symtab_init();

  int parse_result = yyparse();

  cleanup_lexer_input();

  if (parse_result == 0) {
    printf("--- AST Successfully Built ---\n");
    print_ast(ast_root);

    symtab_print();

    printf("\n--- Semantic Analysis ---\n");
    int sem_errors = semantic_analyze(ast_root);
    if (sem_errors == 0) {
      printf("No semantic errors found.\n");
    } else {
      printf("%d semantic error(s) found.\n", sem_errors);
    }

    /* NUEVO: generator. Si no hubo errores y hay un archivo de entrada,
       genera la receta JSON al lado del .axon. */
    if (sem_errors == 0 && argc > 1) {
      char *output_path = make_output_path(argv[1]);
      generate_json(ast_root, output_path);
      printf("Generated: %s\n", output_path);
      free(output_path);
    }

    free_ast(ast_root);
    symtab_free();
    return sem_errors == 0 ? EXIT_SUCCESS : EXIT_FAILURE;
  } else {
    fprintf(stderr, "Parsing failed due to syntax errors.\n");
    symtab_free();
    return EXIT_FAILURE;
  }
}