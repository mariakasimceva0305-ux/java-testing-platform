# Java Testing Platform

Сервис онлайн-тестирования на **Java 17** и **Spring Boot** для создания тестов, прохождения попыток и анализа результатов.  
Решение покрывает полный цикл работы с тестом: создание сущностей предметной области, запуск попытки, автоматическую проверку ответов, сохранение результата и выдачу агрегированной аналитики.

Архитектура построена вокруг объектной модели вопросов с наследованием от базового класса `Question`. Логика проверки инкапсулирована в подтипах, что позволяет расширять набор форматов вопросов без переписывания основного сценария обработки попытки.

## Ключевые возможности

- создание пользователей с ролью;
- создание тестов с вопросами разных типов;
- запуск попытки и отправка ответов;
- автоматическая проверка результатов;
- просмотр отдельных попыток и истории результатов студента;
- аналитика по тесту:
  - количество попыток;
  - количество завершённых попыток;
  - средний балл;
  - распределение `passed / failed`;
  - доля правильных ответов по каждому вопросу;
- OpenAPI / Swagger UI;
- валидация входных DTO;
- локальное хранение в H2 без внешней СУБД.

## Стек

- **Java 17**
- **Spring Boot 3**
  - Spring Web
  - Spring Data JPA
  - Spring Validation
- **H2** в файловом режиме
- **springdoc OpenAPI**
- **JUnit 5**

## Архитектурный обзор

Сервис разделён на несколько уровней ответственности:

- **API-слой** — REST-маршруты под префиксом `/api/v1`, healthcheck и OpenAPI;
- **Сервисный слой** — `TestingService`: сценарии создания тестов, запуска попыток, сдачи и получения результатов;
- **Доменная модель** — сущности теста, попытки и ответов, включая наследование типов вопросов;
- **Слой хранения** — Spring Data JPA и H2;
- **Контур ошибок** — `GlobalExceptionHandler` для валидационных и бизнес-ошибок.

### Компонентная схема

```mermaid
flowchart LR
    Client[Client] --> API[Spring REST API]
    API --> Svc[TestingService]

    Svc --> TestRepository[TestRepository]
    Svc --> QuestionRepository[QuestionRepository]
    Svc --> AttemptRepository[TestAttemptRepository]
    Svc --> SubmittedAnswerRepository[SubmittedAnswerRepository]
    Svc --> UserRepository[UserRepository]

    TestRepository --> DB[(H2)]
    QuestionRepository --> DB
    AttemptRepository --> DB
    SubmittedAnswerRepository --> DB
    UserRepository --> DB
```

### Сценарий прохождения теста

```mermaid
sequenceDiagram
    participant Client as Client
    participant API as REST API
    participant Svc as TestingService
    participant QuestionRepo as QuestionRepository
    participant AttemptRepo as TestAttemptRepository
    participant DB as H2

    Client->>API: POST /api/v1/tests/{id}/attempts/start
    API->>Svc: startAttempt(testId, studentId)
    Svc->>AttemptRepo: create attempt
    AttemptRepo->>DB: insert
    DB-->>AttemptRepo: ok
    AttemptRepo-->>Svc: attempt
    Svc-->>API: attempt
    API-->>Client: started attempt

    Client->>API: POST /api/v1/attempts/{attemptId}/submit
    API->>Svc: submit(attemptId, answers)
    Svc->>QuestionRepo: load questions
    QuestionRepo->>DB: select questions
    DB-->>QuestionRepo: questions
    QuestionRepo-->>Svc: questions
    Svc->>Svc: evaluate answers
    Svc->>AttemptRepo: save result
    AttemptRepo->>DB: update attempt
    DB-->>AttemptRepo: ok
    AttemptRepo-->>Svc: submitted attempt
    Svc-->>API: score + details
    API-->>Client: result
```

## Доменная модель

### Question hierarchy

Модель вопросов строится на наследовании:

* `Question` — базовый класс;
* `SingleChoiceQuestion` — вопрос с одним правильным вариантом;
* `MultipleChoiceQuestion` — вопрос с несколькими правильными вариантами;
* `TextQuestion` — вопрос с текстовым ответом.

