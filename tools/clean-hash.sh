#!/usr/bin/env bash
# Clean john the ripper output for hashcat
# zip2john and pdf2john add metadata that hashcat doesn't like
# Usage: ./clean-hash.sh <hash_file>

set -e

if [ $# -eq 0 ]; then
    echo "Usage: $0 <hash_file>"
    echo ""
    echo "Cleans zip2john, pdf2john, etc. output for hashcat compatibility"
    echo ""
    echo "Examples:"
    echo "  zip2john file.zip | ./clean-hash.sh - > clean.txt"
    echo "  pdf2john file.pdf > hashes.txt && ./clean-hash.sh hashes.txt"
    echo "  ./clean-hash.sh hashes.txt > clean.txt"
    echo ""
    echo "Common john2 tools:"
    echo "  zip2john   - ZIP archives"
    echo "  rar2john   - RAR archives"
    echo "  pdf2john   - PDF files"
    echo "  ssh2john   - SSH private keys"
    echo "  office2john - Office documents"
    exit 1
fi

INPUT="$1"

# Read from stdin if - is specified
if [ "$INPUT" = "-" ]; then
    INPUT_DATA=$(cat)
else
    if [ ! -f "$INPUT" ]; then
        echo "Error: File '$INPUT' not found" >&2
        exit 1
    fi
    INPUT_DATA=$(cat "$INPUT")
fi

# Detect hash type and clean accordingly
echo "$INPUT_DATA" | while IFS= read -r line; do
    # Skip empty lines
    [ -z "$line" ] && continue

    # Check if it's a john output line (contains filename:)
    if [[ "$line" == *":"* ]]; then
        # Extract just the hash portion (everything after first colon)
        # For zip2john:  filename:$pkzip2$...$data
        # For pdf2john:  filename:$pdf$...$data
        # We want: $pkzip2$...$data or $pdf$...$data

        # Split on first colon and take everything after
        HASH_PART="${line#*:}"

        # Additional cleaning for specific formats
        case "$HASH_PART" in
            \$pkzip2\$*)
                # ZIP hashes - already clean
                echo "$HASH_PART"
                ;;
            \$pdf\$*)
                # PDF hashes - already clean
                echo "$HASH_PART"
                ;;
            \$rar3\$*|\$rar5\$*)
                # RAR hashes - already clean
                echo "$HASH_PART"
                ;;
            \$sshng\$*)
                # SSH hashes - already clean
                echo "$HASH_PART"
                ;;
            \$office\$*)
                # Office hashes - already clean
                echo "$HASH_PART"
                ;;
            *)
                # Generic: just output the hash part
                echo "$HASH_PART"
                ;;
        esac
    else
        # No colon, might already be clean or unknown format
        echo "$line"
    fi
done

# Show usage tip on stderr so it doesn't interfere with piping
if [ "$INPUT" != "-" ]; then
    echo "" >&2
    echo "💡 Tip: Use with hashcat like this:" >&2
    echo "   hashcat -m MODE clean_hashes.txt wordlist.txt" >&2
    echo "" >&2
    echo "Common hash modes:" >&2
    echo "   17200 - PKZIP (encrypted ZIP)" >&2
    echo "   10500 - PDF 1.4-1.6" >&2
    echo "   13000 - RAR5" >&2
    echo "   22921 - RSA/DSA/EC OpenSSH Private Keys" >&2
    echo "   9400  - MS Office 2007" >&2
    echo "   9500  - MS Office 2010" >&2
    echo "   9600  - MS Office 2013" >&2
fi
