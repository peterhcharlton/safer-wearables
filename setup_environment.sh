#!/bin/bash
# Setup script for SAFER Wearables Dataset analysis environment
# Run this script to set up your environment for working with the examples

echo "Setting up SAFER Wearables Dataset analysis environment..."

# Check if Python 3.9+ is available
python_version=$(python3 --version 2>&1 | grep -oE '[0-9]+\.[0-9]+' | head -1)
required_version="3.9"

if [ "$(printf '%s\n' "$required_version" "$python_version" | sort -V | head -n1)" = "$required_version" ]; then
    echo "✓ Python $python_version detected"
else
    echo "✗ Python 3.9 or higher required. Found: $python_version"
    exit 1
fi

# Create virtual environment
echo "Creating virtual environment..."
python3 -m venv safer-wearables-env
source safer-wearables-env/bin/activate

# Upgrade pip
echo "Upgrading pip..."
pip install --upgrade pip

# Install the package
echo "Installing SAFER Wearables package with dependencies..."
pip install -e ".[analysis]"

echo ""
echo "✓ Setup complete!"
echo ""
echo "To activate the environment in the future, run:"
echo "  source safer-wearables-env/bin/activate"
echo ""
echo "To start working with examples:"
echo "  cd src/safer_wearables/examples"
echo "  jupyter notebook"
echo ""
echo "To deactivate the environment when done:"
echo "  deactivate"