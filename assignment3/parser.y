%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>
#include <math.h>

/* the statement list is right-recursive, so long programs need a deep stack */
#define YYMAXDEPTH 1000000

extern int yylex(void);
extern int curr_lineno;

int errors = 0;
void yyerror(const char *msg);
%}

/* this part is copied into parser.tab.h too */
%code requires {
    enum Kind { N_NUM, N_STR, N_BOOL, N_ID, N_OP, N_NEG,
                N_VAR, N_ASSIGN, N_PRINT, N_BLOCK, N_IF, N_FOR };

    struct Node {
        enum Kind kind;
        int line;
        double num;                  /* number or bool */
        char *str;                   /* name, string or operator */
        struct Node *a, *b, *c, *d;  /* children */
        struct Node *next;           /* next statement in a list */
    };
}

%code {
    struct Node *root = NULL;

    static struct Node *node(enum Kind kind, char *str,
                             struct Node *a, struct Node *b,
                             struct Node *c, struct Node *d)
    {
        struct Node *n = calloc(1, sizeof *n);
        if (!n) { fprintf(stderr, "out of memory\n"); exit(1); }
        n->kind = kind;
        n->line = curr_lineno;
        n->str = str;
        n->a = a; n->b = b; n->c = c; n->d = d;
        return n;
    }

    static struct Node *op(char *name, struct Node *l, struct Node *r)
    {
        return node(N_OP, name, l, r, NULL, NULL);
    }

    static struct Node *num(enum Kind kind, double value)
    {
        struct Node *n = node(kind, NULL, NULL, NULL, NULL, NULL);
        n->num = value;
        return n;
    }
}

%union {
    char *str;
    double num;
    struct Node *node;
}

%token <str> ID STR_CONST
%token <num> INT_CONST FLOAT_CONST BOOL_CONST
%token VAR DEF RETURN IF THEN ELSE FI FOR WHILE LOOP POOL PRINT NOT
%token EQ NE LE GE ASSIGN LT GT
%token PLUS MINUS STAR SLASH PERCENT
%token LPAREN RPAREN LBRACE RBRACE COMMA SEMI

%type <node> stmts stmt assign expr

/* lowest precedence first */
%nonassoc LT LE GT GE EQ NE
%left PLUS MINUS
%left STAR SLASH PERCENT
%right UMINUS

%%

program:
      stmts                     { root = $1; }
    ;

stmts:
      %empty                    { $$ = NULL; }
    | stmt stmts                { if ($1) { $1->next = $2; $$ = $1; }
                                  else $$ = $2; }
    ;

stmt:
      VAR ID SEMI               { $$ = node(N_VAR, $2, NULL, NULL, NULL, NULL); }
    | VAR ID ASSIGN expr SEMI   { $$ = node(N_VAR, $2, $4, NULL, NULL, NULL); }
    | assign SEMI               { $$ = $1; }
    | PRINT LPAREN expr RPAREN SEMI
                                { $$ = node(N_PRINT, NULL, $3, NULL, NULL, NULL); }
    | IF expr THEN stmts FI     { $$ = node(N_IF, NULL, $2, $4, NULL, NULL); }
    | IF expr THEN stmts ELSE stmts FI
                                { $$ = node(N_IF, NULL, $2, $4, $6, NULL);
                                  $$->num = 1;   /* has an else */ }
    | FOR assign SEMI expr SEMI assign LOOP stmts POOL
                                { $$ = node(N_FOR, NULL, $2, $4, $6, $8); }
    | LBRACE stmts RBRACE       { $$ = node(N_BLOCK, NULL, $2, NULL, NULL, NULL); }
    | error SEMI                { $$ = NULL; }
    ;

assign:
      ID ASSIGN expr            { $$ = node(N_ASSIGN, $1, $3, NULL, NULL, NULL); }
    ;

