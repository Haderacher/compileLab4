sysy_compiler: sysy.tab.c lex.yy.c
	gcc sysy.tab.c lex.yy.c -o sysy_compiler

sysy.tab.c: sysy.y
	bison -d sysy.y

lex.yy.c: sysy.l
	flex sysy.l

clean: 
	rm -f lex.yy.c sysy.l sysy.y sysy_compiler lex.yy.c sysy.tab.c sysy.tab.h