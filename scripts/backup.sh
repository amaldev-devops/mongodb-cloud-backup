#!/bin/bash

set -Eeuo pipefail

PROJECT_DIR="/opt/mongodb-cloud-backup"
BACKUP_DIR="$PROJECT_DIR/backups"

R2_BUCKET="mongodb-backups"
R2_ENDPOINT="https://b126f906e50945e219e06dcbbcbe77bd.r2.cloudflarestorage.com"
AWS_PROFILE="r2"

TIMESTAMP=$(date -u +"%Y%m%d_%H%M%S")

BACKUP_FILE="$BACKUP_DIR/company_${TIMESTAMP}.archive.gz"

TEMP_FILE="${BACKUP_FILE}.tmp"

mkdir -p "$BACKUP_DIR"

trap 'rm -f "$TEMP_FILE"' EXIT

echo "starting MongoDB Backup"



docker exec backup-mongodb sh -c '
mongodump \
	--username "$MONGO_INITDB_ROOT_USERNAME" \
	--password "$MONGO_INITDB_ROOT_PASSWORD" \
	--authenticationDatabase admin \
	--db company \
	--archive \
	--gzip' > "$TEMP_FILE"

echo "validating backup"

gzip -t "$TEMP_FILE"

mv "$TEMP_FILE" "$BACKUP_FILE"

echo "Backup Completed Successfully"

echo "Backup Locatiopn : $BACKUP_FILE"

echo "Uploading backup to Cloudflare R2..."

aws s3 cp "$BACKUP_FILE" "s3://$R2_BUCKET/" \
  --profile "$AWS_PROFILE" \
  --endpoint-url "$R2_ENDPOINT"

echo "Cloudflare R2 upload completed!"

echo "Backup size: $(du -h "$BACKUP_FILE" | cut -f1)"


