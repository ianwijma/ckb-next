#!/bin/bash

# Quick build script for ckb-next
# Builds the project in Docker and extracts the .deb package

set -e

echo "🚀 Building ckb-next for Ubuntu 22.04..."

# Build the Docker image
echo "📦 Building Docker image..."
docker build -t ckb-next-build .

# Extract the package
echo "📤 Extracting package..."
rm -rf ./package
mkdir -p ./package
docker run --rm --user $(id -u):$(id -g) -v $(pwd)/package:/host ckb-next-build cp /output/ckb-next.deb /host/
chmod +x ./package/ckb-next.deb

# Show results
if [ -f "./package/ckb-next.deb" ]; then
    echo "✅ Build successful!"
    echo "📍 Package location: $(pwd)/package/ckb-next.deb"
    echo "📊 Package size: $(du -h ./package/ckb-next.deb | cut -f1)"
    echo ""
    echo "To install:"
    echo "  sudo dpkg -i ./package/ckb-next.deb"
    echo "  sudo apt-get install -f  # if there are dependency issues"
else
    echo "❌ Build failed - no package found"
    exit 1
fi
