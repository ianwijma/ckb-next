FROM ubuntu:22.04

LABEL maintainer="CKB-Next Development Team"
LABEL description="Docker container for building ckb-next on Ubuntu 22.04"

# Set environment variables to avoid interactive prompts
ENV DEBIAN_FRONTEND=noninteractive
ENV LC_ALL=C

# Set working directory
WORKDIR /ckb-next

# Install dependencies based on .github/actions/dependencies/install/action.yml
# Ubuntu Qt5 build dependencies for Ubuntu 22.04
RUN apt-get update && apt-get install -y \
    # Build tools and core dependencies
    build-essential \
    cmake \
    g++ \
    gcc \
    git \
    dpkg-dev \
    file \
    # Qt5 and UI dependencies
    qtbase5-dev \
    qttools5-dev \
    libqt5x11extras5-dev \
    libdbusmenu-qt5-dev \
    # System libraries
    libudev-dev \
    zlib1g-dev \
    libpulse-dev \
    libquazip5-dev \
    # X11/XCB libraries
    libxcb-ewmh-dev \
    libxcb-screensaver0-dev \
    libxcb1-dev \
    # Clean up to reduce image size
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Copy source code (including .git for version determination)
COPY . /ckb-next

# Create systemd directory for daemon
RUN mkdir -p /run/systemd/system

# Build configuration
ARG BUILD_TYPE=Release
ARG CMAKE_INSTALL_PREFIX=/usr
ARG BUILD_PARALLEL_LEVEL

# Configure and build ckb-next
RUN rm -rf ./build && \
    cmake -S . -B build \
        -DCMAKE_BUILD_TYPE=${BUILD_TYPE} \
        -DFORCE_INIT_SYSTEM=systemd \
        -DCMAKE_INSTALL_PREFIX=${CMAKE_INSTALL_PREFIX} \
        -DSAFE_INSTALL=ON \
        -DSAFE_UNINSTALL=ON \
        -DWERROR=OFF \
        -Dckb-next_VERSION_IS_RELEASE=ON \
        -Dckb-next_VERSION_PATCH_EXTRA="" && \
    export CMAKE_BUILD_PARALLEL_LEVEL=${BUILD_PARALLEL_LEVEL:-$(nproc)} && \
    cmake --build build

# Package using cpack (following the GitHub Actions workflow)
RUN cd build && \
    sed -i 's/set(CPACK_PACKAGE_VERSION_PATCH "2-")/set(CPACK_PACKAGE_VERSION_PATCH "2")/' CPackConfig.cmake && \
    cpack --config CPackConfig.cmake

# Create output directory for easy access to built packages
RUN mkdir -p /output && \
    find build -name "*.deb" -exec cp {} /output/ \; && \
    find build -name "*.tar.gz" -maxdepth 2 -exec cp {} /output/ \;

# Fix the version in the .deb package
RUN cd /output && \
    dpkg-deb --extract ckb-next.deb /tmp/extract && \
    dpkg-deb --control ckb-next.deb /tmp/control && \
    sed -i 's/Version: 0\.6\.2-$/Version: 0.6.2/' /tmp/control/control && \
    mkdir -p /tmp/extract/DEBIAN && \
    cp -r /tmp/control/* /tmp/extract/DEBIAN/ && \
    dpkg-deb --build /tmp/extract ckb-next-fixed.deb && \
    mv ckb-next-fixed.deb ckb-next.deb

# Default command
CMD ["bash"]
