#!/bin/bash
# Step 4: Create PKI structure
# Usage: ./create_pki.sh <NAME> [<PATH>]
# Example: ./create_pki.sh MyPKI
#          ./create_pki.sh MyPKI /home/user/project
# Creates: <PATH>/<NAME>PKI/ with ca/, db/, config/, crl/

set -e

# Check arguments
if [ $# -lt 1 ]; then
    echo "Error: insufficient arguments"
    echo ""
    echo "Usage:"
    echo "  ./create_pki.sh <NAME> [<PATH>]"
    echo ""
    echo "  NAME - PKI name (will be used as folder name: <NAME>PKI)"
    echo "  PATH - (optional) directory where PKI will be created (default: current directory)"
    echo ""
    echo "Example:"
    echo "  ./create_pki.sh MyPKI"
    echo "  ./create_pki.sh MyPKI /home/user/project"
    exit 1
fi

PKI_NAME="$1"
BASE_PATH="${2:-.}"

# Remove trailing slash if present
BASE_PATH="${BASE_PATH%/}"

PKI_DIR="$BASE_PATH/${PKI_NAME}PKI"

# Check if PKI already exists
if [ -d "$PKI_DIR" ]; then
    echo "❌ Error: $PKI_DIR already exists"
    echo "   Remove it manually or choose another name/path"
    exit 1
fi

echo "=== Creating PKI structure in $PKI_DIR ==="

# 1. Create main PKI folder
mkdir -p "$PKI_DIR"

# 2. Call init_ca.sh to create CA inside PKI
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
INIT_CA_SCRIPT="$SCRIPT_DIR/init_ca.sh"

if [ ! -f "$INIT_CA_SCRIPT" ]; then
    echo "❌ Error: init_ca.sh not found at $INIT_CA_SCRIPT"
    echo "   Make sure init_ca.sh is in the same directory as this script"
    exit 1
fi

echo "=== Running init_ca.sh with name: $PKI_NAME and path: $PKI_DIR ==="
"$INIT_CA_SCRIPT" "$PKI_NAME" "$PKI_DIR"

# 3. Create db, config, crl folders (next to ca/)
echo "=== Creating db/, config/, crl/ folders ==="
DB_DIR="$PKI_DIR/db"
CONFIG_DIR="$PKI_DIR/config"
CRL_DIR="$PKI_DIR/crl"

mkdir -p "$DB_DIR"
mkdir -p "$CONFIG_DIR"
mkdir -p "$CRL_DIR"

# 4. Move files from ca/ to db/
echo "=== Moving index.txt, serial, newcerts/ to db/ ==="
if [ -f "$PKI_DIR/ca/index.txt" ]; then
    mv "$PKI_DIR/ca/index.txt" "$DB_DIR/"
fi

if [ -f "$PKI_DIR/ca/serial" ]; then
    mv "$PKI_DIR/ca/serial" "$DB_DIR/"
fi

if [ -d "$PKI_DIR/ca/newcerts" ]; then
    mv "$PKI_DIR/ca/newcerts" "$DB_DIR/"
fi

# 5. Create new config in config/ (absolute paths)
echo "=== Creating new openssl.cnf in config/ ==="
PKI_ABS="$(cd "$PKI_DIR" && pwd)"

cat > "$CONFIG_DIR/openssl.cnf" <<EOF
[ ca ]
default_ca = CA_default

[ CA_default ]
dir               = $PKI_ABS
database          = $DB_DIR/index.txt
serial            = $DB_DIR/serial
new_certs_dir     = $DB_DIR/newcerts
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

# 6. Remove old config from ca/
echo "=== Removing old openssl.cnf from ca/ ==="
rm -f "$PKI_DIR/ca/openssl.cnf"

echo ""
echo "✅ PKI structure created in: $PKI_DIR"
echo ""
echo "📁 Final structure:"
find "$PKI_DIR" -type d | sort
echo ""
echo "📄 Files:"
find "$PKI_DIR" -type f | sort
