TARGET := iphone:clang:latest:13.0

include $(THEOS)/makefiles/common.mk

TOOL_NAME = convert

convert_FILES = main.m \
    src/Utilities/TaskHelper.m \
    src/Core/ConverterTypes.m \
    src/Core/ConversionContext.m \
    src/Converter/ToolResolver.m \
    src/Converter/PackageExtractor.m \
    src/Converter/PackageRestructurer.m \
    src/Converter/BinaryPatcher.m \
    src/Converter/PackageRebuilder.m \
    src/DependencyMapper/PackageMappingDatabase.m \
    src/DependencyMapper/DependencyClause.m \
    src/DependencyMapper/DependencyParser.m \
    src/DependencyMapper/DependencyTranslator.m \
    src/DependencyMapper/DependencyValidator.m \
    src/DependencyMapper/DependencyLogger.m \
    src/DependencyMapper/DependencyMapper.m

convert_CFLAGS = -fobjc-arc
# Universal Entitlements: Works on ALL jailbreak types
# - Rootfull (unc0ver, Checkra1n, Taurine)
# - Rootless (Dopamine, Fugu15, XinaA15)
# - Roothide (Dopamine with roothide)
convert_CODESIGN_FLAGS = -Sentitlements.plist
convert_INSTALL_PATH = /usr/local/bin

include $(THEOS_MAKE_PATH)/tool.mk

# Package bundled tools if they exist
after-install::
	@echo "Checking for bundled tools..."
	@if [ -d "tools" ]; then \
		mkdir -p $(THEOS_STAGING_DIR)/usr/local/bin/tools; \
		if [ -f "tools/otool" ]; then \
			echo "  → Packaging otool"; \
			cp tools/otool $(THEOS_STAGING_DIR)/usr/local/bin/tools/; \
			chmod +x $(THEOS_STAGING_DIR)/usr/local/bin/tools/otool; \
		fi; \
		if [ -f "tools/install_name_tool" ]; then \
			echo "  → Packaging install_name_tool"; \
			cp tools/install_name_tool $(THEOS_STAGING_DIR)/usr/local/bin/tools/; \
			chmod +x $(THEOS_STAGING_DIR)/usr/local/bin/tools/install_name_tool; \
		fi; \
		if [ -f "tools/ldid" ]; then \
			echo "  → Packaging ldid"; \
			cp tools/ldid $(THEOS_STAGING_DIR)/usr/local/bin/tools/; \
			chmod +x $(THEOS_STAGING_DIR)/usr/local/bin/tools/ldid; \
		fi; \
		if [ -f "tools/README.md" ]; then \
			echo "  → Packaging README"; \
			cp tools/README.md $(THEOS_STAGING_DIR)/usr/local/bin/tools/; \
		fi; \
		echo "✓ Bundled tools packaged successfully"; \
	else \
		echo "  No bundled tools found (tools/ directory not present)"; \
	fi
