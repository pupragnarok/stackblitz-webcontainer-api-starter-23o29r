# VPS Deployment Guide

This guide helps you deploy the WebContainer app on a VPS (Ubuntu/Debian).

## Requirements

- Ubuntu 20.04+ or Debian 11+
- Domain name pointing to your VPS IP
- Root/sudo access

## Quick Install

1. **SSH into your VPS:**
   ```bash
   ssh root@your-vps-ip
   ```

2. **Clone and install:**
   ```bash
   git clone YOUR_REPO_URL /tmp/webcontainer
   cd /tmp/webcontainer/deploy
   sudo bash install.sh your-domain.com
   ```

## Manual Installation

### 1. Install Dependencies

```bash
# Update system
sudo apt update && sudo apt upgrade -y

# Install Node.js 20
curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
sudo apt install -y nodejs

# Install Nginx & Certbot
sudo apt install -y nginx certbot python3-certbot-nginx
```

### 2. Build the App

On your local machine:
```bash
npm install
npm run build
```

### 3. Copy Files to VPS

```bash
# Create directory
sudo mkdir -p /var/www/webcontainer

# Copy built files (from local machine)
scp -r dist/* user@your-vps:/var/www/webcontainer/
```

### 4. Configure Nginx

Copy `nginx.conf` to `/etc/nginx/sites-available/webcontainer` and update:
- Replace `YOUR_DOMAIN` with your actual domain
- Update SSL certificate paths

```bash
sudo cp nginx.conf /etc/nginx/sites-available/webcontainer
sudo ln -s /etc/nginx/sites-available/webcontainer /etc/nginx/sites-enabled/
sudo rm /etc/nginx/sites-enabled/default
sudo nginx -t
sudo systemctl reload nginx
```

### 5. Setup SSL

```bash
sudo certbot --nginx -d your-domain.com
```

## Critical Headers

WebContainer requires these headers (already configured):
- `Cross-Origin-Embedder-Policy: require-corp`
- `Cross-Origin-Opener-Policy: same-origin`

Without these headers, SharedArrayBuffer won't work and the app will fail.

## Updating

After making changes:
```bash
npm run build
scp -r dist/* user@your-vps:/var/www/webcontainer/
ssh user@your-vps "sudo systemctl reload nginx"
```

Or use the update script on the VPS:
```bash
./deploy/update.sh
```

## Troubleshooting

### App doesn't load
- Check browser console for COOP/COEP errors
- Verify Nginx headers with: `curl -I https://your-domain.com`

### SSL issues
- Ensure domain DNS points to VPS IP
- Check certbot: `sudo certbot certificates`

### Permission denied
- Check ownership: `sudo chown -R www-data:www-data /var/www/webcontainer`
