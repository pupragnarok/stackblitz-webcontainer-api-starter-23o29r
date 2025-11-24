#!/bin/bash
set -e

# WebContainer Update Script
# Run from within the project directory

APP_DIR="/var/www/webcontainer"

echo "Building application..."
npm run build

echo "Copying files to $APP_DIR..."
sudo cp -r dist/* $APP_DIR/

echo "Reloading Nginx..."
sudo systemctl reload nginx

echo "Update complete!"
