%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "sysy.tab.h" 

void yyerror(const char *s);
%}

%option yylineno
%option noyywrap

/* 宏定义保持不变 */
NONZERO     [1-9]
DIGIT       [0-9]
HEX_DIGIT   [0-9a-fA-F]
HEX_PREFIX  0[xX]
OCT_DIGIT   [0-7]
LETTER      [a-zA-Z_]
ID          {LETTER}({LETTER}|{DIGIT})*

FLT_1       {DIGIT}+"."{DIGIT}*([eE][+-]?{DIGIT}+)?
FLT_2       "."{DIGIT}+([eE][+-]?{DIGIT}+)?
FLT_3       {DIGIT}+[eE][+-]?{DIGIT}+
FLOAT_CONST {FLT_1}|{FLT_2}|{FLT_3}

HEX_CONST   {HEX_PREFIX}{HEX_DIGIT}+
OCT_CONST   0{OCT_DIGIT}*
DEC_CONST   {NONZERO}{DIGIT}*

%x COMMENT

%%

"int"       { return INT; }
"float"     { return FLOAT; }
"void"      { return VOID; }
"return"    { return RETURN; }
"if"        { return IF; }
"else"      { return ELSE; }
"while"     { return WHILE; }
"break"     { return BREAK; }
"continue"  { return CONTINUE; }
"const"     { return CONST; }

"+"         { return PLUS; }
"-"         { return MINUS; }
"*"         { return MUL; }
"/"         { return DIV; }
"%"         { return MODULO; }
"="         { return ASSIGN; }
"<"         { return LESS; }
">"         { return GREATER; }
">="        { return LTE; }
"<="        { return GTE; }
"=="        { return DOUEQ; }
"!="        { return NOEQ; }
"!"         { return NOT; }
"&&"        { return AND; }
"||"        { return OR; }
";"         { return SEMICOLON; }
","         { return COMMA; }
"("         { return LPAREN; }
")"         { return RPAREN; }
"{"         { return LBRACE; }
"}"         { return RBRACE; }
"["         { return LBRACK; }
"]"         { return RBRACK; }

{ID}        { 
    yylval.str_val = strdup(yytext); /* 复制字符串内容 */
    return IDENT; 
}

{FLOAT_CONST} {
    yylval.float_val = strtod(yytext, NULL);
    return FLOAT_CONST;
}
{HEX_CONST} {
    yylval.int_val = (int)strtol(yytext, NULL, 16);
    return INT_CONST;
}
{OCT_CONST} {
    yylval.int_val = (int)strtol(yytext, NULL, 8);
    return INT_CONST;
}
{DEC_CONST} {
    yylval.int_val = atoi(yytext);
    return INT_CONST;
}

"//".* { }
"/*"          { BEGIN(COMMENT); }
<COMMENT>"*/" { BEGIN(INITIAL); }
<COMMENT>\n   { }
<COMMENT>.    { }

[ \t\r]+      { }
\n            { }

. { 
    /* 直接打印 A 类错误，而不是调用 yyerror */
    fprintf(stderr, "Error type A at line %d: Mysterious character \"%s\"\n", yylineno, yytext); 
    /* 遇到非法字符应退出程序，防止后续报错级联 */
    // exit(1); 
}

%%