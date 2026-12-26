
#ifndef TOKENS_H
#define TOKENS_H

enum TokenType {
    ERROR = 256,

    VAR, DEF, RETURN, IF, THEN, ELSE, FI,
    WHILE, LOOP, POOL, PRINT, NOT, BOOL_CONST,

    ID, FLOAT_CONST, INT_CONST, STR_CONST,

    EQ, NE, LE, GE, ASSIGN, LT, GT,

    PLUS, MINUS, STAR, SLASH, PERCENT,

    LPAREN, RPAREN, LBRACE, RBRACE,
    COMMA, SEMI
};

extern int curr_lineno;
extern const char *yylval;

#endif
