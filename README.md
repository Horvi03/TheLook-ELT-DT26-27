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
