# Dopisi

![Uređivač dopisa: postavke lijevo, desno A4 list s poljima, tablicom i logotipom](slike/dopis-uredjivac.png)

![Pregled dopisa: opomena s logotipom, tablicom neplaćenih računa i potpisom](slike/dopis-pregled.png)

**Dopis** je tekst s poljima i tablicom, kao Wordovo „spajanje korespondencije”: za svaki redak izvora (primatelja) program složi jedan dopis na novoj stranici.
Tipičan primjer je **opomena**: svakoj firmi koja duguje ide dopis s popisom neplaćenih računa i ukupnim iznosom.
Dopis pišeš na A4 listu onako kako će izaći. Isti dopis možeš pregledati, ispisati, spremiti kao **PDF** ili **Word (.docx)**.

Dopisi imaju vlastitu karticu **Dopisi** i izbornik **Dopis**: *Novi dopis…*, *Uredi dopis*, *Pregled*, *Spremi kao Word (.docx)…*, *Spremi kao PDF…*, *Obriši dopis*.

## Što se zadaje lijevo

| Polje | Značenje |
|---|---|
| **Primatelji** | tablica ili spremljeni upit; jedan dopis po retku |
| **Filter** | SQL uvjet koji bira primatelje, npr. `id IN (SELECT partner_id FROM racuni WHERE placeno = 0)` (samo firme s neplaćenim računima) |
| **SQL stavki** | upit koji daje retke tablice u dopisu; `{polje}` je vrijednost polja primatelja, npr. `WHERE partner_id = {id}` |
| **Stupci tablice** | po jedan redak `polje|Naslov|oblik|poravnanje|udio`; oblik npr. `0.00`, poravnanje `left`/`right`/`center`, udio je relativna širina stupca. Prazno = svi stupci upita |
| **Zbroj stupca**, **Naziv zbroja** | stupac čiji se zbroj ispisuje u zadnjem retku tablice i kao `[ukupno]`; tekst tog retka |
| **Veličina slova** | osnovna veličina teksta dopisa, u točkama zaslona (zadano 15) |

## Pisanje na listu

* Tekst se piše i oblikuje izravno na listu: podebljano, kurziv, podcrtano, boja, veličina, poravnanje, natuknice, poništavanje (**Ctrl+Z**).
* **Polje** je pločica, npr. `‹naziv›`: ubaci ga s popisa iznad lista ili utipkaj `[naziv]`. Pločica se briše i premješta cijela.
* **Tablica stavki** (`[tablica]`) stoji u vlastitom retku. U listu se vide redci prvog primatelja (najviše 5), a **širine stupaca** mijenjaš povlačenjem crte između njih.
* **Logo i potpis** (`[logo]`, `[potpis]`) stoje u vlastitom retku; veličinu mijenjaš povlačenjem kvadratića u kutu slike. Slike se zadaju u *Aplikacija → Poslovanje → Podaci o tvrtki* (PNG ili JPEG, najviše 1,5 MB) i vrijede za sve dopise u bazi.

![Podaci o tvrtki: naziv, adresa, IBAN, logo i potpis](slike/podaci-o-tvrtki.png)

## Zaglavlje, podnožje i broj stranice

Gumbima **Zaglavlje…** i **Podnožje…** (ili dvoklikom na vrh odnosno dno lista) upisuje se tekst koji se ponavlja na svakom listu.
U njima rade polja, slike i `[stranica]` / `[stranica_ukupno]`, brojani posebno za svakog primatelja.

## Pravi podaci

Kvačica **Pravi podaci** umjesto uređivača pokazuje gotove listove jednog primatelja, onakve kakvi će se ispisati, a strelicama `<` `>` listaš primatelje.
Tako prije ispisa vidiš čiji je naziv predug ili čija tablica prelazi na drugi list. Prikaz koristi ono što je upravo upisano, i prije spremanja.
Za uređivanje makni kvačicu.

## Oznake u tekstu

| Oznaka | Daje |
|---|---|
| `[polje]` | vrijednost polja primatelja (datumi se ispisuju kao `dd.mm.gggg`) |
| `[polje|0.00]` | isto s oblikom |
| `{izraz}` | rezultat izraza, npr. `{Zaokruzi([dug] * 1.1, 2)}` |
| `[tablica]` | (sama u retku) tablica stavki |
| `[logo]`, `[potpis]` | (sama u retku) slika iz podataka o tvrtki |
| `[ukupno]` | zbroj stupca *Zbroj stupca* (oblik `0.00`) |
| `[stavki]` | broj redaka tablice |
| `[datum]`, `[vrijeme]`, `[korisnik]` | današnji datum, vrijeme, prijavljeni korisnik |
| `[firma_naziv]`, `[firma_adresa]`, `[firma_mjesto]`, `[firma_iban]` | podaci o tvrtki |
| `[stranica]`, `[stranica_ukupno]` | samo u zaglavlju i podnožju |

Ako tablica ne stane na list, nastavlja se na sljedećem s ponovljenim zaglavljem tablice.

## Stariji dopisi

Dopis napisan kao običan tekst (`>` desno, `^` sredina, `#` podebljano na početku retka) radi i dalje. Kad ga otvoriš u uređivaču, te su oznake već pretvorene u oblikovanje, a u novom se obliku sprema tek na **Spremi**.
Gotov primjer takvog dopisa je u *Baza → Nova: primjer s blokovima (mali obrt)…*: dopis **Opomena**, s gumbima *Opomene dužnicima (pregled)* i *Opomene u Word* na glavnom izborniku.

## Word i PDF

* **Word (.docx):** tekst, tablica i slike ostaju uredljivi; svaki primatelj počinje novom stranicom. Zaglavlje i podnožje stoje na početku i na kraju svakog dopisa, a ne kao Wordovo zaglavlje stranice.
* **PDF** i **HTML:** isti izgled kao pregled; font DejaVu Sans.
* Iz makroa: `exportletter: Opomena > datoteka.docx` (ili `.pdf`, `.html`), `openletter: Opomena`; za jednog primatelja `Opomena@ključ`, gdje je ključ vrijednost **prvog polja** izvora primatelja (obično `id`).

## Napomene

* Dopis je spremljen u bazi (kartica *Dopisi*) i ide s njom: sigurnosna kopija, kopiranje na poslužitelj.
* Iznosi se računaju u SQL-u stavki: pravila zaokruživanja PDV-a i zateznih kamata provjeri s računovođom prije slanja opomena.
* Uređivač pri *Pregled*, *Word…* i *PDF…* prvo sprema dopis.
