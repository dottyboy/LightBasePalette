# Promjene

## 0.1.0-alpha.2

* Čarobnjak za forme bez popisa polja uzima sva polja (prije je nastajala prazna forma).
* Podforme i tablični prikazi nad jednostavnim upitom (samo izbor stupaca) zadržavaju nazive umjesto ključeva, natpise polja te formate datuma i iznosa.
* Forme u dva stupca su uže i stanu u običan prozor s otvorenim bočnim izbornikom.
* Primjer Northwind: popunjene prazne forme, popis narudžbi na formi kupca, uredni natpisi i ukupni iznos narudžbe.

## 0.1.0-alpha.1 (prvo izdanje)

* Graditelj poslovnih aplikacija: tablice, forme, upiti, izvješća, izbornik, korisnici i prava; 4GL i PascalScript; baze SQLite, PostgreSQL, MariaDB.
* Vlastite kontrole neovisne o sučelju (Qt/GTK): polja, popisi, kalendari, tablica s potkarticama, uređivač formatiranog teksta, stablo, ikone;
  novi prikazi forme: kanban ploča, nadzorna ploča (prekidači, alarmi), tjedni raspored (vremenska crta).
* Primjer „Proizvodni procesi” (procesi.opis) s MQTT mostom, simulatorom, generatorom ESPHome konfiguracija i povezivanjem više lokacija.
* Poznata ograničenja: nema ručnog ispitivanja cijelog sučelja; samo Linux/Qt6; središnja baza za više lokacija je SQLite (ne Postgres);
  raspored se na ESP32 ne sprema u flash; fiskalizacija nije u izdanju.
