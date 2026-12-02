%{
#include "ast.h"
#include "symbol_table.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

extern int yylex();
void yyerror(const char *s);

ASTNode *ast_root = NULL;

/* NUEVO (arrays): arma la etiqueta de tipo "<Tipo>[]" para un pack.
   Ej: "Number" -> "Number[]". El tipo del array es un string, igual
   que todos los tipos en este compilador. */
static char *make_pack_type(const char *element) {
    size_t len = strlen(element) + 3; /* element + "[]" + '\0' */
    char *s = malloc(len);
    snprintf(s, len, "%s[]", element);
    return s;
}
%}

%union {
    int int_val;
    double float_val;
    char *str_val;
    struct ASTNode *node;
    struct FunctionParameter *parameter;
}

%token TOKEN_MOVE
%token TOKEN_STAY
%token TOKEN_BEHAVIOR
%token TOKEN_GIVE
%token TOKEN_VOID
%token TOKEN_WHEN
%token TOKEN_OTHERWISE
%token TOKEN_PACK
%token TOKEN_OF
%token TOKEN_SAY        /* NUEVO: say statement */
%token TOKEN_PLAY       /* NUEVO: play statement */
%token <str_val> TOKEN_TYPE
%token <str_val> TOKEN_IDENTIFIER
%token <str_val> TOKEN_STRING_LITERAL
%token <int_val> TOKEN_INT_LITERAL
%token <float_val> TOKEN_FLOAT_LITERAL
%token <int_val> TOKEN_BOOL_LITERAL

%type <node> program statement_list statement var_declaration const_declaration expression
%type <node> function_declaration function_call_statement
%type <node> function_statement_list function_statement give_statement
%type <node> argument_list optional_arguments
%type <node> if_statement
%type <node> array_literal
%type <node> say_statement        /* NUEVO: say statement */
%type <node> play_statement       /* NUEVO: play statement */
%type <parameter> parameter parameter_list optional_parameters
%type <str_val> return_type

%%

program:
    statement_list {
        ast_root = $1;
    }
    ;

statement_list:
    statement {
        $$ = $1;
    }
    | statement_list statement {
        ASTNode *cur = $1;
        while (cur->next != NULL) {
            cur = cur->next;
        }
        cur->next = $2;
        $$ = $1;
    }
    ;

statement:
    var_declaration ';' { $$ = $1; }
    | const_declaration ';' { $$ = $1; }
    | function_declaration { $$ = $1; }
    | function_call_statement { $$ = $1; }
    | if_statement { $$ = $1; }
    | say_statement { $$ = $1; }   /* NUEVO: say statement (contexto global) */
    | play_statement { $$ = $1; }  /* NUEVO: play statement (contexto global) */
    ;

var_declaration:
    TOKEN_MOVE TOKEN_IDENTIFIER '=' expression {
        $$ = create_var_decl("inferred", $2, $4);
        symtab_insert($2, "inferred", SYM_VARIABLE);
        free($2);
    }
    | TOKEN_MOVE TOKEN_IDENTIFIER ':' TOKEN_TYPE '=' expression {
        $$ = create_var_decl($4, $2, $6);
        symtab_insert($2, $4, SYM_VARIABLE);
        free($2);
        free($4);
    }
    | TOKEN_MOVE TOKEN_IDENTIFIER ':' TOKEN_PACK TOKEN_OF TOKEN_TYPE '=' array_literal {
        /* NUEVO (arrays): declaracion de array con "pack of <Tipo>" */
        char *pack_type = make_pack_type($6);
        $$ = create_var_decl(pack_type, $2, $8);
        symtab_insert($2, pack_type, SYM_VARIABLE);
        free(pack_type);
        free($2);
        free($6);
    }
    ;

const_declaration:
    TOKEN_STAY TOKEN_IDENTIFIER '=' expression {
        $$ = create_const_decl("inferred", $2, $4);
        symtab_insert($2, "inferred", SYM_CONSTANT);
        free($2);
    }
    | TOKEN_STAY TOKEN_IDENTIFIER ':' TOKEN_TYPE '=' expression {
        $$ = create_const_decl($4, $2, $6);
        symtab_insert($2, $4, SYM_CONSTANT);
        free($2);
        free($4);
    }
    | TOKEN_STAY TOKEN_IDENTIFIER ':' TOKEN_PACK TOKEN_OF TOKEN_TYPE '=' array_literal {
        /* NUEVO (arrays): array constante con "pack of <Tipo>" */
        char *pack_type = make_pack_type($6);
        $$ = create_const_decl(pack_type, $2, $8);
        symtab_insert($2, pack_type, SYM_CONSTANT);
        free(pack_type);
        free($2);
        free($6);
    }
    ;

