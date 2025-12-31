{
  description = "CTF Play Environment with all tools pre-installed";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import nixpkgs {
          inherit system;
          config.allowUnfree = true; # For some security tools
        };

        # Build ocrs from source (Rust OCR tool)
        ocrs = pkgs.rustPlatform.buildRustPackage rec {
          pname = "ocrs-cli";
          version = "0.11.0";

          src = pkgs.fetchFromGitHub {
            owner = "robertknight";
            repo = "ocrs";
            rev = "ocrs-cli-v${version}";
            hash = "sha256-bjtUFEjCy8nzJclyXQcRPKAv98Rviw0zIczIrifopHI=";
          };

          cargoHash = "sha256-ZASRy2mom0NAqIXE5heVq8YReftdl/GjLrrmWGoJlzc=";

          nativeBuildInputs = with pkgs; [ pkg-config ];

          buildInputs = with pkgs; [ ];

          # Build only the CLI
          cargoBuildFlags = [ "-p" "ocrs-cli" ];

          meta = {
            description = "Rust library and CLI tool for OCR";
            homepage = "https://github.com/robertknight/ocrs";
          };
        };

        # Build dfir_ntfs from source (NTFS forensics parser)
        dfir-ntfs = pkgs.python3Packages.buildPythonPackage rec {
          pname = "dfir_ntfs";
          version = "1.1.19";
          pyproject = true;

          src = pkgs.fetchFromGitHub {
            owner = "msuhanov";
            repo = "dfir_ntfs";
            rev = version;
            hash = "sha256-iZd8qFLm77Fv8iUAB5M75u9a3SSBHqUEtZ8CPq8g7Ps=";
          };

          build-system = with pkgs.python3Packages; [ setuptools ];

          doCheck = false;

          meta = {
            description = "NTFS/FAT parser for digital forensics & incident response";
            homepage = "https://github.com/msuhanov/dfir_ntfs";
          };
        };

        # Build analyzeMFT from source (MFT parser)
        analyzeMFT = pkgs.python3Packages.buildPythonPackage rec {
          pname = "analyzeMFT";
          version = "3.0.2";
          pyproject = true;

          src = pkgs.fetchFromGitHub {
            owner = "dkovar";
            repo = "analyzeMFT";
            rev = "v${version}";
            hash = "sha256-ijX5RSRTmCGyUe+SLIoyyG2qEl/XNFt8TtAvWxALXPE=";
          };

          build-system = with pkgs.python3Packages; [ setuptools ];

          doCheck = false;

          meta = {
            description = "Analyze the $MFT file from an NTFS filesystem";
            homepage = "https://github.com/dkovar/analyzeMFT";
          };
        };

        # Python environment with CTF libraries
        pythonEnv = pkgs.python3.withPackages (
          ps: with ps; [
            # Web exploitation
            requests
            beautifulsoup4
            pycryptodome

            # Data analysis
            pandas
            # numpy

            # Network analysis
            scapy
            dpkt

            # Forensics
            pillow
            pytesseract
            pyzbar # QR code and barcode reading
            analyzeMFT
            dfir-ntfs

            # Crypto
            gmpy2

            # General utilities
            ipython
            pwntools

            # CLI tools
            click
            pyyaml
          ]
        );

      in
      {
        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [
            # Password cracking tools
            hashcat
            john
            hashid
            cewl
            aircrack-ng
            wordlists # Common wordlists (rockyou.txt, etc.)

            # Forensics & steganography
            binwalk
            steghide
            stegseek
            zsteg
            tesseract
            ocrs # Rust OCR tool
            # easyocr
            unrar
            p7zip
            file
            poppler-utils
            volatility3
            sleuthkit
            exiftool
            foremost
            bulk_extractor
            ntfs3g
            ntfsprogs

            # Hex/Binary viewers
            util-linux # provides hexdump
            vim # provides xxd

            # Data analysis
            sqlite
            cyberchef

            # Network Tasks
            tcpdump
            wireshark
            tshark
            caido
            burpsuite
            nmap
            curl
            netcat-gnu

            # Reverse engineering
            ghidra
            radare2
            patchelf
            hexedit
            gdb
            binutils
            ghex

            # Media analysis
            sonic-visualiser
            zbar
            ffmpeg
            imagemagick
            gifsicle
            audacity

            # Python environment with CTF libraries
            pythonEnv
          ];

          shellHook = ''
            # Add ~/.local to PATH and PYTHONPATH for pip-installed tools
            export PATH="$HOME/.local/bin:$PATH"
            export PYTHONPATH="$HOME/.local/lib/python3.13/site-packages:$PYTHONPATH"

            echo "🚀 CTF Environment Loaded"
            echo ""
            echo "📦 Available tools:"
            echo "  Password: hashcat, john, hashid, wordlists"
            echo "  Forensics: tesseract, binwalk, volatility3, sleuthkit, exiftool, foremost"
            echo "  Steganography: steghide, stegseek, zsteg"
            echo "  Media: ffmpeg, imagemagick, gifsicle, audacity, sonic-visualiser"
            echo "  PDF: pdfinfo, pdfimages (poppler_utils)"
            echo "  Barcodes/QR: zbarimg, pyzbar"
            echo "  Network: wireshark, tshark, tcpdump, nmap"
            echo "  Web: curl, nc"
            echo "  Reversing: ghidra, radare2, gdb, objdump, hexedit, ghex"
            echo "  Python: Full CTF library environment loaded"
            echo ""
            echo "📝 Helper tools available in ./tools/"
            echo "  - ocr-flags.sh: OCR + flag extraction"
            echo "  - clean-hash.sh: Clean john output for hashcat"
            echo "  - fix-nixos-binary.sh: Patch binaries for NixOS compatibility"
            echo ""
            echo "📚 Wordlists (includes: rockyou, seclists, nmap, dirbuster, wfuzz):"
            echo "  List all wordlists:    wordlists"
            echo "  Get base path:         wordlists_path"
            echo ""
            echo "  Usage examples:"
            echo "    hashcat -a 0 -m 0 hash.txt \$(wordlists_path)/rockyou.txt"
            echo "    john --wordlist=\$(wordlists_path)/rockyou.txt hash.txt"
            echo "    ffuf -w \$(wordlists_path)/seclists/Discovery/Web-Content/common.txt -u http://target/FUZZ"
            echo "    gobuster dir -w \$(wordlists_path)/dirbuster/directory-list-2.3-medium.txt -u http://target"
            echo ""
            echo "⚡ Quick checks:"
            hashcat --version | head -1
            echo "Python: $(python --version)"
            echo ""
            echo "Ready to collaborate! 🎯"
          '';
        };
      }
    );
}
