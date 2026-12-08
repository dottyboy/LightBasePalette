#!/usr/bin/env python3
"""Zapisnik testiranja: TyphAccess baza s formom, iz docs/TEST-PLAN.md.

    python3 tools/make_testbook.py IZLAZNA_BAZA.db

Nova baza se izradi iz opisa aplikacije (--make-app), a forma, gumbi i koraci upišu se ovdje.
Na postojećoj bazi samo se osvježe koraci: stanje, napomena i datum ostaju uz korak istog teksta.
Treba izgrađen bin/TyphAccess (ili TYPHACCESS=/put/do/programa).
"""
import json
import os
import re
import sqlite3
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PLAN = os.path.join(ROOT, 'docs', 'TEST-PLAN.md')
NOT_TESTED, WORKS, FAILS, SKIPPED = 1, 2, 3, 4

OPIS = '''aplikacija "Zapisnik testiranja"
  naslov: Zapisnik testiranja
  izbornik: bocni

tablica stanja "Stanja" bezforme bezizvjesca
  naziv Text obavezno

tablica podrucja "Područja" bezforme bezizvjesca
  sifra Text obavezno
  naziv Text obavezno

tablica koraci "Koraci" bezforme bezizvjesca
  broj Text obavezno
  opis Memo
  status_id Integer veza=stanja.id zadano=1
  napomena Memo
  prioritet Text
  podrucje_id Integer veza=podrucja.id
  provjereno Date

upit "Za popraviti"
  SELECT k.broj, s.naziv AS stanje, k.opis, k.napomena
  FROM koraci k JOIN stanja s ON s.id = k.status_id
  WHERE k.status_id = 3 OR COALESCE(k.napomena, '') <> ''
  ORDER BY k.id

upit "Napredak"
  SELECT p.sifra || '  ' || p.naziv AS podrucje, COUNT(*) AS koraka,
         SUM(k.status_id = 2) AS radi, SUM(k.status_id = 3) AS ne_radi, SUM(k.status_id = 1) AS ostalo
  FROM koraci k JOIN podrucja p ON p.id = k.podrucje_id
  GROUP BY p.id ORDER BY p.id

forma Testiranje
  izvor: koraci
  raspored: podijeljeno
  polja: broj, opis, status_id, napomena

izvjesce "Za popraviti"
  izvor: Za popraviti
  polja: broj, stanje, opis, napomena
  sirine: broj=55, stanje=70, opis=380, napomena=200

izvjesce "Napredak po područjima"
  izvor: Napredak
  polja: podrucje, koraka, radi, ne_radi, ostalo

izbornik
  Testiranje -> forma Testiranje
  Za popraviti -> izvjesce Za popraviti
  Napredak po područjima -> izvjesce Napredak po područjima
  Izlaz -> zatvori
'''

MACROS = {
    'Radi': 'set: status_id = 2\nset: provjereno = Today()\nsave\nnext',
    'Ne radi': 'set: status_id = 3\nset: provjereno = Today()\nsave\nnext',
    'Preskoči': 'set: status_id = 4\nset: provjereno = Today()\nsave\nnext',
}


def plain(text):
    """Markdown iz plana kao običan tekst."""
    text = text.replace('**', '').replace('`', '')
    return re.sub(r'(?<![\w*])\*(?!\s)([^*]+?)\*(?![\w*])', r'\1', text).strip()


def read_plan():
    areas, steps = [], []
    code = title = prio = None
    n = 0
    for line in open(PLAN, encoding='utf-8').read().split('\n'):
        m = re.match(r'^#{2,3} (\d+[a-z]?(?:\.\d+)?)\.? (.*)$', line)
        if m:
            code, title, n = m.group(1), plain(m.group(2)), 0
            p = re.search(r'\((P\d)', title)
            if p:
                prio = p.group(1)
            elif line.startswith('## '):
                prio = ''
            title = re.sub(r'\s*\(P\d[^)]*\)', '', title)
            continue
        if line.startswith('- [ ] ') and code:
            text = plain(line[6:])
            own = re.search(r'\((P\d)(?::[^)]*)?\)', text)
            if not areas or areas[-1][0] != code:
                areas.append((code, title))
            n += 1
            steps.append(('%s-%d' % (code, n), text, own.group(1) if own else (prio or 'P2'), len(areas)))
    return areas, steps


