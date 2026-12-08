# Promjene

## 0.1.0-alpha.4

* **Popravljeno:** naredbe makro jezika `set`, `visible`, `enabled`, `caption`, `ask`, `input`, `copyrows`, `fetch`, `backup`, `exporttable`, `importtable`, `copyfile`, `mailto`, `openurl`, `compact`, `wait`, `beep` i `run4gl` pokrenute s forme (gumbom ili makroom) tiho su se preskakale.
* **Popravljeno:** dugi ili oblikovani tekst u izvješću, prelomljen u više redaka, crtao se drugim fontom pa su se riječi preklapale.
* Dopisi: kvačica *Pravi podaci* pokazuje gotove listove svakog primatelja, i prije spremanja; poglavlje o dopisima u priručniku prepisano.
* Zapisnik testiranja: `tools/make_testbook.py` iz plana testiranja (`docs/TEST-PLAN.md`) izradi TyphAccess bazu s formom za bilježenje rezultata.

## 0.1.0-alpha.3

* Dopisi se uređuju na A4 listu onako kako će izaći (WYSIWYG): oblikovanje teksta, polja kao nedjeljive pločice, tablica stavki u listu sa širinama stupaca koje se povlače mišem.
* Zaglavlje i podnožje na svakom listu, brojevi stranica (`[stranica]`, `[stranica_ukupno]`), logo i potpis (Aplikacija → Poslovanje → Podaci o tvrtki) s veličinom koja se povlači mišem.
* Pregled, PDF i Word zadržavaju oblikovanje i slike; PDF sada crta i podcrtani tekst.
* Stari dopisi rade kao prije i u uređivaču se otvaraju već oblikovani.
* Poznata ograničenja: u listu se vidi najviše 5 redaka tablice; u Wordu zaglavlje i podnožje stoje na početku i kraju svakog dopisa (ne kao Wordovo zaglavlje stranice); priručnik u programu još opisuje stari način pisanja dopisa.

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
