# Docker Build for ckb-next (Ubuntu 22.04)

This directory contains Docker configuration for building ckb-next on Ubuntu 22.04.

## Quick Start

```bash
# Build with default settings (Release mode)
./docker-build.sh

# Build debug version
./docker-build.sh -t Debug

# Build with custom parallel jobs
./docker-build.sh -j 8

# Clean build (removes existing containers/images)
./docker-build.sh --clean
```

## Files

- `Dockerfile` - Multi-stage Docker build for Ubuntu 22.04
- `docker-build.sh` - Convenience script for building and extracting packages
- `.dockerignore` - Optimizes build context by excluding unnecessary files

## Manual Docker Commands

If you prefer to use Docker directly:

```bash
# Build the image
docker build -t ckb-next-ubuntu22 .

# Run interactively
docker run -it --rm ckb-next-ubuntu22

# Extract packages
docker run --rm -v $(pwd)/dist:/host_dist ckb-next-ubuntu22 cp -r /output/* /host_dist/
```

## Dependencies

The Dockerfile automatically installs all required dependencies for Ubuntu 22.04:

### Build Tools
- build-essential
- cmake
- g++, gcc
- git
- dpkg-dev

### Qt5 Libraries
- qtbase5-dev
- qttools5-dev
- libqt5x11extras5-dev
- libdbusmenu-qt5-dev

### System Libraries
- libudev-dev
- zlib1g-dev
- libpulse-dev
- libquazip5-dev
- libxcb-ewmh-dev
- libxcb-screensaver0-dev
- libxcb1-dev

## Build Configuration

The build uses the following CMake configuration:
- `CMAKE_BUILD_TYPE`: Release (or Debug)
- `FORCE_INIT_SYSTEM`: systemd
- `CMAKE_INSTALL_PREFIX`: /usr
- `SAFE_INSTALL`: ON
- `SAFE_UNINSTALL`: ON
- `WERROR`: OFF (to avoid treating warnings as errors)

## Output

Built packages are available in:
- Container path: `/output/`
- Host path: `./dist/` (when using the build script)

The following package types are generated:
- `.deb` files for Debian/Ubuntu installation
- `.tar.gz` files for manual installation

## Troubleshooting

### Build Fails
- Ensure you're in the ckb-next root directory
- Try a clean build: `./docker-build.sh --clean`
- Check Docker daemon is running

### Permission Issues
- Make sure the script is executable: `chmod +x docker-build.sh`
- On SELinux systems, you may need to adjust contexts

### Large Image Size
- The build image includes all development dependencies
- For production use, consider a multi-stage build to reduce final image size
