# MongoDB Cloud Backup & Restore

A Docker-based MongoDB backup automation project that creates compressed database backups, uploads them to Cloudflare R2, and supports automated scheduling and recovery.

## Architecture

```text
              MongoDB 8.0
                  |
                  v
             mongodump
                  |
                  v
        Compressed archive (.gz)
                  |
                  v
          Backup validation
                  |
                  v
          Local backup storage
                  |
                  v
             Cloudflare R2
                  |
                  v
          Restore script
                  |
                  v
          MongoDB recovery
```

## Technologies Used

- Ubuntu Linux
- Docker and Docker Compose
- MongoDB 8.0
- MongoDB Database Tools (`mongodump`, `mongorestore`)
- Bash scripting
- AWS CLI (S3-compatible commands)
- Cloudflare R2 Object Storage
- Cron

## Project Structure

```text
mongodb-cloud-backup/
├── compose.yaml
├── .env
├── .env.example
├── .gitignore
├── README.md
├── backups/
├── logs/
└── scripts/
    ├── backup.sh
    └── restore.sh
```

## 1. Prerequisites

- Ubuntu Linux server
- Docker Engine
- Docker Compose plugin
- AWS CLI
- Cloudflare account with an R2 bucket
- MongoDB Database Tools inside the MongoDB container

## 2. Clone the Repository

```bash
git clone https://github.com/YOUR_GITHUB_USERNAME/mongodb-cloud-backup.git

cd mongodb-cloud-backup
```

## 3. Configure MongoDB

Create the environment file:

```bash
cp .env.example .env
```

Edit the credentials:

```bash
vim .env
```

Example:

```env
MONGO_ROOT=backupadmin
MONGO_PASS=CHANGE_THIS_TO_A_STRONG_PASSWORD
```

Protect the credentials:

```bash
chmod 600 .env
```

Start MongoDB:

```bash
docker compose up -d
```

Verify:

```bash
docker ps
```

MongoDB listens on localhost port 27017 and is not exposed publicly.

## 4. Configure Cloudflare R2

Create an R2 bucket in Cloudflare.

Generate an R2 API token with Object Read & Write permissions restricted to your backup bucket.

Configure the AWS CLI with a profile named `r2`:

```bash
aws configure --profile r2
```

Enter your R2 Access Key ID and Secret Access Key when prompted.

Use the following settings:

- Default region: `auto`
- Output format: `json`

The backup and restore scripts use an R2 S3-compatible endpoint and the `r2` AWS CLI profile.

Update the bucket and endpoint configuration in both scripts to match your Cloudflare account.

## 5. Run a Manual Backup

Make the backup script executable:

```bash
chmod 700 scripts/backup.sh
```

Execute:

```bash
./scripts/backup.sh
```

The script:

1. Connects to the MongoDB container.
2. Runs `mongodump`.
3. Creates a compressed archive.
4. Validates the archive using `gzip -t`.
5. Saves the backup locally.
6. Uploads the archive to Cloudflare R2.

List remote backups:

```bash
aws s3 ls s3://YOUR_BUCKET_NAME/ \
  --profile r2 \
  --endpoint-url YOUR_R2_ENDPOINT
```

## 6. Schedule Automatic Backups

Install and start cron:

```bash
sudo apt install cron
sudo systemctl enable --now cron
```

Edit the root crontab:

```bash
sudo crontab -e
```

Add:

```cron
0 */12 * * * /opt/mongodb-cloud-backup/scripts/backup.sh >> /opt/mongodb-cloud-backup/logs/cron.log 2>&1
```

This schedules backups every 12 hours, at 00:00 and 12:00 in the server's timezone.

## 7. Restore a Backup

Make the restore script executable:

```bash
chmod 700 scripts/restore.sh
```

Run:

```bash
./scripts/restore.sh
```

The restore script:

1. Finds the latest backup in Cloudflare R2.
2. Downloads the archive.
3. Validates the compressed file.
4. Requests confirmation.
5. Restores the data into `company_restore`.

The restore operation uses namespace mapping to avoid overwriting the original `company` database.

**Warning:** Existing collections in the destination database are dropped before restoration.

## 8. Verify the Restored Database

Connect to MongoDB:

```bash
docker exec -it backup-mongodb mongosh \
  -u backupadmin \
  --authenticationDatabase admin \
  -p
```

Check the restored database:

```javascript
use company_restore

db.employees.countDocuments()

db.employees.find()
```

## 9. Security Considerations

- Never commit `.env` files or credentials to GitHub.
- Keep AWS CLI credentials outside the repository.
- Restrict R2 API tokens to the required bucket.
- Keep MongoDB bound to localhost unless remote access is explicitly required.
- Restrict access to backup archives and logs.
- Test restoration periodically.

## Project Status

- [x] MongoDB container deployment
- [x] Sample database and documents
- [x] Manual MongoDB backup
- [x] Gzip archive validation
- [x] Cloudflare R2 integration
- [x] Automated backup script
- [x] Cron scheduling
- [x] Restore script
- [x] Restore verification

## Author

YOUR NAME

GitHub: https://github.com/amaldev-devops


Reference : https://roadmap.sh/projects/automated-backups
