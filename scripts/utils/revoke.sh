#!/bin/bash
# Revoke certificate
# Usage: ./revoke_cert.sh <cert_file> [<pki_path>]
# Example: ./revoke_cert.sh client.crt
#          ./revoke_cert.sh client.crt /home/user/project/MyPKI

set -e

# Check argument
if [ $# -lt 1 ]; then
    echo "Error: at least one argument required"
    echo ""
    echo "Usage:"
    echo "  ./revoke_cert.sh <cert_file> [<pki_path>]"
    echo ""
    echo "  cert_file - certificate file to revoke"
    echo "  pki_path  - (optional) path to PKI directory (default: ./PKI)"
    echo ""
    echo "Example:"
    echo "  ./revoke_cert.sh client.crt"
    echo "  ./revoke_cert.sh client.crt /home/user/project/MyPKI"
    exit 1
fi

CERT_FILE="$1"
PKI_PATH="${2:-./PKI}"

# Remove trailing slash if present
PKI_PATH="${PKI_PATH%/}"

# Check if certificate exists
if [ ! -f "$CERT_FILE" ]; then
    echo "❌ Error: $CERT_FILE not found"
    exit 1
fi

# Check if PKI exists
if [ ! -d "$PKI_PATH" ]; then
    echo "❌ Error: PKI directory not found at $PKI_PATH"
    exit 1
fi

# PKI structure (fixed)
CA_DIR="$PKI_PATH/ca"
CONFIG_DIR="$PKI_PATH/config"

# Check if PKI has required files
if [ ! -f "$CA_DIR/ca.key" ] || [ ! -f "$CA_DIR/ca.crt" ] || [ ! -f "$CONFIG_DIR/openssl.cnf" ]; then
    echo "❌ Error: PKI is incomplete"
    echo "   Missing ca.key, ca.crt in $CA_DIR/ or openssl.cnf in $CONFIG_DIR/"
    exit 1
fi

echo "=== Revoking certificate: $CERT_FILE ==="
echo "   Using PKI: $PKI_PATH"

# Revoke the certificate
openssl ca -engine gost -revoke "$CERT_FILE" \
    -keyfile "$CA_DIR/ca.key" -cert "$CA_DIR/ca.crt" \
    -config "$CONFIG_DIR/openssl.cnf" -batch

echo "✅ Certificate revoked: $CERT_FILE"
