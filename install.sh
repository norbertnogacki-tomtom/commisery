#!/bin/bash

# install.sh - Build and install commisery globally using pipx
# This script builds the newest commisery from source and installs it globally using pipx

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Check if we're in the correct directory
if [ ! -f "setup.py" ] || [ ! -d "commisery" ]; then
    print_error "This script must be run from the commisery project root directory"
    print_error "Expected to find setup.py and commisery/ directory"
    exit 1
fi

print_info "Building and installing commisery..."
print_info "Note: If you have an active virtual environment, it may affect PATH precedence"
echo

# Check if pipx is installed
if ! command -v pipx &> /dev/null; then
    print_error "pipx is not installed. Please install it first:"
    echo "  brew install pipx"
    echo "  or"
    echo "  pip install --user pipx"
    exit 1
fi

print_success "Found pipx: $(which pipx)"

# Check if Python virtual environment exists, create if not
if [ ! -d ".venv" ]; then
    print_info "Creating Python virtual environment..."
    python3 -m venv .venv
    print_success "Created virtual environment"
fi

# Activate virtual environment
print_info "Activating virtual environment..."
source .venv/bin/activate

# Install build dependencies
print_info "Installing build dependencies..."
pip install --upgrade pip setuptools wheel setuptools_scm setuptools_scm_git_archive

# Clean previous build artifacts
print_info "Cleaning previous build artifacts..."
rm -rf dist/ build/ *.egg-info/
print_success "Cleaned build artifacts"

# Build the package
print_info "Building commisery package..."
python setup.py sdist bdist_wheel

# Check if build was successful
if [ ! -d "dist" ] || [ -z "$(ls -A dist/*.whl 2>/dev/null)" ]; then
    print_error "Build failed - no wheel file found in dist/"
    exit 1
fi

# Get the wheel file name
WHEEL_FILE=$(ls dist/*.whl | head -n1)
if [ -z "$WHEEL_FILE" ]; then
    print_error "No wheel file found in dist/"
    exit 1
fi

print_success "Built package: $(basename "$WHEEL_FILE")"

# Deactivate virtual environment before using pipx to avoid PATH conflicts
print_info "Deactivating virtual environment for clean pipx installation..."
deactivate 2>/dev/null || true

# Ensure clean installation by removing any existing pipx installation
print_info "Ensuring clean pipx installation..."
pipx uninstall commisery 2>/dev/null || true

# Install with pipx
print_info "Installing commisery globally using pipx..."
pipx install "$WHEEL_FILE"

# Verify installation
print_info "Verifying installation..."

if command -v commisery &> /dev/null; then
    COMMISERY_PATH=$(command -v commisery)
    print_success "commisery installed successfully at: $COMMISERY_PATH"
    
    # Verify it's the pipx installation, not the venv one
    if [[ "$COMMISERY_PATH" == *".local/bin/commisery"* ]]; then
        print_success "✅ Using pipx installation (isolated environment)"
    else
        print_warning "⚠️  Command found but not using pipx installation at ~/.local/bin/"
        print_info "Found at: $COMMISERY_PATH"
    fi
    
    # Show available commands
    print_info "Available commands:"
    echo "  • commisery - Main command"
    echo "  • cm - Short alias"
    echo "  • commisery-verify-msg - Git hook for message verification"
    echo "  • commisery-verify-github-pullrequest - GitHub PR verification"
    
    print_info "Testing installation..."
    if /Users/nogacki/.local/bin/commisery --help > /dev/null 2>&1; then
        print_success "Installation test passed!"
    else
        print_warning "Installation completed but command test failed"
    fi
else
    print_error "Installation failed - commisery command not found"
    print_info "You may need to add ~/.local/bin to your PATH"
    exit 1
fi

echo
print_success "🎉 Commisery has been built and installed successfully!"
print_info "You can now use 'commisery' or 'cm' from anywhere on your system"

# Show pipx info
echo
print_info "To manage this installation in the future:"
echo "  • pipx list                    - Show installed packages"
echo "  • pipx upgrade commisery       - Upgrade to newer version"
echo "  • pipx uninstall commisery     - Remove installation"
echo "  • pipx reinstall commisery     - Reinstall package"
