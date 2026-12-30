# **ELT proces datasetu TheLook Ecommerce pomocou PostgreSQL a DBT**
---
## **1. Úvod a popis zdrojových dát**
TheLook je vzorový dataset internetového obchodu s oblečením. Eviduje zákazníkov, produkty a distribučné centrá, skladové zásoby, objednávky a ich položky a správanie návštevníkov na webe. V tomto projekte analyzujeme dáta o predaji, logistike a správaní zákazníkov. 
Dáta podporujú biznis proces **online predaja**: zákazník navštívi web (udalosti), vloží tovar do košíka a vytvorí objednávku, tovar sa vyberie zo skladu distribučného centra, odošle sa, doručí, prípadne vráti.
Cieľom je analyzovať:
- predajnosť produktov, kategórií, značiek a oddelení,
- ziskovosť predaja (rozdiel medzi predajnou a nákupnou cenou),
- vývoj počtu objednávok a tržieb v čase,
- geografické rozloženie zákazníkov a zdroje návštevnosti,
- výkonnosť distribučných centier.
  
Zdrojové dáta pochádzajú z datasetu dostupného [tu](https://www.kaggle.com/datasets/daichiuchigashima/thelook-ecommerce). Dataset obsahuje sedem hlavných tabuliek:
- `users` - informácie o zákazníkoch
- `products` - informácie o produktoch
- `distribution_centers` - informácie o distribučných centrách
- `inventory_items` - jednotlivé kusy tovaru na sklade
- `orders` - informácie o objednávkach
- `order_items` - položky objednávok
- `events` - udalosti na webe (zobrazenia, košík, nákup)

Účelom ELT procesu bolo tieto dáta pripraviť, transformovať a sprístupniť pre viacdimenzionálnu analýzu.

---
### **1.1 Dátová architektúra**

### **ERD diagram**
Zdrojové dáta sú usporiadané v relačnom modeli, ktorý je znázornený na **entitno-relačnom diagrame (ERD)**:

<p align="center">
  <img src="TheLook_ERD.png" alt="ERD Schema">
  <br>
  <em>Obrázok 1 Entitno-relačná schéma TheLook Ecommerce</em>
</p>

---
## **2. Dimenzionálny model**

V ukážke bola navrhnutá **schéma hviezdy (star schema)** podľa Kimballovej metodológie, ktorá obsahuje 1 tabuľku faktov **`fact_orders`**, ktorá je prepojená s nasledujúcimi 6 dimenziami:
- **`dim_customer`** - demografické a geografické údaje o zákazníkoch a zdroj, z ktorého zákazník prišiel (traffic_source)
- **`dim_product`** - údaje o produktoch
- **`dim_distribution_center`** - distribučné centrá, z ktorých sa tovar expeduje (názov a poloha)
- **`dim_order_status`** - stavy položiek objednávky
- **`dim_date`** - kalendárne údaje o dni predaja (deň, mesiac, rok, štvrťrok, názov dňa a mesiaca)
- **`dim_time`** - časové údaje (hodina, minúta, sekunda, časť dňa)

Štruktúra hviezdicového modelu je znázornená na diagrame nižšie. Diagram ukazuje prepojenia medzi faktovou tabuľkou a dimenziami, čo zjednodušuje pochopenie a implementáciu modelu. V projekte používame vrstevnú architektúru Bronze → Silver → Gold → Reporting.

<p align="center">
  <img src="TheLook_star_schema.png" alt="Star Schema">
  <br>
  <em>Obrázok 2 Schéma hviezdy pre TheLook Ecommerce</em>
</p>

### **SCD Typy**:
- **Typ 0** majú `dim_date`, `dim_time` a `dim_order_status`. Ide o číselníky, ktorých atribúty sa po vytvorení nemenia (kalendárne a časové údaje sú pevné a zoznam stavov je malý a stabilný). Zmena stavu konkrétnej položky objednávky sa eviduje vo faktovej tabuľke, nie v dimenzii.
- **Typ 1** (stará hodnota sa prepíše) majú `dim_customer`, `dim_product` a `dim_distribution_center`. Zdrojové dáta neobsahujú históriu zmien, takže pri zmene adresy, ceny alebo polohy sa hodnota jednoducho prepíše a história sa neudržiava.

### **Faktová tabuľka fact_order_items**
- **Primárny kľúč**: `order_item_id`
- **Cudzie kľúče**: `customer_id`, `product_id`, `center_id`, `status_id`, `date_id`, `time_id`
- **Metriky**: `sale_price` (predajná cena položky) a `profit` (zisk, vypočítaný ako rozdiel predajnej a nákupnej ceny)

---
## **3. ELT proces pomocou DBT**
ETL proces pozostáva z troch hlavných fáz: `extrahovanie` (Extract), `načítanie` (Load) a `transformácia` (Transform). Tento proces bol implementovaný pomocou DBT s cieľom pripraviť zdrojové dáta zo staging vrstvy do viacdimenzionálneho modelu vhodného na analýzu a vizualizáciu. Pomocou DBT bol vytvorený tento projekt, ktorý má nasledovnú štruktúru:

```text
thelook_dbt/
├── dbt_project.yml                # hlavný konfiguračný súbor projektu a materializácií
├── analyses/                      # priečinok obsahujúci analytické grafy vyexportované z pgAdmin
│   ├── analytic_queries.sql       # SQL súbor obsahujúci analytické príkazy spúšťané cez Query Builder
├── models/                        # SQL modely pre silver a gold vrstvu a reportovanie
│   ├── sources.yml                # konfiguračný súbor pre informáciu o zdrojových údajoch
│   ├── schema.yml                 # konfiguračný súbor pre testovanie atribútov dimenzií a tabuľky faktov
│   ├── staging/                   # silver vrstva pozostávajúca z staging modelov
│   ├── marts/                     # gold vrstva obsahujúca dimenzie a faktovú tabuľku
│   └── reporting/                 # dbt reporting modely
└── ingestion/                     # priečinok obsahujúci SQL import zdrojových dát do bronze vrstvy pomocou príkazu \COPY
    └── data/                      # zdrojové CSV súbory
```

V modeloch používame `source()` na pomenovanie zdrojových bronze tabuliek a `ref()` na odkazovanie medzi DBT modelmi. 

---
### **3.1 Extract (Extrahovanie dát)**
Dáta zo zdrojového datasetu (formát `.csv`) boli nahraté do priečinka `ingestion/data`. Súbory majú podobnú štruktúru, kde oddeľovačom je **čiarka**.
Súbor `events.csv` v repozitári obsahuje prvých iba __100 000__ riadkov pôvodného datasetu (úplný súbor má 366 MB a presahuje limit GitHubu 100 MB, takže nám ho nedovolí na GitHub pushnúť). Tabuľka `events` sa v dimenzionálnom modeli nepoužíva, takže nemá vplyv na fakt ani dimenzie.

---
### **3.2 Load (Načítanie dát)**

Dáta zo zdrojového datasetu (formát `.csv`) boli nahraté do Postgre databázy s názvom `thelook_dbt` prostredníctvom SQL súboru `ingestion/ingestion.sql`, čím vznikla schema `bronze`. Pre každý zdrojový súbor vznikla jedna tabuľka (`users`, `products`, `distribution_centers`, `inventory_items`, `orders`, `order_items`, `events`) a naplnená bola príkazom `\COPY`. Pre každú tabuľku sme použili podobný príkaz:

```sql
\COPY bronze.users (id, first_name, last_name, email, age, gender, state, street_address, postal_code, city, country, latitude, longitude, traffic_source, created_at)
FROM 'ingestion/data/users.csv'
WITH (FORMAT CSV, DELIMITER ',', HEADER TRUE)
```

Klientsky príkaz `\COPY` bol spustený cez **`psql`** z koreňa projektu:

#### Príkaz spustenia:
```bash
psql -h localhost -U postgres -d thelook_dbt -f ingestion/ingestion.sql
```

Všetky stĺpce v bronze vrstve sú typu `TEXT`, aby sa pri načítaní žiadna hodnota nestratila ani nezlyhala na type. Pretypovanie na `INT`, `NUMERIC` a `TIMESTAMP` sa robí až v staging vrstve. Stĺpce `_source_file` a `_loaded_at` slúžia ako základné technické metadáta načítania (z ktorého súboru a kedy riadok pochádza). Skript je opakovane spustiteľný, pretože pred načítaním tabuľky vyprázdni (`TRUNCATE`) v rámci jednej transakcie, takže opakované spustenie dáta nezdvojí.

---
### **3.3 Transform (Transformácia dát)**

V tejto fáze boli dáta z bronze vrstvy vyčistené, pretypované a pripravené do dimenzionálneho modelu. Transformácie prebiehajú v DBT v troch vrstvách: **silver** (staging), **gold** (marts) a **reporting**. DBT k názvu schémy pripája prefix z `profiles.yml`, preto sa vrstvy v databáze volajú `public_silver`, `public_gold` a `public_reporting`.

---
#### **3.3.1 Silver vrstva**

Silver vrstva (`models/staging/`) obsahuje päť modelov: `stg_users`, `stg_products`, `stg_distribution_centers`, `stg_inventory_items` a `stg_order_items`. Tabuľky `orders` a `events` sú v bronze vrstve načítané, ale model ich nepotrebuje, preto pre ne staging model nevznikol.

Všetky stĺpce v bronze vrstve sú typu `TEXT`, takže staging vrstva robí tri veci:
- **čistenie:** `TRIM` odstráni medzery a `NULLIF(TRIM(x), '')` zmení prázdne reťazce na `NULL`,
- **casty:** texty sa pretypujú na `INT`, `NUMERIC` a `TIMESTAMP` (príponu `UTC` v časoch PostgreSQL pri type `TIMESTAMP` ignoruje),
- **deduplikáciu:** window function `ROW_NUMBER()` ponechá pri opakovane načítanom riadku len ten posledný podľa `_loaded_at`.

V konfigurácii projektu `dbt_project.yml` je materializácia silver vrstvy nastavená na `view`.

#### Príklad kódu (`stg_order_items.sql`):
```sql
WITH ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY id ORDER BY _loaded_at DESC) AS rn
    FROM {{ source('bronze', 'order_items') }}
)
SELECT
    NULLIF(TRIM(id), '')::INT AS order_item_id,
    NULLIF(TRIM(order_id), '')::INT AS order_id,
    NULLIF(TRIM(user_id), '')::INT AS customer_id,
    NULLIF(TRIM(product_id), '')::INT AS product_id,
    NULLIF(TRIM(inventory_item_id), '')::INT AS inventory_item_id,
    TRIM(status) AS status,
    NULLIF(TRIM(created_at), '')::TIMESTAMP AS created_at,
    NULLIF(TRIM(shipped_at), '')::TIMESTAMP AS shipped_at,
    NULLIF(TRIM(delivered_at), '')::TIMESTAMP AS delivered_at,
    NULLIF(TRIM(returned_at), '')::TIMESTAMP AS returned_at,
    NULLIF(TRIM(sale_price), '')::NUMERIC(10,2) AS sale_price
FROM ranked
WHERE rn = 1
```
Zdrojová tabuľka sa v modeli volá cez `source('bronze', 'order_items')`, prepojenie s databázou teda vytvára DBT. Ostatné staging modely majú rovnaký tvar.

---
#### **3.3.2 Gold vrstva**

Priečinok `models/marts/` obsahuje šesť dimenzií a faktovú tabuľku `fact_order_items`. Všetky modely sa vytvárajú z staging modelov cez `ref()` a ukladajú sa ako tabuľky. Pri každom spustení `dbt run` sa prebudujú z aktuálnych údajov, takže nevznikajú duplicitné riadky.

| Dimenzia | Obsah | Typ SCD |
|---|---|---|
| `dim_customer` | demografické a geografické údaje zákazníka, zdroj návštevnosti | Typ 1 |
| `dim_product` | názov, značka, kategória, oddelenie, SKU, ceny | Typ 1 |
| `dim_distribution_center` | názov a poloha distribučného centra | Typ 1 |
| `dim_order_status` | stavy položiek objednávky | Typ 0 |
| `dim_date` | kalendárne údaje dňa predaja | Typ 0 |
| `dim_time` | hodina, minúta, sekunda a časť dňa | Typ 0 |

#### Príklad kódu (`dim_customer.sql`):
```sql
SELECT
    customer_id, first_name, last_name, email, age, gender,
    city, state, country, street_address, postal_code, traffic_source
FROM {{ ref('stg_users') }}
```
Podobne sú riešené `dim_product` a `dim_distribution_center`.

Dimenzia `dim_order_status` nemá vo zdrojových dátach vlastnú tabuľku, preto sa vytvára z odlišných hodnôt stĺpca `status` a identifikátor sa prideľuje pomocou `ROW_NUMBER()`:
```sql
SELECT
    ROW_NUMBER() OVER (ORDER BY status) AS status_id,
    status AS status_name
FROM (
    SELECT DISTINCT status
    FROM {{ ref('stg_order_items') }}
    WHERE status IS NOT NULL
) s
```

Dimenzia `dim_date` je súvislý kalendár od najstaršieho po najnovší predaj, vrátane dní bez predaja. Obsahuje deň, mesiac, rok, štvrťrok, deň v týždni a názvy dňa a mesiaca:
```sql
WITH bounds AS (
    SELECT MIN(created_at)::DATE AS d_min, MAX(created_at)::DATE AS d_max
    FROM {{ ref('stg_order_items') }}
),
calendar AS (
    SELECT GENERATE_SERIES(d_min, d_max, INTERVAL '1 day')::DATE AS full_date
    FROM bounds
)
SELECT
    TO_CHAR(full_date, 'YYYYMMDD')::INT AS date_id,
    full_date,
    EXTRACT(DAY FROM full_date)::INT AS day,
    EXTRACT(MONTH FROM full_date)::INT AS month,
    EXTRACT(YEAR FROM full_date)::INT AS year,
    EXTRACT(QUARTER FROM full_date)::INT AS quarter,
    EXTRACT(ISODOW FROM full_date)::INT AS day_of_week,
    TRIM(TO_CHAR(full_date, 'Day')) AS day_name,
    TRIM(TO_CHAR(full_date, 'Month')) AS month_name
FROM calendar
```

Dimenzia `dim_time` obsahuje všetkých 86 400 sekúnd dňa s dopočítanou časťou dňa:
```sql
WITH seconds AS (
    SELECT GENERATE_SERIES(0, 86399) AS sec_of_day
)
SELECT
    (sec_of_day / 3600) * 10000 + ((sec_of_day % 3600) / 60) * 100 + (sec_of_day % 60) AS time_id,
    MAKE_TIME(sec_of_day / 3600, (sec_of_day % 3600) / 60, (sec_of_day % 60)::DOUBLE PRECISION) AS full_time,
    sec_of_day / 3600 AS hour,
    (sec_of_day % 3600) / 60 AS minute,
    sec_of_day % 60 AS second,
    CASE
        WHEN sec_of_day / 3600 < 6  THEN 'Night'
        WHEN sec_of_day / 3600 < 12 THEN 'Morning'
        WHEN sec_of_day / 3600 < 18 THEN 'Afternoon'
        ELSE 'Evening'
    END AS time_of_day
FROM seconds
```

**Typy SCD.** Kalendár, čas a stavy objednávky (`dim_date`, `dim_time`, `dim_order_status`) majú `SCD Typ 0`: ide o číselníky, ktorých existujúce záznamy sa po vytvorení nemenia a pribúdať môžu iba nové. Zmena stavu konkrétnej položky objednávky sa nezapisuje do dimenzie, ale do faktovej tabuľky. Dimenzie `dim_customer`, `dim_product` a `dim_distribution_center` majú `SCD Typ 1`, čiže pri zmene atribútu (adresa zákazníka, cena produktu) sa stará hodnota prepíše. Zdrojové dáta totiž neobsahujú históriu zmien a analýza ju nevyžaduje. Ak by bolo potrebné históriu sledovať (napríklad zmeny cien produktov), dala by sa dimenzia previesť na `SCD Typ 2` pomocou DBT snapshotov.

**Faktová tabuľka.** Model `fact_order_items` má zrnitosť jedna položka objednávky. Spája staging model položiek objednávok so skladovými položkami (nákupná cena a distribučné centrum) a so stavovou dimenziou. Metrika `profit` je rozdiel predajnej a nákupnej ceny kusu.

Faktová tabuľka obsahuje dve **window functions**:
- `item_seq_in_order`: poradie položky v rámci objednávky (`ROW_NUMBER`),
- `customer_cumulative_sales`: priebežný súčet nákupov zákazníka v čase (`SUM OVER`).

Kľúče `date_id` a `time_id` sa odvodzujú z času vytvorenia položky objednávky.

#### Príklad kódu (`fact_order_items.sql`):
```sql
WITH items AS (
    SELECT
        oi.order_item_id, oi.order_id, oi.inventory_item_id,
        oi.customer_id, oi.product_id,
        ii.distribution_center_id AS center_id,
        oi.status, oi.created_at, oi.sale_price, ii.cost
    FROM {{ ref('stg_order_items') }} oi
    LEFT JOIN {{ ref('stg_inventory_items') }} ii
        ON ii.inventory_item_id = oi.inventory_item_id
)
SELECT
    i.order_item_id,
    i.order_id,
    i.inventory_item_id,
    i.customer_id,
    i.product_id,
    i.center_id,
    s.status_id,
    TO_CHAR(i.created_at, 'YYYYMMDD')::INT AS date_id,
    TO_CHAR(i.created_at, 'HH24MISS')::INT AS time_id,
    i.sale_price,
    i.sale_price - i.cost AS profit,
    ROW_NUMBER() OVER (
        PARTITION BY i.order_id
        ORDER BY i.order_item_id
    ) AS item_seq_in_order,
    SUM(i.sale_price) OVER (
        PARTITION BY i.customer_id
        ORDER BY i.created_at, i.order_item_id
    ) AS customer_cumulative_sales
FROM items i
JOIN {{ ref('dim_order_status') }} s ON s.status_name = i.status
```

**Poznámka k `time_id`.** Pôvodne sa `time_id` skladal z hodiny, minúty a sekundy cez `EXTRACT(SECOND ...)::INT`. Niektoré časy v dátach majú zlomky sekundy (napríklad `10:20:59.7`) a pretypovanie ich zaokrúhlilo na `60`, čím vznikol neplatný kľúč, ktorý v `dim_time` neexistuje. Chybu odhalil test `relationships` (32 riadkov). `TO_CHAR(..., 'HH24MISS')` zlomky sekundy odreže, takže kľúč je vždy platný.

---
### **3.4 Spúšťanie DBT a dátové testy**

Príkazy boli spúšťané z priečinka DBT projektu v prostredí Anaconda pre PostgreSQL databázu `[doplňte názov databázy]`:

```bash
dbt debug      # overenie nastavenia a pripojenia
dbt run        # vytvorenie všetkých modelov
dbt test       # spustenie dátových testov
```

Príkaz `dbt build` robí obe posledné kroky naraz. V `dbt_project.yml` sú modely staging materializované ako `view`, marts a reporting ako `table`, každá vrstva do vlastnej schémy:

```yaml
models:
  thelook_dbt:
    staging:
      +materialized: view
      +schema: silver
    marts:
      +materialized: table
      +schema: gold
    reporting:
      +materialized: table
      +schema: reporting
```

Súbor `models/schema.yml` definuje 20 dátových testov. Pri každej dimenzii sa overuje jedinečnosť a neprázdnosť kľúča (`unique`, `not_null`) a pri faktovej tabuľke aj to, že každý cudzí kľúč existuje v príslušnej dimenzii (`relationships`). Testy automaticky nevytvárajú v PostgreSQL obmedzenia `PRIMARY KEY` ani `FOREIGN KEY`, iba kontrolujú dáta.

#### Príklad kódu:
```yaml
version: 2

models:
  - name: dim_customer
    columns:
      - name: customer_id
        tests: [unique, not_null]

  - name: fact_order_items
    columns:
      - name: order_item_id
        tests: [unique, not_null]
      - name: customer_id
        tests:
          - relationships:
              to: ref('dim_customer')
              field: customer_id
```

---
## **4. Analytické reporty a vizualizácia dát v pgAdmin**

V tomto projekte bolo pripravených **šesť dbt reportingových modelov** (`models/reporting/`), ktoré pri `dbt run` vznikajú ako tabuľky v schéme `public_reporting`. Všetky dotazy spúšťané v Query Tool v pgAdmin sa nachádzajú v `analyses/analytic_queries.sql`, exportované grafy sa nachádzajú v priečinku `analyses/`. Dotazy boli spustené jednotlivo v pgAdmin a následne vizualizované cez **Graph Visualiser** a exportované ako obrázok.

---
### **Graf 1: Vývoj tržieb a zisku podľa mesiacov**
Táto vizualizácia zobrazuje mesačné tržby a zisk od roku 2019 do mája 2022. Z čiarového grafu je vidieť, že tržby aj zisk dlhodobo rastú, pričom rast sa v roku 2022 výrazne zrýchľuje. Zisk sleduje tržby a tvorí približne polovicu z nich. Najvyššie hodnoty dosahuje máj 2022 (približne 1,06 mil. tržieb a 0,55 mil. zisku). Posledný mesiac (jún 2022) je z grafu vynechaný, pretože dáta končia 12. 6. 2022 a neúplný mesiac by pôsobil ako prudký pokles predaja. Na osi X sa kvôli čitateľnosti zobrazuje každý druhý mesiac, graf však obsahuje hodnoty za všetky mesiace.

```sql
SELECT month_start, revenue, profit
FROM public_reporting.rpt_monthly_sales
WHERE month_start < (
    SELECT DATE_TRUNC('month', MAX(created_at))
    FROM public_silver.stg_order_items
)
ORDER BY month_start;
```

<p align="center">
  <img src="thelook_dbt/analyses/rpt_monthly_sales.png" alt="Graf 1">
  <br>
  <em>Graf 1 Vývoj tržieb a zisku podľa mesiacov</em>
</p>

---
### **Graf 2: Tržby podľa produktových kategórií**
Táto vizualizácia zobrazuje desať produktových kategórií s najvyššími tržbami. Najvyššie tržby majú kategórie `Outerwear & Coats` (približne 1,3 mil.) a `Jeans` (približne 1,25 mil.), ktoré spolu tvoria približne tretinu tržieb zobrazených kategórií. Nasleduje `Sweaters` (približne 0,85 mil.). Ostatné kategórie, od `Swim` po `Dresses`, majú tržby v rozmedzí približne 0,45 až 0,65 mil. a medzi sebou sa líšia len málo.

```sql
SELECT category, revenue
FROM public_reporting.rpt_category_sales
ORDER BY revenue DESC
LIMIT 10;
```

<p align="center">
  <img src="thelook_dbt/analyses/rpt_category_sales.png" alt="Graf 2">
  <br>
  <em>Graf 2 Tržby podľa produktových kategórií</em>
</p>

---
### **Graf 3: Tržby podľa krajín**
Táto vizualizácia zobrazuje desať krajín s najvyššími tržbami. Najvyššie tržby pochádzajú z `China` (približne 3,65 mil.), nasleduje `United States` (približne 2,4 mil.) a `Brasil` (približne 1,6 mil.). Tieto tri krajiny tvoria väčšinu tržieb zobrazených krajín. Ostatné krajiny (`South Korea`, `France`, `United Kingdom`, `Germany`, `Spain`) majú tržby približne 0,4 až 0,6 mil. a najnižšie tržby medzi zobrazenými majú `Japan` a `Australia` (približne 0,25 mil.).

```sql
SELECT country, revenue
FROM public_reporting.rpt_country_sales
ORDER BY revenue DESC
LIMIT 10;
```

<p align="center">
  <img src="thelook_dbt/analyses/rpt_country_sales.png" alt="Graf 3">
  <br>
  <em>Graf 3 Tržby podľa krajín</em>
</p>

---
### **Graf 4: Podiel stavov položiek objednávok**
Táto vizualizácia zobrazuje, v akých stavoch sa nachádzajú položky objednávok. Z koláčového grafu vidno, že najväčší podiel majú položky v stave `Shipped`, nasledujú `Complete` a `Processing`. Zrušené položky (`Cancelled`) tvoria približne 15 % a vrátené (`Returned`) približne 10 %. Približne štvrtina položiek teda skončila zrušením alebo vrátením.

```sql
SELECT status_name, share_pct
FROM public_reporting.rpt_order_status
ORDER BY share_pct DESC;
```

<p align="center">
  <img src="thelook_dbt/analyses/rpt_order_status.png" alt="Graf 4">
  <br>
  <em>Graf 4 Podiel stavov položiek objednávok</em>
</p>

---
### **Graf 5: Tržby podľa zdroja návštevnosti**
Táto vizualizácia zobrazuje, ktorý zdroj návštevnosti (`traffic_source`) privádza zákazníkov s najvyššími tržbami. S veľkým odstupom vedie zdroj `Search` (približne 7,5 mil.), ktorý prináša približne 70 % všetkých tržieb. Nasledujú `Organic` (približne 1,6 mil.), `Facebook` (približne 0,6 mil.), `Email` (približne 0,5 mil.) a `Display` (približne 0,4 mil.). Z grafu vyplýva, že predaj je výrazne závislý od vyhľadávania.

```sql
SELECT traffic_source, revenue
FROM public_reporting.rpt_traffic_source_sales
ORDER BY revenue DESC;
```

<p align="center">
  <img src="thelook_dbt/analyses/rpt_traffic_source_sales.png" alt="Graf 5">
  <br>
  <em>Graf 5 Tržby podľa zdroja návštevnosti</em>
</p>

---
### **Graf 6: Priemerná doba doručenia podľa distribučného centra**
Táto vizualizácia zobrazuje priemernú dobu doručenia položiek objednávok podľa distribučného centra a slúži ako kontrola, že doručovanie funguje vo všetkých centrách. Zo stĺpcového grafu vidno, že všetkých 10 centier doručuje v priemere približne za 3 dni a rozdiely medzi nimi sú minimálne. Najrýchlejšie je centrum `New Orleans LA` a najpomalšie `Houston TX`. Výkon logistiky teda nezávisí od distribučného centra a doručovanie je v rámci siete vyrovnané.

```sql
SELECT center_name, avg_days_to_deliver
FROM public_reporting.rpt_delivery_by_center
ORDER BY avg_days_to_deliver;
```

<p align="center">
  <img src="thelook_dbt/analyses/rpt_delivery_by_center.png" alt="Graf 6">
  <br>
  <em>Graf 6 Priemerná doba doručenia podľa distribučného centra</em>
</p>

---

**Autori:** Martin Horváth a Adrián Čiffáry
