scanner: lex.yy.c
	gcc lex.yy.c -o scanner

lex.yy.c: scanner.l
	flex scanner.l

clean: 
	rm -f lex.yy.c scanner