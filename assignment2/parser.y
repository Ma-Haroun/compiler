%{
#include <stdio.h>
#include <stdlib.h>

extern int yylex(void);
extern int curr_lineno;

int errors = 0;

void yyerror(const char *msg);
%}

%union {
    char *str;
}

%token <str> ID
%destructor { free($$); } <str>
%token VAR DEF RETURN IF THEN ELSE FI WHILE LOOP POOL PRINT NOT
%token BOOL_CONST FLOAT_CONST INT_CONST STR_CONST
%token EQ NE LE GE ASSIGN LT GT
%token PLUS MINUS STAR SLASH PERCENT
%token LPAREN RPAREN LBRACE RBRACE COMMA SEMI

/* lowest precedence first */
%nonassoc LT LE GT GE EQ NE
%left PLUS MINUS
%left STAR SLASH PERCENT

%%

program:
      stmt_list
    ;

stmt_list:
      /* empty */
    | stmt_list statement
    ;

statement:
      VAR ID SEMI               { printf("VAR %s\n", $2); free($2); }
    | VAR ID ASSIGN expr SEMI   { printf("VAR %s\n", $2); free($2); }
    | ID ASSIGN expr SEMI       { printf("ASSIGN %s\n", $1); free($1); }
    | PRINT LPAREN expr RPAREN SEMI   { printf("PRINT\n"); }
    | IF expr THEN stmt_list FI   { printf("IF\n"); }
    | IF expr THEN stmt_list ELSE stmt_list FI   { printf("IF\n"); }
    | LBRACE stmt_list RBRACE     { printf("BLOCK\n"); }
    | error SEMI                  /* skip to the next ; and continue */
    ;

expr:
      INT_CONST
    | FLOAT_CONST
    | STR_CONST
    | BOOL_CONST
    | ID                        { free($1); }
    | LPAREN expr RPAREN
    | expr PLUS expr
    | expr MINUS expr
    | expr STAR expr
    | expr SLASH expr
    | expr PERCENT expr
    | expr LT expr
    | expr LE expr
    | expr GT expr
    | expr GE expr
    | expr EQ expr
    | expr NE expr
    ;

%%

void yyerror(const char *msg)
{
    (void)msg;
    printf("#%d syntax error\n", curr_lineno);
    errors++;
}

int main(void)
{
    yyparse();
    printf("errors: %d\n", errors);
    return 0;
}
