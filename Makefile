BUILD_DIR := $(CURDIR)/build

.PHONY: build release clean run rerun

build:
	xcodebuild -project RatioResume.xcodeproj -scheme RatioResume -configuration Debug CONFIGURATION_BUILD_DIR=$(BUILD_DIR) build

release:
	xcodebuild -project RatioResume.xcodeproj -scheme RatioResume -configuration Release CONFIGURATION_BUILD_DIR=$(BUILD_DIR) build

install: build
	@cp -R $(BUILD_DIR)/RatioResume.app /Applications/RatioResume.app
	@echo "Installed to /Applications/RatioResume.app"

clean:
	xcodebuild -project RatioResume.xcodeproj -scheme RatioResume clean
	rm -rf $(BUILD_DIR)

run: build
	@pkill -x RatioResume 2>/dev/null; sleep 0.3; true
	@echo "Opening RatioResume..."
	@open $(BUILD_DIR)/RatioResume.app

# Launch without rebuilding (preserves accessibility permission)
rerun:
	@pkill -x RatioResume 2>/dev/null; sleep 0.3; true
	@echo "Opening RatioResume..."
	@open $(BUILD_DIR)/RatioResume.app
