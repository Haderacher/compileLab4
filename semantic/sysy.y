%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* 声明 Flex 函数 */
int yylex();
void yyerror(const char *s);
extern int yylineno; /* 从 Flex 获取行号 */

/* ===== 符号表管理 ===== */
#define MAX_SYMBOLS 1000

typedef struct {
    char name[256];
    int type;           /* 0=int, 1=float */
    int line;           /* 声明行号 */
    int scope;          /* 作用域级别 */
} Symbol;

Symbol symbol_table[MAX_SYMBOLS];
int symbol_count = 0;
int scope_level = 0;

/* 查找符号 */
int lookup_symbol(const char* name) {
    for (int i = symbol_count - 1; i >= 0; i--) {
        if (strcmp(symbol_table[i].name, name) == 0) {
            return i;  /* 找到，返回索引 */
        }
    }
    return -1;  /* 未找到 */
}

/* 添加符号 */
int insert_symbol(const char* name, int type, int line) {
    /* 检查当前作用域内是否存在同名符号 */
    for (int i = symbol_count - 1; i >= 0; i--) {
        if (symbol_table[i].scope < scope_level) {
            break;  /* 已检查到其他作用域 */
        }
        if (strcmp(symbol_table[i].name, name) == 0 && symbol_table[i].scope == scope_level) {
            /* 变量已存在于当前作用域 - 重复定义错误 */
            fprintf(stderr, "Error type 3 at line %d : %s redeclared\n", line, name);
            return 0;  /* 失败 */
        }
    }
    if (symbol_count >= MAX_SYMBOLS) {
        fprintf(stderr, "Symbol table overflow\n");
        return 0;
    }
    strncpy(symbol_table[symbol_count].name, name, 255);
    symbol_table[symbol_count].type = type;
    symbol_table[symbol_count].line = line;
    symbol_table[symbol_count].scope = scope_level;
    symbol_count++;
    return 1;  /* 成功 */
}

/* 检查变量是否已声明 */
int check_variable_declared(const char* name, int line) {
    if (lookup_symbol(name) == -1) {
        /* 变量未声明 */
        fprintf(stderr, "Error type 1 at line %d : Undefined variable '%s'\n", line, name);
        return 0;  /* 未声明 */
    }
    return 1;  /* 已声明 */
}

/* 检查函数是否已定义 */
int check_function_defined(const char* name, int line) {
    if (lookup_symbol(name) == -1) {
        /* 函数未定义 */
        fprintf(stderr, "Error type 2 at line %d : Undefined function '%s'\n", line, name);
        return 0;  /* 未定义 */
    }
    return 1;  /* 已定义 */
}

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

/* ConstDef → Ident { '[' ConstExp ']' } '=' ConstInitVal */
ConstDef
    : IDENT ArrayIndices ASSIGN ConstInitVal
    {
        insert_symbol($1, 0, yylineno);  /* 0 表示 int 类型 */
    }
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
    {
        insert_symbol($1, 0, yylineno);  /* 0 表示 int 类型 */
    }
    | IDENT ArrayIndices ASSIGN InitVal
    {
        insert_symbol($1, 0, yylineno);  /* 0 表示 int 类型 */
    }
    ;

/* InitVal → Exp | '{' [ InitVal { ',' InitVal } ] '}' */
InitVal
    : Exp
    | LBRACE InitValList RBRACE
    ;

/* FuncDef → FuncType Ident '(' [FuncFParams] ')' Block */
FuncDef:
    VOID IDENT LPAREN MaybeFuncFParams RPAREN Block
    {
        insert_symbol($2, 1, yylineno);  /* 1 表示 void 函数 */
    }
    | INT IDENT LPAREN MaybeFuncFParams RPAREN Block
    {
        insert_symbol($2, 0, yylineno);  /* 0 表示 int 函数 */
    }
    | FLOAT IDENT LPAREN MaybeFuncFParams RPAREN Block
    {
        insert_symbol($2, 2, yylineno);  /* 2 表示 float 函数 */
    }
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
    {
        insert_symbol($2, 0, yylineno);  /* 0 表示 int 类型 */
    }
    | FLOAT IDENT
    {
        insert_symbol($2, 2, yylineno);  /* 2 表示 float 类型 */
    }
    | INT IDENT LBRACK RBRACK ArraySubscripts
    {
        insert_symbol($2, 0, yylineno);  /* 0 表示 int 类型数组 */
    }
    | FLOAT IDENT LBRACK RBRACK ArraySubscripts
    {
        insert_symbol($2, 2, yylineno);  /* 2 表示 float 类型数组 */
    }
    ;

ArraySubscripts
    :
    | ArraySubscripts LBRACK Exp RBRACK
    ;

/* Block → '{' { BlockItem } '}' */
Block
    : LBRACE 
    {
        scope_level++;  /* 进入新作用域 */
    }
    BlockItems 
    {
        /* 清除当前作用域的符号 */
        while (symbol_count > 0 && symbol_table[symbol_count - 1].scope == scope_level) {
            symbol_count--;
        }
        scope_level--;  /* 退出作用域 */
    }
    RBRACE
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
    {
        check_variable_declared($1, yylineno);
    }
    | IDENT Exps
    {
        check_variable_declared($1, yylineno);
    }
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
    {
        check_function_defined($1, yylineno);
    }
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