def ctl(kind, name, left, top, width, height, **kw):
    d = {k: '' for k in ('caption', 'controlSource', 'rowSource', 'onClick', 'linkMaster', 'linkChild',
                         'section', 'align', 'format', 'extra')}
    d.update(kind=kind, name=name, left=left, top=top, width=width, height=height, bold=False)
    d.update(kw)
    return d


def design_form(db):
    form = json.loads(db.execute("SELECT definition FROM _sys_forms WHERE name = 'Testiranje'").fetchone()[0])
    controls = [
        ctl('TextBox', 'broj', 12, 10, 90, 28, controlSource='broj', bold=True, extra='locked=1\nfontSize=13'),
        ctl('ComboBox', 'podrucje', 110, 10, 450, 28, controlSource='podrucje_id',
            rowSource="SELECT id, sifra || '  ' || naziv FROM podrucja ORDER BY id", extra='locked=1'),
        ctl('TextBox', 'prioritet', 568, 10, 44, 28, controlSource='prioritet', extra='locked=1'),
        ctl('ComboBox', 'status_id', 620, 10, 170, 28, controlSource='status_id',
            rowSource='SELECT id, naziv FROM stanja ORDER BY id'),
        ctl('MemoBox', 'opis', 12, 46, 778, 92, controlSource='opis', extra='locked=1\nfontSize=12'),
        ctl('Label', 'lblNapomena', 12, 144, 300, 18, caption='Napomena (što se dogodilo)'),
        ctl('MemoBox', 'napomena', 12, 164, 778, 62, controlSource='napomena'),
        ctl('Button', 'btnRadi', 12, 234, 130, 38, caption='Radi', onClick='macro:Radi', bold=True),
        ctl('Button', 'btnNeRadi', 150, 234, 130, 38, caption='Ne radi', onClick='macro:Ne radi', bold=True),
        ctl('Button', 'btnPreskoci', 288, 234, 110, 38, caption='Preskoči', onClick='macro:Preskoči'),
        ctl('Label', 'lblPrikaz', 430, 244, 60, 18, caption='Prikaži:'),
        ctl('Button', 'btnSve', 492, 238, 60, 30, caption='Sve', onClick='nofilter'),
        ctl('Button', 'btnNovo', 558, 238, 110, 30, caption='Netestirano', onClick='filter:status_id = 1'),
        ctl('Button', 'btnGreske', 674, 238, 116, 30, caption='Ne radi', onClick='filter:status_id = 3'),
        ctl('Button', 'btnDim', 492, 274, 60, 28, caption='Dim', onClick="filter:broj LIKE '1-%'"),
        ctl('Button', 'btnForme', 558, 274, 110, 28, caption='Forme 4.10', onClick="filter:broj LIKE '4.10-%'"),
        ctl('Button', 'btnDopisi', 674, 274, 116, 28, caption='Dopisi 6.4', onClick="filter:broj LIKE '6.4-%'"),
        ctl('Label', 'lblRadi', 12, 282, 40, 18, caption='radi'),
        ctl('TextBox', 'brRadi', 54, 278, 54, 24, controlSource='=DCount("*", "koraci", "status_id = 2")', extra='locked=1'),
        ctl('Label', 'lblNe', 118, 282, 56, 18, caption='ne radi'),
        ctl('TextBox', 'brNe', 176, 278, 54, 24, controlSource='=DCount("*", "koraci", "status_id = 3")', extra='locked=1'),
        ctl('Label', 'lblOstalo', 240, 282, 56, 18, caption='ostalo'),
        ctl('TextBox', 'brOstalo', 298, 278, 54, 24, controlSource='=DCount("*", "koraci", "status_id = 1")', extra='locked=1'),
    ]
    form.update(controls=controls, orderBy='id', width=806, height=310, allowAdds=False, allowDeletes=False,
                caption='Testiranje')
    db.execute("UPDATE _sys_forms SET definition = ? WHERE name = 'Testiranje'", (json.dumps(form, ensure_ascii=False),))
    # dugi tekstovi u izvješću prelaze u više redaka
    report = json.loads(db.execute("SELECT definition FROM _sys_reports WHERE name = 'Za popraviti'").fetchone()[0])
    for c in report['items']:
        if c.get('section') == 'Detail' and c.get('controlSource') in ('opis', 'napomena'):
            c['extra'] = (c.get('extra') or '').strip() + '\ngrowLines=8'
    db.execute("UPDATE _sys_reports SET definition = ? WHERE name = 'Za popraviti'", (json.dumps(report, ensure_ascii=False),))
    for name, text in MACROS.items():
        db.execute('INSERT OR REPLACE INTO _sys_macros (name, definition) VALUES (?, ?)', (name, text))
    for field, caption, width in (('id', 'Rb', 40), ('broj', 'Broj', 60), ('opis', 'Korak', 460), ('status_id', 'Stanje', 130),
                                  ('napomena', 'Napomena', 240), ('prioritet', 'Važnost', 60),
                                  ('podrucje_id', 'Područje', 160), ('provjereno', 'Provjereno', 90)):
        db.execute("UPDATE _sys_fields SET caption = ?, colwidth = ? WHERE tbl = 'koraci' AND fld = ?", (caption, width, field))