expr:
      INT_CONST                 { $$ = num(N_NUM, $1); }
    | FLOAT_CONST               { $$ = num(N_NUM, $1); }
    | BOOL_CONST                { $$ = num(N_BOOL, $1); }
    | STR_CONST                 { $$ = node(N_STR, $1, NULL, NULL, NULL, NULL); }
    | ID                        { $$ = node(N_ID, $1, NULL, NULL, NULL, NULL); }
    | LPAREN expr RPAREN        { $$ = $2; }
    | MINUS expr %prec UMINUS   { $$ = node(N_NEG, NULL, $2, NULL, NULL, NULL); }
    | expr PLUS expr            { $$ = op("+",  $1, $3); }
    | expr MINUS expr           { $$ = op("-",  $1, $3); }
    | expr STAR expr            { $$ = op("*",  $1, $3); }
    | expr SLASH expr           { $$ = op("/",  $1, $3); }
    | expr PERCENT expr         { $$ = op("%",  $1, $3); }
    | expr LT expr              { $$ = op("<",  $1, $3); }
    | expr LE expr              { $$ = op("<=", $1, $3); }
    | expr GT expr              { $$ = op(">",  $1, $3); }
    | expr GE expr              { $$ = op(">=", $1, $3); }
    | expr EQ expr              { $$ = op("==", $1, $3); }
    | expr NE expr              { $$ = op("!=", $1, $3); }
    ;

%%

/* ---------- printing the tree ---------- */

static void indent(int depth)
{
    printf("%*s", depth * 2, "");
}

static void printTree(struct Node *n, int depth);

/* a label such as COND, with its part one level deeper */
static void printPart(const char *label, struct Node *n, int depth)
{
    indent(depth);
    printf("%s\n", label);
    printTree(n, depth + 1);
}

/* prints n and all the statements after it */
static void printTree(struct Node *n, int depth)
{
    for (; n; n = n->next) {
        indent(depth);
        switch (n->kind) {
        case N_NUM:    printf("NUM %g\n", n->num); break;
        case N_BOOL:   printf("BOOL %s\n", n->num ? "true" : "false"); break;
        case N_STR:    printf("STR \"%s\"\n", n->str); break;
        case N_ID:     printf("ID %s\n", n->str); break;
        case N_OP:     printf("OP %s\n", n->str);
                       printTree(n->a, depth + 1);
                       printTree(n->b, depth + 1); break;
        case N_NEG:    printf("NEG\n");   printTree(n->a, depth + 1); break;
        case N_VAR:    printf("VAR %s\n", n->str);    printTree(n->a, depth + 1); break;
        case N_ASSIGN: printf("ASSIGN %s\n", n->str); printTree(n->a, depth + 1); break;
        case N_PRINT:  printf("PRINT\n"); printTree(n->a, depth + 1); break;
        case N_BLOCK:  printf("BLOCK\n"); printTree(n->a, depth + 1); break;
        case N_IF:     printf("IF\n");
                       printPart("COND", n->a, depth + 1);
                       printPart("THEN", n->b, depth + 1);
                       if (n->num) printPart("ELSE", n->c, depth + 1);
                       break;
        case N_FOR:    printf("FOR\n");
                       printPart("INIT", n->a, depth + 1);
                       printPart("COND", n->b, depth + 1);
                       printPart("STEP", n->c, depth + 1);
                       printPart("BODY", n->d, depth + 1);
                       break;
        }
    }
}

/* ---------- running the tree ---------- */

struct Value {
    int isString;
    double num;
    const char *str;
};

struct Symbol {
    const char *name;
    struct Value value;
};

static struct Symbol *table = NULL;
static int count = 0, capacity = 0;

static void runtimeError(int line, const char *format, ...)
{
    va_list args;
    printf("#%d runtime error: ", line);
    va_start(args, format);
    vprintf(format, args);
    va_end(args);
    printf("\n");
    exit(0);
}

static struct Symbol *find(const char *name)
{
    for (int i = 0; i < count; i++)
        if (strcmp(table[i].name, name) == 0)
            return &table[i];
    return NULL;
}

