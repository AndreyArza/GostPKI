#!/bin/bash
# Step 2: Sign CSR
# Usage: ./sign_csr.sh <csr_file> [<pki_path>]
# Example: ./sign_csr.sh request.csr
#          ./sign_csr.sh request.csr /home/user/project/MyPKI
# Output: request.crt (same name, .crt extension)
# Deletes: request.csr after signing

set -e

# Check argument
if [ $# -lt 1 ]; then
    echo "Error: at least one argument required"
    echo ""
    echo "Usage:"
    echo "  ./sign_csr.sh <csr_file> [<pki_path>]"
    echo ""
    echo "  csr_file - path to CSR file"
    echo "  pki_path - (optional) path to PKI directory (default: ./PKI)"
    echo ""
    echo "Example:"
    echo "  ./sign_csr.sh request.csr"
    echo "  ./sign_csr.sh request.csr /home/user/project/MyPKI"
    echo "  → creates request.crt"
    exit 1
fi

CSR_FILE="$1"
PKI_PATH="${2:-./PKI}"

# Remove trailing slash if present
PKI_PATH="${PKI_PATH%/}"

CSR_DIR="$(dirname "$CSR_FILE")"
CSR_BASE="$(basename "$CSR_FILE" .csr)"
CERT_FILE="$CSR_DIR/${CSR_BASE}.crt"

# Check if CSR exists
if [ ! -f "$CSR_FILE" ]; then
    echo "❌ Error: $CSR_FILE not found"
    exit 1
fi

# Check if certificate already exists
if [ -f "$CERT_FILE" ]; then
    echo "❌ Error: $CERT_FILE already exists"
    exit 1
fi

# Check if PKI exists
if [ ! -d "$PKI_PATH" ]; then
    echo "❌ Error: PKI directory not found at $PKI_PATH"
    echo "   Run create_pki.sh first or specify correct path"
    exit 1
fi

# PKI structure (fixed)
CA_DIR="$PKI_PATH/ca"
CONFIG_DIR="$PKI_PATH/config"
DB_DIR="$PKI_PATH/db"

# Check if PKI has required files
if [ ! -f "$CA_DIR/ca.key" ] || [ ! -f "$CA_DIR/ca.crt" ] || [ ! -f "$CONFIG_DIR/openssl.cnf" ]; then
    echo "❌ Error: PKI is incomplete"
    echo "   Missing ca.key, ca.crt in $CA_DIR/ or openssl.cnf in $CONFIG_DIR/"
    exit 1
fi

# Check if DB files exist
if [ ! -f "$DB_DIR/index.txt" ] || [ ! -f "$DB_DIR/serial" ]; then
    echo "❌ Error: PKI database incomplete"
    echo "   Missing index.txt or serial in $DB_DIR/"
    exit 1
fi

echo "=== Signing CSR: $CSR_FILE ==="
echo "   Using PKI: $PKI_PATH"

# Sign the CSR (using paths from PKI structure)
openssl ca -engine gost -in "$CSR_FILE" -out "$CERT_FILE" \
    -keyfile "$CA_DIR/ca.key" -cert "$CA_DIR/ca.crt" \
    -config "$CONFIG_DIR/openssl.cnf" -batch -days 3650

# Check if certificate was created
if [ ! -f "$CERT_FILE" ]; then
    echo "❌ Error: certificate was not created"
    exit 1
fi

# Remove CSR
rm -f "$CSR_FILE"

echo "✅ Certificate created: $CERT_FILE"
echo "   CSR removed: $CSR_FILE"
