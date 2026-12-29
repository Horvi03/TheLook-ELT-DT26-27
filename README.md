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
## **2 Dimenzionálny model**