### Типы вопросов и правила проверки

| Тип в API         | Логика проверки                                                               |
| ----------------- | ----------------------------------------------------------------------------- |
| `single_choice`   | `correctOption` совпадает с `selectedOptionIds` без учёта регистра            |
| `multiple_choice` | множество значений из `correctOptionsCsv` совпадает с ответом                 |
| `text`            | `expectedAnswer` и `textAnswer` сравниваются после `trim`, без учёта регистра |

Любое иное значение `type` отклоняется с `400 Bad Request`.

## API

После запуска доступны:

* **Swagger UI**: `http://localhost:8081/swagger-ui/index.html`
* **OpenAPI JSON**: `http://localhost:8081/v3/api-docs`

### Основные маршруты

| Method | Path                                   | Назначение                          |
| ------ | -------------------------------------- | ----------------------------------- |
| `GET`  | `/health`                              | Проверка доступности сервиса        |
| `POST` | `/api/v1/users`                        | Создание пользователя               |
| `POST` | `/api/v1/tests`                        | Создание теста с вопросами          |
| `GET`  | `/api/v1/tests`                        | Список тестов                       |
| `GET`  | `/api/v1/tests/{id}`                   | Получение теста с вопросами         |
| `POST` | `/api/v1/tests/{id}/attempts/start`    | Запуск попытки                      |
| `POST` | `/api/v1/attempts/{attemptId}/submit`  | Отправка ответов и получение оценки |
| `GET`  | `/api/v1/attempts/{attemptId}`         | Детали попытки                      |
| `GET`  | `/api/v1/students/{studentId}/results` | История попыток студента            |
| `GET`  | `/api/v1/tests/{id}/analytics`         | Аналитика по тесту                  |

## Аналитика

Ответ `GET /api/v1/tests/{id}/analytics` включает:

* `attempts` — всего попыток;
* `submittedAttempts` — число завершённых попыток;
* `averageScore` — средний балл по завершённым попыткам;
* `distribution.passed` / `distribution.failed` — распределение результатов;
* `questionCorrectRate` — доля правильных ответов по каждому вопросу.

Порог прохождения считается как **50% от максимального балла** в выборке, но не менее **1 балла**.

## Основные сценарии работы

### 1. Создание теста

Преподаватель или владелец сценария создаёт тест и передаёт вопросы нескольких типов в одном запросе.

### 2. Запуск попытки

Студент инициирует попытку для выбранного теста. Сервис создаёт запись попытки и фиксирует её состояние.

### 3. Отправка ответов

После отправки ответов сервис загружает структуру теста, выполняет проверку по типам вопросов и вычисляет итоговый балл.

### 4. Просмотр результата

По идентификатору попытки можно получить детали проверки, список ответов и итоговую оценку.

### 5. Получение аналитики

По тесту можно получить агрегированную статистику по попыткам и качеству ответов на уровне вопросов.

## Запуск

Сервис использует **порт 8081**.

Скрипты собирают **исполняемый fat JAR** (`mvnw package -DskipTests`) и стартуют приложение командой **`java -jar target/java-testing-platform-1.0.0.jar`**. Такой способ выбран вместо `spring-boot:run`: на Windows у `spring-boot:run` известны проблемы со classpath, если путь к проекту содержит **не-ASCII** символы (например, кириллица в профиле пользователя `C:\Users\…`).

### Windows

* двойной клик по **`run.bat`** — сборка и запуск сервера в текущем окне;
* двойной клик по **`demo.bat`** — полный демонстрационный сценарий: отдельное окно сервера, ожидание `/health`, цепочка REST-вызовов, Swagger UI.

### Unix-like

```bash
chmod +x run.sh mvnw
export JAVA_HOME=/path/to/jdk-17
bash run.sh
```

## JDK и локальный старт

Для запуска нужен **JDK 17**.

Сценарий **`demo.bat`** умеет автоматически подхватывать JDK из нескольких источников:

