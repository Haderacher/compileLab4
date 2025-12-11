%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* 声明 Flex 函数 */
int yylex();
void yyerror(const char *s);
extern int yylineno; /* 从 Flex 获取行号 */

%}

/* === 定义数据类型 === */
%union {
    int int_val;
    double float_val;
    char* str_val;
    /* 如果构建 AST，这里还需要添加 ASTNode* node_val; */
}

/* === 定义 Token === */
%token <int_val> INT_CONST
%token <float_val> FLOAT_CONST
%token <str_val> IDENT

%token INT VOID RETURN LBRACE RBRACE LBRACK RBRACK
%token ASSIGN SEMICOLON LPAREN RPAREN COMMA

/* === 定义非终结符类型 (根据需要扩展) === */
%type <int_val> BType FuncFParams /* 基本类型：我们约定 1=int, 0=void */

%%

/* === 语法规则 === */

/* CompUnit → [ CompUnit ] ( Decl | FuncDef ) */
CompUnit
    : Elements 
    ;

Elements
    : /* 空 */
    | Elements Decl      /* 变量声明 (暂略) */
    | Elements FuncDef   /* 函数定义 */
    ;


/* Decl → ConstDecl | VarDecl */
Decl
    : ConstDecl
    | VarDecl
    ;

/* ConstDef → Ident { '[' ConstExp ']' } '=' ConstInitVal */
ConstDecl
    : IDENT ArrayIndices ASSIGN ConstInitVal

/* BType → 'int' | 'float' */
BType:

/* ConstDef → Ident { '[' ConstExp ']' } '=' ConstInitVal */
ConstDef:

/* ConstInitVal → ConstExp  | '{' [ ConstInitVal { ',' ConstInitVal } ] '}' */
ConstInitVal:

/* VarDecl → BType VarDef { ',' VarDef } ';' */
VarDecl:

/* VarDef → Ident { '[' ConstExp ']' } | Ident { '[' ConstExp ']' } '=' InitVal */
VarDef:

/* InitVal → Exp | '{' [ InitVal { ',' InitVal } ] '}' */
InitVal:

/* FuncDef → FuncType Ident '(' [FuncFParams] ')' Block */
FuncDef:

/* FuncType → 'void' | 'int' | 'float */
FuncType:

/* FuncFParams → FuncFParam { ',' FuncFParam } */
FuncFParams:

/* FuncFParam → BType Ident ['[' ']' { '[' Exp ']' }] */
FuncFParam:

/* Block → '{' { BlockItem } '}' */
Block:

/* BlockItem → Decl | Stmt */
BlockItem:

/* Stmt → LVal '=' Exp ';' | [Exp] ';' | Block
| 'if' '( Cond ')' Stmt [ 'else' Stmt ]
| 'while' '(' Cond ')' Stmt
| 'break' ';' | 'continue' ';'
| 'return' [Exp] ';' */
Stmt:

/* Exp → AddExp  */
Exp:

/* Cond → LOrExp */
Cond:

/* LVal → Ident {'[' Exp ']'} */
LVal:

/* PrimaryExp → '(' Exp ')' | LVal | Number */
PrimaryExp:

/* Number → IntConst | floatConst */
Number:

/* UnaryExp → PrimaryExp | Ident '(' [FuncRParams] ')'
| UnaryOp UnaryExp */
UnaryExp:

/* UnaryOp → '+' | '−' | '!'  */
UnaryOp:

/* FuncRParams → Exp { ',' Exp } */
FuncRParams:

/* MulExp → UnaryExp | MulExp ('*' | '/' | '%') UnaryExp */
MulExp:

/* AddExp → MulExp | AddExp ('+' | '−') MulExp */
AddExp:

/* RelExp → AddExp | RelExp ('<' | '>' | '<=' | '>=') AddExp */
RelExp:

/* EqExp → RelExp | EqExp ('==' | '!=') RelExp */
EqExp:

/* LAndExp → EqExp | LAndExp '&&' EqExp */
LAndExp:

/* LOrExp → LAndExp | LOrExp '||' LAndExp */
LOrExp:

/* ConstExp → AddExp */
ConstExp:

%%

/* === 用户代码区 === */

void yyerror(const char *s) {
    fprintf(stderr, "Error type B at line %d: %s\n", yylineno, s);
}

int main(int argc, char** argv) {
    if (argc > 1) {
        FILE* f = fopen(argv[1], "r");
        if (!f) {
            perror(argv[1]);
            return 1;
        }
        extern FILE* yyin;
        yyin = f;
    }

    /* 启动语法分析 */
    yyparse();

    return 0;
}