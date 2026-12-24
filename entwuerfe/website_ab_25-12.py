#!/usr/bin/env python3
"""Website-Stand ab 25.12.2026: universe-Angebot geschlossen, Dank + „Sag mir Bescheid“.
Aufruf: python3 entwuerfe/website_ab_25-12.py public/index.html <ziel.html>
Wird erst nach Yvonnes Go am 24.12. abends auf public/index.html angewendet."""
import sys
src, dst = sys.argv[1], sys.argv[2]
h = open(src, encoding='utf-8').read()
STRIPE = 'https://buy.stripe.com/14AcN766I73ycig8HwbII03'
MAIL = ('mailto:yvonne@yma.one?subject=yma%20universe%20%E2%80%93%20sag%20mir%20Bescheid'
        '&amp;body=Liebe%20Yvonne%2C%0D%0A%0D%0Abitte%20sag%20mir%20Bescheid%2C%20wenn%20es%20Neues%20im%20yma%20universe%20gibt.%0D%0A%0D%0ADankesch%C3%B6n%20%26%20liebe%20Gr%C3%BC%C3%9Fe%0D%0A')
rep = [
 ('<span class="kick">Neu im Advent</span>', '<span class="kick">Advent 2026</span>'),
 ('''          <span class="price-kick">Dein Geschenk an Dich</span>
          <span class="price-amt">22,22 €*</span>
          <span class="price-once">einmalig<br>für 24 Leuchtmomente<br>im Advent<br>&amp; darüber hinaus</span>
        </div>
        <a href="%s" target="_blank" rel="noopener" class="btn">Jetzt buchen&nbsp;♡</a>
        <p class="uni-avail">Erhältlich bis 24.12.2026</p>
        <p class="ust-note">* Gemäß § 19 UStG wird keine Umsatzsteuer berechnet.</p>''' % STRIPE,
  '''          <span class="price-kick">Von Herzen</span>
          <span class="price-amt">Danke</span>
          <span class="price-once">für 24 besondere<br>Leuchtmomente</span>
        </div>
        <a href="%s" class="btn">Sag mir Bescheid&nbsp;♡</a>
        <p class="uni-avail">wenn es Neues im<br><strong>yma universe</strong> gibt</p>''' % MAIL),
 ('<p class="uni-claim">Im vollen Advent &amp; darüber&nbsp;hinaus: jeden Tag ein Moment nur&nbsp;für&nbsp;Dich.</p>',
  '<p class="uni-claim">Was für ein wundervoller &amp; leuchtender&nbsp;Advent.</p>'),
 ('<p><strong>Bis Heiligabend öffnet sich jeden Tag ein neuer Stern für Dich.<br class="ab-br"> Alle bisherigen kannst Du sofort&nbsp;entdecken.</strong></p>',
  '<p><strong>Die Buchung für 2026 ist geschlossen.<br class="ab-br"> Wer dabei ist, kann alle Sterne noch ganz in Ruhe, im eigenen Tempo bis zum 27.01.2027&nbsp;öffnen.</strong></p>'),
 ('<a href="/universe/geschenk/" class="gift">Sterne verschenken →</a>\n        <a href="%s" target="_blank" rel="noopener" class="btn plan-cta-mobile">Jetzt buchen&nbsp;♡</a>\n        <p class="ust-note">* Gemäß § 19 UStG wird keine Umsatzsteuer berechnet.</p>' % STRIPE,
  '<p class="uni-next">Ich freue mich, wenn Du beim nächsten Mal dabei bist. Sag mir einfach Bescheid, ich melde mich bei&nbsp;Dir.</p>\n        <a href="%s" class="btn plan-cta-mobile">Sag mir Bescheid&nbsp;♡</a>\n        <a href="/universe/geschenk/" class="gift">Geschenkkarte gestalten →</a>' % MAIL),
 ('durch den Advent trägt.</p>', 'durch den Advent &amp; darüber&nbsp;hinaus trägt.</p>'),
 ('  .uni .uni-avail{', '  .uni .uni-next{margin:26px 0 0;}\n  .uni .plan-aside .btn{white-space:nowrap;padding-left:24px;padding-right:24px;}\n  .uni .uni-avail{'),
]
for a, b in rep:
    assert h.count(a) == 1, ('nicht gefunden/mehrfach', a[:80], h.count(a))
    h = h.replace(a, b)
# Leistungsliste (Kaufdetails) entfernen
start = h.index('        <ul>\n          <li>24 Sterne, der Reihe nach oder ganz nach Gefühl zu öffnen</li>')
end = h.index('        </ul>\n', start) + len('        </ul>\n')
h = h[:start] + h[end:]
assert STRIPE not in h
open(dst, 'w', encoding='utf-8').write(h)
print('ok')
