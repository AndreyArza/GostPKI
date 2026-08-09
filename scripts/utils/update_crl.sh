#!/bin/bash
# Update CRL (Certificate Revocation List)
# Usage: ./update_crl.sh [<pki_path>]
# Example: ./update_crl.sh
#          ./update_crl.sh /home/user/project/MyPKI
# Generates: crl.pem in $PKI_PATH/crl/

set -e

PKI_PATH="${1:-./PKI}"

# Remove trailing slash if present
PKI_PATH="${PKI_PATH%/}"

# Check if PKI exists
if [ ! -d "$PKI_PATH" ]; then
    echo "❌ Error: PKI directory not found at $PKI_PATH"
    exit 1
fi

# PKI structure (fixed)
CA_DIR="$PKI_PATH/ca"
CONFIG_DIR="$PKI_PATH/config"
CRL_DIR="$PKI_PATH/crl"

# Check if PKI has required files
if [ ! -f "$CA_DIR/ca.key" ] || [ ! -f "$CA_DIR/ca.crt" ] || [ ! -f "$CONFIG_DIR/openssl.cnf" ]; then
    echo "❌ Error: PKI is incomplete"
    echo "   Missing ca.key, ca.crt in $CA_DIR/ or openssl.cnf in $CONFIG_DIR/"
    exit 1
fi

# Create crl/ if it doesn't exist
mkdir -p "$CRL_DIR"

CRL_FILE="$CRL_DIR/crl.pem"

echo "=== Generating CRL ==="
echo "   Using PKI: $PKI_PATH"
echo "   Output: $CRL_FILE"

# Generate CRL
openssl ca -engine gost -gencrl -keyfile "$CA_DIR/ca.key" -cert "$CA_DIR/ca.crt" \
    -config "$CONFIG_DIR/openssl.cnf" -out "$CRL_FILE"

echo "✅ CRL generated: $CRL_FILE"
