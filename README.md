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