# Checks for the book and the reference implementation.
# Every chapter snapshot in code/chNN must build, pass its tests, and agree with the book text.

CHAPTERS := $(sort $(notdir $(wildcard code/ch*)))
CH ?=

.PHONY: check check-book check-widgets test app test-all app-all site dev

check: check-book check-widgets test-all app-all site

check-book:
	node tools/check-book.mjs

check-widgets:
	tools/harness/ch03-lines-crosscheck/run.sh
	tools/harness/ch07-dab-crosscheck/run.sh

test:
	@test -n "$(CH)" || (echo "usage: make test CH=03" && exit 1)
	@if [ -d code/ch$(CH)/KraskaEngine/Tests ]; then \
		swift test --package-path code/ch$(CH)/KraskaEngine; \
	else \
		swift build --package-path code/ch$(CH)/KraskaEngine; \
	fi

app:
	@test -n "$(CH)" || (echo "usage: make app CH=03" && exit 1)
	xcodebuild -quiet -project code/ch$(CH)/Kraska.xcodeproj -scheme Kraska -configuration Debug \
		-derivedDataPath build/ch$(CH) build

test-all:
	@for ch in $(CHAPTERS); do \
		echo "== $$ch: engine"; \
		$(MAKE) --no-print-directory test CH=$${ch#ch} || exit 1; \
	done

app-all:
	@for ch in $(CHAPTERS); do \
		echo "== $$ch: app"; \
		$(MAKE) --no-print-directory app CH=$${ch#ch} || exit 1; \
	done

site:
	KRASKA_STRICT=1 npx vitepress build book

dev:
	npx vitepress dev book
