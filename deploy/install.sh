#!/bin/bash
set -e

# WebContainer VPS Installation Script
# Run with: sudo bash install.sh YOUR_DOMAIN
# Example: sudo bash install.sh webcontainer.example.com

DOMAIN=$1
APP_DIR="/var/www/webcontainer"
REPO_URL="https://github.com/YOUR_USERNAME/YOUR_REPO.git"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

print_status() { echo -e "${GREEN}[✓]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[!]${NC} $1"; }
print_error() { echo -e "${RED}[✗]${NC} $1"; }

# Check if domain is provided
if [ -z "$DOMAIN" ]; then
    print_error "Usage: sudo bash install.sh YOUR_DOMAIN"
    print_error "Example: sudo bash install.sh webcontainer.example.com"
    exit 1
fi

# Check if running as root
if [ "$EUID" -ne 0 ]; then
    print_error "Please run as root (use sudo)"
    exit 1
fi

echo ""
echo "=========================================="
echo " WebContainer VPS Installation"
echo " Domain: $DOMAIN"
echo "=========================================="
echo ""

# Step 1: Update system
print_status "Updating system packages..."
apt-get update -qq
apt-get upgrade -y -qq

# Step 2: Install Node.js (LTS)
print_status "Installing Node.js..."
if ! command -v node &> /dev/null; then
    curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
    apt-get install -y nodejs
fi
print_status "Node.js version: $(node --version)"

# Step 3: Install Nginx
print_status "Installing Nginx..."
apt-get install -y nginx

# Step 4: Install Certbot for SSL
print_status "Installing Certbot for SSL..."
apt-get install -y certbot python3-certbot-nginx

# Step 5: Create app directory
print_status "Creating app directory..."
mkdir -p $APP_DIR

# Step 6: Copy/build the application
print_status "Setting up application..."
if [ -d "/tmp/webcontainer-source" ]; then
    rm -rf /tmp/webcontainer-source
fi

# If running from within the project directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

if [ -f "$PROJECT_DIR/package.json" ]; then
    print_status "Building from local source..."
    cd "$PROJECT_DIR"
    npm install
    npm run build
    cp -r dist/* $APP_DIR/
else
    print_warning "No local source found. Please manually copy the built files to $APP_DIR"
    print_warning "Run 'npm run build' locally and copy the 'dist' folder contents"
fi

# Step 7: Configure Nginx
print_status "Configuring Nginx..."
cat > /etc/nginx/sites-available/webcontainer << EOF
server {
    listen 80;
    server_name $DOMAIN;

    root $APP_DIR;
    index index.html;

    # CRITICAL: Cross-Origin headers required for WebContainer
    add_header Cross-Origin-Embedder-Policy "require-corp" always;
    add_header Cross-Origin-Opener-Policy "same-origin" always;

    location / {
        try_files \$uri \$uri/ /index.html;
    }

    location ~* \.(js|css|png|jpg|jpeg|gif|ico|svg|woff|woff2)$ {
        expires 1y;
        add_header Cache-Control "public, immutable";
        add_header Cross-Origin-Embedder-Policy "require-corp" always;
        add_header Cross-Origin-Opener-Policy "same-origin" always;
    }

    gzip on;
    gzip_types text/plain text/css application/json application/javascript text/xml;
}
EOF

# Enable site
ln -sf /etc/nginx/sites-available/webcontainer /etc/nginx/sites-enabled/
rm -f /etc/nginx/sites-enabled/default

# Test and reload Nginx
nginx -t
systemctl reload nginx

print_status "Nginx configured and running"

# Step 8: Setup SSL with Certbot
echo ""
print_warning "Ready to setup SSL certificate"
print_warning "Make sure your domain ($DOMAIN) is pointing to this server's IP"
echo ""
read -p "Setup SSL now? (y/n): " setup_ssl

if [ "$setup_ssl" = "y" ] || [ "$setup_ssl" = "Y" ]; then
    print_status "Obtaining SSL certificate..."
    certbot --nginx -d $DOMAIN --non-interactive --agree-tos --email admin@$DOMAIN --redirect
    print_status "SSL certificate installed!"
else
    print_warning "Skipping SSL setup. Run later with:"
    print_warning "  sudo certbot --nginx -d $DOMAIN"
fi

# Step 9: Setup auto-renewal
print_status "Setting up SSL auto-renewal..."
systemctl enable certbot.timer

# Done
echo ""
echo "=========================================="
print_status "Installation complete!"
echo "=========================================="
echo ""
echo "Next steps:"
echo "  1. Ensure DNS points $DOMAIN to this server"
echo "  2. If SSL was skipped, run: sudo certbot --nginx -d $DOMAIN"
echo "  3. Access your app at: https://$DOMAIN"
echo ""
echo "To update the app:"
echo "  1. Build locally: npm run build"
echo "  2. Copy dist/* to $APP_DIR"
echo "  3. Reload nginx: sudo systemctl reload nginx"
echo ""