static void declare(const char *name, struct Value value, int line)
{
    if (find(name))
        runtimeError(line, "already declared %s", name);
    if (count == capacity) {
        capacity = capacity ? capacity * 2 : 16;
        table = realloc(table, capacity * sizeof *table);
        if (!table) runtimeError(line, "out of memory");
    }
    table[count].name = name;
    table[count].value = value;
    count++;
}

static struct Symbol *lookup(const char *name, int line)
{
    struct Symbol *s = find(name);
    if (!s)
        runtimeError(line, "undeclared variable %s", name);
    return s;
}

static struct Value number(double x)
{
    struct Value v = { 0, x, NULL };
    return v;
}

static struct Value string(const char *s)
{
    struct Value v = { 1, 0, s };
    return v;
}

static struct Value eval(struct Node *n)
{
    struct Value l, r;

    switch (n->kind) {
    case N_NUM:
    case N_BOOL: return number(n->num);
    case N_STR:  return string(n->str);
    case N_ID:   return lookup(n->str, n->line)->value;
    case N_NEG:
        l = eval(n->a);
        if (l.isString) runtimeError(n->line, "bad operands for -");
        return number(-l.num);
    default:
        break;
    }

    /* only N_OP reaches here */
    l = eval(n->a);
    r = eval(n->b);

    if (strcmp(n->str, "+") == 0 && l.isString && r.isString) {
        char *joined = malloc(strlen(l.str) + strlen(r.str) + 1);
        if (!joined) runtimeError(n->line, "out of memory");
        strcpy(joined, l.str);
        strcat(joined, r.str);
        return string(joined);
    }
    if (l.isString || r.isString)
        runtimeError(n->line, "bad operands for %s", n->str);

    double x = l.num, y = r.num;
    if ((!strcmp(n->str, "/") || !strcmp(n->str, "%")) && y == 0)
        runtimeError(n->line, "division by zero");

    if (!strcmp(n->str, "+"))  return number(x + y);
    if (!strcmp(n->str, "-"))  return number(x - y);
    if (!strcmp(n->str, "*"))  return number(x * y);
    if (!strcmp(n->str, "/"))  return number(x / y);
    if (!strcmp(n->str, "%"))  return number(fmod(x, y));
    if (!strcmp(n->str, "<"))  return number(x < y);
    if (!strcmp(n->str, "<=")) return number(x <= y);
    if (!strcmp(n->str, ">"))  return number(x > y);
    if (!strcmp(n->str, ">=")) return number(x >= y);
    if (!strcmp(n->str, "==")) return number(x == y);
    return number(x != y);
}

static int condition(struct Node *cond, int line)
{
    struct Value v = eval(cond);
    if (v.isString)
        runtimeError(line, "condition is not a number");
    return v.num != 0;
}

/* runs n and all the statements after it */
static void exec(struct Node *n)
{
    struct Value v;

    for (; n; n = n->next) {
        switch (n->kind) {
        case N_VAR:
            v = n->a ? eval(n->a) : number(0);
            declare(n->str, v, n->line);
            break;
        case N_ASSIGN:
            v = eval(n->a);
            lookup(n->str, n->line)->value = v;
            break;
        case N_PRINT:
            v = eval(n->a);
            if (v.isString) printf("%s\n", v.str);
            else            printf("%g\n", v.num);
            break;
        case N_BLOCK:
            exec(n->a);
            break;
        case N_IF:
            if (condition(n->a, n->line)) exec(n->b);
            else                          exec(n->c);
            break;
        case N_FOR:
            for (exec(n->a); condition(n->b, n->line); exec(n->c))
                exec(n->d);
            break;
        default:
            break;
        }
    }
}

void yyerror(const char *msg)
{
    (void)msg;
    printf("#%d syntax error\n", curr_lineno);
    errors++;
}

int main(void)
{
    yyparse();
    if (errors > 0) {
        printf("errors: %d\n", errors);
        return 0;
    }
    printTree(root, 0);
    printf("---\n");
    exec(root);
    return 0;
}
