.PHONY: test build-app

test:
	swift test

build-app:
	./scripts/package-app.sh
