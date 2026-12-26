
#include <stdio.h>
#include "tokens.h"

extern int yylex(void);

int main(void)
{
    int token;

    while ((token = yylex()) != 0)
    {
        printf("#%d TOKEN %s\n", curr_lineno, yylval);
    }

    return 0;
}
