%{
#include <string.h>
#include "tokens.h"

#define MAX_STR 1024

int curr_lineno = 1;
const char *yylval = "";

static char str_buf[MAX_STR + 1];
static int str_len = 0;
static int depth = 0;           /* block comment nesting depth */

/* Append c to the string. Returns 0 if the string would become too long. */
static int add_char(char c)
{
    if (str_len >= MAX_STR)
        return 0;
    str_buf[str_len++] = c;
    return 1;
}

#define TOK(t)    do { yylval = yytext; return (t); } while (0)
#define FAIL(msg) do { yylval = (msg);  return ERROR; } while (0)
#define ADD(c) \
    do { if (!add_char(c)) { BEGIN(STR_SKIP); FAIL("String constant too long"); } } while (0)
%}

%option noyywrap nodefault nounput noinput never-interactive 8bit

%x COMMENT STRING STR_SKIP

DIGIT   [0-9]
ID      [A-Za-z_][A-Za-z0-9_]*

%%

[ \t\r\f\v]+            ;
\n                      { curr_lineno++; }
"//"[^\n]*              ;

"/*"                    { depth = 1; BEGIN(COMMENT); }
"*/"                    { FAIL("Unmatched */"); }

<COMMENT>{
  "/*"                  { depth++; }
  "*/"                  { if (--depth == 0) BEGIN(INITIAL); }
  \n                    { curr_lineno++; }
  [^*/\n]+              ;
  [*/]                  ;
  <<EOF>>               { BEGIN(INITIAL); FAIL("EOF in comment"); }
}

(?i:var)                TOK(VAR);
(?i:def)                TOK(DEF);
(?i:return)             TOK(RETURN);
(?i:if)                 TOK(IF);
(?i:then)               TOK(THEN);
(?i:else)               TOK(ELSE);
(?i:fi)                 TOK(FI);
(?i:while)              TOK(WHILE);
(?i:loop)               TOK(LOOP);
(?i:pool)               TOK(POOL);
(?i:print)              TOK(PRINT);
(?i:not)                TOK(NOT);
t(?i:rue)               |
f(?i:alse)              TOK(BOOL_CONST);

{ID}                    TOK(ID);
{DIGIT}+"."{DIGIT}+     TOK(FLOAT_CONST);
{DIGIT}+                TOK(INT_CONST);

"=="                    TOK(EQ);
"!="                    TOK(NE);
"<="                    TOK(LE);
">="                    TOK(GE);
"="                     TOK(ASSIGN);
"<"                     TOK(LT);
">"                     TOK(GT);
"+"                     TOK(PLUS);
"-"                     TOK(MINUS);
"*"                     TOK(STAR);
"/"                     TOK(SLASH);
"%"                     TOK(PERCENT);
"("                     TOK(LPAREN);
")"                     TOK(RPAREN);
"{"                     TOK(LBRACE);
"}"                     TOK(RBRACE);
","                     TOK(COMMA);
";"                     TOK(SEMI);

\"                      { str_len = 0; BEGIN(STRING); }

<STRING>{
  \"                    { str_buf[str_len] = '\0'; yylval = str_buf;
                          BEGIN(INITIAL); return STR_CONST; }
  \r?\n                 { /* give the newline back; INITIAL counts it */
                          yyless(0); BEGIN(INITIAL);
                          FAIL("Unterminated string constant"); }
  \0                    |
  \\\0                  { BEGIN(STR_SKIP); FAIL("String contains null character"); }
  \\n                   { ADD('\n'); }
  \\t                   { ADD('\t'); }
  \\\r?\n               { curr_lineno++; ADD('\n'); }
  \\.                   { ADD(yytext[1]); }
  \\                    ;   /* lone backslash just before EOF */
  .                     { ADD(yytext[0]); }
  <<EOF>>               { BEGIN(INITIAL); FAIL("EOF in string constant"); }
}

<STR_SKIP>{
  \"                    { BEGIN(INITIAL); }
  \n                    { curr_lineno++; BEGIN(INITIAL); }
  \\\r?\n               { curr_lineno++; }
  \\.                   ;
  [^"\\\n]+             ;
  \\                    ;
  <<EOF>>               { BEGIN(INITIAL); yyterminate(); }
}

.                       TOK(ERROR);

%%
