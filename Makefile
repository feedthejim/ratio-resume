.PHONY: build release clean run

build:
	xcodebuild -project RatioResume.xcodeproj -scheme RatioResume -configuration Debug build

release:
	xcodebuild -project RatioResume.xcodeproj -scheme RatioResume -configuration Release build

clean:
	xcodebuild -project RatioResume.xcodeproj -scheme RatioResume clean
	rm -rf DerivedData

run: build
	@echo "Opening RatioResume..."
	@open "$$(xcodebuild -project RatioResume.xcodeproj -scheme RatioResume -configuration Debug -showBuildSettings 2>/dev/null | grep ' BUILT_PRODUCTS_DIR' | awk '{print $$3}')/RatioResume.app"
