#!/bin/bash
# Step 1: Initialize CA
# Usage: ./init_ca.sh <NAME> <PATH>

set -e

# Check arguments
if [ $# -lt 2 ]; then
    echo "Error: insufficient arguments"
    echo ""
    echo "Usage:"
    echo "  ./init_ca.sh <NAME> <PATH>"
    echo ""
    echo "  NAME - organization name (will appear in certificate)"
    echo "  PATH - directory where ca/ will be created"
    echo ""
    echo "Example:"
    echo "  ./init_ca.sh MyOrg /home/user/project"
    echo "  ./init_ca.sh MyOrg /home/user/project/"
    exit 1
fi

CA_NAME="$1"
BASE_PARENT="$2"

# Remove trailing slash if present
BASE_PARENT="${BASE_PARENT%/}"

BASE_DIR="$BASE_PARENT/ca"

# Check if ca/ already exists
if [ -d "$BASE_DIR" ]; then
    echo "❌ Error: $BASE_DIR already exists"
    echo "   Remove it manually or choose another path"
    exit 1
fi

# Create structure
mkdir -p "$BASE_DIR"
mkdir -p "$BASE_DIR/newcerts"
cd "$BASE_DIR"

echo "=== Initializing CA in $BASE_DIR ==="

# Get absolute path for config
CA_ABS_PATH="$(pwd)"

# Config with absolute paths
cat > openssl.cnf <<EOF
[ ca ]
default_ca = CA_default

[ CA_default ]
dir               = $CA_ABS_PATH
database          = $CA_ABS_PATH/index.txt
serial            = $CA_ABS_PATH/serial
new_certs_dir     = $CA_ABS_PATH/newcerts
default_days      = 3650
default_crl_days  = 1
default_md        = gost2012_256
policy            = policy_loose
x509_extensions   = v3_ca
copy_extensions   = copy

[ policy_loose ]
countryName             = optional
stateOrProvinceName     = optional
organizationName        = optional
commonName              = supplied

[ v3_ca ]
basicConstraints       = CA:FALSE
keyUsage               = digitalSignature, keyEncipherment
EOF

# Serial number
echo "01" > serial
touch index.txt
# Root key
openssl genpkey -engine gost -algorithm gost2012_256 -pkeyopt paramset:A -out ca.key

# Root certificate (with provided name)
openssl req -engine gost -new -x509 -days 3650 -key ca.key -out ca.crt \
    -subj "/C=RU/ST=Moscow/O=$CA_NAME/CN=$CA_NAME Root CA"

echo ""
echo "✅ CA initialized in $BASE_DIR"
echo "   Name: $CA_NAME"
echo ""
echo "📁 Contents:"
ls -la
