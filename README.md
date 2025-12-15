# 📦 Debian Package Converter

<div align="center">

![Version](https://img.shields.io/badge/version-1.0.0-blue.svg)
![Platform](https://img.shields.io/badge/platform-iOS%2013.0%2B-lightgrey.svg)
![License](https://img.shields.io/badge/license-MIT-green.svg)
![Language](https://img.shields.io/badge/language-Objective--C-orange.svg)

**Universal iOS jailbreak package converter with 6-way format support**

</div>

---

## Overview

**Debian Package Converter** is a powerful command-line tool for converting Debian packages (.deb) between different iOS jailbreak formats. It supports bidirectional conversion between **Rootfull** (traditional), **Rootless** (Dopamine), and **Roothide** formats, enabling seamless package compatibility across all modern iOS jailbreak environments.

## Features

- **6-Way Conversion Support** - Rootfull ↔ Rootless ↔ Roothide
- **Intelligent Auto-Detection** - Automatically detects source package format
- **Comprehensive Binary Patching** - Mach-O binaries, install names, rpaths, dependencies
- **Path Conversion** - Plist files and maintainer scripts (preinst, postinst, prerm, postrm)
- **Dependency Mapping** - Automatic package dependency translation with validation
- **Smart Environment Detection** - Adapts to root/non-root environments
- **Progress Tracking** - Colored output with detailed conversion statistics
- **Automatic Trustcache Rebuild** - For rootless/roothide targets
- **Universal Entitlements** - Works on all jailbreak types

## Supported Formats

| Format | Jailbreaks | Base Path | Architecture |
|--------|-----------|-----------|--------------|
| **Rootfull** | unc0ver, Checkra1n, Taurine | `/` | iphoneos-arm |
| **Rootless** | Dopamine, Fugu15, XinaA15 | `/var/jb` | iphoneos-arm64 |
| **Roothide** | Dopamine (roothide) | Direct layout | iphoneos-arm64e |

## Requirements

**System:**
- iOS 13.0+
- Jailbroken device
- Terminal access (NewTerm, SSH)

**Dependencies** (auto-validated):
- `dpkg-deb` - Package manipulation
- `file` - File type detection
- `otool` - Binary analysis
- `install_name_tool` - Path modification
- `ldid` - Code signing (SHA256)

Install via Sileo/Zebra/Cydia: `dpkg`, `odcctools`, `ldid`

## Installation

**From Release:**
```bash
wget https://github.com/MynameisDell/convert/releases/latest/download/com.dell.convert_1.0.0_iphoneos-arm64.deb
dpkg -i com.dell.convert_1.0.0_iphoneos-arm64.deb
convert --help
```

**From Source:**
```bash
git clone https://github.com/MynameisDell/convert.git
cd convert
make package
dpkg -i packages/com.dell.convert_*.deb
```

## Usage

**Basic Syntax:**
```bash
convert <package.deb> [source] <target>
convert -h | --help
```

**Arguments:**
- `<package.deb>` - Path to .deb file (required)
- `[source]` - Source format: `rootfull`, `rootless`, or `roothide` (optional, auto-detected)
- `<target>` - Target format: `rootfull`, `rootless`, or `roothide` (required)

**Examples:**

Auto-detect source format:
```bash
convert mypackage.deb rootless
convert mypackage.deb roothide
```

Explicit source and target:
```bash
convert mypackage.deb rootfull rootless
convert mypackage.deb rootless roothide
convert mypackage.deb roothide rootfull
```

Real-world scenarios:
```bash
# Convert traditional tweak for Dopamine
convert com.example.tweak_1.0_iphoneos-arm.deb rootless

# Convert rootless package to traditional format
convert com.example.tool_2.0_iphoneos-arm64.deb rootless rootfull

# Convert between rootless and roothide
convert com.example.app_3.0_iphoneos-arm64.deb rootless roothide
```

## How It Works

The conversion process follows these steps:

1. **Tool Validation** - Verifies all required tools are available
2. **Package Extraction** - Extracts the .deb package to temporary directory
3. **Format Detection** - Auto-detects source format (if not specified)
4. **Layout Conversion** - Restructures directory layout for target format
5. **Binary Patching** - Patches Mach-O binaries, plists, and scripts
6. **Package Rebuilding** - Creates new .deb with converted content
7. **Trustcache Update** - Rebuilds trustcache (for rootless/roothide)
8. **Cleanup** - Removes temporary files

## Technical Details

**Path Conversion Examples:**

Rootfull → Rootless:
```
/usr/bin/tool              → /var/jb/usr/bin/tool
/Library/MobileSubstrate   → /var/jb/Library/MobileSubstrate
/Applications/MyApp.app    → /var/jb/Applications/MyApp.app
```

Rootless → Rootfull:
```
/var/jb/usr/lib/tweak.dylib     → /usr/lib/tweak.dylib
/var/jb/Library/Frameworks      → /Library/Frameworks
```

**Binary Patching Operations:**
- Install Name Modification - Updates dylib install names to use `@rpath`
- Rpath Addition - Adds `/var/jb/Library/Frameworks` and `/var/jb/usr/lib`
- Dependency Rewriting - Converts absolute paths to relative paths
- CydiaSubstrate Handling - Converts to `@rpath/libsubstrate.dylib`
- System Library Preservation - Keeps system libraries unchanged

**Dependency Mapping:**
- Parses complex dependency syntax (AND, OR, alternatives)
- Maps package names between formats
- Validates dependency availability
- Preserves version constraints
- Handles virtual packages

## Output

After successful conversion:
```
╔═══════════════════════════════════════════════════════════╗
║                  Conversion Successful!                      ║
╚═══════════════════════════════════════════════════════════╝

✓ Conversion: rootfull → rootless
✓ Output: com.example.package_1.0_iphoneos-arm64.deb
✓ Input Size: 2.45 MB (2,568,192 bytes)
✓ Output Size: 2.47 MB (2,589,824 bytes)
✓ Size Change: +0.8%
✓ Time: 3.42 seconds
```

## Important Notes

1. **Backup Original Packages** - Always keep a backup of the original .deb file
2. **Test Before Distribution** - Test converted packages thoroughly before sharing
3. **Architecture Compatibility** - Ensure target architecture matches your device
4. **System Libraries** - System libraries (libobjc, libSystem, etc.) are never modified
5. **Permissions** - Some operations may require root access
6. **Disk Space** - Ensure sufficient disk space (3x package size recommended)

## Troubleshooting

**"Tool validation failed"**
```bash
apt-get update
apt-get install dpkg odcctools ldid
```

**"Cannot write to extraction directory"**
```bash
sudo convert package.deb rootless
```

**"Package is already in target format"**
```bash
# The package is already in the desired format, no conversion needed
```

**"Insufficient disk space"**
```bash
# Free up space or use a different temporary directory
# The tool will automatically try multiple locations
```

## Project Structure

```
.
├── main.m                          # Main entry point
├── src/
│   ├── Core/                       # Core types and utilities
│   │   ├── ConverterTypes.h/m      # Type definitions and mappings
│   │   ├── ConverterLogging.h      # Logging macros
│   │   └── ConversionContext.h/m   # Conversion state management
│   ├── Converter/                  # Conversion components
│   │   ├── ToolResolver.h/m        # Tool validation and resolution
│   │   ├── PackageExtractor.h/m    # .deb extraction
│   │   ├── PackageRestructurer.h/m # Layout conversion
│   │   ├── BinaryPatcher.h/m       # Binary and file patching
│   │   └── PackageRebuilder.h/m    # .deb rebuilding
│   ├── DependencyMapper/           # Dependency management
│   │   ├── DependencyMapper.h/m    # Main mapper
│   │   ├── DependencyParser.h/m    # Dependency parsing
│   │   ├── DependencyTranslator.h/m # Package name translation
│   │   ├── DependencyValidator.h/m  # Validation logic
│   │   └── PackageMappingDatabase.h/m # Package mappings
│   └── Utilities/                  # Helper utilities
│       └── TaskHelper.h/m          # Process execution
├── tools/                          # Bundled tools (optional)
├── Makefile                        # Theos build configuration
├── control                         # Package metadata
└── entitlements.plist             # Universal entitlements
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Author

**Dell**
- GitHub: [@MynameisDell](https://github.com/MynameisDell)
- Email: tranthikimchi2601@gmail.com

## Acknowledgments

- Theos development framework
- iOS jailbreak community
- dpkg-deb and related tools maintainers
- All contributors and testers

## Support

- **Issues**: [GitHub Issues](https://github.com/MynameisDell/convert/issues)
- **Discussions**: [GitHub Discussions](https://github.com/MynameisDell/convert/discussions)
- **Reddit**: r/jailbreak

---

<div align="center">

**Made with ❤️ by Dell**

⭐ If this project is useful, give it a star! ⭐

</div>
