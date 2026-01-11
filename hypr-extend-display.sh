#!/bin/bash

#===============================================================================
#
#   Hyprland Extended Display via USB Tethering
#   
#   Description: Use your phone/tablet as an extended display in Hyprland
#                using USB tethering and VNC streaming
#
#   Author: vagishvedansh
#   License: MIT
#   Repository: https://github.com/vagishvedansh/hypr-extend-display
#
#===============================================================================

set -e

# ============================= CONFIGURATION ==================================

# Default virtual display resolution (can be overridden with flags)
DEFAULT_WIDTH=1920
DEFAULT_HEIGHT=1080
DEFAULT_REFRESH=60
DEFAULT_SCALE=1

# VNC server settings
VNC_PORT=5900
VNC_PASSWORD=""  # Leave empty for no password

# USB tethering interface (usually usb0 or rndis0)
USB_INTERFACE=""

# Virtual output name
VIRTUAL_OUTPUT="HEADLESS-1"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# ============================= LOGGING ========================================

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# ============================= HELPER FUNCTIONS ===============================

show_banner() {
    echo -e "${CYAN}"
    cat << "EOF"
╔═══════════════════════════════════════════════════════════════════════════╗
║                                                                           ║
║   ██╗  ██╗██╗   ██╗██████╗ ██████╗     ███████╗██╗  ██╗████████╗          ║
║   ██║  ██║╚██╗ ██╔╝██╔══██╗██╔══██╗    ██╔════╝╚██╗██╔╝╚══██╔══╝          ║
║   ███████║ ╚████╔╝ ██████╔╝██████╔╝    █████╗   ╚███╔╝    ██║             ║
║   ██╔══██║  ╚██╔╝  ██╔═══╝ ██╔══██╗    ██╔══╝   ██╔██╗    ██║             ║
║   ██║  ██║   ██║   ██║     ██║  ██║    ███████╗██╔╝ ██╗   ██║             ║
║   ╚═╝  ╚═╝   ╚═╝   ╚═╝     ╚═╝  ╚═╝    ╚══════╝╚═╝  ╚═╝   ╚═╝             ║
║                                                                           ║
║           Extended Display for Hyprland via USB Tethering                 ║
║                                                                           ║
╚═══════════════════════════════════════════════════════════════════════════╝
EOF
    echo -e "${NC}"
}

show_help() {
    show_banner
    echo "Usage: $0 [COMMAND] [OPTIONS]"
    echo ""
    echo "Commands:"
    echo "  start       Start the extended display (default)"
    echo "  stop        Stop and clean up the extended display"
    echo "  status      Show current status"
    echo "  list        List available displays and interfaces"
    echo ""
    echo "Options:"
    echo "  -w, --width WIDTH       Set display width (default: $DEFAULT_WIDTH)"
    echo "  -h, --height HEIGHT     Set display height (default: $DEFAULT_HEIGHT)"
    echo "  -r, --refresh RATE      Set refresh rate (default: $DEFAULT_REFRESH)"
    echo "  -s, --scale SCALE       Set display scale (default: $DEFAULT_SCALE)"
    echo "  -i, --interface IFACE   Specify USB interface (auto-detected if not set)"
    echo "  -p, --port PORT         VNC port (default: $VNC_PORT)"
    echo "  --password PASS         Set VNC password (optional)"
    echo "  --position POS          Position relative to main display (left/right/above/below)"
    echo "  --help                  Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 start                           # Start with default settings"
    echo "  $0 start -w 1280 -h 720            # Start with custom resolution"
    echo "  $0 start --position right          # Position display on the right"
    echo "  $0 stop                            # Stop extended display"
    echo ""
    echo "Common Resolutions:"
    echo "  Phone:   1080x2340, 1080x2400, 1440x3200"
    echo "  Tablet:  1920x1200, 2560x1600, 2800x1752"
    echo ""
}

# ============================= DEPENDENCY CHECK ===============================

