#!/bin/bash
set -e

PROJECT_DIR="/opt/star-burger"
PYTHON="$PROJECT_DIR/.venv/bin/python"

cd "$PROJECT_DIR"

echo "Обновляю код..."
git pull

echo "Устанавливаю зависимости..."
"$PYTHON" -m pip install -r requirements.txt
npm ci --dev

echo "Собираю фронтенд..."
./node_modules/.bin/parcel build bundles-src/index.js --dist-dir bundles --public-url="./"

echo "Собираю статику и применяю миграции..."
"$PYTHON" manage.py collectstatic --noinput
"$PYTHON" manage.py migrate --noinput

echo "Перезапускаю сервис..."
systemctl restart star_burger.service

echo "Уведомляю Rollbar о деплое..."
source star_burger/.env
REVISION=$(git rev-parse HEAD)

curl https://api.rollbar.com/api/1/deploy \
  -H "X-Rollbar-Access-Token: $ROLLBAR_ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"environment\": \"$ROLLBAR_ENVIRONMENT\", \"revision\": \"$REVISION\", \"local_username\": \"$(whoami)\", \"status\": \"succeeded\"}"
echo
echo -e "\033[32mДеплой успешно завершён!\033[32m"
