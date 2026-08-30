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
    TMP_FILE=$(mktemp)

    echo -e "${BOLD}Where do you want to install?${NC}"
    echo "1) System-wide (/usr/local/bin) [Requires sudo]"
    echo "2) Current User only (~/.local/bin) [No sudo]"
    read -p "Select an option [1-2]: " path_choice < /dev/tty
    
    if [ "$path_choice" == "2" ]; then
        DEST_DIR="$HOME/.local/bin"
        REQUIRE_SUDO=false
    else
        DEST_DIR="/usr/local/bin"
        REQUIRE_SUDO=true
        if [ "$path_choice" != "1" ]; then
            warn "Invalid choice. Defaulting to System-wide."
        fi
    fi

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

    # Create directory if it doesn't exist
    if [ ! -d "$DEST_DIR" ]; then
        info "Creating $DEST_DIR..."
        if [ "$REQUIRE_SUDO" = true ]; then
            sudo mkdir -p "$DEST_DIR"
        else
            mkdir -p "$DEST_DIR"
        fi
    fi

    info "Installing to $DEST_DIR/xbypasser..."
    if [ "$REQUIRE_SUDO" = true ]; then
        if [ -w "$DEST_DIR" ]; then
            mv "$TMP_FILE" "$DEST_DIR/xbypasser"
        else
            warn "Administrator privileges required to write to $DEST_DIR"
            sudo mv "$TMP_FILE" "$DEST_DIR/xbypasser"
            sudo chmod +x "$DEST_DIR/xbypasser"
        fi
    else
        mv "$TMP_FILE" "$DEST_DIR/xbypasser"
        
        # Check if ~/.local/bin is in PATH, if not, add it to shell profiles
        case ":$PATH:" in
            *":$DEST_DIR:"*)
                # Already in PATH
                ;;
            *)
                warn "$DEST_DIR is not in your PATH."
                info "Adding $DEST_DIR to your shell configuration..."
                
                # Add to .zshrc (default on macOS)
                if [ -f "$HOME/.zshrc" ]; then
                    echo '' >> "$HOME/.zshrc"
                    echo '# Add ~/.local/bin to PATH' >> "$HOME/.zshrc"
                    echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.zshrc"
                fi
                
                # Add to .bash_profile (just in case they use bash)
                if [ -f "$HOME/.bash_profile" ]; then
                    echo '' >> "$HOME/.bash_profile"
                    echo '# Add ~/.local/bin to PATH' >> "$HOME/.bash_profile"
                    echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bash_profile"
                fi
                
                # Export for current session
                export PATH="$DEST_DIR:$PATH"
                success "PATH updated. (You may need to restart your terminal or run 'source ~/.zshrc' for it to take effect everywhere)."
                ;;
        esac
    fi

    success "xbypasser has been installed successfully!"
    echo -e "${BOLD}\nUsage:${NC} xbypasser <app> -c <app>   OR   xbypasser <app> -b <bundleid>\n"
}

# Uninstall logic
uninstall_xbypasser() {
    info "Searching for existing installations..."
    FOUND=false
    
    # Check system-wide
    if [ -f "/usr/local/bin/xbypasser" ]; then
        info "Found installation in /usr/local/bin. Removing..."
        if [ -w "/usr/local/bin" ]; then
            rm -f "/usr/local/bin/xbypasser"
        else
            sudo rm -f "/usr/local/bin/xbypasser"
        fi
        success "Removed from /usr/local/bin."
        FOUND=true
    fi
    
    # Check user local
    if [ -f "$HOME/.local/bin/xbypasser" ]; then
        info "Found installation in $HOME/.local/bin. Removing..."
        rm -f "$HOME/.local/bin/xbypasser"
        success "Removed from $HOME/.local/bin."
        FOUND=true
    fi
    
    if [ "$FOUND" = false ]; then
        warn "xbypasser is not installed in /usr/local/bin or ~/.local/bin."
    else
        echo -e "${BOLD}Uninstallation complete.${NC}"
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
