SWIFT_FORMAT ?= xcrun swift-format
FORMAT_PATHS := App Packages/FitKit/Package.swift Packages/FitKit/Sources Packages/FitKit/Tests

.PHONY: test content placeholders format lint check hooks

test:
	cd Packages/FitKit && swift test

content:
	./scripts/build_content.sh

placeholders:
	swift scripts/make_placeholder_media.swift

format:
	$(SWIFT_FORMAT) format --in-place --recursive $(FORMAT_PATHS)

lint:
	$(SWIFT_FORMAT) lint --strict --recursive $(FORMAT_PATHS)

check: lint test

hooks:
	./scripts/install-hooks.sh