function_declaration:
    TOKEN_BEHAVIOR TOKEN_IDENTIFIER '(' optional_parameters ')' ':' return_type '{' function_statement_list '}' {
        $$ = create_function_decl($7, $2, $4, $9);
        symtab_insert($2, $7, SYM_FUNCTION);
        free($2);
        free($7);
    }
    ;

return_type:
    TOKEN_TYPE { $$ = $1; }
    | TOKEN_VOID { $$ = strdup("void"); }
    ;

optional_parameters:
    /* empty */ { $$ = NULL; }
    | parameter_list { $$ = $1; }
    ;

parameter_list:
    parameter { $$ = $1; }
    | parameter ',' parameter_list {
        $1->next = $3;
        $$ = $1;
    }
    ;

parameter:
    TOKEN_IDENTIFIER ':' TOKEN_TYPE {
        $$ = create_function_parameter($3, $1);
        free($1);
        free($3);
    }
    ;

function_statement_list:
    /* empty */ { $$ = NULL; }
    | function_statement function_statement_list {
        $1->next = $2;
        $$ = $1;
    }
    ;

function_statement:
    var_declaration ';' { $$ = $1; }
    | const_declaration ';' { $$ = $1; }
    | give_statement { $$ = $1; }
    | if_statement { $$ = $1; }
    | function_call_statement { $$ = $1; }
    | say_statement { $$ = $1; }   /* NUEVO: say statement (behavior y when/otherwise) */
    | play_statement { $$ = $1; }  /* NUEVO: play statement (behavior y when/otherwise) */
    ;

give_statement:
    TOKEN_GIVE expression ';' {
        $$ = create_give_node($2);
    }
    | TOKEN_GIVE ';' {
        $$ = create_give_node(NULL);
    }
    ;

function_call_statement:
    TOKEN_IDENTIFIER '(' optional_arguments ')' ';' {
        $$ = create_function_call($1, $3);
        free($1);
    }
    ;

if_statement:
    TOKEN_WHEN expression '{' function_statement_list '}' {
        $$ = create_if_node($2, $4, NULL);
    }
    | TOKEN_WHEN expression '{' function_statement_list '}' TOKEN_OTHERWISE '{' function_statement_list '}' {
        $$ = create_if_node($2, $4, $8);
    }
    ;

optional_arguments:
    /* empty */ { $$ = NULL; }
    | argument_list { $$ = $1; }
    ;

argument_list:
    expression { $$ = $1; }
    | expression ',' argument_list {
        $1->next = $3;
        $$ = $1;
    }
    ;

/* NUEVO (arrays): un literal de array es [ lista-de-valores ].
   Reutilizo optional_arguments, que ya es una lista de expresiones
   separadas por coma (lo mismo que va dentro de los corchetes). */
array_literal:
    '[' optional_arguments ']' {
        $$ = create_array_node($2);
    }
    ;

/* NUEVO: say statement. Acepta UN unico string literal entre comillas.
   No admite variables, expresiones ni concatenacion: solo el literal. */
say_statement:
    TOKEN_SAY TOKEN_STRING_LITERAL ';' {
        $$ = create_say_node($2);
        free($2);
    }
    ;

/* NUEVO: play statement. Mismo patron que say: un unico string literal
   entre comillas. No admite variables ni expresiones. */
play_statement:
    TOKEN_PLAY TOKEN_STRING_LITERAL ';' {
        $$ = create_play_node($2);
        free($2);
    }
    ;

expression:
    TOKEN_INT_LITERAL { $$ = create_int_node($1); }
    | TOKEN_FLOAT_LITERAL { $$ = create_float_node($1); }
    | TOKEN_STRING_LITERAL { $$ = create_str_node($1); free($1); }
    | TOKEN_BOOL_LITERAL { $$ = create_bool_node($1); }
    | TOKEN_IDENTIFIER { $$ = create_identifier_ref($1); free($1); }
    ;

%%

void yyerror(const char *s) {
    fprintf(stderr, "Parse error: %s\n", s);
}