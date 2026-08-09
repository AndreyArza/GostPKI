#!/bin/bash
# Build Core
# Usage: ./build_core.sh [<NAME>]
# Example: ./build_core.sh
#          ./build_core.sh MyPKI
# Creates: build/core/<NAME>PKI/ with PKI structure and utils/

set -e

# Configuration
NAME="${1:-Gost}"
BASE_DIR="$(pwd)"
BUILD_DIR="$BASE_DIR/build/core"
PKI_NAME="${NAME}PKI"
PKI_DIR="$BUILD_DIR/$PKI_NAME"
UTILS_DIR="$BUILD_DIR/utils"
SCRIPTS_UTILS_DIR="$BASE_DIR/scripts/utils"
SCRIPTS_BUILD_DIR="$BASE_DIR/scripts/build"

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Building Core: $NAME ===${NC}"
echo "  Build dir: $BUILD_DIR"
echo "  PKI name: $PKI_NAME"

# Remove old build if exists
if [ -d "$BUILD_DIR" ]; then
    echo -e "${YELLOW}⚠️  Old build detected at $BUILD_DIR${NC}"
    echo -e "${YELLOW}   Removing...${NC}"
    rm -rf "$BUILD_DIR"
    echo -e "${GREEN}   ✅ Removed${NC}"
fi

# 1. Create directories
mkdir -p "$BUILD_DIR"
mkdir -p "$UTILS_DIR"

# 2. Copy utils scripts
echo -e "${BLUE}=== Copying utils scripts ===${NC}"
if [ ! -d "$SCRIPTS_UTILS_DIR" ]; then
    echo -e "${RED}❌ Error: scripts/utils not found at $SCRIPTS_UTILS_DIR${NC}"
    exit 1
fi

cp -v "$SCRIPTS_UTILS_DIR"/*.sh "$UTILS_DIR/"
chmod +x "$UTILS_DIR"/*.sh

# 3. Create PKI using create_pki.sh (pass NAME as first arg, BUILD_DIR as second)
echo -e "${BLUE}=== Creating PKI ===${NC}"
"$SCRIPTS_BUILD_DIR/create_pki.sh" "$NAME" "$BUILD_DIR"

# PKI should be at: $BUILD_DIR/${NAME}PKI
if [ ! -d "$PKI_DIR" ]; then
    echo -e "${RED}❌ Error: PKI not created correctly at $PKI_DIR${NC}"
    exit 1
fi

echo -e "${GREEN}✅ PKI created at $PKI_DIR${NC}"
echo ""
echo -e "${GREEN}✅ Core build complete in: $BUILD_DIR${NC}"
echo ""

# Create config folder and name file
CONFIG_DIR="$BUILD_DIR/config"
mkdir -p "$CONFIG_DIR"
echo "$NAME" > "$CONFIG_DIR/name"

# 4. Test run
echo -e "${BLUE}=== Test Run ===${NC}"
echo ""

# Create test directory
TEST_DIR="$BUILD_DIR/test"
mkdir -p "$TEST_DIR"
cd "$TEST_DIR"

echo -e "${BLUE}Creating test CSR 1 (client1)...${NC}"
"$UTILS_DIR/create_csr.sh" client1
echo ""

echo -e "${BLUE}Creating test CSR 2 (client2)...${NC}"
"$UTILS_DIR/create_csr.sh" client2
echo ""

echo -e "${BLUE}Signing CSR 1...${NC}"
"$UTILS_DIR/sign_csr.sh" client1.csr "$PKI_DIR"
echo ""

echo -e "${BLUE}Signing CSR 2...${NC}"
"$UTILS_DIR/sign_csr.sh" client2.csr "$PKI_DIR"
echo ""

echo -e "${BLUE}Revoking client1...${NC}"
"$UTILS_DIR/revoke.sh" client1.crt "$PKI_DIR"
echo ""

echo -e "${BLUE}Updating CRL...${NC}"
"$UTILS_DIR/update_crl.sh" "$PKI_DIR"
echo ""

# Show CRL
echo -e "${BLUE}=== Current CRL ===${NC}"
if [ -f "$PKI_DIR/crl/crl.pem" ]; then
    openssl crl -in "$PKI_DIR/crl/crl.pem" -text -noout | head -20
else
    echo -e "${RED}❌ CRL not generated${NC}"
fi
echo ""

echo -e "${BLUE}=== Test files in $TEST_DIR ===${NC}"
ls -la

# 5. Cleanup test files (keep only PKI)
echo -e "${BLUE}=== Cleaning up test files ===${NC}"
rm -f "$TEST_DIR"/*.key
rm -f "$TEST_DIR"/*.csr
rm -f "$TEST_DIR"/*.crt
rm -f "$TEST_DIR"/*.pem
rmdir "$TEST_DIR" 2>/dev/null || true

echo ""
echo -e "${GREEN}✅ All done!${NC}"
echo ""
echo -e "📁 Structure:"
find "$BUILD_DIR" -type f -name "*.sh" | sort
echo ""
echo -e "📂 PKI structure:"
find "$PKI_DIR" -type f | sort
echo ""
echo -e "🔧 Usage:"
echo "  cd $UTILS_DIR"
echo "  ./create_csr.sh client3"
echo "  ./sign_csr.sh client3.csr $PKI_DIR"
echo "  ./revoke.sh client3.crt $PKI_DIR"
echo "  ./update_crl.sh $PKI_DIR"
