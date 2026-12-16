# Информационная система вуза — база данных

База данных информационной системы вуза на **PostgreSQL 17**. В README описан запуск PostgreSQL в Docker, загрузка SQL-скрипта и подключение к базе данных.

## Содержание

- [Требования](#требования)
- [Запуск PostgreSQL в Docker](#запуск-postgresql-в-docker)
- [Загрузка SQL-скрипта](#загрузка-sql-скрипта)
- [Подключение к базе данных](#подключение-к-базе-данных)
- [Полезные команды](#полезные-команды)
- [ER-диаграмма базы данных](#er-диаграмма-базы-данных)

## Требования

Перед началом работы установите:

- [Docker](https://docs.docker.com/get-docker/)
- `psql` — необязательно, если вы будете подключаться к PostgreSQL через Docker-команду `docker exec`.

## Запуск PostgreSQL в Docker

Создайте и запустите контейнер с PostgreSQL 17:

```bash
docker run -d \
  --name cursova \
  -e POSTGRES_USER=app_user \
  -e POSTGRES_PASSWORD=1234 \
  -e POSTGRES_DB=app_db \
  -p 5432:5432 \
  -v pgdata:/var/lib/postgresql/data \
  postgres:17
```

Параметры контейнера:

| Параметр | Значение | Назначение |
|---|---|---|
| `--name` | `cursova` | Имя контейнера |
| `POSTGRES_USER` | `app_user` | Пользователь PostgreSQL |
| `POSTGRES_PASSWORD` | `1234` | Пароль пользователя |
| `POSTGRES_DB` | `app_db` | База данных, создаваемая при первой инициализации тома |
| `-p` | `5432:5432` | Порт PostgreSQL на хосте |
| `-v` | `pgdata:/var/lib/postgresql/data` | Именованный том для хранения данных |
| Образ | `postgres:17` | Версия PostgreSQL |

Проверить, что контейнер запущен:

```bash
docker ps
```

> **Важно:** том `pgdata` сохраняет данные между перезапусками и пересозданием контейнера. Переменные `POSTGRES_USER`, `POSTGRES_PASSWORD` и `POSTGRES_DB` применяются при первоначальной инициализации пустого тома. Если том уже содержит базу данных, изменение этих переменных само по себе не изменит существующие настройки.

## Загрузка SQL-скрипта

Предполагается, что SQL-файл называется `qp.sql` и находится в текущей директории проекта.

Скопируйте файл в контейнер:

```bash
docker cp ./qp.sql cursova:/tmp/qp.sql
```

Выполните SQL-скрипт:

```bash
docker exec -it cursova psql -U app_user -d app_db -f /tmp/qp.sql
```

Если файл находится в другом месте, укажите его фактический путь в команде `docker cp`. Например:

```bash
docker cp "/home/wikivik/Загрузки/BDscript/qp.sql" cursova:/tmp/qp.sql
```

Альтернативный способ — открыть интерактивную консоль PostgreSQL:

```bash
docker exec -it cursova psql -U app_user -d app_db
```

И выполнить скрипт уже внутри `psql`:

```sql
\i /tmp/qp.sql
```

## Подключение к базе данных

Для повторного подключения к базе данных используйте:

```bash
docker exec -it cursova psql -U app_user -d app_db
```

После подключения можно использовать стандартные команды `psql`.

| Команда | Описание |
|---|---|
| `\dt` | Показать таблицы |
| `\d имя_таблицы` | Показать структуру таблицы |
| `\dn` | Показать схемы |
| `\l` | Показать базы данных |
| `\q` | Выйти из `psql` |

Например, чтобы проверить наличие таблиц:

```sql
\dt
```

## Полезные команды

**Остановить контейнер:**

```bash
docker stop cursova
```

**Запустить остановленный контейнер:**

```bash
docker start cursova
```

**Посмотреть логи PostgreSQL:**

```bash
docker logs cursova
```

**Удалить контейнер:**

```bash
docker rm -f cursova
```

> Удаление контейнера не удаляет именованный том `pgdata`. Данные останутся в томе и будут доступны при создании нового контейнера с тем же томом.

**Удалить том вместе со всеми данными базы данных (необратимо):**

```bash
docker volume rm pgdata
```

## ER-диаграмма базы данных

Диаграмма отражает структуру информационной системы вуза, основные сущности и связи между ними.

```mermaid
erDiagram
    faculty ||--o{ department : "включает"
    faculty ||--o{ study_group : "обучает"
    curriculum ||--o{ study_group : "определяет программу"
    study_group ||--o{ student : "состоит из"
    diploma |o--|{ student : "выполняется"
    teacher ||--o{ diploma : "руководит"
    teacher ||--|{ teacher_position : "занимает"
    department ||--o{ teacher_position : "включает должности"
    discipline ||--o{ curriculum_item : "входит в"
    curriculum ||--|{ curriculum_item : "содержит"
    curriculum_item ||--|{ curriculum_hours : "делится на"
    lesson_type ||--o{ curriculum_hours : "задаёт часы"
    department ||--o{ teaching_assignment : "получает"
    study_group ||--o{ teaching_assignment : "для группы"
    curriculum_item ||--o{ teaching_assignment : "по строке плана"
    teaching_assignment ||--o{ teaching_load : "распределяется"
    teacher ||--o{ teaching_load : "ведёт"
    lesson_type ||--o{ teaching_load : "вид занятий"
    student ||--o{ exam_result : "сдаёт"
    curriculum_item ||--o{ exam_result : "контроль по"
    teacher ||--o{ exam_result : "принимает"

    faculty {
        int id PK
        string title UK
        string dean
    }
    department {
        int id PK
        string title
    }
    study_group {
        int id PK
        string title UK
    }
    student {
        int id PK
        string first_name
        string last_name
        string middle_name
        string record_book_no UK
        date birth_date
        string gender
        int children_count
        decimal scholarship
        int is_budget
        string status
    }
    diploma {
        int id PK
        string topic
        date defense_date
        int grade
    }
    teacher {
        int id PK
        string first_name
        string last_name
        string middle_name
        string gender
        date birth_date
        int children_count
        int is_postgraduate
        string academic_title
        date candidate_defense_date
        date doctor_defense_date
    }
    teacher_position {
        int id PK
        string category
        decimal salary
        int is_main
        date hire_date
    }
    discipline {
        int id PK
        string title UK
    }
    lesson_type {
        int id PK
        string title UK
    }
    curriculum {
        int id PK
        string title
        int admission_year
    }
    curriculum_item {
        int id PK
        int semester_no
        string control_form
    }
    curriculum_hours {
        int id PK
        int hours
    }
    teaching_assignment {
        int id PK
    }
    teaching_load {
        int id PK
        int hours
    }
    exam_result {
        int id PK
        int attempt_no
        int grade
        date exam_date
    }
```

---

## Конфигурация подключения

Для подключения к базе данных из приложения используйте следующие параметры:

| Параметр | Значение |
|---|---|
| Host | `localhost` |
| Port | `5432` |
| Database | `app_db` |
| Username | `app_user` |
| Password | `1234` |

Пароль указан для локального учебного окружения. Для реального развертывания используйте надёжный пароль и не храните секреты в открытом виде в репозитории.