check_dependencies() {
    log_info "Checking dependencies..."
    
    local missing_deps=()
    
    # Required dependencies
    local deps=("hyprctl" "wayvnc" "wlr-randr" "ip" "awk" "grep")
    
    for dep in "${deps[@]}"; do
        if ! command -v "$dep" &> /dev/null; then
            missing_deps+=("$dep")
        fi
    done
    
    if [ ${#missing_deps[@]} -ne 0 ]; then
        log_error "Missing dependencies: ${missing_deps[*]}"
        echo ""
        echo "Install missing dependencies:"
        echo ""
        echo "  Arch Linux:"
        echo "    sudo pacman -S wayvnc wlr-randr iproute2"
        echo ""
        echo "  Fedora:"
        echo "    sudo dnf install wayvnc wlr-randr iproute"
        echo ""
        echo "  Ubuntu/Debian (with Hyprland):"
        echo "    sudo apt install wayvnc wlr-randr iproute2"
        echo ""
        exit 1
    fi
    
    log_success "All dependencies are installed"
}

check_hyprland() {
    if [ -z "$HYPRLAND_INSTANCE_SIGNATURE" ]; then
        log_error "Hyprland is not running or HYPRLAND_INSTANCE_SIGNATURE is not set"
        exit 1
    fi
    log_success "Hyprland session detected"
}

# ============================= USB INTERFACE ==================================

detect_usb_interface() {
    log_info "Detecting USB tethering interface..."
    
    # Common USB tethering interface names
    local interfaces=("usb0" "rndis0" "enp0s20f0u1" "enp*u*")
    
    for pattern in "${interfaces[@]}"; do
        for iface in /sys/class/net/$pattern; do
            if [ -e "$iface" ]; then
                local name=$(basename "$iface")
                # Check if it's a USB device
                if ip link show "$name" &>/dev/null; then
                    # Verify it has an IP address
                    if ip addr show "$name" | grep -q "inet "; then
                        USB_INTERFACE="$name"
                        log_success "Found USB interface: $USB_INTERFACE"
                        return 0
                    fi
                fi
            fi
        done
    done
    
    # Try to find any interface that looks like USB tethering
    for iface in $(ip -o link show | awk -F': ' '{print $2}' | grep -E '^(usb|rndis|enp.*u)'); do
        if ip addr show "$iface" 2>/dev/null | grep -q "inet "; then
            USB_INTERFACE="$iface"
            log_success "Found USB interface: $USB_INTERFACE"
            return 0
        fi
    done
    
    log_error "No USB tethering interface found"
    echo ""
    echo "Please ensure:"
    echo "  1. USB tethering is enabled on your phone/tablet"
    echo "  2. The device is connected via USB"
    echo "  3. Your system recognizes the USB network interface"
    echo ""
    echo "Run 'ip addr' to see available interfaces"
    exit 1
}

get_host_ip() {
    local ip=$(ip -4 addr show "$USB_INTERFACE" | grep -oP '(?<=inet\s)\d+(\.\d+){3}')
    if [ -z "$ip" ]; then
        log_error "Could not get IP address for interface $USB_INTERFACE"
        exit 1
    fi
    echo "$ip"
}

# ============================= VIRTUAL DISPLAY ================================

create_virtual_output() {
    local width=$1
    local height=$2
    local refresh=$3
    
    log_info "Creating virtual output: ${width}x${height}@${refresh}Hz"
    
    # Create headless output in Hyprland
    hyprctl output create headless
    
    # Wait for the output to be created
    sleep 1
    
    # Find the new headless output
    VIRTUAL_OUTPUT=$(hyprctl monitors -j | grep -o '"name": "HEADLESS-[0-9]*"' | tail -1 | cut -d'"' -f4)
    
    if [ -z "$VIRTUAL_OUTPUT" ]; then
        log_error "Failed to create virtual output"
        exit 1
    fi
    
    log_success "Created virtual output: $VIRTUAL_OUTPUT"
    
    # Set the resolution using hyprctl
    hyprctl keyword monitor "$VIRTUAL_OUTPUT,${width}x${height}@${refresh},auto,$DEFAULT_SCALE"
    
    log_success "Configured resolution: ${width}x${height}@${refresh}Hz"
}

position_virtual_output() {
    local position=$1
    local main_monitor
    
    # Get the primary monitor
    main_monitor=$(hyprctl monitors -j | grep -o '"name": "[^"]*"' | head -1 | cut -d'"' -f4)
    
    if [ -z "$main_monitor" ] || [ "$main_monitor" = "$VIRTUAL_OUTPUT" ]; then
        main_monitor=$(hyprctl monitors -j | grep -o '"name": "[^"]*"' | grep -v "$VIRTUAL_OUTPUT" | head -1 | cut -d'"' -f4)
    fi
    
    if [ -z "$main_monitor" ]; then
        log_warning "Could not find main monitor for positioning"
        return
    fi
    
    # Get main monitor dimensions
    local main_width main_height main_x main_y
    read main_width main_height main_x main_y <<< $(hyprctl monitors -j | python3 -c "
import json, sys
data = json.load(sys.stdin)
for m in data:
    if m['name'] == '$main_monitor':
        print(m['width'], m['height'], m['x'], m['y'])
        break
" 2>/dev/null || echo "1920 1080 0 0")
    
    local pos_x=0
    local pos_y=0
    
    case $position in
        left)
            pos_x=$((main_x - DEFAULT_WIDTH))
            pos_y=$main_y
            ;;
        right)
            pos_x=$((main_x + main_width))
            pos_y=$main_y
            ;;
        above|top)
            pos_x=$main_x
            pos_y=$((main_y - DEFAULT_HEIGHT))
            ;;
        below|bottom)
            pos_x=$main_x
            pos_y=$((main_y + main_height))
            ;;
        *)
            log_warning "Unknown position: $position. Using 'right' as default"
            pos_x=$((main_x + main_width))
            pos_y=$main_y
            ;;
    esac
    
    hyprctl keyword monitor "$VIRTUAL_OUTPUT,${DEFAULT_WIDTH}x${DEFAULT_HEIGHT}@${DEFAULT_REFRESH},${pos_x}x${pos_y},$DEFAULT_SCALE"
    log_success "Positioned $VIRTUAL_OUTPUT at ${pos_x}x${pos_y} ($position of $main_monitor)"
}

remove_virtual_output() {
    log_info "Removing virtual outputs..."
    
    # Find all headless outputs
    local outputs=$(hyprctl monitors -j | grep -o '"name": "HEADLESS-[0-9]*"' | cut -d'"' -f4)
    
    for output in $outputs; do
        log_info "Removing $output"
        hyprctl output remove "$output"
    done
    
    log_success "Virtual outputs removed"
}

# ============================= VNC SERVER =====================================

start_vnc_server() {
    local host_ip=$1
    
    log_info "Starting VNC server..."
    
    # Kill any existing wayvnc instances
    pkill wayvnc 2>/dev/null || true
    sleep 1
    
    # Build wayvnc command
    local vnc_cmd="wayvnc"
    vnc_cmd+=" --output=$VIRTUAL_OUTPUT"
    vnc_cmd+=" --max-fps=$DEFAULT_REFRESH"
    
    if [ -n "$VNC_PASSWORD" ]; then
        vnc_cmd+=" --password=$VNC_PASSWORD"
    fi
    
    # Bind to the USB interface IP
    vnc_cmd+=" $host_ip $VNC_PORT"
    
    log_info "VNC Command: $vnc_cmd"
    
    # Start wayvnc in background
    nohup $vnc_cmd > /tmp/wayvnc.log 2>&1 &
    local vnc_pid=$!
    
    sleep 2
    
    # Verify it started
    if kill -0 $vnc_pid 2>/dev/null; then
        echo $vnc_pid > /tmp/hypr-extend-display.pid
        log_success "VNC server started (PID: $vnc_pid)"
        return 0
    else
        log_error "VNC server failed to start"
        cat /tmp/wayvnc.log
        return 1
    fi
}

stop_vnc_server() {
    log_info "Stopping VNC server..."
    
    if [ -f /tmp/hypr-extend-display.pid ]; then
        local pid=$(cat /tmp/hypr-extend-display.pid)
        if kill -0 $pid 2>/dev/null; then
            kill $pid
            log_success "VNC server stopped (PID: $pid)"
        fi
        rm -f /tmp/hypr-extend-display.pid
    fi
    
    # Also kill any remaining wayvnc processes
    pkill wayvnc 2>/dev/null || true
}

# ============================= STATUS =========================================

show_status() {
    show_banner
    
    echo -e "${CYAN}=== System Status ===${NC}"
    echo ""
    
    # Hyprland status
    if [ -n "$HYPRLAND_INSTANCE_SIGNATURE" ]; then
        echo -e "Hyprland: ${GREEN}Running${NC}"
    else
        echo -e "Hyprland: ${RED}Not Running${NC}"
    fi
    
    # USB interface
    if [ -n "$USB_INTERFACE" ]; then
        local ip=$(get_host_ip 2>/dev/null || echo "N/A")
        echo -e "USB Interface: ${GREEN}$USB_INTERFACE${NC} (IP: $ip)"
    else
        detect_usb_interface 2>/dev/null || echo -e "USB Interface: ${RED}Not Found${NC}"
    fi
    
    # Virtual outputs
    echo ""
    echo -e "${CYAN}=== Monitors ===${NC}"
    hyprctl monitors
    
    # VNC status
    echo ""
    echo -e "${CYAN}=== VNC Status ===${NC}"
    if pgrep wayvnc > /dev/null; then
        local pid=$(pgrep wayvnc | head -1)
        echo -e "WayVNC: ${GREEN}Running${NC} (PID: $pid)"
        if [ -f /tmp/hypr-extend-display.pid ]; then
            echo "Connect to: $(get_host_ip 2>/dev/null || echo 'N/A'):$VNC_PORT"
        fi
    else
        echo -e "WayVNC: ${YELLOW}Not Running${NC}"
    fi
    echo ""
}

list_displays() {
    echo -e "${CYAN}=== Current Monitors ===${NC}"
    hyprctl monitors
    
    echo ""
    echo -e "${CYAN}=== Network Interfaces ===${NC}"
    ip -br addr show
    
    echo ""
    echo -e "${CYAN}=== USB Interfaces ===${NC}"
    for iface in $(ip -o link show | awk -F': ' '{print $2}'); do
        if [[ "$iface" =~ ^(usb|rndis|enp.*u) ]]; then
            echo -e "  ${GREEN}$iface${NC} (likely USB tethering)"
            ip addr show "$iface" 2>/dev/null | grep "inet " | awk '{print "    IP: " $2}'
        fi
    done
}

# ============================= MAIN FUNCTIONS =================================

cmd_start() {
    show_banner
    
    check_hyprland
    check_dependencies
    
    # Detect USB interface if not specified
    if [ -z "$USB_INTERFACE" ]; then
        detect_usb_interface
    fi
    
    local host_ip=$(get_host_ip)
    log_info "Host IP: $host_ip"
    
    # Create virtual output
    create_virtual_output $DEFAULT_WIDTH $DEFAULT_HEIGHT $DEFAULT_REFRESH
    
    # Position if specified
    if [ -n "$POSITION" ]; then
        position_virtual_output "$POSITION"
    fi
    
    # Start VNC server
    start_vnc_server "$host_ip"
    
    echo ""
    echo -e "${GREEN}╔═══════════════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║                        Extended Display Ready!                            ║${NC}"
    echo -e "${GREEN}╚═══════════════════════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "  ${CYAN}Resolution:${NC} ${DEFAULT_WIDTH}x${DEFAULT_HEIGHT}@${DEFAULT_REFRESH}Hz"
    echo -e "  ${CYAN}VNC Server:${NC} $host_ip:$VNC_PORT"
    echo -e "  ${CYAN}Virtual Display:${NC} $VIRTUAL_OUTPUT"
    echo ""
    echo -e "  ${YELLOW}On your phone/tablet:${NC}"
    echo -e "    1. Install a VNC viewer app (e.g., bVNC, RealVNC, TigerVNC)"
    echo -e "    2. Connect to: ${GREEN}$host_ip:$VNC_PORT${NC}"
    if [ -n "$VNC_PASSWORD" ]; then
        echo -e "    3. Enter password when prompted"
    fi
    echo ""
    echo -e "  ${YELLOW}To stop:${NC} $0 stop"
    echo ""
}

cmd_stop() {
    show_banner
    
    log_info "Stopping extended display..."
    
    stop_vnc_server
    remove_virtual_output
    
    log_success "Extended display stopped"
}

# ============================= ARGUMENT PARSING ===============================

COMMAND="start"
POSITION=""

parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            start|stop|status|list)
                COMMAND="$1"
                shift
                ;;
            -w|--width)
                DEFAULT_WIDTH="$2"
                shift 2
                ;;
            -h|--height)
                DEFAULT_HEIGHT="$2"
                shift 2
                ;;
            -r|--refresh)
                DEFAULT_REFRESH="$2"
                shift 2
                ;;
            -s|--scale)
                DEFAULT_SCALE="$2"
                shift 2
                ;;
            -i|--interface)
                USB_INTERFACE="$2"
                shift 2
                ;;
            -p|--port)
                VNC_PORT="$2"
                shift 2
                ;;
            --password)
                VNC_PASSWORD="$2"
                shift 2
                ;;
            --position)
                POSITION="$2"
                shift 2
                ;;
            --help)
                show_help
                exit 0
                ;;
            *)
                log_error "Unknown option: $1"
                show_help
                exit 1
                ;;
        esac
    done
}

# ============================= ENTRY POINT ====================================

main() {
    parse_args "$@"
    
    case $COMMAND in
        start)
            cmd_start
            ;;
        stop)
            cmd_stop
            ;;
        status)
            show_status
            ;;
        list)
            list_displays
            ;;
        *)
            log_error "Unknown command: $COMMAND"
            show_help
            exit 1
            ;;
    esac
}

main "$@"
