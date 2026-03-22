BUILD_DIR := $(CURDIR)/build
APP := $(BUILD_DIR)/RatioResume.app

.PHONY: build release clean run rerun install uninstall

build:
	xcodebuild -project RatioResume.xcodeproj -scheme RatioResume -configuration Debug \
		CONFIGURATION_BUILD_DIR=$(BUILD_DIR) build

release:
	xcodebuild -project RatioResume.xcodeproj -scheme RatioResume -configuration Release \
		CONFIGURATION_BUILD_DIR=$(BUILD_DIR) build

install: release
	@pkill -x RatioResume 2>/dev/null; sleep 0.3; true
	@rm -rf /Applications/RatioResume.app
	@cp -R $(APP) /Applications/RatioResume.app
	@codesign --deep --force --sign - /Applications/RatioResume.app
	@echo "Installed to /Applications/RatioResume.app"
	@echo "Grant Accessibility permission, then launch from Spotlight or Raycast."

uninstall:
	@pkill -x RatioResume 2>/dev/null; true
	@rm -rf /Applications/RatioResume.app
	@echo "Uninstalled."

clean:
	xcodebuild -project RatioResume.xcodeproj -scheme RatioResume clean
	rm -rf $(BUILD_DIR)

run: build
	@pkill -x RatioResume 2>/dev/null; sleep 0.3; true
	@open $(APP)

# Launch without rebuilding (preserves accessibility permission)
rerun:
	@pkill -x RatioResume 2>/dev/null; sleep 0.3; true
	@open $(APP)
