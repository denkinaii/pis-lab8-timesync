workspace "TimeSync" "Модель C4 вебзастосунку для узгодження відеоматеріалів з таймкодованими коментарями (ЛР № 8)" {
  !impliedRelationships false
  model {
    // Особи - основні актори ЛР № 6
    manager = person "Менеджер" "Створює проєкти й призначає на них відеомонтажерів"
    editor = person "Відеомонтажер" "Завантажує версії відео, переглядає й опрацьовує правки"
    client = person "Замовник" "Переглядає версії, залишає коментарі з таймкодом, затверджує проєкт"
    // Зовнішні системи - другорядні актори ЛР № 6
    storage = softwareSystem "Хмарне сховище" "Зберігає відеофайли версій і видає їх для відтворення" "External"
    mail = softwareSystem "Поштовий сервіс" "Доставляє email-сповіщення користувачам" "External"
    timesync = softwareSystem "TimeSync" "Проєкти, версії відео, коментарі з таймкодом, статуси узгодження й сповіщення" {
      web = container "Веб-застосунок" "Інтерфейс для трьох ролей: проєкти, завантаження й перегляд версій, плеєр із фіксацією таймкоду, коментарі" "TypeScript, React (SPA)" "Browser"
      api = container "TimeSync API" "Логіка прецедентів UC-01…UC-09, автентифікація, перевірка доступу до проєкту, робота з файлами версій" "TypeScript, Node.js, NestJS" {
        group "Шар представлення" {
          authGuard = component "Модуль автентифікації" "Вхід за email і паролем, перевірка токена й ролі в кожному запиті (UC-01)" "NestJS Guard, JWT, bcrypt"
          projectCtl = component "Контролер проєктів" "Створення, призначення монтажера, затвердження (UC-02, UC-03, UC-09)" "NestJS controller"
          versionCtl = component "Контролер версій" "Завантаження й перегляд версій відео (UC-04, UC-06)" "NestJS controller"
          commentCtl = component "Контролер коментарів" "Коментарі з таймкодом і позначення правок (UC-07, UC-08)" "NestJS controller"
        }
        group "Шар застосунку й домену" {
          projectMgr = component "Керування проєктами" "Сценарії створення, призначення й затвердження проєкту (UC-02, UC-03, UC-09)" "TypeScript-модуль"
          versionMgr = component "Керування версіями" "Сценарій завантаження версії: доступ, вимоги до файлу, сховище, нумерація (UC-04, UC-06)" "TypeScript-модуль"
          commentMgr = component "Керування коментарями" "Створення коментаря, сповіщення монтажера, зміна статусу проєкту (UC-07, UC-08)" "TypeScript-модуль"
        }
        group "Шар інфраструктури" {
          repos = component "Репозиторії MySQL" "Реалізують ІРепозиторійПроєктів та ІРепозиторійКоментарів (патерн Repository)" "TypeORM, mysql2"
          storageAdapter = component "Адаптер хмарного сховища" "Реалізує ІСховищеФайлів: завантаження файлу й тимчасові посилання для перегляду (патерн Adapter)" "AWS SDK for JavaScript (S3)"
          notifyAdapter = component "Адаптер сповіщень" "Реалізує ІСповіщення: ставить лист у чергу в таблиці notification (патерн Adapter)" "TypeScript, TypeORM"
        }
      }
      db = container "База даних timesync" "Користувачі й ролі, проєкти, учасники, версії відео, коментарі, історія статусів, черга листів" "MySQL 8" "Database"
      worker = container "Обробник сповіщень" "Читає листи в черзі, надсилає їх із повторними спробами, оновлює статус доставки" "TypeScript, Node.js (фоновий процес)"
    }
    // Рівень 1 - системний контекст (без технологій)
    manager -> timesync "Створює проєкти й призначає монтажерів"
    editor -> timesync "Завантажує версії відео, переглядає й опрацьовує правки"
    client -> timesync "Переглядає версії, коментує з таймкодом, затверджує проєкт"
    timesync -> storage "Зберігає відеофайли версій і отримує посилання на них"
    timesync -> mail "Надсилає email-сповіщення"
    mail -> editor "Доставляє сповіщення про нові коментарі"
    // Рівень 2 - контейнери
    manager -> web "Керує проєктами" "HTTPS"
    editor -> web "Завантажує й переглядає версії, опрацьовує правки" "HTTPS"
    client -> web "Переглядає версії, коментує, затверджує" "HTTPS"
    web -> api "Викликає REST API з токеном доступу" "JSON/HTTPS"
    web -> storage "Відтворює відео за тимчасовим посиланням" "HTTPS (range requests)"
    api -> db "Читає й записує дані" "SQL/TCP"
    api -> storage "Зберігає файли нових версій" "HTTPS (S3 API)"
    worker -> db "Читає листи в черзі й оновлює статус доставки" "SQL/TCP"
    worker -> mail "Надсилає email-сповіщення" "JSON/HTTPS"
    // Рівень 3 - компоненти TimeSync API
    web -> authGuard "Надсилає запити з токеном доступу" "JSON/HTTPS"
    authGuard -> projectCtl "Передає автентифікований запит"
    authGuard -> versionCtl "Передає автентифікований запит"
    authGuard -> commentCtl "Передає автентифікований запит"
    authGuard -> repos "Читає облікові дані користувача"
    projectCtl -> projectMgr "Викликає сценарії проєкту"
    versionCtl -> versionMgr "Передає файл нової версії або запит на перегляд"
    commentCtl -> commentMgr "Передає коментар із таймкодом"
    projectMgr -> repos "Читає й зберігає проєкти"
    versionMgr -> repos "Читає проєкт і зберігає нову версію"
    versionMgr -> storageAdapter "Передає файл на збереження, запитує посилання"
    commentMgr -> repos "Зберігає коментар і змінений проєкт"
    commentMgr -> notifyAdapter "Передає запит на сповіщення монтажера" "" "Async"
    repos -> db "Читає й записує дані" "SQL/TCP"
    notifyAdapter -> db "Додає лист у чергу notification" "SQL/TCP"
    storageAdapter -> storage "Завантажує файл, створює підписане посилання" "HTTPS (S3 API)"
    // Розгортання
    prod = deploymentEnvironment "Production" {
      deploymentNode "Пристрій користувача" "" "ПК, Google Chrome 115+ або Safari 16+" {
        webInst = containerInstance web
      }
      deploymentNode "Amazon Web Services" "" "Регіон eu-central-1" {
        deploymentNode "Сервер застосунків" "" "Amazon EC2, Ubuntu Server 24.04 LTS, Docker Engine" {
          proxy = infrastructureNode "Зворотний проксі" "TLS, роздача статичних файлів SPA, маршрутизація /api, ліміт запиту 2 ГБ" "nginx"
          apiInst = containerInstance api
          workerInst = containerInstance worker
        }
        deploymentNode "Керована СКБД" "" "Amazon RDS, Multi-AZ" {
          deploymentNode "MySQL" "" "MySQL 8.0" {
            dbInst = containerInstance db
          }
        }
      }
    }
    webInst -> proxy "Завантажує SPA й надсилає запити до API" "HTTPS, порт 443"
    proxy -> apiInst "Передає запити до API" "HTTP, порт 3000"
  }
  views {
    systemContext timesync "Context" "Діаграма системного контексту TimeSync" {
      include *
      autoLayout lr
    }
    container timesync "Containers" "Діаграма контейнерів TimeSync" {
      include *
      // зв'язок показано на діаграмі контексту
      exclude relationship==mail->editor
      autoLayout tb
    }
    component api "Components" "Діаграма компонентів контейнера TimeSync API" {
      include *
      // зв'язок показано на діаграмі контейнерів
      exclude relationship==web->storage
      autoLayout tb
    }
    dynamic timesync "UC07" "Динамічна діаграма UC-07 «Залишити коментар з таймкодом»" {
      client -> web "Натискає «Коментувати» й вводить текст правки; таймкод фіксує плеєр"
      web -> api "Надсилає коментар із таймкодом, версією й автором"
      api -> db "Читає проєкт за версією й перевіряє, чи дозволено коментувати"
      api -> db "Зберігає коментар"
      api -> db "Додає лист монтажеру в чергу notification"
      api -> db "Змінює статус проєкту на «На доопрацюванні» й записує status_change"
      worker -> db "Отримує лист у черзі"
      worker -> mail "Надсилає email-сповіщення монтажеру"
      mail -> editor "Доставляє лист про новий коментар"
      worker -> db "Позначає лист надісланим"
      autoLayout lr
    }
    deployment timesync prod "Deployment" "Діаграма розгортання, середовище Production" {
      include *
      // запити від браузера проходять через зворотний проксі
      exclude relationship==webInst->apiInst
      autoLayout lr
    }
    styles {
      element "Element" {
        color #ffffff
      }
      element "Person" {
        shape Person
        background #08427b
      }
      element "Software System" {
        background #438dd5
      }
      element "External" {
        background #8b8b8b
      }
      element "Container" {
        background #438dd5
      }
      element "Browser" {
        shape WebBrowser
      }
      element "Database" {
        shape Cylinder
      }
      element "Component" {
        background #b7d6f4
        color #000000
      }
      element "Infrastructure Node" {
        background #e5e5e5
        color #000000
      }
      relationship "Relationship" {
        style dashed
      }
      relationship "Async" {
        style dotted
      }
      element "Deployment Node" {
        color #000000
      }
    }
  }
}
