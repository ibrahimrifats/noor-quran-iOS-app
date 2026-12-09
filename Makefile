# One set of commands for humans, AI agents and CI. Run from the repo root on
# a Mac with Xcode 26. The web repo (data contract, UI text) is expected next
# to this one; override with WEB=/path/to/learn-quran-with-ai.
WEB ?= ../learn-quran-with-ai
PROJECT := NoorQuran.xcodeproj
SCHEME := NoorQuran
DEST ?= platform=iOS Simulator,name=iPhone 17
XCODEBUILD := xcodebuild -project $(PROJECT) -skipPackagePluginValidation

.PHONY: help setup build test test-kit graph check clean contract strings git-privacy app-store-check security-validate

ASC_GUARD := .agents/skills/app-store-compliance/hooks/app-store-compliance-guard.sh
SEC_SKILL := .agents/skills/security-audit

help: ## List the commands
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  make %-10s %s\n", $$1, $$2}'

setup: git-privacy ## First run: git hooks and an empty Secrets.xcconfig if missing
	@test -f Config/Secrets.xcconfig || cp Config/Secrets.example.xcconfig Config/Secrets.xcconfig

build: ## Build the app for the simulator
	$(XCODEBUILD) -scheme $(SCHEME) -destination 'generic/platform=iOS Simulator' build

test-kit: ## Unit tests of every NoorKit module (contract fixtures included)
	cd Packages/NoorKit && xcodebuild -scheme NoorKit-Package -destination '$(DEST)' test

test: test-kit ## Unit tests: NoorKit modules, then the app target
	$(XCODEBUILD) -scheme $(SCHEME) -destination '$(DEST)' test

graph: ## Check that modules only depend in the allowed direction
	sh scripts/check-module-graph.sh

check: graph test ## Everything a pull request must pass

clean: ## Remove build outputs
	$(XCODEBUILD) -scheme $(SCHEME) clean

contract: ## Copy the web's data contract fixtures and bundled files into this repo
	rm -rf Packages/NoorKit/Tests/NoorDataTests/Fixtures
	mkdir -p Packages/NoorKit/Tests/NoorDataTests/Fixtures
	cp -R $(WEB)/data/contract/fixtures/. Packages/NoorKit/Tests/NoorDataTests/Fixtures/
	cp $(WEB)/apps/web/public/quran/surahs.json $(WEB)/apps/web/public/quran/app-config.json Packages/NoorKit/Sources/NoorData/Resources/

strings: ## Regenerate UI text from the web's src/i18n/messages (never edit NoorI18n/Resources by hand)
	cd $(WEB)/apps/web && pnpm data:mobile-strings --ios "$(CURDIR)/Packages/NoorKit/Sources/NoorI18n"

app-store-check: ## App Store rejection-risk scan of this repo (exit 2 = critical risk)
	bash $(ASC_GUARD) "$(CURDIR)"

security-validate: ## Validate a security-audit run: make security-validate RUN=~/security-audit-skill/noor-quran-iOS-app/run-1
	@test -n "$(RUN)" || { echo "Pass RUN=<audit output folder>"; exit 2; }
	node $(SEC_SKILL)/validate-coverage-ledger.cjs "$(RUN)/coverage-ledger.json"
	node $(SEC_SKILL)/validate-findings.cjs "$(RUN)/findings.json"

git-privacy:
	sh scripts/git-privacy-setup.sh
