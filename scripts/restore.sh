#!/bin/bash
set -Eeuo pipefail

# Configuration
BUCKET="mongodb-backups"
R2_ENDPOINT="https://b126f906e50945e219e06dcbbcbe77bd.r2.cloudflarestorage.com"
PROFILE="r2"
RESTORE_DB="company_restore"
AWS_BIN="$(command -v aws)"

TEMP_FILE=$(mktemp /tmp/mongodb-restore-XXXXXX.archive.gz)
trap 'rm -f "$TEMP_FILE"' EXIT

echo "Finding the latest backup in Cloudflare R2..."

LATEST_KEY=$("$AWS_BIN" s3api list-objects-v2 \
    --bucket "$BUCKET" \
    --prefix "company_" \
    --profile "$PROFILE" \
    --endpoint-url "$R2_ENDPOINT" \
    --query 'sort_by(Contents || `[]`, &LastModified)[-1].Key' \
    --output text)

if [[ -z "$LATEST_KEY" || "$LATEST_KEY" == "None" ]]; then
    echo "ERROR: No backup found in R2." >&2
    exit 1
fi

echo "Latest backup: $LATEST_KEY"

echo "Downloading backup..."
"$AWS_BIN" s3 cp "s3://$BUCKET/$LATEST_KEY" "$TEMP_FILE" \
    --profile "$PROFILE" \
    --endpoint-url "$R2_ENDPOINT"

echo "Validating downloaded archive..."
gzip -t "$TEMP_FILE"
[ -s "$TEMP_FILE" ] || { echo "ERROR: archive is empty" >&2; exit 1; }
echo "Archive validation successful."

echo "WARNING: This will DROP and replace existing collections in $RESTORE_DB."
echo "Your original company database will NOT be modified."
read -r -p "Type RESTORE to continue: " CONFIRM

if [[ "$CONFIRM" != "RESTORE" ]]; then
    echo "Restore cancelled."
    exit 0
fi

echo "Restoring into $RESTORE_DB..."

docker exec -i -e RESTORE_DB="$RESTORE_DB" backup-mongodb sh -c '
mongorestore \
    --username "$MONGO_INITDB_ROOT_USERNAME" \
    --password "$MONGO_INITDB_ROOT_PASSWORD" \
    --authenticationDatabase admin \
    --archive \
    --gzip \
    --drop \
    --nsFrom="company.*" \
    --nsTo="${RESTORE_DB}.*"
' < "$TEMP_FILE"

echo "Restore completed successfully!"
echo "Restored database: $RESTORE_DB"
