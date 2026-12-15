# Barber CRM · курсовой проект по базам данных

Сервис Go с REST API и база PostgreSQL `barbershop` для сети барбершопов.
В проекте реализованы бронирование визитов, учёт оплат и бонусов, аудит
и аналитические отчёты.

## Запуск

В корне репозитория подготовьте `.env` и установите собственные пароли.
При повторном запуске используйте значения, с которыми был создан том PostgreSQL.

```bash
cp -n .env.example .env
make core-up
curl -fsS http://localhost:8090/health
```

Compose запускает PostgreSQL, применяет миграции, загружает начальные данные
и запускает API. Скрипт `infra/postgres/10-barbershop.sh` создаёт БД и роли
при инициализации пустого тома.

- Swagger — [localhost:8090/docs](http://localhost:8090/docs).
- DBeaver — хост `127.0.0.1`, порт `5433`, база `barbershop`, пользователь
  `crm_owner`, пароль из `CORE_DB_OWNER_PASSWORD`.
- Консоль PostgreSQL — `make psql-core`.

## Демонстрация и проверка

| Команда | Что показывает |
|---|---|
| `make core-demo-booking` | Запись, конфликт 23P01, откат и план запроса |
| `make core-demo-concurrency` | Конкуренцию двух подключений и атомарность |
| `make core-test` | Интеграционные тесты PostgreSQL и REST API |
| `make core-import-demo` | Пакетный CSV-импорт с отчётом об отклонённых строках |
| `make core-perf-data` | Нагрузочный набор в отдельной БД `barbershop_perf` |
| `make kpi-refresh` | Обновление материализованного KPI |

Код приложения, SQL, миграции и тесты находятся в [services/core](services/core).
Модель, бизнес-правила и планы выполнения запросов описаны в
[документации](docs/README.md). Физическая схема доступна в
[SVG](docs/db/er-physical.svg) и [PDF для печати](docs/db/er-a3.pdf).
