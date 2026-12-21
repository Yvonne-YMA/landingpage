#!/usr/bin/env bash
# Baut yma.one/universe/ als verschlüsselte Seite.
# Aufruf:  STATICRYPT_PASSWORD='…' universe-src/build.sh
# Die echten Inhalte liegen in universe-src/inhalte.json (NICHT im Repository,
# siehe .gitignore). Fehlt die Datei, werden die Platzhalter verwendet.
set -euo pipefail
cd "$(dirname "$0")"
: "${STATICRYPT_PASSWORD:?Bitte STATICRYPT_PASSWORD setzen}"
INHALTE=${INHALTE:-inhalte.json}; [ -f "$INHALTE" ] || INHALTE=inhalte.beispiel.json
TMP=$(mktemp -d)
# Fotos: liegen in universe-src/fotos/ (NICHT im Repository, siehe .gitignore).
# Sie werden verkleinert, von Metadaten (z. B. GPS-Standort) befreit und
# als Teil der verschlüsselten Seite eingebettet – also ebenfalls geschützt.
IM=$(command -v magick || command -v convert || true)
node -e '
const fs=require("fs"), cp=require("child_process"), path=require("path");
const [inhalte, tmp, im] = process.argv.slice(1);
const html=fs.readFileSync("kalender.html","utf8");
let data=JSON.parse(fs.readFileSync(inhalte,"utf8"));
const sterne=Array.isArray(data)?data:data.sterne;
if(!sterne||sterne.length!==24) throw new Error("Es müssen genau 24 Sterne sein, gefunden: "+(sterne?sterne.length:0));
let kb=0;
// Bettet ein Foto ein (Stern oder Ausklang). Bereits eingebettete Fotos ("data:…",
// z. B. aus der Live-Seite wiederhergestellt) bleiben unverändert.
function einbetten(s, name, datei){
  if(!s.foto) return;
  if(String(s.foto).startsWith("data:")){ delete s.fotoAusschnitt; return; }
  const src=path.join("fotos",s.foto);
  if(!fs.existsSync(src)){ console.warn("Hinweis: Foto fehlt für "+name+": "+src); delete s.foto; return; }
  if(!im) throw new Error("Für die Fotos wird ImageMagick benötigt (magick oder convert).");
  const out=path.join(tmp,datei+".jpg");
  const crop=s.fotoAusschnitt?["-crop",s.fotoAusschnitt,"+repage"]:[]; delete s.fotoAusschnitt;
  // Bildformat im Stern: 3/2 (Standard) oder 4/3 (zeigt mehr vom Foto). Leicht nachgeschärft,
  // damit das Foto im Stern und in der Vollbildansicht klar wirkt.
  const fmt=s.fotoFormat==="4/3"?"4/3":"3/2"; if(fmt==="3/2") delete s.fotoFormat;
  const dim=fmt==="4/3"?"960x720":"960x640";
  cp.execFileSync(im,[src,"-auto-orient",...crop,"-resize",dim+"^","-gravity","center","-extent",dim,"-unsharp","0x0.6+0.6+0.01","-strip","-sampling-factor","4:2:0","-interlace","Plane","-quality","78",out]);
  const b=fs.readFileSync(out); kb+=b.length/1024;
  s.foto="data:image/jpeg;base64,"+b.toString("base64");
}
for(const [i,s] of sterne.entries()) einbetten(s,"Stern "+(i+1),"f"+(i+1));
if(!Array.isArray(data)&&data.ausklang) einbetten(data.ausklang,"Ausklang","fa");
if(kb) console.log("Fotos eingebettet: "+Math.round(kb)+" KB");
const html2 = process.env.TESTMODUS==="1" ? html.replace("/*TESTMODUS*/false","true") : html;
fs.writeFileSync(tmp+"/index.html", html2.replace("/*INHALTE*/[]", JSON.stringify(data).replace(/</g,"\\u003c")));
' "$INHALTE" "$TMP" "$IM"
npx --yes staticrypt@3.5.4 "$TMP/index.html" \
  -c .staticrypt.json -d "$TMP/out" --short --remember 90 \
  -t passwort-vorlage.html \
  --template-title "yma universe" \
  --template-instructions "Bitte gib hier Dein Passwort ein.<br>Du findest es in Deiner Kaufbestätigung oder auf Deiner Geschenkkarte." \
  --template-placeholder "Passwort" \
  --template-button "Zeig mir meine Sterne" \
  --template-remember "Auf diesem Gerät angemeldet bleiben" \
  --template-error "Das Passwort stimmt leider nicht." \
  --template-toggle-show "Passwort anzeigen" --template-toggle-hide "Passwort verbergen" \
  --template-color-primary "#db5a90" --template-color-secondary "#141f3d"
# Optional: zweites Passwort. Damit die Seite nicht doppelt so groß wird, verschlüsselt das
# zweite Passwort nur den (gehashten) Schlüssel des ersten – beide öffnen denselben Kalender.
if [ -n "${STATICRYPT_PASSWORD_2:-}" ]; then
  H1=$(npx --yes staticrypt@3.5.4 "$TMP/index.html" -c .staticrypt.json -d "$TMP/share" --short \
        --share "https://yma.one/universe/" | grep -o 'staticrypt_pwd=[0-9a-f]*' | cut -d= -f2)
  [ -n "$H1" ] || { echo "Schlüssel für Passwort 1 nicht ermittelt" >&2; exit 1; }
  printf '%s' "$H1" > "$TMP/key.html"
  STATICRYPT_PASSWORD="$STATICRYPT_PASSWORD_2" npx --yes staticrypt@3.5.4 "$TMP/key.html" \
    -c .staticrypt.json -d "$TMP/out2" --short --remember 90 -t passwort-vorlage.html >/dev/null
  node -e '
const fs=require("fs"); const [a,b]=process.argv.slice(1);
let A=fs.readFileSync(a,"utf8"); const B=fs.readFileSync(b,"utf8");
const re=/"staticryptEncryptedMsgUniqueVariableName":"([0-9a-f]+)"/;
const m2=B.match(re); if(!m2) throw new Error("Schlüssel für Passwort 2 nicht gefunden");
const call="const result = await decode(\n            staticryptEncryptedMsgUniqueVariableName,\n            hashedPassword,\n            staticryptSaltUniqueVariableName\n        );";
if(A.split(call).length!==2) throw new Error("Entschlüsselung im Template nicht gefunden");
A=A.replace(call, call.replace("const result","let result")+"\n        if (!result.success) { const k = await decode(\""+m2[1]+"\", hashedPassword, staticryptSaltUniqueVariableName); if (k.success) { result = await decode(staticryptEncryptedMsgUniqueVariableName, k.decoded.trim(), staticryptSaltUniqueVariableName); } }");
fs.writeFileSync(a,A); console.log("Zweites Passwort eingebaut");
' "$TMP/out/index.html" "$TMP/out2/key.html"
fi
mkdir -p ../public/universe
cp "$TMP/out/index.html" ../public/universe/index.html
rm -rf "$TMP"
echo "Fertig: public/universe/index.html (Inhalte aus $INHALTE)"
