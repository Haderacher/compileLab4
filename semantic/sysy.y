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

%token INT FLOAT VOID RETURN LBRACE RBRACE LBRACK RBRACK
%token ASSIGN SEMICOLON LPAREN RPAREN COMMA IF ELSE WHILE BREAK CONTINUE CONST
%token PLUS MINUS MUL DIV MODULO LESS GREATER LTE GTE DOUEQ NOEQ AND OR NOT

/* === 解决悬空 else 冲突 === */
/* 强制让 else 与最近的一个 if 配对，并消除了 Bison 的移进/归约冲突警告。 */
%nonassoc LOWER_THAN_ELSE
%nonassoc ELSE

/* === 定义非终结符类型 (根据需要扩展) === */

%start CompUnit

%%

/* === 语法规则 === */


ArrayIndices
    :
    | ArrayIndices LBRACK ConstExp RBRACK
    ;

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

/* ConstDecl → 'const' BType ConstDef { ',' ConstDef } ';' */
ConstDecl
    : CONST INT MultiConstDef SEMICOLON
    | CONST FLOAT MultiConstDef SEMICOLON;
    ;

MultiConstDef
    : ConstDef
    | MultiConstDef COMMA ConstDef
    ;

/* BType → 'int' | 'float' */
/* ConstDef → Ident { '[' ConstExp ']' } '=' ConstInitVal */
ConstDef
    : IDENT ArrayIndices ASSIGN ConstInitVal
    ;

/* ConstInitVal → ConstExp  | '{' [ ConstInitVal { ',' ConstInitVal } ] '}' */
ConstInitVal
    : ConstExp
    | LBRACE InitValList RBRACE  /* 修正：改成 LBRACE ({) */
    ;

/* [ InitVal { ',' InitVal } ] */
InitValList
    : /* 空 */
    | NonEmptyInitValList
    ;

NonEmptyInitValList
    : ConstInitVal
    | NonEmptyInitValList COMMA ConstInitVal
    ;

/* VarDecl → BType VarDef { ',' VarDef } ';' */
VarDecl
    : INT VarDefList SEMICOLON
    | FLOAT VarDefList SEMICOLON
    ;

VarDefList
    : VarDef
    | VarDefList COMMA VarDef
    ;

/* VarDef → Ident { '[' ConstExp ']' } | Ident { '[' ConstExp ']' } '=' InitVal */
VarDef
    : IDENT ArrayIndices
    | IDENT ArrayIndices ASSIGN InitVal
    ;

/* InitVal → Exp | '{' [ InitVal { ',' InitVal } ] '}' */
InitVal
    : Exp
    | LBRACE InitValList RBRACE
    ;

/* FuncDef → FuncType Ident '(' [FuncFParams] ')' Block */
FuncDef:
    VOID IDENT LPAREN MaybeFuncFParams RPAREN Block
    | INT IDENT LPAREN MaybeFuncFParams RPAREN Block
    | FLOAT IDENT LPAREN MaybeFuncFParams RPAREN Block
    ;

MaybeFuncFParams
    :
    | FuncFParams
    ;

/* FuncType → 'void' | 'int' | 'float */

/* FuncFParams → FuncFParam { ',' FuncFParam } */
FuncFParams
    : FuncFParam 
    | FuncFParams COMMA FuncFParam
    ;

/* FuncFParam → BType Ident ['[' ']' { '[' Exp ']' }] */
FuncFParam
    : INT IDENT
    | FLOAT IDENT
    | INT IDENT LBRACK RBRACK ArraySubscripts
    | FLOAT IDENT LBRACK RBRACK ArraySubscripts
    ;

ArraySubscripts
    :
    | ArraySubscripts LBRACK Exp RBRACK
    ;

/* Block → '{' { BlockItem } '}' */
Block
    : LBRACE BlockItems RBRACE
    ;

BlockItems
    :
    | BlockItems BlockItem
    ;

/* BlockItem → Decl | Stmt */
BlockItem
    : Decl
    | Stmt
    ;

/* Stmt → LVal '=' Exp ';' 
| [Exp] ';' 
| Block
| 'if' '(' Cond ')' Stmt [ 'else' Stmt ]
| 'while' '(' Cond ')' Stmt
| 'break' ';' | 'continue' ';'
| 'return' [Exp] ';' */
Stmt
    : LVal ASSIGN Exp SEMICOLON
    | SEMICOLON
    | Exp SEMICOLON
    | Block
    | IF LPAREN Cond RPAREN Stmt %prec LOWER_THAN_ELSE
    | IF LPAREN Cond RPAREN Stmt ELSE Stmt
    | WHILE LPAREN Cond RPAREN Stmt
    | BREAK SEMICOLON
    | CONTINUE SEMICOLON
    | RETURN SEMICOLON
    | RETURN Exp SEMICOLON
    ;

/* Exp → AddExp  */
Exp
    : AddExp
    ;

/* Cond → LOrExp */
Cond
    : LOrExp
    ;

/* LVal → Ident {'[' Exp ']'} */
LVal
    : IDENT
    | IDENT Exps
    ;

Exps
    : LBRACK Exp RBRACK
    | Exps LBRACK Exp RBRACK
    ;

/* PrimaryExp → '(' Exp ')' | LVal | Number */
PrimaryExp
    : LPAREN Exp RPAREN
    | LVal
    | Number
    ;

/* Number → IntConst | floatConst */
Number
    : INT_CONST 
    | FLOAT_CONST
    ;

/* UnaryExp → PrimaryExp | Ident '(' [FuncRParams] ')'
| UnaryOp UnaryExp */
UnaryExp
    : PrimaryExp
    | IDENT LPAREN MaybeFuncRParams RPAREN
    | UnaryOp UnaryExp
    ;

/* UnaryOp → '+' | '−' | '!'  */
UnaryOp
    : PLUS
    | MINUS
    | NOT
    ;

/* MaybeFuncRParams - 可选的函数调用参数 */
MaybeFuncRParams
    :
    | FuncRParams
    ;

/* FuncRParams → Exp { ',' Exp } */
FuncRParams
    : Exp
    | FuncRParams COMMA Exp
    ;

/* MulExp → UnaryExp | MulExp ('*' | '/' | '%') UnaryExp */
MulExp
    : UnaryExp
    | MulExp MUL UnaryExp
    | MulExp DIV UnaryExp
    | MulExp MODULO UnaryExp
    ;

/* AddExp → MulExp | AddExp ('+' | '−') MulExp */
AddExp
    : MulExp
    | AddExp PLUS MulExp
    | AddExp MINUS MulExp
    ;

/* RelExp → AddExp | RelExp ('<' | '>' | '<=' | '>=') AddExp */
RelExp
    : AddExp
    | RelExp LESS AddExp
    | RelExp GREATER AddExp
    | RelExp LTE AddExp
    | RelExp GTE AddExp
    ;

/* EqExp → RelExp | EqExp ('==' | '!=') RelExp */
EqExp
    : RelExp
    | EqExp DOUEQ RelExp
    | EqExp NOEQ RelExp
    ;

/* LAndExp → EqExp | LAndExp '&&' EqExp */
LAndExp
    : EqExp
    | LAndExp AND EqExp
    ;

/* LOrExp → LAndExp | LOrExp '||' LAndExp */
LOrExp
    : LAndExp
    | LOrExp OR LAndExp
    ;

/* ConstExp → AddExp */
ConstExp
    : AddExp
    ;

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