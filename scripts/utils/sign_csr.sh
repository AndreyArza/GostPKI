#!/bin/bash
# Step 3: Create CSR in current directory
# Usage: ./create_csr.sh [NAME]
# Example: ./create_csr.sh client1
#          ./create_csr.sh          (uses test_client)
# Creates: <NAME>.key and <NAME>.csr in current directory

set -e

# Check arguments
CLIENT_NAME="${1:-test_client}"

KEY_FILE="./${CLIENT_NAME}.key"
CSR_FILE="./${CLIENT_NAME}.csr"

# Check if files already exist
if [ -f "$KEY_FILE" ]; then
    echo "❌ Error: $KEY_FILE already exists"
    exit 1
fi

if [ -f "$CSR_FILE" ]; then
    echo "❌ Error: $CSR_FILE already exists"
    exit 1
fi

echo "=== Creating CSR for $CLIENT_NAME in $(pwd) ==="

# Generate key
openssl genpkey -engine gost -algorithm gost2012_256 -pkeyopt paramset:A -out "$KEY_FILE"

# Generate CSR
openssl req -engine gost -new -key "$KEY_FILE" -out "$CSR_FILE" \
    -subj "/C=RU/O=Client/CN=$CLIENT_NAME"

echo ""
echo "✅ CSR created:"
echo "   Key:  $KEY_FILE"
echo "   CSR:  $CSR_FILE"
