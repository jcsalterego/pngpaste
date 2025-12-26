.PHONY: all install test clean

all:
	$(CC) -Wall -g -O3 -ObjC \
		-framework Foundation -framework AppKit \
		-o pngpaste \
		pngpaste.m

install: all
	cp pngpaste /usr/local/bin/

test: all
	./tests/run_tests.sh

clean:
	rm -rfv *.dSYM/ pngpaste
	find . \( -name '*~' -or -name '#*#' -or -name '*.o' \) \
		-exec rm -fv {} \;
