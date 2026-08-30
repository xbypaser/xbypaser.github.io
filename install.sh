#!/bin/bash

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
BOLD='\033[1m'
NC='\033[0m' # No Color

# Pretty print helpers
info()  { echo -e "${CYAN}[*]${NC} $1"; }
success(){ echo -e "${GREEN}[+]${NC} $1"; }
warn()   { echo -e "${YELLOW}[!]${NC} $1"; }
error()  { echo -e "${RED}[x]${NC} $1" >&2; }

# Banner
print_banner() {
    echo -e "${MAGENTA}${BOLD}"
    cat <<'EOF'
 ____  ______.                                                   
\   \/  /\_ |__ ___.__.___________    ______ ______ ___________ 
 \     /  | __ <   |  |\____ \__  \  /  ___//  ___// __ \_  __ \
 /     \  | \_\ \___  ||  |_> > __ \_\___ \ \___ \\  ___/|  | \/
/___/\  \ |___  / ____||   __(____  /____  >____  >\___  >__|   
      \_/     \/\/     |__|       \/     \/     \/     \/       
EOF
    echo -e "${NC}"
    echo -e "${BOLD} CFBundleIdentifier Bypasser & Resigner${NC}"
    echo -e "${BLUE}------------------------------------------------${NC}"
}

# Check and install Xcode Command Line Tools
check_xcode_clt() {
    info "Checking for Xcode Command Line Tools..."
    if xcode-select -p >/dev/null 2>&1; then
        success "Xcode Command Line Tools are already installed."
    else
        warn "Xcode Command Line Tools not found."
        info "Prompting for installation. Please click 'Install' in the popup..."
        xcode-select --install >/dev/null 2>&1
        
        info "Waiting for Xcode Command Line Tools to finish installing..."
        info "(If you cancelled the popup, press Ctrl+C and run this script again)"
        
        # Loop until xcode-select is found
        while ! xcode-select -p >/dev/null 2>&1; do
            sleep 3
        done
        success "Xcode Command Line Tools installed successfully!"
    fi
}

# Install logic
install_xbypasser() {
    URL="https://raw.githubusercontent.com/xbypaser/xbypasser/refs/heads/main/main.py"
    DEST_DIR="/usr/local/bin"
    DEST_FILE="$DEST_DIR/xbypasser"
    TMP_FILE=$(mktemp)

    info "Fetching latest xbypasser from GitHub..."
    
    if command -v curl &> /dev/null; then
        curl -fsSL "$URL" -o "$TMP_FILE" || { error "Failed to download using curl."; rm -f "$TMP_FILE"; return 1; }
    elif command -v wget &> /dev/null; then
        wget -qO "$TMP_FILE" "$URL" || { error "Failed to download using wget."; rm -f "$TMP_FILE"; return 1; }
    else
        error "Neither curl nor wget is installed. Please install one and try again."
        rm -f "$TMP_FILE"
        return 1
    fi

    if [ ! -s "$TMP_FILE" ]; then
        error "Downloaded file is empty or missing."
        rm -f "$TMP_FILE"
        return 1
    fi

    info "Making executable..."
    chmod +x "$TMP_FILE"

    if [ ! -d "$DEST_DIR" ]; then
        info "Creating $DEST_DIR..."
        sudo mkdir -p "$DEST_DIR"
    fi

    info "Installing to $DEST_FILE..."
    if [ -w "$DEST_DIR" ]; then
        mv "$TMP_FILE" "$DEST_FILE"
    else
        warn "Administrator privileges required to write to $DEST_DIR"
        sudo mv "$TMP_FILE" "$DEST_FILE"
        sudo chmod +x "$DEST_FILE"
    fi

    success "xbypasser has been installed successfully!"
    echo -e "${BOLD}\nUsage:${NC} xbypasser <app> -c <app>   OR   xbypasser <app> -b <bundleid>\n"
}

# Uninstall logic
uninstall_xbypasser() {
    DEST_FILE="/usr/local/bin/xbypasser"
    
    if [ -f "$DEST_FILE" ]; then
        info "Removing xbypasser..."
        if [ -w "/usr/local/bin" ]; then
            rm -f "$DEST_FILE"
        else
            sudo rm -f "$DEST_FILE"
        fi
        success "xbypasser has been uninstalled successfully."
    else
        warn "xbypasser is not installed in /usr/local/bin."
    fi
}

# Main Menu
main() {
    print_banner
    
    while true; do
        echo -e "${BOLD}What would you like to do?${NC}"
        echo "1) Install / Update xbypasser"
        echo "2) Uninstall xbypasser"
        echo "3) Exit"
        
        # The < /dev/tty is REQUIRED when piping curl into bash
        read -p "Select an option [1-3]: " choice < /dev/tty
        
        case $choice in
            1)
                echo ""
                check_xcode_clt
                echo ""
                install_xbypasser
                exit 0
                ;;
            2)
                echo ""
                uninstall_xbypasser
                exit 0
                ;;
            3)
                echo -e "${BOLD}Goodbye!${NC}"
                exit 0
                ;;
            *)
                warn "Invalid option. Please enter 1, 2, or 3."
                ;;
        esac
    done
}

# Run main function
main
