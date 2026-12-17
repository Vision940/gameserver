TARGET := $(word 2,$(MAKECMDGOALS))
SPRITE_DIR := static/games/$(TARGET)/assets/sprites
TEST_DIR := dev/tests
VERSION := $(shell sed -n 's/__version__ = "\(.*\)"/\1/p' server/__init__.py)

#TODO: add ascii to make ascii to sprite
#TODO: add devserver business
#TODO: support game build scripts (for loadables, release prep, etc)
.PHONY: sprites test builtins release
sprites:
	@set -e; \
	if [ -z "$(TARGET)" ] || [ "$(TARGET)" = "all" ]; then \
		root=static/games; \
	else \
		root="$(SPRITE_DIR)"; \
	fi; \
	find "$$root" -type f -path '*/sprites/*' -name '*.txt' \
		-exec bash -c '\
			for sprite; do \
				dev/gensprite "$$sprite" || exit 1; \
			done \
		' bash {} +

test:
	@set -e; \
	for test_file in "$(TEST_DIR)"/*.sh; do \
		[ -e "$$test_file" ] || continue; \
		echo "Running $$test_file"; \
		bash "$$test_file"; \
	done

builtins:
	@set -e; \
	for dir in builtins/*/; do \
		name=$$(basename "$$dir"); \
		echo "Building $$name"; \
		(cd "$$dir" && zig build \
			--prefix "$(CURDIR)/static/games/default/assets/builtins/$$name"); \
	done

release:
	bash release/build.sh $(VERSION)

%:
	@:

