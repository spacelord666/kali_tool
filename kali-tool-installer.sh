#!/usr/bin/env bash

set -euo pipefail

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'

logo() {
  clear
  cat << "EOF"
╔══════════════════════════════════════════════════════════════╗
║   ██╗  ██╗ █████╗ ██╗     ██╗    ████████╗ ██████╗  ██████╗ ██╗     ║
║   ██║ ██╔╝██╔══██╗██║     ██║    ╚══██╔══╝██╔═══██╗██╔═══██╗██║     ║
║   █████╔╝ ███████║██║     ██║       ██║   ██║   ██║██║   ██║██║     ║
║   ██╔═██╗ ██╔══██║██║     ██║       ██║   ██║   ██║██║   ██║██║     ║
║   ██║  ██╗██║  ██║███████╗██║       ██║   ╚██████╔╝╚██████╔╝███████╗║
║   ╚═╝  ╚═╝╚═╝  ╚═╝╚══════╝╚═╝       ╚═╝    ╚═════╝  ╚═════╝ ╚══════╝║
║                  Kali Linux Tool Installer                          ║
╚══════════════════════════════════════════════════════════════╝
EOF
}

check_root() {
  if [[ $EUID -ne 0 ]]; then
    echo -e "${RED}[!] This script must be run as root.${NC}"
    exit 1
  fi
}

detect_distro() {
  if [[ -f /etc/os-release ]]; then
    . /etc/os-release
    echo "$ID"
  else
    echo "unknown"
  fi
}

add_kali_repo() {
  echo -e "${YELLOW}[*] Adding Kali Linux repository...${NC}"

  local distro; distro=$(detect_distro)
  local keyring_url="https://archive.kali.org/archive-key.asc"
  local keyring_path="/usr/share/keyrings/kali-archive-keyring.gpg"
  local sources_path="/etc/apt/sources.list.d/kali.list"

  echo -e "${CYAN}[*] Downloading Kali GPG key...${NC}"
  curl -fsSL "$keyring_url" | gpg --dearmor -o "$keyring_path" 2>/dev/null || {
    echo -e "${RED}[!] Failed to fetch Kali GPG key. Check internet connection.${NC}"
    return 1
  }
  echo -e "${GREEN}[+] GPG key installed.${NC}"

  echo "deb [signed-by=$keyring_path] https://http.kali.org/kali kali-rolling main non-free contrib" > "$sources_path"
  echo -e "${GREEN}[+] Repository added to $sources_path${NC}"

  cat > /etc/apt/preferences.d/kali.pref << EOF
Package: *
Pin: release o=Kali
Pin-Priority: 100
EOF
  echo -e "${GREEN}[+] APT pinning set (priority 100).${NC}"

  apt update -o Acquire::AllowInsecureRepositories=yes 2>/dev/null || true
  echo -e "${GREEN}[+] Kali repository ready. Use priority 100 to avoid overriding system packages.${NC}"
}

remove_kali_repo() {
  echo -e "${YELLOW}[*] Removing Kali Linux repository...${NC}"
  rm -f /etc/apt/sources.list.d/kali.list /etc/apt/preferences.d/kali.pref /usr/share/keyrings/kali-archive-keyring.gpg
  apt update 2>/dev/null || true
  echo -e "${GREEN}[+] Kali repository removed.${NC}"
}

install_tool() {
  local pkg="$1" name="$2"
  echo -e "${YELLOW}[*] Installing ${name} (${pkg})...${NC}"
  if apt install -y "$pkg" 2>/dev/null; then
    echo -e "${GREEN}[+] ${name} installed successfully.${NC}"
  else
    echo -e "${RED}[!] Failed to install ${name}. Try adding the Kali repo first.${NC}"
  fi
}

show_category() {
  local title="$1"; shift
  local -n items="$1"
  while true; do
    logo
    echo -e "${CYAN}╔══════════════════════════════════════════════════════════════╗${NC}"
    printf "${CYAN}║  ${NC}%-60s${CYAN}║${NC}\n" "$title"
    echo -e "${CYAN}╚══════════════════════════════════════════════════════════════╝${NC}"
    echo ""
    local i=1 keys=()
    for key in "${!items[@]}"; do
      IFS='|' read -r pkg desc <<< "${items[$key]}"
      printf "  ${GREEN}%2d)${NC} %-25s %s\n" $i "$key" "$desc"
      keys+=("$key")
      ((i++))
    done
    echo ""
    echo "  b) Back to main menu"
    echo "  q) Quit"
    echo ""
    read -rp "  Select a tool to install: " choice
    case "$choice" in
      q|Q) echo -e "${GREEN}[+] Goodbye.${NC}"; exit 0 ;;
      b|B) return ;;
      ''|*[!0-9]*) echo -e "${RED}[!] Invalid selection.${NC}"; sleep 1 ;;
      *)
        if (( choice >= 1 && choice <= ${#keys[@]} )); then
          local selected="${keys[$((choice-1))]}"
          IFS='|' read -r pkg desc <<< "${items[$selected]}"
          install_tool "$pkg" "$selected"
          echo ""; read -rp "  Press Enter to continue..."
        else
          echo -e "${RED}[!] Invalid selection.${NC}"; sleep 1
        fi
        ;;
    esac
  done
}

main_menu() {
  while true; do
    logo
    echo ""
    echo -e "  ${GREEN}1)${NC} Information Gathering"
    echo -e "  ${GREEN}2)${NC} Vulnerability Analysis"
    echo -e "  ${GREEN}3)${NC} Web Application Testing"
    echo -e "  ${GREEN}4)${NC} Database Assessment"
    echo -e "  ${GREEN}5)${NC} Password Attacks"
    echo -e "  ${GREEN}6)${NC} Wireless Attacks"
    echo -e "  ${GREEN}7)${NC} Reverse Engineering"
    echo -e "  ${GREEN}8)${NC} Exploitation Tools"
    echo -e "  ${GREEN}9)${NC} Sniffing & Spoofing"
    echo -e "  ${GREEN}10)${NC} Post Exploitation"
    echo -e "  ${GREEN}11)${NC} Forensics"
    echo -e "  ${GREEN}12)${NC} Reporting Tools"
    echo ""
    echo -e "  ${YELLOW}── Repository Management ──${NC}"
    echo -e "  ${GREEN}a)${NC} Add Kali Repository"
    echo -e "  ${GREEN}r)${NC} Remove Kali Repository"
    echo ""
    echo -e "  ${GREEN}q)${NC} Quit"
    echo ""
    read -rp "  Select an option: " choice

    case "$choice" in
      1) show_category "Information Gathering" info_tools ;;
      2) show_category "Vulnerability Analysis" vuln_tools ;;
      3) show_category "Web Application Testing" web_tools ;;
      4) show_category "Database Assessment" db_tools ;;
      5) show_category "Password Attacks" pass_tools ;;
      6) show_category "Wireless Attacks" wireless_tools ;;
      7) show_category "Reverse Engineering" rev_tools ;;
      8) show_category "Exploitation Tools" exploit_tools ;;
      9) show_category "Sniffing & Spoofing" sniff_tools ;;
      10) show_category "Post Exploitation" post_tools ;;
      11) show_category "Forensics" forensics_tools ;;
      12) show_category "Reporting Tools" report_tools ;;
      a|A) add_kali_repo; echo ""; read -rp "  Press Enter to continue..." ;;
      r|R) remove_kali_repo; echo ""; read -rp "  Press Enter to continue..." ;;
      q|Q) echo -e "${GREEN}[+] Goodbye.${NC}"; exit 0 ;;
      *) echo -e "${RED}[!] Invalid option.${NC}"; sleep 1 ;;
    esac
  done
}

# ── Tool Index ──────────────────────────────────────────────────────────

declare -A info_tools=(
  ["Nmap"]="nmap|Port scanning and network discovery"
  ["Masscan"]="masscan|High-speed port scanner"
  ["Netcat"]="netcat-openbsd|Network debugging and exploration"
  ["Tcpdump"]="tcpdump|CLI packet capture and analysis"
  ["Wireshark"]="wireshark|GUI network protocol analyzer"
  ["Recon-ng"]="recon-ng|Web reconnaissance framework"
  ["theHarvester"]="theharvester|Email/subdomain/name OSINT gathering"
  ["Maltego"]="maltego|Link analysis and data mining"
  ["DNSRecon"]="dnsrecon|DNS enumeration and scanning"
  ["Subfinder"]="subfinder|Passive subdomain discovery"
  ["Amass"]="amass|DNS enumeration and network mapping"
  ["Shodan"]="shodan-hq|Shodan CLI for device search"
  ["Whois"]="whois|Domain registration lookup"
  ["Dmitry"]="dmitry|Deepmagic information gathering"
  ["Enum4linux"]="enum4linux|Windows/Samba enumeration"
)

declare -A vuln_tools=(
  ["Nessus"]="nessus|Vulnerability scanner (requires install)"
  ["OpenVAS"]="openvas|Open vulnerability assessment system"
  ["Nikto"]="nikto|Web server vulnerability scanner"
  ["WPScan"]="wpscan|WordPress vulnerability scanner"
  ["SQLMap"]="sqlmap|Automated SQL injection detection"
  ["CVE Search"]="cve-search|Search CVE database"
  ["Vuls"]="vuls|Agentless vulnerability scanner"
  ["Legion"]="legion|Automated security assessment"
  ["NSE Scripts"]="nmap|Nmap NSE vulnerability scripts"
)

declare -A web_tools=(
  ["Burp Suite"]="burpsuite|Web application security testing"
  ["OWASP ZAP"]="zaproxy|Web app proxy and scanner"
  ["Gobuster"]="gobuster|Directory/file/DNS brute forcing"
  ["Dirb"]="dirb|Web content scanner"
  ["Feroxbuster"]="feroxbuster|Fast recursive content discovery"
  ["WhatWeb"]="whatweb|Website fingerprinting"
  ["XSStrike"]="xsstrike|Advanced XSS detection suite"
  ["Commix"]="commix|Command injection exploitation"
  ["JoomScan"]="joomscan|Joomla vulnerability scanner"
  ["Droopescan"]="droopescan|Drupal/Joomla/WordPress scanner"
)

declare -A db_tools=(
  ["SQLMap"]="sqlmap|Automated SQL injection tool"
  ["NoSQLMap"]="nosqlmap|NoSQL injection and exploitation"
  ["jsql"]="jsql-injection|Java-based SQL injection tool"
  ["mdb-tools"]="mdbtools|Microsoft Access file utils"
  ["Oracle Scanner"]="odat|Oracle database attacks"
)

declare -A pass_tools=(
  ["John"]="john|John the Ripper password cracker"
  ["Hashcat"]="hashcat|GPU-accelerated password recovery"
  ["Hydra"]="hydra|Online password brute forcing"
  ["Medusa"]="medusa|Parallel network login brute forcer"
  ["Crunch"]="crunch|Wordlist generator"
  ["CeWL"]="cewl|Custom wordlist from website crawling"
  ["RSMangler"]="rsmangler|Wordlist mutation tool"
  ["HashID"]="hashid|Hash type identifier"
  ["Ncrack"]="ncrack|High-speed network auth cracker"
  ["Patator"]="patator|Multi-purpose brute forcer"
)

declare -A wireless_tools=(
  ["Aircrack-ng"]="aircrack-ng|802.11 WEP/WPA cracking suite"
  ["Reaver"]="reaver|WPS PIN brute force attack"
  ["Bully"]="bully|WPS brute force (alternative)"
  ["Kismet"]="kismet|Wireless network sniffer/detector"
  ["Wifite"]="wifite|Automated wireless attack tool"
  ["Airgeddon"]="airgeddon|Multi-use wireless auditing"
  ["Hcxdumptool"]="hcxdumptool|Capture handshakes/PMKID"
  ["Hcxpcapngtool"]="hcxpcapngtool|Convert captures to hashcat format"
)

declare -A rev_tools=(
  ["Ghidra"]="ghidra|Software reverse engineering framework"
  ["Radare2"]="radare2|Portable reversing framework"
  ["GDB"]="gdb|GNU debugger"
  ["Objdump"]="binutils|Binary analysis from GNU binutils"
  ["Strings"]="binutils|Extract strings from binaries"
  ["Apktool"]="apktool|Android APK decompiler"
  ["JD-GUI"]="jd-gui|Java decompiler GUI"
  ["dnSpy"]="dnspy|.NET debugger and assembly editor"
  ["OllyDbg"]="ollydbg|32-bit user-mode debugger"
  ["x64dbg"]="x64dbg|64-bit Windows debugger"
  ["Unicorn"]="unicorn|CPU emulator framework"
)

declare -A exploit_tools=(
  ["Metasploit"]="metasploit-framework|Exploit development framework"
  ["SearchSploit"]="exploitdb|Exploit-DB offline search"
  ["MSF Venom"]="metasploit-framework|Payload generation (msfvenom)"
  ["BeEF"]="beef-xss|Browser exploitation framework"
  ["Pwnat"]="pwnat|NAT traversal tool"
  ["Shellter"]="shellter|Dynamic shellcode injection"
  ["RouterSploit"]="routersploit|Router exploit framework"
  ["Empire"]="empire|Post-exploitation PowerShell agent"
)

declare -A sniff_tools=(
  ["Wireshark"]="wireshark|GUI packet analyzer"
  ["Tcpdump"]="tcpdump|CLI packet capture"
  ["Bettercap"]="bettercap|MITM framework"
  ["Ettercap"]="ettercap-graphical|MITM attack suite"
  ["Responder"]="responder|LLMNR/NBT-NS/mDNS poisoner"
  ["mitmproxy"]="mitmproxy|Interactive HTTPS proxy"
  ["Dsniff"]="dsniff|Suite of sniffing tools"
  ["Hping3"]="hping3|Network packet crafting and sniffing"
  ["Nmap"]="nmap|Packet crafting and analysis"
)

declare -A post_tools=(
  ["Metasploit"]="metasploit-framework|Post-exploitation framework"
  ["Empire"]="empire|PowerShell post-exploitation"
  ["CrackMapExec"]="crackmapexec|Post-exploitation swiss knife"
  ["Mimikatz"]="mimikatz|Windows credential extraction"
  ["BloodHound"]="bloodhound|AD relationship analyzer"
  ["Impacket"]="impacket-scripts|SMB/MSRPC protocol tools"
  ["PowerSploit"]="powersploit|PowerShell post-exploitation"
  ["Netcat"]="netcat-openbsd|Reverse shell/bind shell"
  ["Socat"]="socat|Multipurpose relay/connector"
)

declare -A forensics_tools=(
  ["Autopsy"]="autopsy|GUI digital forensics platform"
  ["Sleuth Kit"]="sleuthkit|File system forensics CLI tools"
  ["Foremost"]="foremost|File carving utility"
  ["Binwalk"]="binwalk|Firmware analysis and extraction"
  ["Volatility"]="volatility|Memory forensics framework"
  ["Guymager"]="guymager|Disk imaging tool"
  ["Bulk Extractor"]="bulk-extractor|File feature extraction"
  ["Strings"]="binutils|Extract printable strings from files"
  ["Scalpel"]="scalpel|File carving (configuration-based)"
  ["TestDisk"]="testdisk|Partition recovery and undelete"
  ["PhotoRec"]="photorec|File carving and data recovery"
)

declare -A report_tools=(
  ["Dradis"]="dradis|Collaborative reporting framework"
  ["Faraday"]="faraday|Collaborative pentest management"
  ["CherryTree"]="cherrytree|Hierarchical note-taking"
  ["KeepNote"]="keepnote|Note-taking for pentesting"
  ["Pwntools"]="python3-pwntools|CTF/exploit development lib"
  ["MagicTree"]="magictree|Data aggregation and reporting"
  ["Metagoofil"]="metagoofil|Extract metadata from documents"
  ["ExifTool"]="libimage-exiftool-perl|Metadata reading/writing"
)

# ── Entry Point ─────────────────────────────────────────────────────────

check_root
main_menu