def fill(db):
    areas, steps = read_plan()
    kept = {r[0]: r[1:] for r in db.execute('SELECT opis, status_id, napomena, provjereno FROM koraci')}
    marked = {t for t, v in kept.items() if v[0] != NOT_TESTED or (v[1] or '').strip()}
    with db:
        db.executemany('INSERT OR REPLACE INTO stanja (id, naziv) VALUES (?, ?)',
                       [(NOT_TESTED, 'Nije testirano'), (WORKS, 'Radi'), (FAILS, 'Ne radi'), (SKIPPED, 'Preskočeno')])
        db.execute('DELETE FROM koraci')
        db.execute('DELETE FROM podrucja')
        db.executemany('INSERT INTO podrucja (id, sifra, naziv) VALUES (?, ?, ?)',
                       [(i, c, t) for i, (c, t) in enumerate(areas, 1)])
        for i, (number, text, prio, area) in enumerate(steps, 1):
            status, note, date = kept.get(text, (NOT_TESTED, None, None))
            db.execute('INSERT INTO koraci (id, broj, opis, status_id, napomena, prioritet, podrucje_id, provjereno) '
                       'VALUES (?, ?, ?, ?, ?, ?, ?, ?)', (i, number, text, status, note, prio, area, date))
    lost = marked - {s[1] for s in steps}
    print('koraka: %d, područja: %d, s oznakom: %d' % (len(steps), len(areas), len(marked) - len(lost)))
    for text in sorted(lost):
        print('  korak više ne postoji u planu, oznaka je otpala:', text[:80], kept[text])


def main():
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    out = os.path.abspath(sys.argv[1])
    new = not os.path.exists(out)
    if new:
        program = os.environ.get('TYPHACCESS', os.path.join(ROOT, 'bin', 'TyphAccess'))
        with tempfile.NamedTemporaryFile('w', suffix='.opis', encoding='utf-8', delete=False) as f:
            f.write(OPIS)
        try:
            env = dict(os.environ, QT_QPA_PLATFORM='offscreen', DBUS_SESSION_BUS_ADDRESS='disabled:')
            r = subprocess.run([program, '--make-app=' + f.name, out], env=env, capture_output=True, text=True, timeout=120)
        finally:
            os.unlink(f.name)
        if not os.path.exists(out) or 'GREŠKA' in r.stdout:
            raise SystemExit('baza nije izrađena:\n' + r.stdout[-2000:])
    db = sqlite3.connect(out)
    try:
        if new:
            with db:
                design_form(db)
        fill(db)
    finally:
        db.close()


if __name__ == '__main__':
    main()
