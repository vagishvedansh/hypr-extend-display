#!/bin/bash

#===============================================================================
#   Installation script for Hypr-Extend-Display
#===============================================================================

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

echo -e "${CYAN}"
cat << "EOF"
╔═══════════════════════════════════════════════════════════════╗
║          Hypr-Extend-Display Installer                        ║
╚═══════════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"

# Detect package manager
detect_package_manager() {
    if command -v pacman &> /dev/null; then
        echo "pacman"
    elif command -v dnf &> /dev/null; then
        echo "dnf"
    elif command -v apt &> /dev/null; then
        echo "apt"
    elif command -v zypper &> /dev/null; then
        echo "zypper"
    else
        echo "unknown"
    fi
}

# Install dependencies
install_dependencies() {
    local pm=$(detect_package_manager)
    
    echo -e "${BLUE}[INFO]${NC} Detected package manager: $pm"
    echo -e "${BLUE}[INFO]${NC} Installing dependencies..."
    
    case $pm in
        pacman)
            sudo pacman -S --needed wayvnc wlr-randr iproute2
            ;;
        dnf)
            sudo dnf install -y wayvnc wlr-randr iproute
            ;;
        apt)
            sudo apt update
            sudo apt install -y wayvnc wlr-randr iproute2
            ;;
        zypper)
            sudo zypper install -y wayvnc wlr-randr iproute2
            ;;
        *)
            echo -e "${RED}[ERROR]${NC} Unknown package manager. Please install manually:"
            echo "  - wayvnc"
            echo "  - wlr-randr"
            echo "  - iproute2"
            exit 1
            ;;
    esac
    
    echo -e "${GREEN}[SUCCESS]${NC} Dependencies installed"
}

# Install the script
install_script() {
    local script_path="$(dirname "$0")/hypr-extend-display.sh"
    local install_path="/usr/local/bin/hypr-extend-display"
    
    if [ ! -f "$script_path" ]; then
        echo -e "${RED}[ERROR]${NC} hypr-extend-display.sh not found in current directory"
        exit 1
    fi
    
    # Make executable
    chmod +x "$script_path"
    
    # Install system-wide
    echo -e "${BLUE}[INFO]${NC} Installing to $install_path"
    sudo cp "$script_path" "$install_path"
    sudo chmod +x "$install_path"
    
    echo -e "${GREEN}[SUCCESS]${NC} Installed to $install_path"
    echo -e "${GREEN}[SUCCESS]${NC} You can now run 'hypr-extend-display' from anywhere"
}

# Create desktop entry (optional)
create_desktop_entry() {
    local desktop_file="$HOME/.local/share/applications/hypr-extend-display.desktop"
    
    mkdir -p "$(dirname "$desktop_file")"
    
    cat > "$desktop_file" << EOF
[Desktop Entry]
Type=Application
Name=Hypr Extend Display
Comment=Use phone/tablet as extended display
Exec=hypr-extend-display start
Terminal=true
Categories=Utility;System;
Keywords=display;monitor;vnc;phone;tablet;
EOF
    
    echo -e "${GREEN}[SUCCESS]${NC} Desktop entry created"
}

# Main installation
main() {
    echo -e "${YELLOW}This script will:${NC}"
    echo "  1. Install required dependencies (wayvnc, wlr-randr)"
    echo "  2. Install hypr-extend-display to /usr/local/bin"
    echo "  3. Create a desktop entry (optional)"
    echo ""
    
    read -p "Continue? [Y/n] " -n 1 -r
    echo ""
    
    if [[ ! $REPLY =~ ^[Yy]$ ]] && [[ ! -z $REPLY ]]; then
        echo "Installation cancelled"
        exit 0
    fi
    
    # Install dependencies
    install_dependencies
    
    # Install script
    install_script
    
    # Ask about desktop entry
    echo ""
    read -p "Create desktop entry? [y/N] " -n 1 -r
    echo ""
    
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        create_desktop_entry
    fi
    
    echo ""
    echo -e "${GREEN}╔═══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║              Installation Complete!                           ║${NC}"
    echo -e "${GREEN}╚═══════════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "  Usage:"
    echo -e "    ${CYAN}hypr-extend-display start${NC}   - Start extended display"
    echo -e "    ${CYAN}hypr-extend-display stop${NC}    - Stop extended display"
    echo -e "    ${CYAN}hypr-extend-display --help${NC}  - Show help"
    echo ""
}

main "$@"
