%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* 声明 Flex 函数 */
int yylex();
void yyerror(const char *s);
extern int yylineno; /* 从 Flex 获取行号 */

/* === 语义检查全局变量 === */
int has_main = 0;    /* 标记是否找到了 main 函数 */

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

%token INT VOID RETURN CONST IF ELSE WHILE BREAK CONTINUE
%token PLUS MINUS MUL DIV ASSIGN SEMICOLON LPAREN RPAREN LBRACE RBRACE
%token COMMA

/* === 定义非终结符类型 (根据需要扩展) === */
%type <int_val> BType FuncFParams /* 基本类型：我们约定 1=int, 0=void */

%%

/* === 语法规则 === */

/* 编译单元：由一系列声明或函数定义组成 */
CompUnit
    : Elements 
    {
        /* ---【语义约束检查 1 & 2】--- */
        /* 文件解析结束，检查是否找到了 main */
        if (has_main == 0) {
            fprintf(stderr, "Error: Program missing 'main' function.\n");
            exit(1); /* 报错退出 */
        }
    }
    ;

Elements
    : /* 空 */
    | Elements Decl      /* 变量声明 (暂略) */
    | Elements FuncDef   /* 函数定义 */
    ;

/* 变量声明占位符 */
Decl: 
    CONST BType IDENT SEMICOLON /* 简化版 */
    | BType IDENT SEMICOLON     /* 简化版 */
    | BType IDENT ASSIGN INT_CONST SEMICOLON
    ;

/* --- 函数定义的核心检查 --- */
FuncDef
    : BType IDENT LPAREN FuncFParams RPAREN Block
    {
        /* $1: 返回类型, $2: 函数名, $4: 参数列表存在标志 */
        
        char *func_name = $2;
        int ret_type = $1;
        int has_params = $4; // 假设 FuncFParams 返回 1 表示有参数，0 表示无

        /* 检查是否是 main 函数 */
        if (strcmp(func_name, "main") == 0) {
            
            /* ---【语义约束检查 2】--- */
            if (has_main > 0) {
                fprintf(stderr, "Error at line %d: Multiple definition of 'main'.\n", yylineno);
            }
            has_main = 1;

            /* ---【语义约束检查 3】--- */
            if (ret_type != 1) { /* 1 代表 int */
                fprintf(stderr, "Error at line %d: 'main' function must return int.\n", yylineno);
            }

            /* ---【语义约束检查 4】--- */
            if (has_params != 0) {
                fprintf(stderr, "Error at line %d: 'main' function cannot take arguments.\n", yylineno);
            }
        }

        /* 释放字符串内存 */
        free($2); 
    }
    ;

/* 基本类型映射 */
BType
    : INT  { $$ = 1; } /* 1 代表 int */
    | VOID { $$ = 0; } /* 0 代表 void */
    ;

/* 函数形式参数 (简单处理：返回是否有参数) */
FuncFParams
    : /* 空 */          { $$ = 0; /* 无参数 */ }
    | FuncFParamsList   { $$ = 1; /* 有参数 */ }
    ;

FuncFParamsList
    : Param
    | FuncFParamsList COMMA Param
    ;

Param
    : BType IDENT /* 简化版参数 */
    ;

/* 代码块 */
Block
    : LBRACE BlockItems RBRACE
    ;

BlockItems
    : /* 空 */
    | BlockItems Stmt
    ;

Stmt
    : RETURN INT_CONST SEMICOLON
    | SEMICOLON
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