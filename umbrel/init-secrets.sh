#!/bin/sh
set -e

SECRETS_DIR="/data/secrets"
ENV_FILE="/data/.mm-env"
MONEROPAY_ENV="/data/.moneropay-env"
mkdir -p "$SECRETS_DIR"

generate_hex() {
  head -c "$1" /dev/urandom 2>/dev/null | xxd -p | tr -d '\n' || {
    cat /proc/sys/kernel/random/uuid 2>/dev/null | tr -d '-' ||
    date +%s%N | sha256sum | cut -d' ' -f1
  }
}

if [ ! -f "$ENV_FILE" ]; then
  echo "First boot - generating secrets..."
  DB_PASSWORD=$(generate_hex 16)
  MONEROPAY_POSTGRES_PASSWORD=$(generate_hex 16)
  JWT_SECRET=$(generate_hex 32)
  JWT_REFRESH_SECRET=$(generate_hex 32)
  JWT_MONEROPAY_SECRET=$(generate_hex 32)
  JWT_LWS_TOKEN=$(generate_hex 32)
  WALLET_PASSWORD=$(generate_hex 16)

  cat > "$ENV_FILE" <<EOF
# Monero Merchant auto-generated secrets
DB_PASSWORD=${DB_PASSWORD}
MONEROPAY_POSTGRES_PASSWORD=${MONEROPAY_POSTGRES_PASSWORD}
JWT_SECRET=${JWT_SECRET}
JWT_REFRESH_SECRET=${JWT_REFRESH_SECRET}
JWT_MONEROPAY_SECRET=${JWT_MONEROPAY_SECRET}
JWT_LWS_TOKEN=${JWT_LWS_TOKEN}
WALLET_PASSWORD=${WALLET_PASSWORD}
EOF

  cat > "$MONEROPAY_ENV" <<EOF
POSTGRESQL=postgresql://moneropay:${MONEROPAY_POSTGRES_PASSWORD}@moneropay-postgresql:5432/moneropay?sslmode=disable
EOF

  echo "${DB_PASSWORD}" > "$SECRETS_DIR/backend_db_password"
  echo "${MONEROPAY_POSTGRES_PASSWORD}" > "$SECRETS_DIR/moneropay_db_password"
  chmod 600 "$SECRETS_DIR/backend_db_password" "$SECRETS_DIR/moneropay_db_password"
  chmod 600 "$ENV_FILE" "$MONEROPAY_ENV"

  echo "Secrets generated successfully."
else
  echo "Secrets already exist."
  if [ ! -f "$MONEROPAY_ENV" ]; then
    set -a
    . "$ENV_FILE"
    set +a
    cat > "$MONEROPAY_ENV" <<EOF
POSTGRESQL=postgresql://moneropay:${MONEROPAY_POSTGRES_PASSWORD}@moneropay-postgresql:5432/moneropay?sslmode=disable
EOF
    chmod 600 "$MONEROPAY_ENV"
  fi
fi