1. `tools\jdk-17`
2. `JAVA_HOME`
3. типовые каталоги установки JDK
4. `java` из `PATH`

Если системный JDK не найден, **`demo.bat`** может один раз скачать переносной **Eclipse Temurin 17** в `tools\jdk-17` (скрипт `install-portable-jdk.ps1`).

### Что проверить, если запуск не срабатывает

1. Убедиться, что проект распакован в обычную папку, а не запускается прямо из архива.
2. Запускать **`demo.bat`** / **`run.bat`** из каталога **`05-java-testing-platform`** (корень `pom.xml` и `mvnw.cmd`).
3. Проверить наличие JDK 17.
4. Убедиться, что порт **8081** свободен (закрыть предыдущее окно сервера или завершить процесс).
5. При необходимости установить JDK командой:

```bash
winget install Microsoft.OpenJDK.17
```

## Хранение данных

Используется **H2** в файловом режиме:

* файл базы: `./data/testing-platform`
* режим: `AUTO_SERVER=TRUE`

Это даёт:

* локальный запуск без внешней инфраструктуры;
* сохранение данных между перезапусками;
* удобство демонстрации и smoke-check.

Для тестов поднимается отдельная **H2 in-memory** конфигурация.

## Тестирование

### Unix-like

```bash
./mvnw test
```

### Windows

```bat
mvnw.cmd test
```

Профиль `test` использует отдельную конфигурацию из:

* `src/test/resources/application-test.properties`

## Smoke-check

Минимальный сценарий ручной проверки:

1. открыть `GET /health`;
2. создать пользователя через `POST /api/v1/users`;
3. создать тест через `POST /api/v1/tests`;
4. запустить попытку через `POST /api/v1/tests/{id}/attempts/start`;
5. отправить ответы через `POST /api/v1/attempts/{attemptId}/submit`;
6. получить попытку через `GET /api/v1/attempts/{attemptId}`;
7. открыть аналитику через `GET /api/v1/tests/{id}/analytics`;
8. открыть Swagger UI и убедиться, что маршруты документированы.

## Демонстрационный сценарий

Файлы:

* **`demo.bat`**
* **`record_demo_project_05.ps1`** (вызывается из `demo.bat`)
* **`record_demo_project_05.bat`** — тонкая обёртка, вызывает `demo.bat`

**`demo.bat`**:

* подготавливает `JAVA_HOME`;
* запускает сервер в отдельном окне (сборка JAR и `java -jar`);
* ожидает готовности `/health`;
* выполняет цепочку REST-запросов через PowerShell;
* открывает Swagger UI.

Это основной сценарий для локальной демонстрации и записи видео.

## Инженерные решения и замечания

* поиск вопросов по тесту выполняется через `QuestionRepository.findByTest_Id`, что соответствует реальной связи `Question.test`;
* ответ `createTest` перечитывается из БД, чтобы возвращать вопросы уже с идентификаторами;
* для сериализации сущностей без циклических ссылок используются `@JsonManagedReference` / `@JsonBackReference`;
* у `@PathVariable` в контроллере заданы явные имена параметров, для компилятора включён `-parameters`;
* `GlobalExceptionHandler` централизует обработку ошибок валидации и бизнес-ошибок;
* H2 Console включена для локальной диагностики;
* файлы базы данных сохраняются в каталоге `data/` и исключены из репозитория.

## Практическая ценность проекта

Проект демонстрирует:

* проектирование backend-сервиса на Spring Boot;
* построение объектной модели с наследованием и полиморфной логикой проверки;
* раздельную реализацию API, бизнес-логики и доступа к данным;
* автоматическую оценку результатов и расчёт аналитики;
* подготовку сервиса к расширению предметной области без пересборки базового контура.

## Репозиторий ориентирован на следующие задачи

* backend-разработка на Java;
* образовательные платформы и assessment systems;
* сервисы автоматической проверки ответов;
* evaluation and analytics pipelines;
* объектно-ориентированное проектирование и многослойная архитектура.
