%{
#include <stdio.h>
#include <stdlib.h>
#define ERR_TYPE "A"
%}
/* 启用 yylineno 选项，Flex 会自动维护一个全局变量 yylineno，记录当前行号*/
%option yylineno
%option noyywrap
/* === 第一部分：定义区 === */
NONZERO     [1-9]
DIGIT       [0-9]
HEX_DIGIT   [0-9a-fA-F]
HEX_PREFIX  0[xX]
OCT_DIGIT   [0-7]
LETTER      [a-zA-Z_]
ID          {LETTER}({LETTER}|{DIGIT})*
FLOAT_DEC   {DIGIT}+"."{DIGIT}*
FLOAT_POINT {DIGIT}*"."{DIGIT}+
EXPONENT    [eE][+-]?{DIGIT}+

FLT_1       {DIGIT}+"."{DIGIT}*([eE][+-]?{DIGIT}+)?
FLT_2       "."{DIGIT}+([eE][+-]?{DIGIT}+)?
FLT_3       {DIGIT}+[eE][+-]?{DIGIT}+

FLOAT_CONST {FLT_1}|{FLT_2}|{FLT_3}

HEX_CONST   {HEX_PREFIX}{HEX_DIGIT}+
OCT_CONST   0{OCT_DIGIT}*
DEC_CONST   {NONZERO}{DIGIT}*


/* 定义多行注释的独占状态 */
%x COMMENT

%%
"int"       { printf("INT\n"); }
"void"      { printf("VOID\n"); }
"return"    { printf("RETURN\n"); }
"const"     { printf("CONST\n"); }
"if"        { printf("IF\n"); }
"else"      { printf("ELSE\n"); }
"while"     { printf("WHILE\n"); }
"break"     { printf("BREAK\n"); }
"continue"  { printf("CONTINUE\n"); }

"+"         { printf("PLUS\n"); }
"-"         { printf("MINUS\n"); }
"*"         { printf("MUL\n"); }
"/"         { printf("DIV\n"); }
"="         { printf("ASSIGN\n"); }
";"         { printf("SEMICOLON\n"); }
"("         { printf("LPAREN\n"); }
")"         { printf("RPAREN\n"); }
"{"         { printf("LBRACE\n"); }
"}"         { printf("RBRACE\n"); }

{ID}        { 
    printf("[标识符]: %s\n", yytext); 
}

"//".* { }
"/*"        { BEGIN(COMMENT); }
<COMMENT>"*/" { BEGIN(INITIAL); }
<COMMENT>\n   { }
<COMMENT>.    { }

{FLOAT_CONST} {
    /* strtod 用于将字符串转换为 double */
    double val = strtod(yytext, NULL);
    /* %g 会自动去掉末尾多余的0，%f 会强制显示小数位 */
    printf("FloatConst: %s (Value: %g)\n", yytext, val);
}
{HEX_CONST} {
    long val = strtol(yytext, NULL, 16);
    printf("IntConst (Hex): %s (Value: %ld)\n", yytext, val);
}
{OCT_CONST} {
    long val = strtol(yytext, NULL, 8);
    printf("IntConst (Oct): %s (Value: %ld)\n", yytext, val);
}
{DEC_CONST} {
    long val = strtol(yytext, NULL, 10);
    printf("IntConst (Dec): %s (Value: %ld)\n", yytext, val);
}
0[0-9]+ {
    printf("Error: Invalid octal number %s\n", yytext);
}

[ \t\r]+    { /* 忽略空格、Tab、回车 */ }
\n          { /* 忽略换行，yylineno 会自动增加 */ }



. {
    /* \033[31m 是为了让错误显示为红色，如果不想要颜色可以去掉 */
    printf("Error type %s at line %d: Mysterious character \"%s\"\n", 
           ERR_TYPE, yylineno, yytext);
}

%%

/* === 第三部分：用户代码区 === */

int main(int argc, char** argv) {
    if (argc <= 1) {
        printf("Usage: ./ss <filename>\n");
        return 1;
    }

    /* 打开文件 */
    FILE* f = fopen(argv[1], "r");
    if (!f) {
        perror(argv[1]);
        return 1;
    }

    /* 核心操作：将 Flex 的输入源 yyin 指向该文件 */
    yyin = f;

    /* 启动词法分析 */
    yylex();

    fclose(f);
    return 0;
}