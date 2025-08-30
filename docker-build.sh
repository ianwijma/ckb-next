#!/bin/bash

# Docker build script for ckb-next on Ubuntu 22.04
# This script builds ckb-next in a Docker container and extracts the packages

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Default values
IMAGE_NAME="ckb-next-ubuntu22"
CONTAINER_NAME="ckb-next-build"
BUILD_TYPE="Release"
PARALLEL_JOBS=$(nproc)

# Print usage
usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -h, --help           Show this help message"
    echo "  -t, --build-type     Build type (Debug|Release) [default: Release]"
    echo "  -j, --jobs           Number of parallel build jobs [default: $(nproc)]"
    echo "  -i, --image-name     Docker image name [default: ckb-next-ubuntu22]"
    echo "  -c, --container-name Container name [default: ckb-next-build]"
    echo "  --no-extract         Don't extract packages from container"
    echo "  --clean              Remove existing container and image before building"
    echo ""
    echo "Examples:"
    echo "  $0                            # Build with default settings"
    echo "  $0 -t Debug                   # Build debug version"
    echo "  $0 -j 4                       # Use 4 parallel jobs"
    echo "  $0 --clean                    # Clean build (remove existing container/image)"
}

# Parse command line arguments
EXTRACT_PACKAGES=true
CLEAN_BUILD=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            usage
            exit 0
            ;;
        -t|--build-type)
            BUILD_TYPE="$2"
            shift 2
            ;;
        -j|--jobs)
            PARALLEL_JOBS="$2"
            shift 2
            ;;
        -i|--image-name)
            IMAGE_NAME="$2"
            shift 2
            ;;
        -c|--container-name)
            CONTAINER_NAME="$2"
            shift 2
            ;;
        --no-extract)
            EXTRACT_PACKAGES=false
            shift
            ;;
        --clean)
            CLEAN_BUILD=true
            shift
            ;;
        *)
            echo -e "${RED}Error: Unknown option $1${NC}"
            usage
            exit 1
            ;;
    esac
done

# Validate build type
if [[ "$BUILD_TYPE" != "Debug" && "$BUILD_TYPE" != "Release" ]]; then
    echo -e "${RED}Error: Build type must be 'Debug' or 'Release'${NC}"
    exit 1
fi

# Check if Docker is available
if ! command -v docker &> /dev/null; then
    echo -e "${RED}Error: Docker is not installed or not in PATH${NC}"
    exit 1
fi

# Check if we're in the right directory
if [[ ! -f "CMakeLists.txt" || ! -f "Dockerfile" ]]; then
    echo -e "${RED}Error: Please run this script from the ckb-next root directory${NC}"
    exit 1
fi

echo -e "${BLUE}ckb-next Docker Build Script${NC}"
echo -e "${BLUE}============================${NC}"
echo "Build type: $BUILD_TYPE"
echo "Parallel jobs: $PARALLEL_JOBS"
echo "Docker image: $IMAGE_NAME"
echo "Container name: $CONTAINER_NAME"
echo ""

# Clean up if requested
if [[ "$CLEAN_BUILD" == "true" ]]; then
    echo -e "${YELLOW}Cleaning up existing container and image...${NC}"
    docker rm -f "$CONTAINER_NAME" 2>/dev/null || true
    docker rmi -f "$IMAGE_NAME" 2>/dev/null || true
    echo ""
fi

# Build Docker image
echo -e "${BLUE}Building Docker image...${NC}"
docker build \
    --build-arg BUILD_TYPE="$BUILD_TYPE" \
    --build-arg BUILD_PARALLEL_LEVEL="$PARALLEL_JOBS" \
    -t "$IMAGE_NAME" \
    .

if [[ $? -ne 0 ]]; then
    echo -e "${RED}Error: Docker build failed${NC}"
    exit 1
fi

echo -e "${GREEN}Docker image built successfully!${NC}"

# Extract packages if requested
if [[ "$EXTRACT_PACKAGES" == "true" ]]; then
    echo -e "${BLUE}Extracting packages...${NC}"
    
    # Create output directory
    mkdir -p "./dist"
    
    # Create a temporary container to copy files from
    TEMP_CONTAINER=$(docker create "$IMAGE_NAME")
    
    # Copy packages from container
    echo "Copying packages to ./dist/"
    docker cp "$TEMP_CONTAINER:/output/" "./dist/" 2>/dev/null || {
        echo -e "${YELLOW}Warning: No packages found in /output, trying /ckb-next/build/${NC}"
        docker cp "$TEMP_CONTAINER:/ckb-next/build/" "./dist/" 2>/dev/null || {
            echo -e "${YELLOW}Warning: Could not extract packages${NC}"
        }
    }
    
    # Clean up temporary container
    docker rm "$TEMP_CONTAINER" >/dev/null 2>&1
    
    # List extracted files
    if [[ -d "./dist" ]]; then
        echo -e "${GREEN}Packages extracted to ./dist/${NC}"
        find ./dist -name "*.deb" -o -name "*.tar.gz" | head -10
    fi
fi

echo ""
echo -e "${GREEN}Build completed successfully!${NC}"
echo ""
echo "To run the container interactively:"
echo "  docker run -it --rm $IMAGE_NAME"
echo ""
echo "To extract files manually:"
echo "  docker run --rm -v \$(pwd)/dist:/host_dist $IMAGE_NAME cp -r /output/* /host_dist/"
