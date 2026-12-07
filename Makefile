PREFIX ?= $(HOME)/.local
BUILD := build
CC ?= cc
CFLAGS ?= -O2 -Wall -Wextra -Wno-unused-parameter

.PHONY: all shaders clean test install

all: shaders

shaders:
	@./tools/compile-shaders.sh

test:
	@python3 -m unittest discover -s tests -v

clean:
	rm -rf $(BUILD)
