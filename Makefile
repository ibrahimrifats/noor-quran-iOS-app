PROJECT := NoorQuran.xcodeproj
SCHEME := NoorQuran
DEST ?= platform=iOS Simulator,name=iPhone 17

.PHONY: setup build test check clean
build:
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -destination 'generic/platform=iOS Simulator' build
test:
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -destination '$(DEST)' test
check: test
clean:
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) clean

.PHONY: git-privacy
git-privacy:
	sh scripts/git-privacy-setup.sh
setup: git-privacy
