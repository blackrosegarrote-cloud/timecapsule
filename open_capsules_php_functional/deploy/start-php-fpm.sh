#!/usr/bin/env bash
set -euo pipefail

: "${DB_SECRET_ARN:?DB_SECRET_ARN is required}"
: "${AWS_REGION:?AWS_REGION is required}"

if ! password=$(
    /usr/bin/aws secretsmanager get-secret-value \
        --region "$AWS_REGION" \
        --secret-id "$DB_SECRET_ARN" \
        --query SecretString \
        --output text \
        --no-cli-pager \
        --cli-connect-timeout 5 \
        --cli-read-timeout 5 |
    /usr/bin/php -r '
        $secret = json_decode(stream_get_contents(STDIN), true);
        $password = $secret["password"] ?? null;
        if (!is_string($password) || $password === "" || str_contains($password, "\0")) {
            exit(1);
        }
        echo $password, ".";
    '
); then
    echo "TimeCapsule: failed to load the database password from Secrets Manager" >&2
    exit 1
fi

export DB_PASSWORD="${password%.}"
unset password

exec /usr/sbin/php-fpm --nodaemonize